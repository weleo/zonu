// Run from the repository root. Keep Node imports out of js/.
import assert from 'node:assert/strict'
import { hkdfSync } from 'node:crypto'
import { readFileSync, writeFileSync } from 'node:fs'
import { Writer, read, raw, hex, utf8 } from './js/wire.mjs'
import * as c from './js/crypto.mjs'
import { sign, statement, verify, WINDOW } from './js/auth.mjs'
import * as s from './js/state.mjs'
import * as api from './js/api.mjs'

const json = (_, x) => typeof x === 'bigint' ? String(x) : x instanceof Uint8Array ? hex(x) : x
function save(file, obj) {
  const data = JSON.stringify(obj, json, 2) + '\n'
  const path = new URL('./vectors/' + file + '.json', import.meta.url)
  if (process.argv.includes('--check')) assert.equal(readFileSync(path, 'utf8'), data)
  else writeFileSync(path, data)
}

const epoch = 'ef'.repeat(16)
const A = '0102030405060708', B = '1011121314151617'
const todo = '22'.repeat(16), list = '33'.repeat(16), snap = '44'.repeat(16)
const secret = '000102030405060708090a0b0c0d0e0f'
const valid = ['00'.repeat(16), s.INBOX, secret, 'ff'.repeat(16),
  '62a819edac47afc2eeb45ac7c493879d', 'bca4ac959b668eed650bd9ebca739486',
  '7fc168c036827d1a7bbf5725ac8ff610'].map(secret => {
  const formatted = c.format(raw(secret))
  const inputs = [...new Set([formatted, formatted.toLowerCase(), formatted.replaceAll(' ', '-'),
    formatted.replaceAll(' ', ''), formatted.replaceAll(' ', '\t\r\n'),
    formatted.replaceAll('1', 'I').replaceAll('0', 'O'),
    formatted.replaceAll('1', 'L'), formatted.toLowerCase().replaceAll('1', 'i').replaceAll('0', 'o'),
    ' -' + formatted.replaceAll('1', 'l').replaceAll(' ', '-\t') + '\n'])]
  for (const input of inputs) assert.equal(hex(c.parse(input)), secret)
  return { secret, formatted, inputs }
})
const invalid = [
  { input: '', reason: 'short', have: 0 },
  { input: ' -\r\n\t', reason: 'short', have: 0 },
  { input: valid[2].formatted.slice(1), reason: 'short', have: 27 },
  { input: valid[2].formatted + 'A', reason: 'long' },
  { input: '0- U?', reason: 'character', at: 3, found: 'U' },
  { input: '0'.repeat(29) + 'u', reason: 'character', at: 29, found: 'u' },
  { input: 'I\t🍋!', reason: 'character', at: 2, found: '🍋' },
  { input: '0\u00a01', reason: 'character', at: 1, found: '\u00a0' },
  { input: 'ſ', reason: 'character', at: 0, found: 'ſ' },
  { input: '0'.repeat(28), reason: 'check' },
  { input: '0'.repeat(26) + '10', reason: 'check' },
  // Zero with 4094 instead of 1. Both leave remainder 1.
  { input: '0'.repeat(25) + '3ZY', reason: 'check' }
]
for (const { input, ...why } of invalid) assert.throws(() => c.parse(input), why)
const { seed, content } = await c.material(raw(secret))
const keys = await c.derive(raw(secret))
const { publicKey, book } = keys
save('id', { valid, invalid, derive: { secret, seed, publicKey, book, key: content } })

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
  op(1, [born, nil(2), str(4,'Home')], 1, '11'.repeat(16)),
  op(2, [born, b(2,'11'.repeat(16)), str(4,'Food')], 2, list),
  base, op(65537, [u(5,0), i(6,29700000), nil(7), i(8,-3), b(9,'01020d'), i(10,0),
    str(12,'Grün 🍋'), b(13,'99'.repeat(16)), b(100,'ff'), nil(101)]),
  op(65538, [born, b(2,todo), str(4,'Pick'), u(5,0)], 4, '55'.repeat(16)),
  op(65539, [born, b(2,todo), str(4,'Yes'), i(5,-1)], 5, '66'.repeat(16)),
  op(65540, [born, b(2,todo), str(4,'a'), str(5,'/a')], 6, '77'.repeat(16)),
  op(65541, [b(1,'00ff'), nil(2), i(19,-8)], 17, '88'.repeat(16))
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
const above = hex(new Writer().u(s.MAX_HLC+1n).finish())
const badBatches = [A+'0103'+todo+above+'010801', hex(bytes)+'00', ...['00','010802','0208010801','01120100','012201ff',
  '011a00','011a028000','0123','010c','014a03010000','021a01800801'].map(x => prefix+x)]
for (const x of badBatches) assert.throws(() => s.decodeBatch(raw(x)))
const entry = id => '03'+id+'01080101'+A
const badStates = ['02'+entry(list)+entry(todo), '02'+entry(todo)+entry(todo),
  '0103'+todo+'010801'+above+A]
const badChunks = [snap+'01010100',snap+'00000100',snap+'0081200100']
for (const x of badStates) assert.throws(()=>s.decodeState(raw(x)))
for (const x of badChunks) assert.throws(()=>s.decodeChunk(raw(x)))
const emptyBatch = s.encodeBatch({node:A,ops:[]})
const emptySlice = s.encodeChunk({id:snap,index:0,count:1,covers:1,slice:raw('')})
assert.equal(s.decodeBatch(emptyBatch).ops.length,0)
assert.equal(s.decodeChunk(emptySlice).slice.length,0)
const reservedBatch = s.encodeBatch({node:A,ops:[op(1,[u(11,1),str(14,'opaque')])]})
assert.deepEqual(s.encodeBatch(s.decodeBatch(reservedBatch)),reservedBatch)
const singleValue = {hlc:String(s.MAX_HLC), number:12, payloadBytes:s.MAX_VALUE, bodyBytes:c.MAX_BODY}
const maxOp = op(singleValue.hlc,[b(12,'61'.repeat(singleValue.payloadBytes))])
assert.equal(s.encodeBatch({node:A,ops:[maxOp]}).length,singleValue.bodyBytes)
save('records', { batch, bytes, badBatches, badStates, badChunks, emptyBatch, emptySlice, reservedBatch, singleValue, entities: s.entities(state), state: encoded,
  digest: await s.digest(state), chunks })

async function envelope(kind, id, nonce, body) {
  const blob = await c.seal(keys, kind, id, body, raw(nonce))
  assert.deepEqual(await c.open(keys, kind, id, blob), body)
  const recordKey = new Uint8Array(hkdfSync('sha256', content, raw(id), 'zonu-sync-record-v1', 32))
  return { kind, id, nonce, body, recordKey, aad: c.aad(book, kind, id), padded: c.pad(body), blob }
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
const badPadding = ['0100'+'00'.repeat(220)+'01', '0100'+'00'.repeat(477),
  '018000'+'00'.repeat(220), '01ff01'+'00'.repeat(220), '8200'+'00'.repeat(221)]
for (const x of badPadding) assert.throws(() => c.unpad(raw(x)), RangeError)
// A sealed envelope of ours with another header is damage. So is anything too short, or a size version 1 never has.
const damaged = blob => ({ kind: 1, id: change.id, blob })
const badEnvelopes = [
  damaged(change.blob.with(0, 2)), damaged(change.blob.with(4, 1)), damaged(change.blob.with(1, 128)),
  damaged(raw('')), damaged(raw('02')), damaged(change.blob.slice(0, 255)),
  // Zeros are no newer version, whatever their number.
  damaged(change.blob.with(0, 0)), damaged(new Uint8Array(256)), damaged(new Uint8Array(100)),
  damaged(Uint8Array.of(1, 0, 0, 0, 1, ...new Uint8Array(252))),
  { kind: 2, id: change.id, blob: change.blob },
  { kind: 1, id: todo, blob: change.blob },
  // The same record from another book.
  damaged(await c.seal({ ...keys, book: 'cd'.repeat(32) }, 1, change.id, change.body, raw(change.nonce)))
]
for (const x of badEnvelopes)
  await assert.rejects(c.open(keys, x.kind, x.id, x.blob), err => !(err instanceof c.UpgradeRequiredError))
// Never damage: another version, another key, and an authentic envelope with schema 2 inside.
const recordKey = await crypto.subtle.importKey('raw', change.recordKey, 'AES-GCM', false, ['encrypt'])
const nextSchema = new Uint8Array(await crypto.subtle.encrypt(
  { name: 'AES-GCM', iv: raw(change.nonce), additionalData: change.aad }, recordKey, change.padded.with(0, 2)))
const rest = new Uint8Array(251).fill(7)
const newerEnvelopes = [
  damaged(new Uint8Array(100).fill(2)), damaged(Uint8Array.of(2, 0, 0, 0, 0, ...rest)),
  damaged(Uint8Array.of(1, 0, 0, 0, 1, ...rest)), damaged(Uint8Array.of(1, 0, 0, 1, 0, ...rest)),
  damaged(new Writer().raw(change.blob.subarray(0, 17)).raw(nextSchema).finish())
]
for (const x of newerEnvelopes) await assert.rejects(c.open(keys, x.kind, x.id, x.blob), c.UpgradeRequiredError)
save('envelope', { badEnvelopes, newerEnvelopes, change, chunk, buckets, badPadding })

let last = 0n
const clock = [{ now: -1 }, { now: 10 }, { now: 10 }, { now: 8 }, { remote: '1' }, { remote: '6553599' },
  { now: 42 }, { now: 101 }].map(event => {
    last = event.remote ? s.receive(last, event.remote) : s.tick(last, event.now)
    return { ...event, last }
  })
const positions = [[null,null], [null,'01'], ['80','81'], ['80','800001'], ['ffff',null],
  ['8099','8101'], ['01','ff'], ['80','80'], [null,'80'], ['80',null],
  [null,'0000000080'], ['ffffffff80',null], ['ffffffff',null], [null,'00000001']].map(([left,right]) => ({left,right,between:s.between(left,right)}))
let first = null, end = null
for (let n = 0; n < 10000; n++) {
  first = s.between(null,first)
  end = s.between(end,null)
}
const taken = await s.branch(todo,0)
const nextIds = []
for (const x of [
  { previous:todo }, { previous:'11'.repeat(14)+'ffff' }, { previous:'ff'.repeat(16) },
  { previous:todo, live:[taken] },
  { previous:todo, live:[taken], linked:taken },
  { previous:todo, live:[taken, await s.branch(todo,1)] },
  // The same steps in another order lead elsewhere.
  { previous:taken, live:[await s.branch(taken,0)] }, { previous:await s.branch(todo,1) }
]) nextIds.push({...x, next:await s.nextId(x.previous,x.linked,v=>x.live?.includes(v))})
const copiedChildren = []
for (const kind of [4,6]) for (const branch of [0,1]) {
  const previous = batch.ops.find(x=>x.kind === kind).id
  const nextParent = await s.branch(todo,branch)
  copiedChildren.push({kind, previous, parent:todo, branch, next:await s.childId(kind,previous,nextParent), nextParent})
}
const ceiling = {max:s.MAX_HLC, reject:s.MAX_HLC+1n, badNow:Number((s.MAX_HLC>>16n)+1n)}
assert.throws(()=>s.tick(0n,ceiling.badNow))
assert.throws(()=>s.receive(0n,ceiling.reject))
// The day a repeat goes by: kept for the date it was written for, and otherwise that of the date.
const repeatDays = []
for (const [of, day] of [[20544,31],[20544,28],[-20544,30],[0,1],[20544,0]])
  for (const due of [of, of+2, null]) {
    const value = of*32 + day
    repeatDays.push({value:String(value), due, day:s.repeatDay(value,due)})
  }
const reminders = []
for (const [value, start] of [[2*(20544*1440+600),null],[2*(20544*1440+600),20546],[2*600+1,20544],[2*600+1,20546],[1,20544],[2*1439+1,-3],[2*600+1,null],[-2*1440,null],[0,20544]])
  reminders.push({value:String(value), start, at:s.reminder(value,start)})
// The next one names the one before (40) ahead of that day (41).
const complete41 = [born,nil(2),b(3,'80'),str(4,'Rent'),u(5,0),i(6,123),nil(7),i(8,20544),b(9,'02011f'),nil(10),str(12,''),nil(13),i(41,20544*32+31)]
const successor = s.encodeBatch({node:A, ops:(await s.occurrence(new Map(),todo,complete41,[])).map(x=>({...x,hlc:'65536'}))})
assert.deepEqual(s.decodeBatch(successor).ops[1].fields.slice(-2).map(f=>f.number),[40,41])
save('order', { clock, ceiling, positions, openEnds:{inserts:10000,first,end}, nextIds, copiedChildren, repeatDays, reminders, successor })

const edit = op(65539,[str(4,'Coffee')])
const del = op(65538,[u(1,0)])
const start = { node:A, ...base }
const other = { node:B, ...edit }
const deleted = { node:A, ...del }
const cases = []
async function scenario(name, ops) {
  let state = new Map()
  for (const event of ops) {
    s.apply(state,{node:event.node,ops:[event]})
  }
  cases.push({ name, ops, entities: s.entities(state), state: s.encodeState(state),
    digest: await s.digest(state), todo: s.show(state,3,todo) })
}
await scenario('different fields',[start,other,{node:A,...op(65539,[u(5,1)])}])
await scenario('same field, node wins',[start,other,{node:A,...op(65539,[str(4,'Milk')])}])
const ties = [
  {node:A,...op(65539,[str(4,'z'),nil(8),u(100,255),i(101,-1)])},
  {node:A,...op(65539,[str(4,'aa'),i(8,0),u(100,256),u(101,1)])}
]
await scenario('equal stamp, encoded value wins',[start,...ties])
await scenario('equal stamp, reverse',[start,...ties.toReversed()])
await scenario('edit then delete',[start,other,deleted])
await scenario('delete then edit',[start,deleted,other])
await scenario('undo',[start,deleted,other,{node:A,...op(65540,[born])}])
await scenario('clock skew',[start,{node:A,...op(1n<<60n,[str(4,'Ahead')])},other])
await scenario('orphan',[start,{node:A,...op(65537,[u(1,0)],2,list)}])
const children = batch.ops.filter(x => x.kind >= 4 && x.kind <= 6).map(x => ({node:A,...x}))
await scenario('deleted to-do retains all fields and children',[start,...children,deleted,other,start])
const steps = ['Kitchen','Bath'].map((label,n)=>op(2,[born,b(2,todo),b(3,n?'a0':'80'),
  str(4,label),u(5,0)],4,(n?'66':'55').repeat(16)))
const original = [start,...steps.map(x=>({node:A,...x}))]
const fresh = [...base.fields,u(5,0),i(6,123),nil(7),i(8,20000),b(9,'000101'),nil(10),str(12,''),nil(13)]
async function complete(history,node,time,copy) {
  const state = new Map()
  for (const event of history) s.apply(state,{node:event.node,ops:[event]})
  return [{node,...op(time,[i(7,123)])}, ...(await s.occurrence(state,todo,fresh,copy))
    .map(write=>({node,...write,hlc:String(time)}))]
}
const once = await complete(original,A,70000,steps)
await scenario('two devices complete offline',[...original,...once,...await complete(original,B,70000,steps)])
const again = [...original,...once,{node:A,...op(70001,[nil(7),nil(13)])},
  {node:A,...op(70001,[u(1,0)],3,await s.nextId(todo))},{node:A,...op(70002,[u(1,0)],4,steps[1].id)}]
await scenario('complete, reopen, remove a step, complete again',
  [...again,...await complete(again,A,70003,steps.slice(0,1))])
const second = await s.nextId(todo)
const third = await s.nextId(second)
const later = [{node:B,...op(70002,[i(7,200),b(13,third)],3,second)},
  {node:B,...op(70002,fresh.filter(f => f.number !== 7 && f.number !== 13),3,third)}]
await scenario('offline first creation preserves a peer’s later completion and link',
  [...original,...await complete(original,B,70000,steps),...later,...await complete(original,A,70003,steps)])
const chain = [...again,...later]
await scenario('reuse preserves a completion and the next link',
  [...chain,...await complete(chain,A,70003,steps.slice(0,1))])
// A device that completes the same to-do later copies what the next one starts with, and no edit in it may go.
const nobody = s.NOBODY
const copy = {node:nobody,...op(70000,[str(4,'Milk'),i(8,20007),b(9,'010100'),str(12,'old')],3,second)}
const edits = {node:B,...op(69000,[str(4,'Rye'),nil(9),str(12,'new')],3,second)}
const later2 = {node:nobody,...op(90000,[str(4,'Milk'),i(8,20014),b(9,'010100'),str(12,'old')],3,second)}
await scenario('what was only copied never beats an edit',[copy,edits,later2])
await scenario('what was only copied never beats an edit, reverse',[later2,edits,copy])
save('merge', cases)

const rec = ({id, kind, blob}) => ({id, kind, blob})
const requests = [[0n, []], [300n, [rec(change)]]].map(([since, records]) =>
  ({since, records, bytes:api.push(since, records)}))
const replies = [
  {head:1n,acks:[1n],records:[],more:false,floor:0n},
  {head:2n,acks:[],records:[{seq:1n,...rec(change)}],more:true,floor:0n},
  {head:2n,acks:[],records:[{seq:1n,id:'dd'.repeat(16),kind:17,blob:new Uint8Array(256)},
    {seq:2n,...rec(change)}],more:false,floor:0n},
  {head:3n,acks:[1n,3n,3n],records:[{seq:2n,...rec(change)}],more:false,floor:0n},
  {head:130n,acks:[],records:[],more:false,floor:128n,snapshot:{id:snap,count:2}}
].map(x => ({epoch,...x})).map(reply => ({since:0n,reply,bytes:api.response(reply)}))
const inspected = {epoch,head:129n,acks:[],records:[],more:false,floor:128n,snapshot:{id:snap,count:2}}
replies.push({since:129n,reply:inspected,bytes:api.response(inspected)})
for (const x of requests) assert.deepEqual(api.parsePush(x.bytes),{since:x.since,records:x.records})
for (const x of replies) assert.deepEqual(api.parseResponse(x.bytes,x.since),x.reply)
const upload = api.upload(chunk)
const previous = 'bc'.repeat(16)
const commit = api.commit(128,2,epoch,previous)
assert.deepEqual(api.parseUpload(upload),rec(chunk))
assert.deepEqual(api.parseCommit(commit),{covers:128n,count:2,epoch,previous})
const errors = [
  {name:'cursor ahead',since:3n,head:2n,status:409,bytes:''},
  {name:'stale commit',status:412,bytes:''},
  {name:'record id conflict',status:422,bytes:''},
  {name:'snapshot too large',status:413,bytes:''},
  {name:'deleted',status:410,bytes:book}
]
const pages = [[262144,262144,262144,262144],[262144],[256,256]].map(lengths => {
  const records = lengths.map((n,i) => ({seq:BigInt(i+1),kind:1,id:String(i).repeat(32),blob:new Uint8Array(n)}))
  const page = api.page(records,0,new Set(),0)
  const bytes = api.response({epoch,head:BigInt(lengths.length),acks:[],floor:0n,...page})
  assert.ok(bytes.length <= api.MAX_BYTES)
  return {lengths, returned:page.records.length, more:page.more, responseLength:bytes.length}
})
const pair = seq => ({seq,...rec(change)})
const badReplies = []
function reject(reason, since, overrides) {
  const bytes = api.response({epoch,head:2n,acks:[],records:[],more:false,floor:0n,...overrides})
  assert.throws(()=>api.parseResponse(bytes,since))
  badReplies.push({reason,since,bytes})
}
reject('missing tail',1n,{})
reject('duplicate ack hides gap',0n,{head:3n,acks:[1n,1n,3n]})
reject('gap before page',0n,{head:3n,records:[pair(2n)],more:true})
reject('ack zero',2n,{acks:[0n]})
reject('ack past head',2n,{acks:[3n]})
reject('more without records',0n,{more:true,acks:[1n,2n]})
reject('more at head',1n,{records:[pair(2n)],more:true})
reject('head below cursor',3n,{})
reject('floor above head',0n,{floor:3n,snapshot:{id:snap,count:2}})
reject('descending',0n,{records:[pair(2n),pair(1n)]})
reject('acks below floor',0n,{floor:1n,snapshot:{id:snap,count:2},acks:[2n]})
reject('zero chunks',0n,{floor:1n,snapshot:{id:snap,count:0}})
reject('no snapshot above floor zero',2n,{floor:1n})
reject('pushed record returned',1n,{acks:[2n],records:[pair(2n)]})
const signed = []
for (const [method, path, body] of [['POST','/v1/sync',requests[1].bytes], ['GET','/v1/events',raw('')],
  ['DELETE','/v1/book',raw('')]]) {
  const time = 1767225600
  const authorization = await sign(keys, method, path, body, time * 1000)
  assert.deepEqual(await verify(authorization, method, path), {book, time, digest:c.base64(await c.sha256(body))})
  signed.push({method, path, body, time, authorization,
    statement:statement(method, path, time, c.base64(await c.sha256(body)))})
}
save('api', { signed, window:WINDOW, requests, replies, badReplies, errors, pages, uploadAndDownload:{record:rec(chunk),bytes:upload},
  commit:{covers:128n,count:2,epoch,previous,bytes:commit}, event: utf8('data: 130\n\n') })
