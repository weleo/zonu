import test from 'node:test'
import assert from 'node:assert/strict'
import { random, id, hex, raw, utf8 } from './js/wire.mjs'
import { Client } from './js/client.mjs'
import { apply, digest, show, INBOX, decodeBatch, occurrence, nextId, childId, encodeBatch, encodeChunk, MAX_HLC, MAX_VALUE } from './js/state.mjs'
import { open, seal, UpgradeRequiredError } from './js/crypto.mjs'
import envelopes from './vectors/envelope.json' with { type: 'json' }
import numbers from './vectors/id.json' with { type: 'json' }
import { parsePush, response, upload } from './js/api.mjs'
import { MemoryStore } from './server/store.mjs'
import { listen } from './server/main.mjs'
import { testHandler } from './server/testing/hosted.mjs'

const bool = (value, number = 1) => ({ number, wire:0, value:String(+value) })
const title = (s, number = 4) => ({ number, wire:2, value:hex(utf8(s)) })
const parent = value => ({ number:2, wire:2, value })
const created = s => [bool(true), parent(INBOX), title(s)]

async function clients(t, options, ...configs) {
  const { server, url } = await listen(options, 0,
    import.meta.url.endsWith('?hosted') ? testHandler(options) : undefined)
  t.after(() => { server.close(); server.closeAllConnections() })
  const secret = random(16)
  return Promise.all(configs.map(config => Client.create(url,secret,config)))
}

test('lost response retries identical bytes, coalesce pending fields, converge', async t => {
  const bodies = []
  async function transport(url, init) {
    bodies.push(init.body)
    const res = await fetch(url,init)
    if (bodies.length === 1) {
      await res.bytes()
      throw new Error('disconnected')
    }
    return res
  }
  const [a,b] = await clients(t,{}, {transport}, {})
  const todo = id()
  const sync = a.edit(3,todo,created('First'))
  a.edit(3,todo,[title('Second')])
  a.edit(3,todo,[title('Third')])
  await assert.rejects(sync,/disconnected/)
  await b.sync()
  await Promise.all([a.sync(),b.edit(3,todo,[bool(true,5)])])
  await Promise.all([a.sync(),b.sync()])
  assert.deepEqual(bodies[0],bodies[1])
  const { records: [rec] } = parsePush(bodies[2])
  const batch = decodeBatch(await open(a.keys,1,rec.id,rec.blob))
  assert.equal(batch.ops.length,1)
  assert.deepEqual(batch.ops[0].fields,[title('Third')])
  assert.equal(a.cursor,3n)
  assert.equal(await digest(a.state),await digest(b.state))
})

test('SSE notices existing and later heads and survives heartbeats', {timeout:3000}, async t => {
  const [a,b] = await clients(t,{heartbeat:5},{},{})
  await a.edit(3,id(),created('One'))
  const controller = new AbortController()
  t.after(() => controller.abort())
  const stream = b.events(controller.signal)
  assert.equal((await stream.next()).value,1n)
  await b.sync()
  await a.edit(3,id(),created('Two'))
  assert.equal((await stream.next()).value,2n)
  await b.sync()
  assert.equal(await digest(a.state),await digest(b.state))
  await stream.return()
})

test('multi-chunk recovery retains edits during download, then pulls tail', async t => {
  let intercept
  async function transport(url, init) {
    if (url.includes('/snapshots/') && intercept) {
      const run = intercept
      intercept = undefined
      run()
    }
    return fetch(url,init)
  }
  const [a,b,c] = await clients(t,{}, {},{transport},{})
  const todo = id()
  await a.edit(3,todo,created('First'))
  await b.sync()
  b.queue(3,todo,[title('New')])
  for (let n = 0; n < 4; n++) a.queue(3,id(),created('a'.repeat(100000)))
  const snap = await a.snapshot()
  assert.ok(snap.count > 1)
  await a.edit(3,id(),created('Tail'))
  intercept = () => b.queue(3,todo,[bool(true,5)])
  await b.sync()
  await Promise.all([a.sync(),c.sync()])
  assert.equal(a.state.size,6)
  const fields = a.state.get(3+todo).fields
  assert.equal(fields.get(4).value,title('New').value)
  assert.equal(fields.get(5).value,'1')
  assert.equal(await digest(a.state),await digest(b.state))
  assert.equal(await digest(a.state),await digest(c.state))
})

test('compaction retains tombstones, hidden children and independent offline edits', async t => {
  let time = 1000000000000
  const now = () => time
  const [a,b,c,d] = await clients(t,{now},{now},{now},{now},{now})
  const item = id(), step = id()
  a.queue(3,item,created('Tea'))
  await a.edit(4,step,[bool(true),parent(item),title('Water')])
  await Promise.all([b.sync(),c.sync()])
  a.queue(3,item,[bool(false)])
  time += 400 * 86400000
  b.queue(3,item,[title('Note',12)])
  c.queue(3,item,[title('Coffee')])
  await a.snapshot()
  await b.sync()
  await c.sync()
  await Promise.all([a.sync(),b.sync(),d.sync()])
  const fields = d.state.get(3+item).fields
  assert.equal(fields.get(4).value,title('Coffee').value)
  assert.equal(fields.get(12).value,title('Note').value)
  assert.equal(show(d.state,3,item).visible,false)
  assert.equal(show(d.state,4,step).visible,false)
  assert.equal(d.state.size,2)
  for (const client of [a,b,c]) assert.equal(await digest(client.state),await digest(d.state))
  await d.edit(3,item,[bool(true)])
  assert.equal(show(d.state,4,step).visible,true)
})

test('children hide with dead parent and references survive orphan display', () => {
  const state = new Map()
  const todo = id(), list = id(), step = id()
  let hlc = 0
  function put(kind,id,fields) {
    apply(state,{node:'01'.repeat(8),ops:[{kind,id,hlc:String(++hlc),fields}]})
  }
  put(3,todo,[bool(true),parent(list)])
  assert.equal(show(state,3,todo).parent,INBOX)
  put(2,list,[bool(true)])
  put(4,step,[bool(true),parent(todo)])
  assert.equal(show(state,3,todo).parent,list)
  put(2,list,[bool(false)])
  assert.equal(show(state,3,todo).parent,INBOX)
  put(3,todo,[bool(false)])
  assert.equal(show(state,4,step).visible,false)
  put(3,todo,[bool(true)])
  assert.equal(show(state,4,step).visible,true)
})

test('random deliveries and duplicates converge by stamp', async () => {
  const seed = Number(process.env.SEED ?? 312026)
  let n = seed
  const pick = length => {
    n = (Math.imul(1664525,n) + 1013904223) >>> 0
    return Math.floor(n / 2**32 * length)
  }
  try {
    const batches = []
    for (let i = 0; i < 600; i++) {
      const node = String(i%5).repeat(16)
      const field = pick(3)
      const value = field === 0 ? title('v'+i) : bool(pick(2),field === 1 ? 1 : 5)
      const op = { kind:3, id:String(pick(25)).padStart(32,'0'), hlc:String(Math.floor(i/5)), fields:[value] }
      batches.push({node,ops:[op]})
    }
    const expected = await digest(batches.reduce(apply,new Map()))
    for (let trial = 0; trial < 12; trial++) {
      const deliveries = batches.concat(batches.filter(() => pick(2)))
      for (let i = deliveries.length-1; i > 0; i--) {
        const j = pick(i+1)
        ;[deliveries[i],deliveries[j]] = [deliveries[j],deliveries[i]]
      }
      assert.equal(await digest(deliveries.reduce(apply,new Map())),expected)
    }
  } catch (err) {
    err.message += ' SEED=' + seed
    throw err
  }
})

test('compaction after lost ack keeps the original receipt and newer edits', async t => {
  let lost = true
  async function transport(url, init) {
    const res = await fetch(url,init)
    if (lost) {
      lost = false
      await res.bytes()
      throw new Error('lost ack')
    }
    return res
  }
  const [a,b] = await clients(t,{}, {transport},{})
  const item = id()
  await assert.rejects(a.edit(3,item,created('One')),/lost ack/)
  await b.snapshot()
  await b.edit(3,item,[title('Two')])
  await a.sync()
  assert.equal(a.cursor,2n)
  assert.equal(a.state.get(3+item).fields.get(4).value,title('Two').value)
  assert.equal(await digest(a.state),await digest(b.state))
})

test('corrupt snapshot cannot advance the cursor or discard the outbox', async t => {
  let corrupt = true
  async function transport(url, init) {
    const res = await fetch(url,init)
    if (!corrupt || !url.includes('/snapshots/')) return res
    const bytes = await res.bytes()
    bytes[bytes.length-1] ^= 1
    return new Response(bytes)
  }
  const [a,b] = await clients(t,{}, {},{transport})
  const item = id()
  await a.edit(3,item,created('One'))
  await a.snapshot()
  b.queue(3,id(),created('Offline'))
  await assert.rejects(b.sync(),/damaged snapshot/)
  assert.equal(b.damagedSnapshot.id,a.inspected)
  assert.equal(b.flight.length,1)
  assert.equal(b.cursor,0n)
  assert.equal(b.state.size,1)
  corrupt = false
  await b.sync()
  await a.sync()
  assert.equal(a.state.size,2)
  assert.equal(await digest(a.state),await digest(b.state))
})

test('repair a faulty checkpoint with original stamps from multiple nodes', async t => {
  const [a,b,c] = await clients(t,{}, {},{},{})
  const item = id()
  await a.edit(3,item,created('Tea'))
  await b.sync()
  await b.edit(3,item,[title('Note',12)])
  const before = await digest(b.state)
  await a.sync()
  await a.edit(3,id(),created('Another'))
  a.state.delete(3+item)
  await a.snapshot()
  await b.sync()
  await c.sync()
  const copy = c.state.get(3+item)
  assert.equal(copy.fields.get(4).node,a.node)
  assert.equal(copy.fields.get(12).node,b.node)
  assert.equal(await digest(new Map([[3+item,copy]])),before)
  assert.equal(await digest(b.state),await digest(c.state))
})

test('epoch change repairs rollback even after head catches up', async t => {
  for (const caughtUp of [false,true]) {
    const store = new MemoryStore()
    const [a,b,c] = await clients(t,{store},{},{},{})
    await a.edit(3,id(),created('First'))
    const saved = new Map(store.books)
    await a.edit(3,id(),created('Second'))
    await a.edit(3,id(),created('Third'))
    await b.sync()
    store.books = saved
    store.rotateEpochs()
    if (caughtUp) {
      for (let n=0;n<3;n++) await c.edit(3,id(),created('Remote '+n))
    }
    await b.sync()
    await a.sync()
    await c.sync()
    assert.equal(a.state.size,caughtUp ? 6 : 3)
    assert.equal(await digest(a.state),await digest(b.state))
    assert.equal(await digest(a.state),await digest(c.state))
  }
})

test('410 stops a replica without losing local data', async t => {
  let requests = 0
  const [a,b] = await clients(t,{}, {},{ transport:(...args) => { requests++; return fetch(...args) } })
  await b.edit(3,id(),created('Keep'))
  await a.request('book','DELETE')
  const before = await digest(b.state)
  await assert.rejects(b.sync(),{status:410})
  await assert.rejects(b.sync(),{status:410})
  assert.equal(requests,2)
  assert.equal(b.stopped.status,410)
  assert.equal(await digest(b.state),before)
})

test('local-only fields never leave a client, future entities survive compaction', async t => {
  const [a,b] = await clients(t,{}, {},{})
  const folder = id(), item = id(), unknown = id()
  a.queue(1,folder,[bool(true),title('Folder'),bool(true,5)])
  a.queue(3,item,[...created('Tea'),bool(true,11),title('private',14)])
  a.queue(17,unknown,[title('Opaque',1)])
  await a.sync()
  await a.edit(3,item,[bool(false,11)])
  assert.equal(a.cursor,1n)
  await a.snapshot()
  await b.sync()
  assert.equal(b.state.get(1+folder).fields.has(5),false)
  assert.equal(b.state.get(3+item).fields.has(11),false)
  assert.equal(b.state.get(3+item).fields.has(14),false)
  assert.equal(show(b.state,17,unknown).visible,false)
  assert.equal(b.state.get(17+unknown).fields.get(1).value,title('Opaque').value)
  assert.equal(await digest(b.state),await digest(a.state))
})

test('a skipped record advances the cursor but cannot be compacted away', async () => {
  const itemEpoch = id()
  const record = {seq:1n,kind:19,id:id(),blob:random(256)}
  const transport = async (url,{body}) => {
    const records = parsePush(body).since ? [] : [record]
    return new Response(response({epoch:itemEpoch,head:1n,acks:[],records,more:false,floor:0n}),
      { headers:{ Date:new Date().toUTCString() } })
  }
  const a = await Client.create('http://127.0.0.1',random(16),{transport})
  await a.sync()
  assert.equal(a.cursor,1n)
  assert.equal(a.state.size,0)
  await assert.rejects(a.snapshot(),/unknown record/)
})

test('offline repeat completions agree and a removed step stays gone on reuse', async t => {
  const [a,b] = await clients(t,{}, {},{})
  const item = id(), next = await nextId(item)
  const fields = [...created('Clean'),bool(false,5),{number:6,wire:1,value:'1'},
    ...[7,8,9,10].map(number=>({number,wire:3,value:null})),title('',12),{number:13,wire:3,value:null}]
  fields.splice(2,0,{number:3,wire:2,value:'80'})
  fields.push({number:41,wire:1,value:'19'})
  const steps = ['Kitchen','Bath'].map(s=>({kind:4,id:id(),fields:[bool(true),parent(item),title(s)]}))
  function write(client,ops) {
    for (const op of ops) client.queue(op.kind,op.id,op.fields)
  }
  a.queue(3,item,fields)
  write(a,steps)
  await a.sync()
  await b.sync()
  for (const client of [a,b]) write(client,await occurrence(client.state,item,fields,steps))
  await a.sync()
  await b.sync()
  await a.sync()
  assert.equal(a.state.size,6)
  const removed = await childId(4,steps[1].id,next)
  assert.deepEqual(show(a.state,4,removed),{visible:true,parent:next})
  a.queue(3,next,[bool(false)])
  a.queue(4,steps[1].id,[bool(false)])
  write(a,await occurrence(a.state,item,fields,steps.slice(0,1)))
  await a.sync()
  await b.sync()
  assert.equal(show(b.state,4,removed).visible,false)
  assert.equal(show(b.state,4,await childId(4,steps[0].id,next)).visible,true)
})

test('a lost create ack cannot undo a deletion after receipt expiry', async t => {
  let time = 1000000000000
  let lose = true
  async function transport(url,init) {
    const res = await fetch(url,init)
    if (lose) {
      lose = false
      await res.bytes()
      throw new Error('lost')
    }
    return res
  }
  const [a,b,c] = await clients(t,{now:()=>time},{transport},{},{})
  const item = id()
  await assert.rejects(a.edit(3,item,created('Lost')),/lost/)
  await b.sync()
  await b.edit(3,item,[bool(false)])
  await b.snapshot()
  time += 31 * 86400000
  await a.sync()
  await c.sync()
  assert.equal(show(c.state,3,item).visible,false)
  assert.equal(await digest(a.state),await digest(c.state))
})

test('damaged record preserves the good prefix, permits pushes and heals via checkpoint', async t => {
  const store = new MemoryStore()
  const [a,b,c] = await clients(t,{store},{},{},{})
  await a.edit(3,id(),created('Good'))
  await a.edit(3,id(),created('Damaged'))
  const book = [...store.books.values()][0]
  book.log[1].blob[14] ^= 1
  await assert.rejects(b.sync(),/damaged record at seq 2/)
  assert.equal(b.state.size,1)
  assert.equal(b.cursor,1n)
  await assert.rejects(b.edit(3,id(),created('Still pushing')),/damaged record at seq 2/)
  assert.equal([...store.books.values()][0].head,3n)
  await a.snapshot()
  await b.sync()
  await c.sync()
  assert.equal(b.state.size,3)
  assert.equal(await digest(b.state),await digest(c.state))
})

test('oversized fields stay local, other fields in the same edit split and sync', async t => {
  const warnings = []
  const [a,b] = await clients(t,{}, {onHeld:f=>warnings.push(f)}, {})
  const item = id()
  const tooBig = title('z'.repeat(MAX_VALUE+1),12)
  await a.edit(3,item,[...created('Keep'),tooBig])
  assert.equal(warnings[0].id,item)
  assert.equal(warnings[0].number,12)
  assert.equal([...a.held.values()][0].value,tooBig.value)
  await a.snapshot()
  await b.sync()
  assert.equal(b.state.get(3+item).fields.has(12),false)
  const ok = title('a'.repeat(MAX_VALUE))
  await a.edit(3,item,[ok,title('b'.repeat(200000),12)])
  assert.equal(a.held.size,0)
  await b.sync()
  assert.equal(b.cursor,3n)
  assert.equal(b.state.get(3+item).fields.get(4).value,ok.value)
  assert.equal(await digest(a.state),await digest(b.state))
})

test('authenticated chunks with wrong manifest cannot replace local state', async () => {
  const snapshot = id()
  const a = await Client.create('http://127.0.0.1',random(16))
  a.queue(3,id(),created('Local'))
  const before = await digest(a.state)
  for (const invalid of [{id:id()},{index:1},{count:3},{covers:7n}]) {
    const record = id()
    const bytes = encodeChunk({id:snapshot,index:0,count:2,covers:2n,slice:Uint8Array.of(0),...invalid})
    const blob = await seal(a.keys,2,record,bytes)
    a.transport = async () => new Response(upload({id:record,kind:2,blob}))
    await assert.rejects(a.recover({id:snapshot,count:2},2n))
    assert.equal(a.cursor,0n)
    assert.equal(await digest(a.state),before)
  }
})

test('clock beyond ceiling is a local error, reserved registers survive receiving', async () => {
  const node = '12'.repeat(8), item = id()
  const a = await Client.create('http://127.0.0.1',random(16),{now:()=>Number(MAX_HLC>>16n)+1})
  assert.throws(()=>a.queue(3,item,created('Clock')),/HLC/)
  assert.equal(a.last,0n)
  const batch = {node,ops:[{kind:3,id:item,hlc:'2',fields:[title('hidden',14)]}]}
  const record = id()
  const blob = await seal(a.keys,1,record,encodeBatch(batch))
  await a.mergeRecords([{id:record,seq:1n,kind:1,blob}])
  assert.equal(a.state.get(3+item).fields.get(14).value,title('hidden').value)
})

test('silent SSE reconnects, pulls on each connection and periodically', {timeout:3000}, async () => {
  const stop = new AbortController()
  const epoch = id()
  const pulls = []
  let streams = 0
  async function transport(url, {signal}) {
    signal?.throwIfAborted() // As fetch does. On a busy Mac the time can be up before this.
    if (url.endsWith('/events')) {
      streams++
      return new Response(new ReadableStream({
        start(controller) {
          signal.addEventListener('abort',()=>controller.close(),{once:true})
        }
      }))
    }
    pulls.push(streams)
    if (streams >= 2) stop.abort()
    return new Response(response({epoch,head:0n,acks:[],records:[],more:false,floor:0n}))
  }
  const a = await Client.create('http://127.0.0.1',random(16),{transport})
  await a.watch(stop.signal,{heartbeat:200,poll:10,retry:1})
  assert.equal(streams,2)
  assert.ok(pulls.filter(x=>x===1).length >= 2)
  assert.equal(pulls.at(-1),2)
})

test('unknown kinds remember the earliest replay point, a gap cannot move the cursor', async () => {
  const epoch = id()
  const seen = []
  const records = [1n,2n,3n].map(seq=>({seq,kind:17,id:id(),blob:random(256)}))
  let gap = false
  const transport = async (url,{body}) => {
    const {since} = parsePush(body)
    seen.push(since)
    return new Response(response({epoch,head:gap?4n:3n,acks:[],more:false,floor:0n,
      records:records.filter(rec=>rec.seq>since)}))
  }
  const client = await Client.create('http://127.0.0.1',random(16),{transport})
  await client.sync()
  assert.equal(client.skipped,1n)
  await client.replay()
  assert.deepEqual(seen,[0n,0n])
  gap = true
  await assert.rejects(client.sync(),/sequence gap/)
  assert.equal(client.cursor,3n)
})

test('bad authenticated body needs an explicit skip at the exact sequence', async () => {
  const client = await Client.create('http://127.0.0.1',random(16))
  const record = id()
  const blob = await seal(client.keys,1,record,Uint8Array.of(42))
  await assert.rejects(client.mergeRecords([{kind:1,id:record,seq:1n,blob}]),/damaged record at seq 1/)
  assert.throws(()=>client.skipDamaged(2n))
  client.skipDamaged(1n)
  assert.equal(client.cursor,1n)
  assert.throws(()=>client.skipDamaged(1n))
})

test('a repair carrying our stamp keeps the node, a later cloned writer rotates it', async () => {
  const a = await Client.create('http://127.0.0.1',random(16),{now:()=>42})
  const original = a.node, item = id()
  a.queue(3,item,created('Mine'))
  const issued = a.issued
  async function accept(node,hlc) {
    const record = id()
    const batch = {node,ops:[{kind:3,id:item,hlc:String(hlc),fields:created('Mine')}]}
    const blob = await seal(a.keys,1,record,encodeBatch(batch))
    await a.mergeRecords([{id:record,seq:1n,kind:1,blob}])
  }
  await accept(original,issued)
  assert.equal(a.node,original)
  await accept('aa'.repeat(8),issued+20n)
  assert.equal(a.node,original)
  await accept(original,issued+1n)
  assert.notEqual(a.node,original)
  assert.equal(a.flight[0].node,original)
  assert.equal(a.flight[0].ops[0].hlc,String(issued))
  assert.equal(a.last,issued+20n)
})

test('held edits cannot leak through checkpoints or original-stamp repair', async t => {
  const [a,b,c,d] = await clients(t,{}, {},{},{},{})
  const item = id()
  await a.edit(3,item,created('Synced'))
  await b.sync()
  const before = a.state.get(3+item).fields.get(4)
  a.queue(3,item,[title('Intermediate')])
  a.queue(3,item,[title('x'.repeat(MAX_VALUE+1))])
  assert.equal(a.held.size,1)
  await a.snapshot()
  await c.sync()
  assert.deepEqual(c.state.get(3+item).fields.get(4),before)
  await b.edit(3,id(),created('Other'))
  b.state.delete(3+item)
  await b.snapshot()
  await a.sync()
  await d.sync()
  assert.deepEqual(d.state.get(3+item).fields.get(4),before)
})

const bookOf = store => [...store.books.values()][0]
const restart = client => new Client(client.url,client.keys,{saved:client.checkpoint()})

test('a restore before chunk zero rejects an old publication even at the same head', async t => {
  const store = new MemoryStore()
  const [a,b,c] = await clients(t,{store},{},{},{})
  await a.edit(3,id(),created('First'))
  const backup = new Map(store.books)
  await a.edit(3,id(),created('Before restore'))
  const after = id()
  a.transport = async (url,init) => {
    if (init.method === 'PUT') {
      store.books = backup
      store.rotateEpochs()
      await b.edit(3,after,created('After restore'))
      assert.equal(bookOf(store).head,a.cursor)
    }
    return fetch(url,init)
  }
  await assert.rejects(a.snapshot(),{status:412})
  assert.equal(bookOf(store).pending.size,0)
  assert.equal(bookOf(store).floor,0n)
  await a.sync()
  await c.sync()
  assert.ok(c.state.has(3+after))
  assert.equal(c.state.size,3)
  assert.equal(await digest(a.state),await digest(c.state))
})

test('restart after rejoin and after snapshot inspection still repairs missing fields', async t => {
  const store = new MemoryStore()
  const [a,b,c] = await clients(t,{store},{},{},{})
  await a.edit(3,id(),created('First'))
  const backup = new Map(store.books)
  await a.edit(3,id(),created('Second'))
  store.books = backup
  store.rotateEpochs()
  await b.snapshot()
  await a.round()
  assert.equal(a.checkpoint().repairOwed,true)
  const joined = restart(a)
  assert.equal(joined.cursor,0n)
  await joined.round() // Observe the new epoch after the initial 409.
  assert.equal(joined.cursor,0n)
  await joined.round() // Merge the checkpoint, before reading its tail.
  assert.equal(joined.cursor,1n)
  assert.equal(joined.checkpoint().repairOwed,true)
  const inspected = restart(joined)
  assert.equal(inspected.cursor,0n)
  await inspected.sync()
  assert.equal(inspected.checkpoint().repairOwed,false)
  await c.sync()
  assert.equal(c.state.size,2)
  assert.equal(await digest(a.state),await digest(c.state))
})

test('publisher checks its own upload and repairs an equal-stamp loser at head', async t => {
  const [a,b] = await clients(t,{}, {},{})
  const item = id()
  await a.edit(3,item,created('Z'))
  const field = a.state.get(3+item).fields.get(4)
  field.value = title('A').value
  a.transport = (url,init) => {
    // Simulate an encoder dropping a winner. The local register is still Z.
    if (init.method === 'PUT') field.value = title('Z').value
    return fetch(url,init)
  }
  const snap = await a.snapshot()
  assert.equal(a.inspected,snap.id)
  assert.equal(a.cursor,2n)
  await b.sync()
  assert.deepEqual(b.state.get(3+item).fields.get(4),field)
})

test('damaged snapshot at the floor is reported and can be replaced automatically', async t => {
  const store = new MemoryStore(), reports = []
  const [a,b,c] = await clients(t,{store},{},{onDamage:x=>reports.push(x)},{})
  await a.edit(3,id(),created('Good'))
  await b.sync()
  const snap = await a.snapshot()
  bookOf(store).snapshot.chunks.get(0).blob[14] ^= 1
  await b.edit(3,id(),created('After damage'))
  assert.equal(reports.length,1)
  assert.equal(reports[0].id,snap.id)
  await b.snapshot()
  await c.sync()
  assert.equal(c.state.size,2)
  assert.equal(await digest(b.state),await digest(c.state))
})

test('after a restore, going past a damaged snapshot needs an explicit choice', async t => {
  const store = new MemoryStore()
  const [a,b,c] = await clients(t,{store},{},{},{})
  await a.edit(3,id(),created('Good'))
  const snap = await a.snapshot()
  await b.sync()
  bookOf(store).snapshot.chunks.get(0).blob[14] ^= 1
  store.rotateEpochs()
  await assert.rejects(b.sync(),/damaged snapshot/)
  assert.throws(()=>b.skipDamagedSnapshot(id()))
  await b.skipDamagedSnapshot(snap.id)
  assert.equal(b.cursor,2n)
  await b.snapshot()
  await c.sync()
  assert.equal(c.state.size,1)
  assert.equal(await digest(b.state),await digest(c.state))
})

test('nothing from a newer Zonu can be waived or replaced, even at head', async t => {
  // The last one is sealed as a change, so as a chunk it would be damaged.
  for (const {id:name,blob} of envelopes.newerEnvelopes.slice(0,-1)) {
    const store = new MemoryStore()
    const [a,b] = await clients(t,{store},{},{})
    await a.edit(3,id(),created('Good'))
    await b.sync()
    const snap = await a.snapshot()
    bookOf(store).snapshot.chunks.set(0,{id:name,kind:2,blob:raw(blob)})
    await assert.rejects(b.snapshot(),UpgradeRequiredError)
    assert.throws(()=>b.skipDamagedSnapshot(snap.id))
    assert.equal(bookOf(store).snapshot.id,snap.id)
  }
  const a = await Client.create('http://127.0.0.1',raw(numbers.derive.secret))
  for (const {id,blob} of envelopes.newerEnvelopes) {
    await assert.rejects(a.mergeRecords([{seq:1n,kind:1,id,blob:raw(blob)}]),UpgradeRequiredError)
    assert.equal(a.cursor,0n)
    assert.throws(()=>a.skipDamaged(1n))
  }
})

test('after a manual skip both publication orders preserve a peer’s repair', async t => {
  for (const goodFirst of [false,true]) {
    const store = new MemoryStore()
    const [a,b,c] = await clients(t,{store},{},{},{})
    await a.edit(3,id(),created('Good'))
    bookOf(store).log[0].blob[14] ^= 1
    await assert.rejects(b.snapshot(),/damaged record/)
    b.skipDamaged(1n)
    if (goodFirst) await a.snapshot()
    await b.snapshot()
    assert.equal(b.state.size,Number(goodFirst))
    await a.sync()
    await c.sync()
    assert.equal(c.state.size,1)
    assert.equal(await digest(a.state),await digest(c.state))
  }
})

test('a full book compacts once without dropping the outbox or a peer’s tail', async t => {
  for (const quota of [1000,680]) {
    const store = new MemoryStore()
    const [a,b] = await clients(t,{store,quota},{},{})
    const item = id()
    await a.edit(3,item,created('First'))
    if (quota === 1000) await a.edit(3,item,[title('Second')])
    await b.edit(3,item,[bool(true,5)])
    let commits = 0
    a.transport = (url,init) => {
      if (url.endsWith('/commit')) commits++
      return fetch(url,init)
    }
    const edit = a.edit(3,item,[title('Third')])
    if (quota === 680) {
      await assert.rejects(edit,{status:507})
      assert.equal(a.flight.length,1)
      await assert.rejects(a.sync(),{status:507})
      assert.equal(commits,1)
    } else {
      await edit
      assert.equal(a.flight.length,0)
    }
    assert.equal(commits,1)
    assert.equal(a.inspected,bookOf(store).snapshot.id)
    await b.sync()
    assert.equal(b.state.get(3+item).fields.get(4).value,title('Third').value)
    assert.equal(a.state.get(3+item).fields.get(5).value,'1')
    assert.equal(await digest(a.state),await digest(b.state))
    if (quota === 680) {
      await assert.rejects(a.edit(3,item,[title('Fourth')]),{status:507})
      assert.equal(commits,2)
    }
  }
})

test('held edits retain their stamp across restart and lose only to newer writes', async t => {
  let clock = 1
  const [a,b] = await clients(t,{}, {now:()=>2},{now:()=>clock})
  const item = id()
  a.queue(3,item,[title('x'.repeat(MAX_VALUE+1))])
  const resumed = restart(a)
  await b.edit(3,item,created('Older'))
  await resumed.sync()
  assert.equal([...resumed.held.values()][0].hlc,String(2 << 16))
  clock = 3
  await b.edit(3,item,[title('Newer')])
  await b.snapshot()
  await resumed.sync()
  assert.equal(resumed.held.size,0)
  assert.equal(await digest(resumed.state),await digest(b.state))
})

test('watch tries again after a bad stream, a stray 410 and a lost network', {timeout:3000}, async () => {
  const stop = new AbortController()
  const streams = [new Response('x'.repeat(65)),new Response('gone',{status:410}),new Response(''),new Response('')]
  const epoch = id()
  let pulls = 0
  async function transport(url) {
    if (url.endsWith('/events')) return streams.shift()
    if (++pulls === 2) throw new TypeError('offline')
    if (pulls === 3) stop.abort()
    return new Response(response({epoch,head:0n,acks:[],records:[],more:false,floor:0n}))
  }
  const a = await Client.create('http://127.0.0.1',random(16),{transport})
  await a.watch(stop.signal,{retry:1})
  assert.equal(streams.length,0)
  assert.equal(a.stopped,undefined)
})

test('a server that starts over with every answer is given up for now', async () => {
  let pulls = 0
  const snapshot = () => ({id:id(),count:1})
  for (const answer of [
    () => response({epoch:id(),head:1n,acks:[],records:[],more:false,floor:1n,snapshot:snapshot()}),
    () => response({epoch:'ab'.repeat(16),head:1n,acks:[],records:[],more:false,floor:1n,snapshot:snapshot()})
  ]) {
    pulls = 0
    const transport = async url => url.endsWith('/sync') ? (pulls++, new Response(answer())) : new Response(null,{status:404})
    const a = await Client.create('http://127.0.0.1',random(16),{transport})
    await assert.rejects(a.sync(),err => err.retry || err.status === 404)
    assert.ok(pulls < 12)
  }
})

test('a server that takes one batch at a time and then starts anew is given up for now', async () => {
  let epoch = id(), pushes = 0
  async function transport(url, { body }) {
    const { since, records } = parsePush(body)
    if (since) epoch = id()
    else if (records.length) pushes++
    const acks = records.map((_,i) => since+BigInt(i+1))
    return new Response(response({epoch,head:since+BigInt(records.length),acks,records:[],more:false,floor:0n}))
  }
  const a = await Client.create('http://127.0.0.1',random(16),{transport})
  for (let i=0; i<12; i++) a.queue(3,id(),[title('x'.repeat(200000))])
  await assert.rejects(a.sync(),{retry:true})
  assert.ok(pushes > 1 && pushes < 12)
  assert.equal(a.restarts,0)
})

test('a server that goes back within an epoch, or to an old one, is noticed even across a restart', async t => {
  for (const change of ['head','epoch']) {
    const store = new MemoryStore(), reports = []
    const [a] = await clients(t,{store},{})
    await a.edit(3,id(),created('First'))
    const saved = new Map(store.books)
    if (change === 'epoch') {
      store.rotateEpochs()
      await a.sync()
    } else await a.edit(3,id(),created('Second'))
    assert.equal(a.wentBack,false)
    const b = new Client(a.url,a.keys,{saved:a.checkpoint(),onRollback:x=>reports.push(x)})
    store.books = saved
    await b.sync()
    assert.equal(b.wentBack,true)
    assert.equal(reports.length,1)
    // It still gets everything back from this device.
    assert.equal(BigInt(b.state.size),b.cursor)
  }
})

test('a device with a wrong clock signs by the time of the server', async t => {
  const [a] = await clients(t,{now:()=>1000000000000},{})
  await a.edit(3,id(),created('Now'))
  assert.equal(a.cursor,1n)
  const refuse = async () => new Response(null,{status:401,headers:{'Zonu-Time':'5'}})
  const b = await Client.create('http://127.0.0.1',random(16),{transport:refuse})
  await assert.rejects(b.sync(),{status:401})
})

test('only TLS, or this machine itself', async () => {
  for (const url of ['http://example.com','http://127.0.0.1.example.com','https://me@example.com','https://example.com/x',
    'https://example.com/?a','ftp://127.0.0.1','nonsense']) await assert.rejects(Client.create(url,random(16)))
  for (const url of ['https://example.com','http://127.0.0.1:8787','http://[::1]']) await Client.create(url,random(16))
})
