// In-memory reference for interoperability tests. A real device also persists its
// node, highest issued stamp, clock, state, cursor and unacknowledged records together.
import { check, random, id, hex, Writer } from './wire.mjs'
import { derive, aes, seal, open, MAX_BODY } from './crypto.mjs'
import { apply, tick, receive, keyOf, merge, reserved, MAX_VALUE, encodeBatch, decodeBatch, encodeState, decodeState,
  encodeChunk, decodeChunk } from './state.mjs'
import { watch } from './watch.mjs'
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

function pack(node, pending, onOversize) {
  const batches = []
  let ops = []
  let size = 0
  function add(op) {
    const length = encodeBatch({ node, ops: [op] }).length - 9
    if (length + 9 > MAX_BODY) {
      if (op.fields.length === 1 && onOversize) return onOversize(op)
      check(op.fields.length > 1, 'single field too large')
      const mid = op.fields.length >> 1
      add({ ...op, fields: op.fields.slice(0, mid) })
      add({ ...op, fields: op.fields.slice(mid) })
      return
    }
    if (ops.length && size + length + 11 > MAX_BODY) {
      batches.push(ops)
      ops = []
      size = 0
    }
    ops.push(op)
    size += length
  }
  for (const op of operations(pending)) add(op)
  if (ops.length) batches.push(ops)
  return batches.map(ops => ({ node, ops, id: id() }))
}

// Local has already absorbed the complete remote state, so a differing
// register is necessarily the local winner. Keep both halves of its stamp.
function repairs(local, remote, onOversize) {
  const byNode = new Map()
  for (const [key, entity] of local) {
    const peer = remote.get(key)
    for (const field of entity.fields.values()) {
      const f = peer?.fields.get(field.number)
      if (f && f.node === field.node && f.hlc === field.hlc &&
          f.wire === field.wire && f.value === field.value) continue
      const { node, hlc, ...value } = field
      if (!byNode.has(node)) byNode.set(node, new Map())
      coalesce(byNode.get(node), { ...entity, hlc, fields:[value] })
    }
  }
  return [...byNode].flatMap(([node, pending]) => pack(node, pending, onOversize))
}

export class Client {
  state = new Map()
  pending = new Map()
  before = new Map()
  held = new Map()
  flight = []
  cursor = 0n
  last = 0n
  issued = 0n
  skipped = 0n
  inspected = api.NONE

  static async create(url, secret, options = {}) {
    const { bearer, key } = await derive(secret)
    return new Client(url, bearer, await aes(key), options)
  }

  constructor(url, bearer, key, { node = hex(random(8)), now = Date.now, transport = fetch, onHeld = () => {} } = {}) {
    Object.assign(this, { url, bearer, key, node, now, transport, onHeld })
  }

  async request(path, method, body, signal) {
    if (this.stopped) throw this.stopped
    const headers = { Authorization: 'Bearer ' + this.bearer }
    const r = await this.transport(this.url + '/v1/' + path,
      { method, headers, body, signal, redirect: 'error', cache: 'no-store' })
    if (!r.ok) {
      const err = Object.assign(new Error('sync HTTP ' + r.status), { status: r.status })
      if (r.status === 410) this.stopped = err
      if (r.status === 429) err.retryAfter = Number(r.headers.get('Retry-After')) * 1000
      throw err
    }
    return r
  }

  queue(kind, id, fields) {
    fields = fields.filter(f => !reserved(kind, f.number))
    if (!fields.length) return false
    const stamp = tick(this.last, this.now())
    const op = { kind, id, fields, hlc: String(stamp) }
    const batch = { node: this.node, ops: [op] }
    encodeBatch(batch) // Validate all fields before changing local state.
    op.fields = fields.filter(f => {
      const key = kind + id + '/' + f.number
      if (f.wire === 2 && f.value.length > 2 * (MAX_VALUE - 4)) {
        const limit = MAX_VALUE + 1 - new Writer().u(f.number * 8 + f.wire).length
        if (f.value.length > 2 * limit) {
          const held = { kind, id, ...f, limit }
          this.held.set(key, held)
          // The unsendable edit may supersede an earlier unsent edit.
          // Restore the register as it was without the pending writes.
          const pending = this.pending.get(kind + id)
          if (pending?.fields.delete(f.number)) {
            const synced = this.before.get(kind + id)?.fields.get(f.number)
            const live = this.state.get(kind + id).fields
            if (synced) live.set(f.number, synced)
            else live.delete(f.number)
            if (!live.size) this.state.delete(kind + id)
            if (!pending.fields.size) {
              this.pending.delete(kind + id)
              this.before.delete(kind + id)
            }
          }
          this.onHeld(held)
          return false
        }
      }
      if (this.held.size) this.held.delete(key)
      return true
    })
    if (!op.fields.length) return false
    const previous = this.state.get(kind + id)
    if (!this.pending.has(kind + id) && previous)
      this.before.set(kind + id, { kind, id, fields: new Map(previous.fields) })
    this.last = this.issued = stamp
    apply(this.state, batch)
    coalesce(this.pending, op)
    return true
  }

  edit(kind, id, fields) {
    return this.queue(kind, id, fields) ? this.sync() : Promise.resolve()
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

  freezePending() {
    if (!this.pending.size) return
    this.flight = this.flight.concat(pack(this.node, this.pending))
    this.pending.clear()
    this.before.clear()
  }

  observe(node, hlc) {
    this.last = receive(this.last, hlc)
    if (node === this.node && BigInt(hlc) > this.issued) {
      // A repair may legitimately repeat our stamps. Only a stamp beyond
      // our own high-water mark means another writer used this identity.
      this.freezePending()
      this.node = hex(random(8))
      this.issued = 0n
    }
  }

  async round() {
    if (!this.flight.length) this.freezePending()
    const records = []
    let bytes = 2
    for (const item of this.flight) {
      if (!item.blob) {
        const body = encodeBatch(item)
        item.blob = await seal(this.key, 1, item.id, body)
      }
      bytes += 20 + item.blob.length
      if (bytes > api.MAX_BYTES || records.length === api.MAX_RECORDS) break
      records.push({ id: item.id, kind: 1, blob: item.blob })
    }

    let res
    try {
      res = await this.request('sync?since=' + this.cursor, 'POST', api.push(records))
    } catch (err) {
      if (err.status !== 409 || !this.cursor) throw err
      this.rejoin()
      return true
    }
    const reply = api.parseResponse(await res.bytes(), this.cursor)
    if (this.epoch && this.epoch !== reply.epoch) {
      this.rejoin()
      return true
    }
    this.epoch = reply.epoch
    if (reply.snapshot && (reply.snapshot.id !== this.inspected || this.cursor < reply.floor)) {
      try { await this.recover(reply.snapshot, reply.floor) }
      catch (err) {
        if (err.status !== 404 || this.missing === reply.snapshot.id) throw err
        this.missing = reply.snapshot.id // Superseded. Request the current manifest.
      }
      return true
    }

    check(reply.acks.length === records.length)
    // Coverage is verified. These pushes succeeded even if an unrelated pull
    // is damaged. Do not let a bad record starve subsequent outgoing changes.
    for (const [i, item] of this.flight.splice(0, records.length).entries()) {
      if (this.remote && reply.acks[i] > reply.floor) apply(this.remote, item)
    }
    await this.mergeRecords(reply.records)
    this.cursor = reply.more ? reply.records.at(-1).seq : reply.head
    if (this.remote && !reply.more && !this.flight.length && !this.pending.size) {
      this.flight = repairs(this.state, this.remote, op => {
        // A register received in a sliced snapshot need not fit a change.
        // Keep it in state for the next checkpoint and repair the rest now.
        this.onHeld({ kind: op.kind, id: op.id, ...op.fields[0], repair:true })
      })
      this.remote = undefined
    }
    return reply.more
  }

  rejoin() {
    this.inspected = api.NONE
    this.epoch = undefined
    this.cursor = this.skipped = 0n
    this.damaged = undefined
    this.remote = new Map()
  }

  replay() {
    check(!this.running)
    if (this.skipped) {
      this.cursor = this.skipped - 1n
      this.skipped = 0n
    }
    return this.sync()
  }

  // Only after the caller has obtained an explicit choice to lose this record.
  skipDamaged(seq) {
    check(!this.running && this.damaged === seq && seq === this.cursor + 1n)
    this.cursor = seq
    this.damaged = undefined
  }

  async mergeRecords(records) {
    for (const rec of records) {
      if (rec.kind !== 1 && rec.kind !== 2) {
        if (!this.skipped) this.skipped = rec.seq
        continue
      }
      let batch
      try {
        check(rec.kind === 1, 'snapshot chunk in change log')
        batch = decodeBatch(await open(this.key, 1, rec.id, rec.blob))
      } catch (cause) {
        this.cursor = rec.seq - 1n
        this.damaged = rec.seq
        throw new Error('damaged record at seq ' + rec.seq, { cause })
      }
      for (const op of batch.ops) {
        this.observe(batch.node, op.hlc)
        if (this.pending.has(keyOf(op))) apply(this.before, { node:batch.node, ops:[op] })
      }
      apply(this.state, batch)
      if (this.remote) apply(this.remote, batch)
    }
    this.damaged = undefined
  }

  async snapshot() {
    await this.sync()
    check(!this.running && !this.pending.size && this.cursor > 0n)
    const covers = this.cursor
    const epoch = this.epoch, previous = this.inspected
    check(!this.skipped, 'unknown record needs a newer snapshot')
    const state = encodeState(this.state)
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
    await this.request(path + 'commit', 'POST', api.commit(covers, count, epoch, previous))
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
    // Check the entire manifest and decode every register before touching the
    // live map. Concurrent edits, pending operations and retry IDs stay intact.
    const restored = decodeState(state.finish())
    for (const entity of restored.values()) {
      const fields = [...entity.fields.values()]
      for (const f of fields) this.observe(f.node, f.hlc)
      if (this.pending.has(keyOf(entity))) merge(this.before, { ...entity, fields })
      merge(this.state, { ...entity, fields })
    }
    this.inspected = id
    this.remote = restored
    this.missing = this.damaged = undefined
    this.skipped = 0n
    this.cursor = floor
  }

  watch(signal, options) {
    return watch(this, signal, options)
  }

  async *events(signal, connected, activity) {
    const res = await this.request('events?since=' + this.cursor, 'GET', undefined, signal)
    await connected?.()
    let buffer = ''
    for await (const part of res.body.pipeThrough(new TextDecoderStream())) {
      buffer += part
      let end
      while ((end = buffer.indexOf('\n')) !== -1) {
        const line = buffer.slice(0, end)
        buffer = buffer.slice(end + 1)
        if (line.startsWith(':') || line.startsWith('data: ')) activity?.()
        if (/^data: \d+$/.test(line)) yield BigInt(line.slice(6))
      }
    }
  }
}
