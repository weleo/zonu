import { Writer, read, check } from './wire.mjs'

export const MAX_BYTES = 1048576
export const MAX_RECORDS = 256
export const MAX_CHUNKS = 4096

function writeRecord(w, { id, kind, blob }) {
  w.id(id).byte(kind).bytes(blob)
}

function record(r, kind) {
  const id = r.id()
  check(r.byte() === kind)
  return { id, kind, blob: r.bytes() }
}

export function push(records) {
  const w = new Writer().u(records.length)
  for (const rec of records) writeRecord(w, rec)
  return w.finish()
}
export const parsePush = data => read(data, r => r.list(r => record(r, 1), MAX_RECORDS))

export function response({ head, acks, records, more, floor, snapshot }) {
  const w = new Writer().u(head).u(acks.length)
  for (const seq of acks) w.u(seq)
  w.u(records.length)
  for (const rec of records) writeRecord(w.u(rec.seq), rec)
  w.bool(more).u(floor)
  if (snapshot) w.id(snapshot.id).u(snapshot.count)
  return w.finish()
}

export const parseResponse = (data, since) => read(data, r => {
  const head = r.u()
  const acks = r.list(r => r.u(), MAX_RECORDS)
  let prev = BigInt(since)
  const records = r.list(r => {
    const seq = r.u()
    check(seq > prev && seq <= head)
    prev = seq
    return { seq, ...record(r, 1) }
  }, MAX_RECORDS)
  const more = r.bool()
  const floor = r.u()
  check(head >= since && head >= floor && acks.every(seq => seq > 0n && seq <= head))
  check(!more || (records.length && prev < head))
  const result = { head, acks, records, more, floor }
  if (since < floor) {
    check(!acks.length && !records.length && !more)
    result.snapshot = { id: r.id(), count: r.number(MAX_CHUNKS) }
    check(result.snapshot.count > 0)
  }
  return result
})

export function upload(rec) {
  const w = new Writer()
  writeRecord(w, rec)
  return w.finish()
}
export const parseUpload = data => read(data, r => record(r, 2))
export const commit = (covers, count) => new Writer().u(covers).u(count).finish()
export const parseCommit = data => read(data, r => {
  const covers = r.u()
  const count = r.number(MAX_CHUNKS)
  check(count > 0)
  return { covers, count }
})
