import { check, Writer, read, raw, hex, text, utf8, id as randomId } from './wire.mjs'
import { hash } from './crypto.mjs'

export const INBOX = '0'.repeat(31) + '1'
export const MAX_HLC = 0xbfffffffffffffffn
export const MAX_VALUE = 262069 // one byte field key, ten byte HLC

function clock(value) {
  const hlc = BigInt(value)
  check(hlc >= 0n && hlc <= MAX_HLC, 'HLC outside v1 range')
  return hlc
}

export function tick(last, now = Date.now()) {
  const wall = BigInt(now < 0 ? 0 : now) << 16n
  const next = wall > last ? wall : last + 1n
  clock(wall)
  return clock(next)
}
export const receive = (last, remote) => last > clock(remote) ? last : BigInt(remote)
export const compare = (a, b) => a < b ? -1 : a > b ? 1 : 0

// Count in 32-bit big-endian blocks. Keep saturated blocks unchanged.
function edge(neighbor, step) {
  let i = 0
  const limit = step > 0 ? 'ffffffff' : '00000000'
  while (neighbor.slice(i, i + 8) === limit) i += 8
  const block = neighbor.slice(i, i + 8).padEnd(8, '0')
  const counter = parseInt(block, 16) + step
  return neighbor.slice(0, i) + counter.toString(16).padStart(8, '0') + '80'
}

// The first 16 bytes of SHA-256 over a label and the parts.
const derived = async (label, ...parts) =>
  (await hash(Uint8Array.from([utf8('zonu-sync-v1/' + label), ...parts].flatMap(x => [...x])))).slice(0, 32)

// The ID after `previous` in the series number `n` that starts there.
const BRANCHES = 16
export function branch(previous, n) {
  check(raw(previous).length === 16)
  return derived('next', raw(previous), new Writer().u(n).finish())
}
// The ID of a child copied from `source` into the to-do `parent`.
export const childId = (kind, source, parent) => derived('copy', [kind], raw(parent), raw(source))

export async function nextId(previous, linked, isLive = () => false, fresh = randomId) {
  for (let n = 0; n < BRANCHES; n++) {
    const candidate = await branch(previous, n)
    if (candidate === linked || !isLive(candidate)) return candidate
  }
  let candidate
  do candidate = fresh(); while (isLive(candidate))
  return candidate
}

// Lexicographic order on lower-case hex is byte order.
export function between(left = null, right = null) {
  const a = left === null ? [] : raw(left)
  let b = right === null ? [] : raw(right)
  check((left === null || a.at(-1)) && (right === null || b.at(-1)))
  if (left === null && right === null) return '80'
  if (left === right) return null
  if (left === null) return edge(right, -1)
  if (right === null) return edge(left, 1)
  check(left < right)
  const out = []
  for (let i = 0; ; i++) {
    const lo = a[i] ?? 0
    const hi = b[i] ?? 256
    if (hi - lo > 1) return hex(Uint8Array.from([...out, (hi + lo) >> 1]))
    out.push(lo)
    if (hi !== lo) b = []
  }
}

const common = ['bool', 'id?', 'pos']
const schema = [
  [],
  ['str'],
  ['str', null, 'i?', 'i?', 'i?', 'repeat?', 'i?', null, 'str'],
  ['str', 'bool', 'i', 'i?', 'i?', 'repeat?', 'i?', null, 'str', 'id?'],
  ['str', 'bool'],
  ['str', 'i'],
  ['str', 'str'],
  ['str', 'str'],
  ['str', 'i?'],
  ['str', 'i?', 'i?', ...Array(8).fill('str')],
  ['str', 'i', 'id?'],
  ['str', 'i'],
  ['str'],
  ['str', 'i', 'i']
]
for (const kind of [2, 3]) {
  // 15–33, keeping the holes for fields that belong only to one kind.
  const todo = kind === 3
  const added = ['str', 'bool', 'i?', todo ? 'id?' : null, todo ? 'bool' : null, 'id?',
    todo ? null : 'bool', null, 'bool', 'str', 'str', 'str', 'str',
    'bool', 'i?', null, 'i?', 'bool', 'i?']
  added.forEach((type, i) => { schema[kind][15 - 4 + i] = type })
  schema[kind][36 - 4] = 'bool' // pending
  schema[kind][38 - 4] = 'i?' // made_for
  schema[kind][39 - 4] = 'id?' // follows
}
schema[3][37 - 4] = 'bool' // stopped
schema[2][41 - 4] = schema[3][41 - 4] = 'i?' // the day of the month a repeat goes by
schema[3][40 - 4] = 'id?' // the one before it in its series
schema[4][16 - 4] = 'bool'
schema[9][18 - 4] = 'str' // someday_shut
schema[9][19 - 4] = 'str' // quick_today

export const reserved = (kind, n) => (kind === 1 && n === 5) || (kind === 2 && n === 22) || (kind === 3 && (n === 11 || n === 14))
const known = kind => kind >= 1 && kind < schema.length

// What each known field holds, or null. order.json has all of them, so that both sides agree.
export const shape = (kind, n) => (known(kind) && (n <= 3 ? common[n - 1] : schema[kind][n - 4])) || null

function validate(kind, { number, wire, value }) {
  check(Number.isInteger(number) && number > 0 && number <= 536870911)
  check([0, 1, 2, 3].includes(wire))
  if (wire === 3) check(value === null)
  if (!known(kind)) return
  const type = shape(kind, number)
  if (!type || (type.endsWith('?') && wire === 3)) return
  if (type === 'bool') return check(wire === 0 && (value === '0' || value === '1'))
  if (type.startsWith('i') && type !== 'id?') return check(wire === 1)
  check(wire === 2)
  if (type === 'str') text(raw(value))
  if (type === 'id?') check(value.length === 32)
  if (type === 'pos') check(value.length && !value.endsWith('00'))
  if (type === 'repeat?') read(raw(value), r => {
    r.number(3)
    check(r.number(999) > 0)
    r.number(31)
  })
}

function payload(w, f) {
  if (f.wire === 0) w.u(f.value)
  if (f.wire === 1) w.i(f.value)
  if (f.wire === 2) w.bytes(raw(f.value))
  return w
}

export function valueOrder(a, b) {
  if (a.wire !== b.wire) return compare(a.wire === 3 ? -1 : a.wire, b.wire === 3 ? -1 : b.wire)
  if (a.value === b.value) return 0
  return compare(hex(payload(new Writer(), a).finish()), hex(payload(new Writer(), b).finish()))
}

function writeEntity(w, entity, stamped) {
  const { kind, id, fields } = entity
  check(fields.length)
  w.byte(kind).id(id)
  if (!stamped) w.u(clock(entity.hlc))
  w.u(fields.length)
  let last = 0
  for (const f of fields) {
    validate(kind, f)
    check(f.number > last)
    last = f.number
    w.u(f.number * 8 + f.wire)
    payload(w, f)
    if (stamped) w.u(clock(f.hlc)).id(f.node, 8)
  }
}

function readEntity(r, stamped) {
  const kind = r.byte()
  const entity = { kind, id: r.id() }
  if (!stamped) entity.hlc = String(clock(r.u()))
  let last = 0
  entity.fields = r.list(() => {
    const key = r.number(0xffffffff)
    const number = key >>> 3
    const wire = key & 7
    check(number > last)
    last = number
    const value = wire === 0 ? String(r.u()) : wire === 1 ? String(r.i()) :
      wire === 2 ? hex(r.bytes()) : null
    const f = { number, wire, value }
    validate(kind, f)
    if (stamped) Object.assign(f, { hlc: String(clock(r.u())), node: r.id(8) })
    return f
  })
  check(entity.fields.length)
  return entity
}

export function encodeBatch({ node, ops }) {
  const w = new Writer().id(node, 8).u(ops.length)
  for (const op of ops) writeEntity(w, op, false)
  return w.finish()
}

export const decodeBatch = data => read(data, r => ({
  node: r.id(8), ops: r.list(r => readEntity(r, false))
}))

export const keyOf = e => e.kind + e.id

// The node of what was only copied into the next occurrence. Any edit is later.
export const NOBODY = '0'.repeat(16)

export function wins(f, prev) {
  return !prev || (compare(f.node !== NOBODY, prev.node !== NOBODY) || compare(BigInt(f.hlc), BigInt(prev.hlc)) ||
    compare(f.node, prev.node) || valueOrder(f, prev)) > 0
}

// The last look at Today (book 5) never goes back: of two days the later wins, whichever stamp is later.
function goesAhead(kind, f, prev) {
  if (kind !== 9 || f.number !== 5 || !prev || f.value === prev.value) return wins(f, prev)
  return prev.wire === 3 || f.wire !== 3 && BigInt(f.value) > BigInt(prev.value)
}

export function merge(state, entity) {
  const key = keyOf(entity)
  if (!state.has(key)) state.set(key, { kind: entity.kind, id: entity.id, fields: new Map() })
  const fields = state.get(key).fields
  for (const f of entity.fields) {
    const prev = fields.get(f.number)
    if (goesAhead(entity.kind, f, prev)) fields.set(f.number, f)
  }
}

export function apply(state, { node, ops }) {
  for (const op of ops) {
    const fields = op.fields.map(f => ({ ...f, hlc: op.hlc, node }))
    merge(state, { ...op, fields })
  }
  return state
}

const entityOrder = (a, b) => compare(a.kind, b.kind) || compare(a.id, b.id)

export function entities(state) {
  const out = []
  for (const { kind, id, fields } of state.values()) {
    out.push({ kind, id, fields: [...fields.values()].sort((a, b) => a.number - b.number) })
  }
  return out.sort(entityOrder)
}

export function encodeState(state) {
  const sorted = entities(state)
  const w = new Writer().u(sorted.length)
  for (const entity of sorted) writeEntity(w, entity, true)
  return w.finish()
}

export const digest = state => hash(encodeState(state))
export const decodeState = data => read(data, r => {
  const state = new Map()
  let last
  for (const entity of r.list(r => readEntity(r, true))) {
    check(!last || entityOrder(entity, last) > 0)
    last = entity
    merge(state, entity)
  }
  return state
})

export function show(state, kind, id) {
  if (!known(kind)) return { visible: false, parent: null }
  const alive = (k, ref) => state.get(k + ref)?.fields.get(1)?.value === '1'
  if (kind === 2 && id === INBOX) return { visible: true, parent: null }
  let parent = state.get(kind + id)?.fields.get(2)?.value ?? null
  if (kind > 6) {
    const owner = Number(state.get(kind + id)?.fields.get(5)?.value)
    const present = (k, ref) => (k === 2 && ref === INBOX) || alive(k, ref)
    if (kind === 7 && !alive(7, parent)) parent = null
    if (kind === 8 && !present(2, parent)) parent = INBOX
    const linked = kind === 10 || kind === 11 || kind === 13
    const tagged = kind !== 10 || alive(7, state.get(kind + id)?.fields.get(6)?.value)
    return { visible: alive(kind, id) && (!linked || present(owner, parent)) && tagged, parent }
  }
  if (kind === 3 && !alive(2, parent)) parent = INBOX
  if (kind === 2 && !alive(1, parent)) parent = null
  return { visible: alive(kind, id) && (kind < 4 || alive(3, parent)), parent }
}

export function encodeChunk({ id, index, count, covers, slice }) {
  check(index < count && count <= 4096)
  return new Writer().id(id).u(index).u(count).u(covers).bytes(slice).finish()
}

export const decodeChunk = data => read(data, r => {
  const id = r.id()
  const index = r.number()
  const count = r.number(4096)
  check(index < count)
  return { id, index, count, covers: r.u(), slice: r.bytes() }
})

// Field 41: the due date it was written for times 32, plus the day. For any other due date, that one says the day.
export function repeatDay(value, due) {
  const n = BigInt(value)
  const day = Number(BigInt.asUintN(5,n))
  return due === null || (n - BigInt(day)) / 32n === BigInt(due) ? day : new Date(due * 86400000).getUTCDate()
}

// Field 10: an even value is twice the minute since 1970. An odd one is twice the minute of the day plus 1, on the start day.
// Without a start day that one is silent.
export function reminder(value, start) {
  const n = BigInt(value), half = BigInt.asIntN(64, n >> 1n)
  if (n % 2n === 0n) return Number(half)
  return start === null ? null : start * 1440 + Number(half)
}

// The caller supplies all synced fields of the new occurrence and the children
// to copy (source IDs, with their new values). Parent references are derived.
export async function occurrence(state, previous, fields, children) {
  const linked = state.get(3 + previous)?.fields.get(13)?.value
  const alive = key => state.get(key)?.fields.get(1)?.value === '1'
  const id = await nextId(previous, linked, candidate => alive(3 + candidate))
  const ref = (number, value) => ({ number, wire:2, value })
  const expected = [1,2,3,4,5,6,7,8,9,10,12,13]
  check(expected.every((n,i) => fields[i]?.number === n))
  check(fields.slice(expected.length).every((f,i) =>
    f.number >= 15 && f.number > fields[expected.length + i - 1].number))
  // A peer may already have completed this occurrence and linked the next.
  fields = fields.filter(f => f.number !== 7 && f.number !== 13 && f.number !== 16 && f.number !== 36)
  if (!fields.some(f => f.number === 40)) {
    const at = fields.findIndex(f => f.number > 40)
    fields.splice(at < 0 ? fields.length : at,0,ref(40,previous))
  }
  const writes = [{ kind:3, id:previous, fields:[ref(13,id)] }, { kind:3, id, fields }]
  const keep = new Set()
  for (const source of children) {
    const kind = source.kind
    check(kind >= 4 && kind <= 6)
    let child = await childId(kind, source.id, id)
    while (alive(kind + child) && state.get(kind + child).fields.get(2)?.value !== id) child = randomId()
    keep.add(kind + child)
    writes.push({ kind, id:child, fields:source.fields.map(f => f.number === 2 ? ref(2,id) : f) })
  }
  for (const entity of state.values()) {
    if (entity.kind < 4 || entity.kind > 6 || entity.fields.get(2)?.value !== id) continue
    if (!keep.has(keyOf(entity))) writes.push({ kind:entity.kind, id:entity.id,
      fields:[{ number:1, wire:0, value:'0' }] })
  }
  return writes
}
