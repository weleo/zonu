// In-memory reference for interoperability tests. A real device also persists its
// node, clock, state, cursor and unacknowledged records together.
import { check, random, id, hex, Writer } from './wire.mjs'
import { derive, aes, seal, open, MAX_BODY } from './crypto.mjs'
import { apply, tick, receive, keyOf, encodeBatch, decodeBatch, encodeState, decodeState,
  encodeChunk, decodeChunk } from './state.mjs'
import * as api from './api.mjs'

function coalesce(pending, op) {
  const key = keyOf(op)
  if (!pending.has(key)) pending.set(key, { kind: op.kind, id: op.id, fields: new Map() })
  const fields = pending.get(key).fields
  for (const field of op.fields) fields.set(field.number, { ...field, hlc: op.hlc })
}

function* operations(pending) {
  for (const { kind, id, fields } of pending.values()) {
    const groups = new Map()
    for (const { hlc, ...field } of fields.values()) {
      if (!groups.has(hlc)) groups.set(hlc, [])
      groups.get(hlc).push(field)
    }
    for (const [hlc, values] of groups) {
      yield { kind, id, hlc, fields: values.sort((a,b) => a.number - b.number) }
    }
  }
}

function pack(node, pending) {
  const batches = []
  let ops = []
  let size = 0
  for (const op of operations(pending)) {
    const length = encodeBatch({ node, ops: [op] }).length - 9
    check(length + 9 <= MAX_BODY, 'single edit too large')
    if (ops.length && size + length + 11 > MAX_BODY) {
      batches.push(ops)
      ops = []
      size = 0
    }
    ops.push(op)
    size += length
  }
  if (ops.length) batches.push(ops)
  return batches.map(ops => ({ ops, id: id() }))
}

export class Client {
  state = new Map()
  pending = new Map()
  flight = []
  cursor = 0n
  last = 0n

  static async create(url, secret, options = {}) {
    const { bearer, key } = await derive(secret)
    return new Client(url, bearer, await aes(key), options)
  }

  constructor(url, bearer, key, { node = hex(random(8)), now = Date.now, transport = fetch } = {}) {
    Object.assign(this, { url, bearer, key, node, now, transport })
  }

  async request(path, method, body, signal) {
    const headers = { Authorization: 'Bearer ' + this.bearer }
    const r = await this.transport(this.url + '/v1/' + path,
      { method, headers, body, signal, redirect: 'error', cache: 'no-store' })
    if (!r.ok) throw Object.assign(new Error('sync HTTP ' + r.status), { status: r.status })
    return r
  }

  queue(kind, id, fields) {
    const stamp = tick(this.last, this.now())
    const op = { kind, id, fields, hlc: String(stamp) }
    const batch = { node: this.node, ops: [op] }
    check(encodeBatch(batch).length <= MAX_BODY, 'single edit too large')
    this.last = stamp
    apply(this.state, batch)
    coalesce(this.pending, op)
  }

  edit(kind, id, fields) {
    this.queue(kind, id, fields)
    return this.sync()
  }

  sync() {
    if (!this.running) this.running = this.drain()
    return this.running
  }

  async drain() {
    try {
      let more
      do { more = await this.round() } while (more || this.flight.length || this.pending.size)
    } finally {
      this.running = undefined
    }
  }

  async round() {
    if (!this.flight.length && this.pending.size) {
      this.flight = pack(this.node, this.pending)
      this.pending.clear()
    }
    const records = []
    let bytes = 2
    for (const item of this.flight) {
      if (!item.blob) {
        const body = encodeBatch({ node: this.node, ops: item.ops })
        item.blob = await seal(this.key, 1, item.id, body)
      }
      bytes += 20 + item.blob.length
      if (bytes > api.MAX_BYTES || records.length === api.MAX_RECORDS) break
      records.push({ id: item.id, kind: 1, blob: item.blob })
    }

    const res = await this.request('sync?since=' + this.cursor, 'POST', api.push(records))
    const reply = api.parseResponse(await res.bytes(), this.cursor)
    if (reply.snapshot) {
      try { await this.recover(reply.snapshot, reply.floor) }
      catch (err) {
        if (err.status !== 404) throw err // Superseded while downloading. Ask for the new floor.
      }
      return true
    }
    check(reply.acks.length === records.length)
    await this.mergeRecords(this.state, reply)
    this.flight.splice(0, records.length)
    this.cursor = reply.more ? reply.records.at(-1).seq : reply.head
    return reply.more
  }

  async mergeRecords(state, reply) {
    const changes = await Promise.all(reply.records.map(async rec =>
      decodeBatch(await open(this.key, 1, rec.id, rec.blob))))
    for (const batch of changes) {
      for (const op of batch.ops) this.last = receive(this.last, op.hlc)
      apply(state, batch)
    }
  }

  async snapshot() {
    await this.sync()
    check(!this.running && !this.pending.size && this.cursor > 0n)
    const covers = this.cursor
    const state = encodeState(this.state, this.now())
    const snapshot = id()
    const capacity = MAX_BODY - 40
    const count = Math.ceil(state.length / capacity)
    const path = 'snapshots/' + snapshot + '/'
    for (let index = 0; index < count; index++) {
      const slice = state.subarray(index * capacity, (index + 1) * capacity)
      const body = encodeChunk({ id: snapshot, index, count, covers, slice })
      const record = id()
      const blob = await seal(this.key, 2, record, body)
      await this.request(path + index, 'PUT', api.upload({ id: record, kind: 2, blob }))
    }
    await this.request(path + 'commit', 'POST', api.commit(covers, count))
    return { id: snapshot, count, covers }
  }

  async recover({ id, count }, floor) {
    const state = new Writer()
    for (let i = 0; i < count; i++) {
      const res = await this.request('snapshots/' + id + '/' + i, 'GET')
      const rec = api.parseUpload(await res.bytes())
      const chunk = decodeChunk(await open(this.key, 2, rec.id, rec.blob))
      check(chunk.id === id && chunk.index === i && chunk.count === count && chunk.covers === floor)
      state.raw(chunk.slice)
    }
    const restored = decodeState(state.finish())
    for (const entity of restored.values()) {
      for (const f of entity.fields.values()) this.last = receive(this.last, f.hlc)
    }

    // A lost push response can leave our own creation in the tail. Catch up
    // before deciding which entities really disappeared at the horizon.
    let cursor = floor
    if (this.flight.length || this.pending.size) {
      for (;;) {
        const res = await this.request('sync?since=' + cursor, 'POST', api.push([]))
        const reply = api.parseResponse(await res.bytes(), cursor)
        if (reply.snapshot) return // Superseded. Retry from the original cursor.
        await this.mergeRecords(restored, reply)
        cursor = reply.more ? reply.records.at(-1).seq : reply.head
        if (!reply.more) break
      }
    }

    // Retry in-flight records byte for byte, even after compaction. Only a
    // genuinely absent entity needs new operations for the full offline copy.
    const missing = new Set()
    const replay = ops => {
      for (const op of ops) if (!restored.has(keyOf(op))) missing.add(keyOf(op))
      apply(restored, { node: this.node, ops })
    }
    for (const item of this.flight) replay(item.ops)
    replay([...operations(this.pending)])
    for (const key of missing) {
      const copy = this.state.get(key)
      if (!copy.fields.has(1)) continue
      for (const { number, wire, value } of copy.fields.values()) {
        this.last = tick(this.last, this.now())
        const op = { kind: copy.kind, id: copy.id, fields: [{number, wire, value}], hlc: String(this.last) }
        coalesce(this.pending, op)
        apply(restored, { node: this.node, ops: [op] })
      }
    }
    this.state = restored
    this.cursor = cursor
  }

  async *events(signal) {
    const res = await this.request('events?since=' + this.cursor, 'GET', undefined, signal)
    let buffer = ''
    for await (const part of res.body.pipeThrough(new TextDecoderStream())) {
      buffer += part
      let end
      while ((end = buffer.indexOf('\n')) !== -1) {
        const line = buffer.slice(0, end)
        buffer = buffer.slice(end + 1)
        if (/^data: \d+$/.test(line)) yield BigInt(line.slice(6))
      }
    }
  }
}
