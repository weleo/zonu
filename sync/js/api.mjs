import { Writer, read, check } from './wire.mjs'

export const NONE = '0'.repeat(32)
export const MAX_BYTES = 1048576
export const MAX_RECORDS = 256
export const MAX_CHUNKS = 4096

function writeRecord(w, { id, kind, blob }) {
  w.id(id).byte(kind).bytes(blob)
}

function record(r, expected) {
  const id = r.id()
  const kind = r.byte()
  check(expected === undefined || kind === expected)
  return { id, kind, blob: r.bytes() }
}

export function push(since, records = []) {
  const w = new Writer().u(since).u(records.length)
  for (const rec of records) writeRecord(w, rec)
  return w.finish()
}
export const parsePush = data => read(data, r =>
  ({ since: r.u(), records: r.list(r => record(r, 1), MAX_RECORDS) }))

// Upper bounds for fixed framing, ack varints and per-record framing.
// Admission is conservative so no page can exceed the byte budget.
export function page(records, offset, skip, ackCount, limit = MAX_RECORDS) {
  const selected = []
  let bytes = 64 + 10 * ackCount
  for (let i = offset; i < records.length; i++) {
    const record = records[i]
    if (skip.has(record.seq)) continue
    bytes += 30 + record.blob.length
    if (selected.length && (selected.length >= limit || bytes > MAX_BYTES))
      return { records: selected, more: true }
    selected.push(record)
  }
  return { records: selected, more: false }
}

export function response({ epoch, head, acks, records, more, floor, snapshot }) {
  const w = new Writer().id(epoch).u(head).u(acks.length)
  for (const seq of acks) w.u(seq)
  w.u(records.length)
  for (const rec of records) writeRecord(w.u(rec.seq), rec)
  w.bool(more).u(floor).id(snapshot?.id ?? NONE)
  if (snapshot) w.u(snapshot.count)
  return w.finish()
}

export const parseResponse = (data, since) => read(data, r => {
  check(data.length <= MAX_BYTES)
  const epoch = r.id()
  const head = r.u()
  check(epoch !== NONE || head === 0n)
  const acks = r.list(r => r.u(), MAX_RECORDS)
  let prev = BigInt(since)
  const records = r.list(r => {
    const seq = r.u()
    check(seq > prev && seq <= head)
    prev = seq
    return { seq, ...record(r) }
  }, MAX_RECORDS)
  const more = r.bool()
  const floor = r.u()
  check(head >= since && head >= floor && acks.every(seq => seq > 0n && seq <= head))
  check(!more || (records.length && prev < head))
  const result = { epoch, head, acks, records, more, floor }
  const id = r.id()
  check(id !== NONE || floor === 0n)
  if (id !== NONE) {
    result.snapshot = { id, count: r.number(MAX_CHUNKS) }
    check(result.snapshot.count > 0)
  }
  if (since < floor) {
    check(!acks.length && !records.length && !more)
  } else {
    // Count distinct sequences in the advanced interval. Never loop to an
    // untrusted head, which may be up to 2^64 - 1.
    const through = more ? prev : head
    const seen = new Set(acks.filter(seq => seq > since && seq <= through))
    for (const { seq } of records) {
      check(!seen.has(seq), 'duplicate sequence')
      seen.add(seq)
    }
    check(BigInt(seen.size) === through - BigInt(since), 'sequence gap')
  }
  return result
})

export function upload(rec) {
  const w = new Writer()
  writeRecord(w, rec)
  return w.finish()
}
export const parseUpload = data => read(data, r => record(r, 2))
export const commit = (covers, count, epoch, previous = NONE) =>
  new Writer().u(covers).u(count).id(epoch).id(previous).finish()
export const parseCommit = data => read(data, r => {
  const covers = r.u()
  const count = r.number(MAX_CHUNKS)
  check(count > 0)
  return { covers, count, epoch: r.id(), previous: r.id() }
})
