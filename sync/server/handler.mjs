import { hash } from '../js/crypto.mjs'
import { local } from './local.mjs'
import { events, localEvents } from './events.mjs'
import { MAX } from '../js/wire.mjs'
import * as api from '../js/api.mjs'
import { MemoryStore } from './store.mjs'

export const defaults = {
  bytes: api.MAX_BYTES, records: api.MAX_RECORDS, envelope: 262144,
  quota: 64 * 1024 * 1024, stagingMs: 86400000, receiptMs: 30 * 86400000,
  book: [200, 100], ip: [400, 200], heartbeat: 15000
}

const fail = (status, headers) => { throw new Response(null, { status, headers }) }
const empty = () => new Response(null, { status: 204 })
const binary = bytes => new Response(bytes, {
  headers: { 'Content-Type': 'application/octet-stream', 'Cache-Control': 'no-store' }
})
function limiter([capacity, perSecond], now) {
  const buckets = new Map()
  return key => {
    const t = now()
    const prev = buckets.get(key) ?? { t, left: capacity }
    const left = Math.min(capacity, prev.left + Math.max(0, t - prev.t) * perSecond / 1000)
    if (left < 1) fail(429, { 'Retry-After': String(Math.ceil((1 - left) / perSecond)) })
    buckets.delete(key)
    buckets.set(key, { t, left: left - 1 })
    for (const [k, v] of buckets) {
      if ((t - v.t) * perSecond < capacity * 1000) break
      buckets.delete(k)
    }
  }
}

async function body(request, max) {
  if (Number(request.headers.get('content-length')) > max) fail(413)
  if (!request.body) return new Uint8Array()
  const parts = []
  let length = 0
  for await (const part of request.body) {
    length += part.length
    if (length > max) fail(413)
    parts.push(part)
  }
  const out = new Uint8Array(length)
  let start = 0
  for (const part of parts) {
    out.set(part, start)
    start += part.length
  }
  return out
}

function envelope(record, limits) {
  const n = record.blob.length
  if (n > limits.envelope) fail(413)
  if (n < 256 || (n <= 65536 ? n & (n - 1) : n % 65536)) fail(400)
  // Do not retain the rest of the request through a subarray.
  record.blob = record.blob.slice()
  return record
}

function cursor(url) {
  const s = url.searchParams.get('since')
  if (!s || !/^(0|[1-9]\d{0,19})$/.test(s) || BigInt(s) > MAX ||
      url.searchParams.getAll('since').length !== 1) fail(400)
  return BigInt(s)
}

function operation(url, method, data, limits) {
  const path = url.pathname
  if (method === 'DELETE' && path === '/v1/book' && !data.length) return { type: 'delete' }
  if (method === 'GET' && path === '/v1/events') return { type: 'events', since: cursor(url) }
  if (method === 'POST' && path === '/v1/sync') {
    const records = api.parsePush(data)
    if (records.length > limits.records) fail(413)
    return { type: 'sync', since: cursor(url), records: records.map(rec => envelope(rec, limits)) }
  }
  const match = path.match(/^\/v1\/snapshots\/([0-9a-f]{32})\/(commit|0|[1-9]\d{0,3})$/)
  if (!match) fail(404)
  const [, id, part] = match
  if (method === 'POST' && part === 'commit') return { type: 'commit', id, ...api.parseCommit(data) }
  const index = Number(part)
  if (method === 'PUT' && part !== 'commit') {
    if (id === api.NONE || index >= api.MAX_CHUNKS) fail(400)
    return { type: 'stage', id, index, record: envelope(api.parseUpload(data), limits) }
  }
  if (method === 'GET' && part !== 'commit') return { type: 'get', id, index }
  fail(404)
}

export function handler({ store = new MemoryStore(), now = Date.now, redis, ...options } = {}) {
  const limits = { ...defaults, ...options }
  const transactions = store.execute ? store : local(store, now)
  const bus = redis ?? localEvents()
  const byIP = limiter(limits.ip, now)
  const byBook = limiter(limits.book, now)

  async function limit(keys) {
    const wait = await redis.limit(keys)
    if (wait) fail(429, { 'Retry-After': String(wait) })
  }

  return async function handle(request, ip = '127.0.0.1') {
    let res
    try {
      res = await dispatch(request, ip)
    } catch (err) {
      if (err instanceof Response) res = err
      else if (redis) res = new Response(null, { status: 503 })
      else throw err
    }
    res.headers.set('Date', new Date(now()).toUTCString())
    res.headers.set('Cache-Control', 'no-store')
    return res
  }

  async function dispatch(request, ip) {
    const auth = request.headers.get('authorization')?.match(/^Bearer ([\w-]{43})$/)
    const token = auth && Uint8Array.fromBase64(auth[1], { alphabet: 'base64url' })
    const valid = token && token.toBase64({ alphabet: 'base64url', omitPadding: true }) === auth[1]
    const name = valid && await hash(token)
    const url = new URL(request.url)
    const { method } = request
    if (redis) {
      const keys = [['ip:' + ip, ...limits.ip]]
      if (name) keys.push(['book:' + name, ...limits.book])
      if (name && method === 'DELETE') keys.push(['delete:' + ip, ...limits.deletes])
      await limit(keys)
    } else {
      byIP(ip)
      if (name) byBook(name)
    }
    if (!name) fail(401)
    const data = await body(request, limits.bytes)
    let op
    try {
      op = operation(url, method, data, limits)
    } catch (err) {
      if (err instanceof RangeError) fail(400)
      throw err
    }

    async function execute(action) {
      let result = await transactions.execute(name, action, limits, !redis)
      // Only an absent book can ask for admission. Recheck under lock when
      // retrying, including a possible deletion between the two calls.
      if (result.status === 428) {
        if (limits.closed) fail(503)
        await limit([['new:' + ip, ...limits.creates]])
        result = await transactions.execute(name, action, limits, true)
      }
      if (result.status >= 400) fail(result.status)
      return result
    }
    if (op.type === 'events') {
      // Only a name of full length can take a place over. Without one the place is just the stream's own.
      const listener = request.headers.get('zonu-listener')?.match(/^[0-9a-f]{32}$/)?.[0]
      return events(bus, name, ip, listener, op.since, () => execute({ type: 'head' }), request.signal, limits)
    }
    const result = await execute(op)
    if (result.acks?.length || op.type === 'delete') {
      // Also for a retry: the first try may have committed and then failed
      // before its hint. A lost hint cannot undo a durable acknowledgement.
      try { await bus.publish(name, result.head ?? null) } catch {}
    }
    if (op.type === 'sync') return binary(api.response(result))
    if (op.type === 'get') return binary(api.upload(result.record))
    return empty()
  }
}
