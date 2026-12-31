// Run from the repository root. Keep Node imports out of js/.
import assert from 'node:assert/strict'
import { readFileSync, writeFileSync } from 'node:fs'
import { Writer, read, raw, hex, utf8 } from './js/wire.mjs'
import * as c from './js/crypto.mjs'
import * as s from './js/state.mjs'
import * as api from './js/api.mjs'

const json = (_, x) => typeof x === 'bigint' ? String(x) : x instanceof Uint8Array ? hex(x) : x
function save(file, obj) {
  const data = JSON.stringify(obj, json, 2) + '\n'
  const path = new URL('./vectors/' + file + '.json', import.meta.url)
  if (process.argv.includes('--check')) assert.equal(readFileSync(path, 'utf8'), data)
  else writeFileSync(path, data)
}

const A = '0102030405060708', B = '1011121314151617'
const todo = '22'.repeat(16), list = '33'.repeat(16), snap = '44'.repeat(16)
const secret = '000102030405060708090a0b0c0d0e0f'
const valid = ['00'.repeat(16), s.INBOX, secret, 'ff'.repeat(16)].map(secret => {
  const formatted = c.format(raw(secret))
  const inputs = [formatted, formatted.replaceAll(' ', '-'), formatted.replaceAll(' ', '')]
  for (const input of inputs) assert.equal(hex(c.parse(input)), secret)
  return { secret, formatted, inputs }
})
const overflow = String(1n << 128n)
const invalid = ['0'.repeat(39), '0'.repeat(41), '0'.repeat(39)+'1', '0'.repeat(39)+'x',
  valid[2].formatted.replace(' ', '\t'), overflow + c.damm(overflow)]
for (const x of invalid) assert.throws(() => c.parse(x))
const keys = await c.derive(raw(secret))
save('id', { valid, invalid, derive: { secret, ...keys } })

const good = []
for (const [type, values] of Object.entries({
  u: [0n, 1n, 127n, 128n, 300n, 16384n, (1n << 64n)-1n],
  i: [0n, -1n, 1n, -65n, -(1n << 63n), (1n << 63n)-1n],
  bool: [false, true], bytes: [raw(''), raw('00ff')], id: [todo], str: ['', 'Ö🍋', '\ufeffa']
})) {
  for (const value of values) {
    const bytes = new Writer()[type](value).finish()
    assert.deepEqual(read(bytes, r => r[type]()), value)
    good.push({ type, value, bytes })
  }
}
const bad = { u: ['', '80', '8000', '8100', 'ff'.repeat(9)+'02', '80'.repeat(10)+'00', '0100'],
  i: ['8200'], bytes: ['0200', '0000'], bool: ['02'], str: ['01ff','02c080'], id: [todo.slice(2)] }
for (const [type, inputs] of Object.entries(bad))
  for (const input of inputs) assert.throws(() => read(raw(input), r => r[type]()))
save('primitives', { good, bad })

const u = (number, value) => ({ number, wire: 0, value: String(value) })
const i = (number, value) => ({ number, wire: 1, value: String(value) })
const b = (number, value) => ({ number, wire: 2, value })
const str = (n, x) => b(n, hex(utf8(x)))
const nil = number => ({ number, wire: 3, value: null })
const op = (hlc, fields, kind = 3, id = todo) => ({ kind, id, hlc: String(hlc), fields })
const born = u(1, 1)
const base = op(65536, [born, b(2, list), b(3,'80'), str(4,'Tea')])
const batch = { node: A, ops: [
  op(1, [born, nil(2), str(4,'Home'), u(5,1)], 1, '11'.repeat(16)),
  op(2, [born, b(2,'11'.repeat(16)), str(4,'Food')], 2, list),
  base, op(65537, [u(5,0), i(6,29700000), nil(7), i(8,-3), b(9,'01020d'), i(10,0),
    u(11,1), str(12,'Grün 🍋'), b(13,'99'.repeat(16)), str(14,''), b(100,'ff'), nil(101)]),
  op(65538, [born, b(2,todo), str(4,'Pick'), u(5,0)], 4, '55'.repeat(16)),
  op(65539, [born, b(2,todo), str(4,'Yes'), i(5,-1)], 5, '66'.repeat(16)),
  op(65540, [born, b(2,todo), str(4,'a'), str(5,'/a')], 6, '77'.repeat(16))
]}
const bytes = s.encodeBatch(batch)
assert.deepEqual(s.decodeBatch(bytes), batch)
const state = s.apply(new Map(), batch)
const encoded = s.encodeState(state)
assert.deepEqual(s.decodeState(encoded), state)
const chunks = [encoded.slice(0,100), encoded.slice(100)].map((slice, index) => {
  const chunk = { id: snap, index, count: 2, covers: 128n, slice }
  const bytes = s.encodeChunk(chunk)
  assert.deepEqual(s.decodeChunk(bytes), chunk)
  return { chunk, bytes }
})
const prefix = A+'0103'+todo+'01'
const badBatches = [hex(bytes)+'00', ...['00','010802','0208010801','01120100','012201ff',
  '010c','014a03010000','021a01800801'].map(x => prefix+x)]
for (const x of badBatches) assert.throws(() => s.decodeBatch(raw(x)))
save('records', { batch, bytes, badBatches, entities: s.entities(state), state: encoded,
  digest: await s.digest(state), chunks })

const key = await c.aes(keys.key)
async function envelope(kind, id, nonce, body) {
  const blob = await c.seal(key, kind, id, body, raw(nonce))
  assert.deepEqual(await c.open(key, kind, id, blob), body)
  return { kind, id, nonce, body, aad: c.aad(kind, id), padded: c.pad(body), blob }
}
const change = await envelope(1, 'aa'.repeat(16), '000102030405060708090a0b',
  s.encodeBatch({ node: A, ops: [base] }))
const chunk = await envelope(2, 'bb'.repeat(16), '101112131415161718191a1b', chunks[0].bytes)
const buckets = []
for (let n = 0; n <= c.MAX_BODY; n++) {
  if (!n || c.bucket(n) !== c.bucket(n-1)) buckets.push({ first: n, size: c.bucket(n) })
  buckets.at(-1).last = n
}
assert.throws(() => c.bucket(c.MAX_BODY+1))
const badPadding = ['0100'+'00'.repeat(223)+'01', '0100'+'00'.repeat(480),
  '018000'+'00'.repeat(223), '01ff01'+'00'.repeat(223), '0200'+'00'.repeat(224)]
for (const x of badPadding) assert.throws(() => c.unpad(raw(x)))
save('envelope', { key: keys.key, keyId: 0, change, chunk, buckets, badPadding })

let last = 0n
const clock = [{ now: 10 }, { now: 10 }, { now: 8 }, { remote: '1' }, { remote: '6553599' },
  { now: 42 }, { now: 101 }].map(event => {
    last = event.remote ? s.receive(last, event.remote) : s.tick(last, event.now)
    return { ...event, last }
  })
const positions = [[null,null], [null,'01'], ['80','81'], ['80','800001'], ['ffff',null],
  ['8099','8101'], ['01','ff']].map(([left,right]) => ({left,right,between:s.between(left,right)}))
save('order', { clock, positions })

const edit = op(65539,[str(4,'Coffee')])
const del = op(65538,[u(1,0)])
const start = { node:A, ...base }
const other = { node:B, ...edit }
const deleted = { node:A, ...del }
const expired = 1 + s.HORIZON + 1
const cases = []
async function scenario(name, ops) {
  let state = new Map()
  for (const event of ops) {
    if (event.snapshotAt) state = s.decodeState(s.encodeState(state,event.snapshotAt))
    else s.apply(state,{node:event.node,ops:[event]})
  }
  cases.push({ name, ops, entities: s.entities(state), state: s.encodeState(state),
    digest: await s.digest(state), todo: s.show(state,3,todo) })
}
await scenario('different fields',[start,other,{node:A,...op(65539,[u(5,1)])}])
await scenario('same field, node wins',[start,other,{node:A,...op(65539,[str(4,'Milk')])}])
await scenario('edit then delete',[start,other,deleted])
await scenario('delete then edit',[start,deleted,other])
await scenario('undo',[start,deleted,other,{node:A,...op(65540,[born])}])
await scenario('clock skew',[start,{node:A,...op(1n<<60n,[str(4,'Ahead')])},other])
await scenario('orphan',[start,{node:A,...op(65537,[u(1,0)],2,list)}])
await scenario('at horizon',[start,deleted,{ snapshotAt: expired-1 }])
await scenario('expired',[start,deleted,{ snapshotAt: expired }])
await scenario('resurrection',[start,deleted,{ snapshotAt: expired },
  {node:B,...op(65540,[...base.fields.slice(0,3),str(4,'Coffee')])}])
save('merge', cases)

const rec = ({id, kind, blob}) => ({id, kind, blob})
const requests = [[], [rec(change)]].map(records => ({records, bytes:api.push(records)}))
const replies = [
  {head:1n,acks:[1n],records:[],more:false,floor:0n},
  {head:2n,acks:[],records:[{seq:1n,...rec(change)}],more:true,floor:0n},
  {head:130n,acks:[],records:[],more:false,floor:128n,snapshot:{id:snap,count:2}}
].map(reply => ({since:0n,reply,bytes:api.response(reply)}))
for (const x of requests) assert.deepEqual(api.parsePush(x.bytes),x.records)
for (const x of replies) assert.deepEqual(api.parseResponse(x.bytes,x.since),x.reply)
const upload = api.upload(chunk)
const commit = api.commit(128,2)
assert.deepEqual(api.parseUpload(upload),rec(chunk))
assert.deepEqual(api.parseCommit(commit),{covers:128n,count:2})
save('api', { requests, replies, uploadAndDownload:{record:rec(chunk),bytes:upload},
  commit:{covers:128n,count:2,bytes:commit}, event: utf8('data: 130\n\n') })
