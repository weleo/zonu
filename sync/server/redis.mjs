import { hash, randomUUID } from 'node:crypto'
import { MAX, hex, random } from '../js/wire.mjs'

// One timestamp per bucket: the instant it will next be full. Charge in
// order so an exhausted IP can't create keys for arbitrarily many books.
const limit = `
local now = tonumber(ARGV[1])
for i, key in ipairs(KEYS) do
  local capacity = tonumber(ARGV[2*i])
  local step = 1000 / tonumber(ARGV[2*i+1])
  local full = tonumber(redis.call('GET', key) or '0')
  local nextFull = math.max(now, full) + step
  local wait = nextFull - now - capacity * step
  if wait > 0 then return math.ceil(wait / 1000) end
  redis.call('SET', key, string.format('%.3f', nextFull), 'PX', math.ceil(nextFull - now))
end
return 0`

// Check both sets before writing either. Use one clock across instances.
// A renewal (no capacities) may never recreate an expired or released id.
// An id starts with the listener's name within this book. Whoever comes back under the same name
// takes over the place left behind. The old stream hears no more changes from then on, see `held`.
const lease = `
local time = redis.call('TIME')
local now = time[1] * 1000 + math.floor(time[2] / 1000)
local ttl = tonumber(ARGV[1])
local id = ARGV[2]
local name = string.sub(id, 1, 33)
local old = {}
for i, key in ipairs(KEYS) do
  if #ARGV == 2 then
    if tonumber(redis.call('ZSCORE', key, id) or '0') <= now then return 0 end
  else
    redis.call('ZREMRANGEBYSCORE', key, '-inf', now)
    local others = 0
    old[i] = {}
    for _, member in ipairs(redis.call('ZRANGE', key, 0, -1)) do
      if string.sub(member, 1, 33) == name then table.insert(old[i], member) else others = others + 1 end
    end
    if others >= tonumber(ARGV[i+2]) then return 0 end
  end
end
for i, key in ipairs(KEYS) do
  for _, member in ipairs(old[i] or {}) do redis.call('ZREM', key, member) end
  redis.call('ZADD', key, now + ttl, id)
  redis.call('PEXPIRE', key, ttl)
end
return 1`

const release = `
for _, key in ipairs(KEYS) do redis.call('ZREM', key, ARGV[1]) end
return 1`

const channel = 'zonu-v1'
const message = 'message,' + channel + ','
const timeout = 5000
const keepalive = 120000

export class Redis {
  constructor({ url, token, fetch = globalThis.fetch, now = Date.now }) {
    const endpoint = new URL(url)
    if (endpoint.protocol !== 'https:' || endpoint.href !== endpoint.origin + '/' || !token)
      throw new Error('Invalid Redis configuration')
    this.url = endpoint.origin
    this.headers = { Authorization: 'Bearer ' + token }
    this.fetch = fetch
    this.now = now
  }

  async request(...args) {
    const response = await this.fetch(this.url, {
      method: 'POST', redirect: 'error', signal: AbortSignal.timeout(timeout),
      headers: { ...this.headers, 'Content-Type': 'application/json' },
      body: JSON.stringify(args.map(String))
    })
    if (!response.ok) {
      await response.body?.cancel()
      throw new Error('Redis unavailable')
    }
    const { result, error } = await response.json()
    if (error || result === undefined) throw new Error('Redis command failed')
    return result
  }

  async command(...args) {
    const result = await this.request(...args)
    if (!Number.isSafeInteger(result) || result < 0) throw new Error('Redis command failed')
    return result
  }

  limit(buckets) {
    const keys = buckets.map(([key]) => 'zonu:v1:rate:' + key)
    return this.command('EVAL', limit, keys.length, ...keys, this.now(),
      ...buckets.flatMap(([, capacity, rate]) => [capacity, rate]))
  }

  // `listener` is 32 hex digits, or missing for somebody who never takes over a place.
  async acquire(buckets, leaseMs, listener = hex(random(16))) {
    // The IP set is shared by many books. Only the same book (first bucket) can replace a listener.
    const owner = hash('sha256', buckets[0][0] + ':' + listener).slice(0, 32)
    const id = owner + ':' + randomUUID()
    const keys = buckets.map(([key]) => 'zonu:v1:live:' + key)
    const claim = (...capacities) => this.command('EVAL', lease, keys.length, ...keys, leaseMs, id, ...capacities)
    const giveBack = () => this.command('EVAL', release, keys.length, ...keys, id)
    try {
      const ok = await claim(...buckets.map(([, capacity]) => capacity))
      if (!ok) return null
      if (ok !== 1) throw new Error('Invalid Redis lease')
    } catch (err) {
      // Redis may have granted both places even if the reply never arrived.
      // Only this attempt's id is removed. Expiry covers a late claim or a failed release.
      await giveBack().catch(() => {})
      throw err
    }
    // Nobody else gets the place before this id is out of the set of the book, even if it has expired.
    const held = async () => await this.request('ZSCORE', keys[0], id) !== null
    return { renew: async () => await claim() === 1, held, release: giveBack }
  }

  publish(book, head) {
    return this.command('PUBLISH', channel, book + ':' + (head ?? 'deleted'))
  }

  // All the clients on one instance share a single upstream connection.
  // Register before waiting for SUBSCRIBE, and read Neon only after it.
  async subscribe(book, notify) {
    const connection = this.connection ??= {
      abort: new AbortController(), ready: Promise.withResolvers(), books: new Map()
    }
    const first = !connection.books.size
    const listeners = connection.books.get(book) ?? new Set()
    connection.books.set(book, listeners)
    listeners.add(notify)
    if (first) this.listen(connection)
    await connection.ready.promise
    return () => {
      if (!listeners.delete(notify)) return
      if (!listeners.size) connection.books.delete(book)
      if (!connection.books.size) {
        if (this.connection === connection) this.connection = undefined
        connection.abort.abort()
      }
    }
  }

  async listen(connection) {
    const { ready, abort, books } = connection
    let timer = setTimeout(() => abort.abort(), timeout)
    let subscribed = false
    try {
      const response = await this.fetch(this.url + '/subscribe/' + channel, {
        method: 'POST', headers: { ...this.headers, Accept: 'text/event-stream' },
        signal: abort.signal, redirect: 'error'
      })
      if (!response.ok || !response.headers.get('content-type')?.startsWith('text/event-stream')) return
      // Upstash sends one ASCII data line per event. HTTP chunks can end
      // anywhere, including inside the acknowledgement or a CRLF.
      let tail = ''
      for await (const chunk of response.body.pipeThrough(new TextDecoderStream())) {
        const lines = (tail + chunk).split('\n')
        tail = lines.pop()
        if (tail.length > 1024) return
        for (const line of lines) {
          if (!line.startsWith('data:')) continue
          const data = line.slice(5).trim()
          if (data === 'subscribe,' + channel + ',1') {
            subscribed = true
            clearTimeout(timer)
            // Node's fetch ends a response after 300 seconds without a byte.
            // An own message keeps a quiet one open, and a deaf one still ends.
            timer = setInterval(() => this.command('PUBLISH', channel, 'ping').catch(() => {}), keepalive)
            ready.resolve()
            continue
          }
          if (!subscribed || !data.startsWith(message)) continue
          const match = data.slice(message.length).match(/^([0-9a-f]{64}):(deleted|\d{1,20})$/)
          if (!match) continue
          const head = match[2] === 'deleted' ? null : BigInt(match[2])
          if (head === null || head <= MAX) books.get(match[1])?.forEach(notify => notify(head))
        }
      }
    } catch {
      // Aborted, connection lost or setup failed. Never log provider responses.
    } finally {
      clearTimeout(timer)
      abort.abort()
      if (this.connection === connection) this.connection = undefined
      if (!subscribed) ready.reject(new Error('Redis subscription failed'))
      // Force reconnect + pull instead of continuing to heartbeat a deaf stream.
      else for (const listeners of books.values()) listeners.forEach(notify => notify(null))
    }
  }
}
