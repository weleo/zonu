import { base64, isBucket, sha256, MAX_ENVELOPE } from '../js/crypto.mjs'
import { verify, WINDOW } from '../js/auth.mjs'
import { local } from './local.mjs'
import { events, localEvents } from './events.mjs'
import { raw } from '../js/wire.mjs'
import * as api from '../js/api.mjs'
import { MemoryStore } from './store.mjs'

export const defaults = {
  bytes: api.MAX_BYTES, records: api.MAX_RECORDS, envelope: MAX_ENVELOPE,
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
  if (!isBucket(n)) fail(400)
  // Do not retain the rest of the request through a subarray.
  record.blob = record.blob.slice()
  return record
}

// What a request may carry, before any of it is read. Queries are neither signed nor looked at.
function route(method, path, limits) {
  if (method === 'DELETE' && path === '/v1/book') return { most: 0, parse: () => ({ type: 'delete' }) }
  if (method === 'GET' && path === '/v1/events') return { most: 0, parse: () => ({ type: 'events' }) }
  if (method === 'POST' && path === '/v1/sync') return { most: limits.bytes, parse(data) {
    const { since, records } = api.parsePush(data)
    if (records.length > limits.records) fail(413)
    return { type: 'sync', since, records: records.map(rec => envelope(rec, limits)) }
  } }
  const match = path.match(/^\/v1\/snapshots\/([0-9a-f]{32})\/(commit|0|[1-9]\d{0,3})$/)
  if (!match) fail(404)
  const [, id, part] = match
  if (method === 'POST' && part === 'commit')
    return { most: 44, parse: data => ({ type: 'commit', id, ...api.parseCommit(data) }) }
  const index = Number(part)
  if (method === 'PUT' && part !== 'commit') {
    if (id === api.NONE || index >= api.MAX_CHUNKS) fail(400)
    // Record ID, kind and length come before the envelope.
    return { most: limits.envelope + 20, parse: data =>
      ({ type: 'stage', id, index, record: envelope(api.parseUpload(data), limits) }) }
  }
  if (method === 'GET' && part !== 'commit') return { most: 0, parse: () => ({ type: 'get', id, index }) }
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
    const { method } = request
    const { pathname } = new URL(request.url)
    let target, refused
    try { target = route(method, pathname, limits) } catch (err) { refused = err }
    // An address that doesn't exist is still counted below, but isn't worth checking a signature.
    const claim = refused ? undefined : await verify(request.headers.get('authorization'), method, pathname)
    const time = Math.floor(now() / 1000)
    const fresh = claim && Math.abs(time - claim.time) <= WINDOW
    // Only whoever has the key can use up the limits of a book.
    const name = fresh ? claim.book : undefined
    if (redis) {
      const keys = [['ip:' + ip, ...limits.ip]]
      if (name) keys.push(['book:' + name, ...limits.book])
      if (name && method === 'DELETE') keys.push(['delete:' + ip, ...limits.deletes])
      await limit(keys)
    } else {
      byIP(ip)
      if (name) byBook(name)
    }
    if (refused) throw refused
    // With the time a device whose clock is wrong can sign again. Nobody else learns why.
    if (!name) fail(401, claim && { 'Zonu-Time': String(time) })
    const { most, parse } = target
    const data = await body(request, most)
    if (base64(await sha256(data)) !== claim.digest) fail(401)
    let op
    try {
      op = parse(data)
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
      // A 410 stops a device for good. Name the book, so that it can't be mistaken for one from a proxy or the host.
      if (result.status === 410) throw new Response(raw(name), { status: 410 })
      if (result.status >= 400) fail(result.status)
      return result
    }
    if (op.type === 'events') {
      // Only a name of full length can take a place over. Without one the place is just the stream's own.
      const listener = request.headers.get('zonu-listener')?.match(/^[0-9a-f]{32}$/)?.[0]
      return events(bus, name, ip, listener, () => execute({ type: 'head' }), request.signal, limits)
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
