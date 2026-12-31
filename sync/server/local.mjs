import { createHash } from 'node:crypto'
import { id } from '../js/wire.mjs'
import * as api from '../js/api.mjs'

const fail = status => { throw new Response(null, { status }) }
const empty = () => ({ status: 204 })
const fresh = () => ({ epoch:'0'.repeat(32), head: 0n, floor: 0n, ids: new Map(), log: [], used: 0 })
const size = record => record.blob.length + 16
const same = (a, b) => a.id === b.id && a.blob.length === b.blob.length &&
  a.blob.every((x, i) => x === b.blob[i])

function sync(book, since, pushed, limits, save) {
  if (since > book.head) fail(409)
  if (since < book.floor) return { status: 200,
    epoch:book.epoch, head: book.head, floor: book.floor, acks: [], records: [], more: false,
    snapshot: { id: book.snapshot.id, count: book.snapshot.chunks.size }
  }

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
  const result = { status: 200, epoch: next.epoch, head: next.head, floor: next.floor,
    acks, snapshot, ...page, changed: next.head !== book.head }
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

// One synchronous transaction on the existing memory or file store. The
// hosted implementation uses the same operations under a Postgres lock.
export function local(store, now = Date.now) {
  return {
    execute(name, op, limits, create) {
      const stored = store.load(name)
      if (stored?.deleted) fail(410)
      if (!stored && !create && ((op.type === 'sync' && op.since === 0n && op.records.length) ||
          (op.type === 'stage' && op.index === 0))) return { status: 428 }
      const book = expire(stored ?? fresh(), now())
      if (stored && book !== stored) store.save(name, book)
      const save = next => {
        if (next.epoch === api.NONE) next.epoch = id()
        store.save(name, next)
      }
      switch (op.type) {
        case 'head': return { status: 200, head: book.head }
        case 'delete':
          store.save(name, { deleted: true })
          return empty()
        case 'sync': return sync(book, op.since, op.records, limits, save)
        case 'stage': return stage(book, op.id, op.index, op.record, limits, save, now())
        case 'commit': return publish(book, op.id, op, limits, save, now())
        case 'get': {
          const record = book.snapshot?.id === op.id && book.snapshot.chunks.get(op.index)
          if (!record) fail(404)
          return { status: 200, record }
        }
      }
      throw new Error('Unknown storage operation')
    }
  }
}
