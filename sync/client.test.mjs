import test from 'node:test'
import assert from 'node:assert/strict'
import { random, id, hex, utf8 } from './js/wire.mjs'
import { Client } from './js/client.mjs'
import { apply, digest, show, HORIZON, INBOX, decodeBatch, decodeState } from './js/state.mjs'
import { open } from './js/crypto.mjs'
import { parsePush, response } from './js/api.mjs'
import { listen } from './server/main.mjs'

const bool = (value, number = 1) => ({ number, wire:0, value:String(+value) })
const title = (s, number = 4) => ({ number, wire:2, value:hex(utf8(s)) })
const parent = value => ({ number:2, wire:2, value })
const created = s => [bool(true), parent(INBOX), title(s)]

async function clients(t, options, ...configs) {
  const { server, url } = await listen(options)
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
  const [rec] = parsePush(bodies[2])
  const batch = decodeBatch(await open(a.key,1,rec.id,rec.blob))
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

test('expired deletion drops stale clean copies, pending edit resends whole entity', async t => {
  let time = 100
  const now = () => time
  const [a,b,c,d] = await clients(t,{now}, {now},{now},{now},{now})
  const todo = id(), other = id()
  a.queue(3,other,created('Other'))
  await a.edit(3,todo,created('First'))
  await Promise.all([b.sync(),c.sync(),d.sync()])
  time++
  a.queue(3,other,[bool(false)])
  await a.edit(3,todo,[bool(false)])
  time += HORIZON
  await a.snapshot()
  b.queue(3,todo,[title('Inside horizon')])
  await b.sync()
  assert.equal(show(b.state,3,todo).visible,false)
  time += 1000
  await a.snapshot()
  await d.sync()
  assert.equal(d.state.size,0)
  assert.equal(decodeState(d.backup.state).size,2)
  c.queue(3,todo,[title('Outside horizon')])
  await c.sync()
  await Promise.all([a.sync(),b.sync(),d.sync()])
  for (const client of [a,b,c,d]) {
    assert.deepEqual(show(client.state,3,todo),{visible:true,parent:INBOX})
    assert.equal(client.state.get(3+todo).fields.get(4).value,title('Outside horizon').value)
    assert.equal(show(client.state,3,other).visible,false)
  }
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
  await assert.rejects(b.sync(),{name:'OperationError'})
  assert.equal(b.cursor,0n)
  assert.equal(b.state.size,1)
  corrupt = false
  await b.sync()
  await a.sync()
  assert.equal(a.state.size,2)
  assert.equal(await digest(a.state),await digest(b.state))
})

test('a clock ahead cannot expire a recent server tombstone', async t => {
  const serverTime = 1000000000000
  let time = serverTime
  const [a,b] = await clients(t,{now:()=>serverTime},{now:()=>time},{})
  const item = id()
  await a.edit(3,item,created('Keep'))
  await a.edit(3,item,[bool(false)])
  time += HORIZON * 2
  await a.snapshot()
  await b.sync()
  assert.equal(b.state.get(3+item).fields.get(1).value,'0')
})

test('a recent device resends a missing clean to-do and its children', async t => {
  let local = 1000000000000
  const [a,b,c] = await clients(t,{}, {},{now:()=>local},{})
  const item = id(), step = id()
  a.queue(3,item,created('Tea'))
  await a.edit(4,step,[bool(true),parent(item),title('Boil water')])
  await b.sync()
  // Simulate a faulty publisher with an incomplete checkpoint.
  local += 2 * HORIZON
  await a.edit(3,item,[title('More tea')])
  a.state.clear()
  await a.snapshot()
  await b.sync()
  await c.sync()
  assert.equal(c.state.size,2)
  assert.equal(show(c.state,4,step).parent,item)
  assert.equal(await digest(b.state),await digest(c.state))
})

test('after the horizon, editing a missing child restores its whole family', async t => {
  let time = 1000000000000
  const now = () => time
  const [a,b,c] = await clients(t,{now},{now},{now},{now})
  const item = id(), step = id(), file = id()
  a.queue(3,item,created('Tea'))
  a.queue(4,step,[bool(true),parent(item),title('Boil water')])
  await a.edit(6,file,[bool(true),parent(item),title('Photo')])
  await b.sync()
  await a.edit(3,item,[bool(false)])
  time += HORIZON + 1000
  await a.snapshot()
  await c.sync()
  assert.equal(c.state.size,0)
  await b.edit(4,step,[title('Fill kettle')])
  await c.sync()
  assert.equal(c.state.size,3)
  assert.equal(show(c.state,6,file).visible,true)
  assert.equal(c.state.get(4+step).fields.get(4).value,title('Fill kettle').value)
  assert.equal(await digest(c.state),await digest(b.state))
})

test('409 and 410 stop a replica without losing local data', async t => {
  for (const status of [409,410]) {
    let requests = 0
    const [a,b] = await clients(t,{}, {},{ transport:(...args) => { requests++; return fetch(...args) } })
    await b.edit(3,id(),created('Keep'))
    if (status === 410) await a.request('book','DELETE')
    else b.cursor++
    const before = await digest(b.state)
    await assert.rejects(b.sync(),{status})
    await assert.rejects(b.sync(),{status})
    assert.equal(requests,2)
    assert.equal(b.stopped.status,status)
    assert.equal(await digest(b.state),before)
  }
})

test('local-only fields never leave a client, future entities survive compaction', async t => {
  const [a,b] = await clients(t,{}, {},{})
  const folder = id(), item = id(), unknown = id()
  a.queue(1,folder,[bool(true),title('Folder'),bool(true,5)])
  a.queue(3,item,[...created('Tea'),bool(true,11)])
  a.queue(17,unknown,[title('Opaque',1)])
  await a.sync()
  await a.edit(3,item,[bool(false,11)])
  assert.equal(a.cursor,1n)
  await a.snapshot()
  await b.sync()
  assert.equal(b.state.get(1+folder).fields.has(5),false)
  assert.equal(b.state.get(3+item).fields.has(11),false)
  assert.equal(show(b.state,17,unknown).visible,false)
  assert.equal(b.state.get(17+unknown).fields.get(1).value,title('Opaque').value)
  assert.equal(await digest(b.state),await digest(a.state))
})

test('a skipped record advances the cursor but cannot be compacted away', async () => {
  const record = {seq:1n,kind:19,id:id(),blob:random(256)}
  const transport = async url => {
    const since = new URL(url).searchParams.get('since')
    const records = since === '0' ? [record] : []
    return new Response(response({head:1n,acks:[],records,more:false,floor:0n}),
      { headers:{ Date:new Date().toUTCString() } })
  }
  const a = await Client.create('http://127.0.0.1',random(16),{transport})
  await a.sync()
  assert.equal(a.cursor,1n)
  assert.equal(a.state.size,0)
  await assert.rejects(a.snapshot(),/unknown record/)
})
