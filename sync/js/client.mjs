// In-memory reference for interoperability tests. A real device also persists its
// node, highest issued stamp, clock, state, held edits, cursor, epoch, inspected ID,
// skips, repair owed and outbox together. Restart at zero if repair is owed.
import { check, random, id, hex, Writer, MAX } from './wire.mjs'
import { derive, seal, open, MAX_BODY, UpgradeRequiredError } from './crypto.mjs'
import { sign } from './auth.mjs'
import { apply, tick, receive, keyOf, merge, wins, reserved, MAX_VALUE, encodeBatch, decodeBatch, encodeState, decodeState,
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

const savedFields = ['node','issued','last','state','pending','before','flight','held',
  'cursor','epoch','inspected','unknown','waived','damaged','damagedId','damagedSnapshot','fullAt',
  'marks','wentBack']

// So often in one sync the server may make a device start over or change its snapshot.
const RESTARTS = 8
const MARKS = 8
// Worth trying again after a pause.
const passing = err => Object.assign(err, { retry: true })

function origin(address) {
  const url = new URL(address)
  const local = url.protocol === 'http:' && ['127.0.0.1', '[::1]', 'localhost'].includes(url.hostname)
  check((local || url.protocol === 'https:') && url.href === url.origin + '/', 'bad server address')
  return url.origin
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
  inspected = api.NONE
  listener = hex(random(16)) // Never saved. Two running copies must not take each other's place.
  unknown = new Set()
  waived = new Map()
  marks = []
  wentBack = false
  restarts = 0
  skew = 0

  get skipped() {
    let first = 0n
    for (const seq of this.unknown) if (!first || seq < first) first = seq
    return first
  }

  get repairOwed() { return !!this.remote }

  static async create(url, secret, options = {}) {
    return new Client(url, await derive(secret), options)
  }

  constructor(url, keys, { node = hex(random(8)), now = Date.now, transport = fetch,
    onHeld = () => {}, onDamage = () => {}, onRollback = () => {}, saved } = {}) {
    Object.assign(this, { url: origin(url), keys, node, now, transport, onHeld, onDamage, onRollback })
    if (saved) {
      const copy = structuredClone(saved)
      for (const field of savedFields) this[field] = copy[field]
      if (copy.repairOwed) this.rejoin()
    }
  }

  checkpoint() {
    const saved = { repairOwed:this.repairOwed }
    for (const field of savedFields) saved[field] = this[field]
    return structuredClone(saved)
  }

  async request(path, method, body, signal, extra) {
    if (this.stopped) throw this.stopped
    path = '/v1/' + path
    for (let first = true; ; first = false) {
      const headers = { Authorization: await sign(this.keys, method, path, body, Date.now() + this.skew), ...extra }
      const r = await this.transport(this.url + path,
        { method, headers, body, signal, redirect: 'error', cache: 'no-store', credentials: 'omit' })
      if (r.ok) return r
      const time = r.headers.get('Zonu-Time')
      if (first && r.status === 401 && /^\d{1,12}$/.test(time)) {
        // Only our clock was wrong. Sign by the server's.
        this.skew = Number(time) * 1000 - Date.now()
        continue
      }
      const err = Object.assign(new Error('sync HTTP ' + r.status), { status: r.status })
      if (r.status === 410) {
        // A host or a proxy can say 410 by itself. Our server also says which book it means.
        if (hex(await r.bytes()) === this.keys.book) this.stopped = err
        else passing(err)
      }
      if (r.status === 429 || (r.status >= 500 && r.status !== 507)) passing(err)
      const wait = r.headers.get('Retry-After')
      if (r.status === 429 && /^\d+$/.test(wait)) err.retryAfter = Math.min(Number(wait), 86400) * 1000
      throw err
    }
  }

  // Order and age are the server's word. But within an epoch nothing shrinks and an epoch once left never
  // returns. An honest restore starts a new one, so anything else is a rollback or a fork.
  witness({ epoch, head, floor }) {
    if (epoch === api.NONE) return
    const at = this.marks.findIndex(mark => mark.epoch === epoch)
    const mark = at < 0 ? { epoch, head, floor } : this.marks.splice(at, 1)[0]
    const back = (at >= 0 && at < this.marks.length) || head < mark.head || floor < mark.floor
    if (head > mark.head) mark.head = head
    if (floor > mark.floor) mark.floor = floor
    this.marks.push(mark)
    if (this.marks.length > MARKS) this.marks.shift()
    if (!back || this.wentBack) return
    this.wentBack = true
    this.onRollback({ epoch, head, floor })
  }

  startOver() {
    if (++this.restarts <= RESTARTS) return true
    throw passing(new Error('the server keeps starting over'))
  }

  queue(kind, id, fields) {
    fields = fields.filter(f => !reserved(kind, f.number))
    if (!fields.length) return false
    const stamp = tick(this.last, this.now())
    const op = { kind, id, fields, hlc: String(stamp) }
    const batch = { node: this.node, ops: [op] }
    encodeBatch(batch) // Validate all fields before changing local state.
    this.last = this.issued = stamp
    op.fields = fields.filter(f => {
      const key = kind + id + '/' + f.number
      if (f.wire === 2 && f.value.length > 2 * (MAX_VALUE - 4)) {
        const limit = MAX_VALUE + 1 - new Writer().u(f.number * 8 + f.wire).length
        if (f.value.length > 2 * limit) {
          const held = { kind, id, ...f, limit, hlc:op.hlc, node:this.node }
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
    let compacted
    try {
      let more
      do {
        try {
          more = await this.round()
        } catch (err) {
          if (!err.pushFull || compacted) throw err
          await this.pullToHead()
          if (!this.cursor || this.skipped) throw err
          // A second 507 means this snapshot did not free enough space.
          // Keep pulling, but only upload again after a local edit or a new head.
          const { epoch, head, issued, fullAt } = this
          if (fullAt?.epoch === epoch && fullAt.head === head && fullAt.issued === issued) throw err
          compacted = { epoch, head, issued }
          await this.#publish()
          await this.pullToHead() // Inspect even if the retry will fail.
          more = true
        }
      } while (more || this.flight.length || this.pending.size)
    } catch (err) {
      if (compacted && err.status === 507) this.fullAt = compacted
      throw err
    } finally {
      this.restarts = 0
      this.running = undefined
    }
  }

  async pullToHead() {
    while (await this.round(true)) { /* keep the outbox intact */ }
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

  reconcileHeld(entity, node) {
    if (!this.held.size) return
    for (const f of entity.fields) {
      const key = keyOf(entity) + '/' + f.number
      const held = this.held.get(key)
      if (held && wins(node ? { ...f, node, hlc:entity.hlc } : f, held)) this.held.delete(key)
    }
  }

  async round(pullOnly = false) {
    if (!pullOnly && !this.flight.length) this.freezePending()
    const records = []
    let bytes = 12
    for (const item of pullOnly ? [] : this.flight) {
      if (!item.blob) {
        const body = encodeBatch(item)
        item.blob = await seal(this.keys, 1, item.id, body)
      }
      bytes += 20 + item.blob.length
      if (bytes > api.MAX_BYTES || records.length === api.MAX_RECORDS) break
      records.push({ id: item.id, kind: 1, blob: item.blob })
    }

    let res
    try {
      res = await this.request('sync', 'POST', api.push(this.cursor, records))
    } catch (err) {
      if (err.status === 507 && records.length) err.pushFull = true
      if (err.status !== 409 || !this.cursor) throw err
      this.rejoin()
      return this.startOver()
    }
    const reply = api.parseResponse(await res.bytes(), this.cursor)
    this.witness(reply)
    if (this.epoch && this.epoch !== reply.epoch) {
      this.unknown.clear()
      this.waived.clear()
      this.rejoin()
      this.epoch = reply.epoch
      return this.startOver()
    }
    const needsSnapshot = !this.epoch || !this.cursor || this.cursor < reply.floor
    this.epoch = reply.epoch
    this.head = reply.head
    this.current = reply.snapshot?.id ?? api.NONE
    if (reply.snapshot && (reply.snapshot.id !== this.inspected || this.cursor < reply.floor)) {
      this.damagedSnapshot = undefined
      try { await this.recover(reply.snapshot, reply.floor) }
      catch (err) {
        if (err.status === 404 && this.missing !== reply.snapshot.id) {
          this.missing = reply.snapshot.id // Superseded. Refresh the manifest once.
          return this.startOver()
        }
        if (!err.damage && err.status !== 404) throw err
        this.damagedSnapshot = { ...reply.snapshot, floor:reply.floor, epoch:reply.epoch }
        this.onDamage(this.damagedSnapshot)
        if (needsSnapshot) throw new Error('damaged snapshot ' + reply.snapshot.id, { cause:err })
        // This replica already has the covered prefix. Keep it and read the tail.
        this.inspected = reply.snapshot.id
      }
      return this.startOver()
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
    this.remote = new Map()
    this.inspected = api.NONE
    this.cursor = 0n
    this.missing = this.damaged = this.damagedSnapshot = undefined
  }

  skipDamagedSnapshot(id) {
    const report = this.damagedSnapshot
    check(!this.running && report && this.inspected !== id &&
      report.id === id && report.epoch === this.epoch)
    this.remote = new Map()
    this.inspected = id
    this.cursor = report.floor
    this.damagedSnapshot = this.damaged = undefined
    return this.sync()
  }

  replay() {
    check(!this.running)
    if (this.skipped) this.cursor = this.skipped - 1n
    return this.sync()
  }

  // Only after the caller has obtained an explicit choice to lose this record.
  skipDamaged(seq) {
    check(!this.running && this.damaged === seq && seq === this.cursor + 1n)
    this.waived.set(seq, this.damagedId)
    this.cursor = seq
    this.damaged = undefined
  }

  async mergeRecords(records) {
    for (const rec of records) {
      if (rec.kind !== 1 && rec.kind !== 2) {
        this.unknown.add(rec.seq)
        continue
      }
      let batch
      try {
        check(rec.kind === 1, 'snapshot chunk in change log')
        batch = decodeBatch(await open(this.keys, 1, rec.id, rec.blob))
      } catch (cause) {
        if (cause instanceof UpgradeRequiredError) {
          this.cursor = rec.seq - 1n
          this.damaged = undefined
          throw new UpgradeRequiredError('change at seq ' + rec.seq + ' requires upgrade', { cause })
        }
        if (this.waived.get(rec.seq) === rec.id) continue
        this.cursor = rec.seq - 1n
        this.damagedId = rec.id
        this.damaged = rec.seq
        throw new Error('damaged record at seq ' + rec.seq, { cause })
      }
      this.unknown.delete(rec.seq)
      this.waived.delete(rec.seq)
      for (const op of batch.ops) {
        this.reconcileHeld(op, batch.node)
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
    check(!this.running && !this.pending.size)
    const manifest = await this.#publish()
    await this.sync() // Check our own work too, including any omitted winners.
    return manifest
  }

  async #publish() {
    check(this.cursor > 0n && this.cursor === this.head && this.inspected === this.current && !this.damaged)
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
      const blob = await seal(this.keys, 2, record, body)
      await this.request(path + index, 'PUT', api.upload({ id: record, kind: 2, blob }))
    }
    await this.request(path + 'commit', 'POST', api.commit(covers, count, epoch, previous))
    return { id: snapshot, count, covers }
  }

  async recover({ id, count }, floor) {
    const state = new Writer()
    for (let i = 0; i < count; i++) {
      const res = await this.request('snapshots/' + id + '/' + i, 'GET')
      const bytes = await res.bytes()
      try {
        const rec = api.parseUpload(bytes)
        const chunk = decodeChunk(await open(this.keys, 2, rec.id, rec.blob))
        check(chunk.id === id && chunk.index === i && chunk.count === count && chunk.covers === floor)
        state.raw(chunk.slice)
      } catch (err) {
        if (err instanceof RangeError || err.name === 'OperationError') err.damage = true
        throw err
      }
    }
    // Check the entire manifest and decode every register before touching the
    // live map. Concurrent edits, pending operations and retry IDs stay intact.
    let restored
    try { restored = decodeState(state.finish()) }
    catch (err) { err.damage = true; throw err }
    this.remote = restored
    for (const entity of restored.values()) {
      const fields = [...entity.fields.values()]
      this.reconcileHeld({ ...entity, fields })
      for (const f of fields) this.observe(f.node, f.hlc)
      if (this.pending.has(keyOf(entity))) merge(this.before, { ...entity, fields })
      merge(this.state, { ...entity, fields })
    }
    this.inspected = id
    this.missing = this.damaged = this.damagedSnapshot = undefined
    for (const seq of this.unknown) if (seq <= floor) this.unknown.delete(seq)
    for (const seq of this.waived.keys()) if (seq <= floor) this.waived.delete(seq)
    this.cursor = floor
  }

  watch(signal, options) {
    return watch(this, signal, options)
  }

  async *events(signal, connected, activity) {
    const res = await this.request('events', 'GET', undefined, signal, { 'Zonu-Listener': this.listener })
    await connected?.()
    let buffer = ''
    for await (const part of res.body.pipeThrough(new TextDecoderStream())) {
      buffer += part
      let end
      while ((end = buffer.indexOf('\n')) !== -1) {
        const line = buffer.slice(0, end)
        buffer = buffer.slice(end + 1)
        if (line.startsWith(':') || line.startsWith('data: ')) activity?.()
        if (!/^data: \d{1,20}$/.test(line)) continue
        const head = BigInt(line.slice(6))
        if (head <= MAX) yield head
      }
      // No line is longer than "data: " and a number.
      if (buffer.length > 64) throw passing(new Error('bad event stream'))
    }
  }
}
