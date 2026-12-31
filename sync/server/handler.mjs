import { hash } from '../js/crypto.mjs'
import { createHash } from 'node:crypto'
import { MAX, utf8, id } from '../js/wire.mjs'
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
const fresh = () => ({ epoch:'0'.repeat(32), head: 0n, floor: 0n, ids: new Map(), log: [], used: 0 })
const size = record => record.blob.length + 16
const same = (a, b) => a.id === b.id && a.blob.length === b.blob.length &&
  a.blob.every((x, i) => x === b.blob[i])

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

function sync(book, since, pushed, limits, save) {
  if (since > book.head) fail(409)
  if (since < book.floor) return binary(api.response({
    epoch:book.epoch, head: book.head, floor: book.floor, acks: [], records: [], more: false,
    snapshot: { id: book.snapshot.id, count: book.snapshot.chunks.size }
  }))

  const next = pushed.length ? { ...book, ids: new Map(book.ids), log: book.log.slice() } : book
  if (pushed.length && next.epoch === '0'.repeat(32)) next.epoch = id()
  const skip = new Set()
  const acks = []
  for (const record of pushed) {
    const digest = createHash('sha256').update(record.blob).digest('hex')
    const receipt = next.ids.get(record.id)
    let seq = receipt?.seq
    if (!seq) {
      seq = ++next.head
      next.used += size(record) + 40
      if (next.used > limits.quota) fail(507)
      next.ids.set(record.id, {seq,digest})
      next.log.push({ ...record, seq })
    } else if (receipt.digest !== digest) {
      fail(422)
    }
    skip.add(seq)
    acks.push(seq)
  }

  const page = api.page(next.log, Number(since - next.floor), skip, acks.length, limits.records)
  const snapshot = next.snapshot && { id: next.snapshot.id, count: next.snapshot.chunks.size }
  const result = binary(api.response({ epoch: next.epoch, head: next.head, floor: next.floor,
    acks, snapshot, ...page }))
  if (next.head !== book.head) save(next)
  return result
}

// Expire on first access, before admitting requests or charging quota. One
// deadline per compacted prefix avoids storing a timestamp with every receipt.
function expire(book, now) {
  let next = book
  const pending = book.pending
  if (pending && [...pending.values()].some(x => x.expires <= now)) {
    next = { ...book, pending: new Map([...pending].filter(([, x]) => x.expires > now)) }
  }
  if (book.receipts?.[0]?.expires <= now) {
    let end = 1
    while (book.receipts[end]?.expires <= now) end++
    const through = book.receipts[end - 1].through
    const ids = new Map([...book.ids].filter(([, receipt]) => receipt.seq > through))
    next = { ...next, ids, used: book.used - (book.ids.size - ids.size) * 56,
      receipts: book.receipts.slice(end) }
  }
  return next
}

function stage(book, id, index, record, limits, save, now) {
  if (id === api.NONE || index >= api.MAX_CHUNKS) fail(400)
  if (book.snapshot?.id === id) {
    const old = book.snapshot.chunks.get(index)
    if (old && same(old, record)) return empty()
    fail(409)
  }
  const pending = new Map(book.pending)
  const upload = pending.get(id)
  if (!upload && index !== 0) fail(409)
  const chunks = new Map(upload?.chunks)
  if (chunks.has(index)) {
    if (!same(chunks.get(index), record)) fail(409)
    return empty()
  }
  if ((upload?.used ?? 0) + size(record) > limits.quota) fail(413)
  let total = size(record)
  for (const item of pending.values()) total += item.used
  if (total > limits.quota) fail(507)
  chunks.set(index, record)
  pending.set(id, { chunks, expires: upload?.expires ?? now + limits.stagingMs,
    used: (upload?.used ?? 0) + size(record) })
  save({ ...book, pending })
  return empty()
}

function publish(book, id, { covers, count, epoch, previous }, limits, save, now) {
  const current = book.snapshot
  if (epoch === book.epoch && current?.id === id && current.previous === previous &&
      covers === book.floor && current.chunks.size === count) return empty()
  const pending = new Map(book.pending)
  const upload = pending.get(id)
  pending.delete(id)
  if (book.epoch !== epoch || (current?.id ?? api.NONE) !== previous) {
    if (upload) save({ ...book, pending })
    fail(412)
  }
  if (!upload || covers < book.floor || covers > book.head || upload.chunks.size !== count) fail(409)
  for (let n = 0; n < count; n++) if (!upload.chunks.has(n)) fail(409)
  if (upload.used > limits.quota) fail(413)
  let used = book.used + upload.used
  if (book.snapshot) for (const rec of book.snapshot.chunks.values()) used -= size(rec)
  const drop = Number(covers - book.floor)
  for (let n = 0; n < drop; n++) used -= book.log[n].blob.length
  if (used > limits.quota) fail(507)
  const receipts = [...(book.receipts ?? [])]
  if (drop) receipts.push({ through: covers, expires: now + limits.receiptMs })
  save({ ...book, used, receipts, log: book.log.slice(drop), floor: covers,
    snapshot: { id, previous, chunks: upload.chunks }, pending })
  return empty()
}

function events(listeners, book, since, readHead, signal, heartbeat) {
  let stop
  const stream = new ReadableStream({
    start(controller) {
      let sent = since
      let latest = since
      let queued = false
      const send = () => {
        queued = false
        if (latest > sent && controller.desiredSize > 0) {
          sent = latest
          controller.enqueue(utf8('data: ' + sent + '\n\n'))
        }
      }
      const timer = setInterval(() => {
        if (controller.desiredSize > 0) controller.enqueue(utf8(': ping\n\n'))
      }, heartbeat)
      const subscribers = listeners.get(book) ?? new Set()
      listeners.set(book, subscribers)
      stop = () => {
        clearInterval(timer)
        subscribers.delete(notify)
        if (!subscribers.size) listeners.delete(book)
        signal.removeEventListener('abort', close)
      }
      function close() { stop(); controller.close() }
      function notify(seq) {
        if (seq === null) return close()
        latest = seq
        if (!queued) queueMicrotask(send)
        queued = true
      }
      subscribers.add(notify)
      try {
        latest = readHead()
        if (since > latest) fail(409)
      } catch (err) {
        stop()
        throw err
      }
      signal.addEventListener('abort', close, { once: true })
      if (signal.aborted) close()
      else send()
      this.send = send
    },
    pull() { this.send() },
    cancel() { stop() }
  })
  return new Response(stream, { headers: { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-store' } })
}

export function handler({ store = new MemoryStore(), now = Date.now, ...options } = {}) {
  const limits = { ...defaults, ...options }
  const byIP = limiter(limits.ip, now)
  const byBook = limiter(limits.book, now)
  const listeners = new Map()

  return async function handle(request, ip = '127.0.0.1') {
    const res = await dispatch(request, ip)
    res.headers.set('Date', new Date(now()).toUTCString())
    res.headers.set('Cache-Control', 'no-store')
    return res
  }

  async function dispatch(request, ip) {
    try {
      byIP(ip)
      const auth = request.headers.get('authorization')?.match(/^Bearer ([\w-]{43})$/)
      if (!auth) fail(401)
      const token = Uint8Array.fromBase64(auth[1], { alphabet: 'base64url' })
      if (token.toBase64({ alphabet: 'base64url', omitPadding: true }) !== auth[1]) fail(401)
      const name = await hash(token)
      byBook(name)
      const url = new URL(request.url)
      const path = url.pathname
      const method = request.method
      const data = await body(request, limits.bytes)

      // No await between reading the current head and committing the result.
      const notify = head => listeners.get(name)?.forEach(send => send(head))
      const load = () => {
        const stored = store.load(name) ?? fresh()
        if (stored.deleted) fail(410)
        const book = expire(stored, now())
        if (book !== stored) store.save(name, book)
        return book
      }
      if (method === 'GET' && path === '/v1/events')
        return events(listeners, name, cursor(url), () => load().head, request.signal, limits.heartbeat)
      const book = load()
      if (method === 'DELETE' && path === '/v1/book') {
        store.save(name, { deleted: true })
        notify(null)
        return empty()
      }
      const save = next => {
        if (next.epoch === '0'.repeat(32)) next.epoch = id()
        store.save(name, next)
        if (next.head > book.head) notify(next.head)
      }
      if (method === 'POST' && path === '/v1/sync') {
        const records = api.parsePush(data)
        if (records.length > limits.records) fail(413)
        return sync(book, cursor(url), records.map(rec => envelope(rec, limits)), limits, save)
      }
      const match = path.match(/^\/v1\/snapshots\/([0-9a-f]{32})\/(commit|0|[1-9]\d{0,3})$/)
      if (!match) fail(404)
      const [, snapshotId, part] = match
      if (method === 'POST' && part === 'commit') return publish(book, snapshotId, api.parseCommit(data), limits, save, now())
      const index = Number(part)
      if (method === 'PUT' && part !== 'commit')
        return stage(book, snapshotId, index, envelope(api.parseUpload(data), limits), limits, save, now())
      if (method === 'GET' && book.snapshot?.id === snapshotId && book.snapshot.chunks.has(index))
        return binary(api.upload(book.snapshot.chunks.get(index)))
      fail(404)
    } catch (err) {
      if (err instanceof Response) return err
      if (err instanceof RangeError) return new Response(null, { status: 400 })
      throw err
    }
  }
}
