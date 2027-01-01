import test from 'node:test'
import assert from 'node:assert/strict'
import { mkdtempSync, readFileSync, readdirSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { id, random, hex } from '../js/wire.mjs'
import { derive, hash } from '../js/crypto.mjs'
import { sign } from '../js/auth.mjs'
import * as api from '../js/api.mjs'
import { MemoryStore, FileStore } from './store.mjs'
import { handler as localHandler } from './handler.mjs'
import { listen } from './main.mjs'
import { testHandler } from './testing/hosted.mjs'

const handler = import.meta.url.endsWith('?hosted') ? testHandler : localHandler

const keys = await derive(random(16))
const others = await derive(random(16))
const record = (kind = 1, size = 256) => ({ id: id(), kind, blob: new Uint8Array(size) })
const route = '/v1/sync'

function setup(options) {
  const handle = handler(options)
  return async (path, body, method = 'POST', signer = keys, ip) => {
    const authorization = signer.book ? await sign(signer, method, path, body, options?.now?.()) : signer
    return handle(new Request('http://localhost' + path, { method, headers: { authorization }, body }), ip)
  }
}

async function round(send, records = [], since = 0n) {
  const res = await send(route, api.push(since, records))
  assert.equal(res.status, 200)
  return api.parseResponse(await res.bytes(), since)
}

test('lost response, duplicate in request, conflicts and paginated cursor', async () => {
  const send = setup({ records: 2 })
  const a = record(), b = record(), c = record(), d = record()
  await round(send, [a, a])
  assert.deepEqual((await round(send, [a,b])).acks, [1n,2n])
  await round(send, [c])
  const page = await round(send,[d])
  assert.equal(page.more, true)
  assert.deepEqual(page.records.map(r => r.seq), [1n,2n])
  const next = await round(send, [], page.records.at(-1).seq)
  assert.deepEqual(next.records.map(r => r.seq), [3n,4n])
  assert.equal(next.more, false)
  assert.equal((await send(route,api.push(5))).status,409)
  a.blob[0] = 3
  assert.equal((await send(route, api.push(0,[record(),a]))).status,422)
  assert.equal((await round(send)).head,4n)
})

test('concurrent loopback pushes have one total order', async t => {
  const { server, url } = await listen({}, 0, handler())
  t.after(() => { server.close(); server.closeAllConnections() })
  const send = async (path,body) => fetch(url + path, { method:'POST',
    headers:{ authorization:await sign(keys,'POST',path,body) }, body })
  const a = record(), b = record()
  const results = await Promise.all([round(send,[a]),round(send,[b]),round(send,[a])])
  const all = await round(send)
  assert.deepEqual(all.records.map(r => r.seq), [1n,2n])
  for (const [i, r] of results.entries()) {
    assert.equal(all.records[Number(r.acks[0])-1].id, i === 1 ? b.id : a.id)
    assert.ok(r.records.every(x => x.seq !== r.acks[0]))
  }
})

test('only token hash and opaque data reach storage, books isolated', async () => {
  const store = new MemoryStore()
  const send = setup({store})
  const body = api.push(0)
  const good = await sign(keys,'POST',route,body)
  for (const authorization of ['', 'Basic foo', good+'=', await sign(keys,'POST',route), await sign(keys,'DELETE',route,body)]) {
    const res = await send(route,body,'POST',authorization)
    assert.equal(res.status,401)
    assert.equal(res.headers.get('Zonu-Time'),null)
  }
  assert.equal(store.books.size,0)
  const a = record()
  await round(send,[a])
  assert.deepEqual([...store.books.keys()], [keys.book])
  assert.deepEqual(store.load(keys.book), {
    epoch:store.load(keys.book).epoch, head:1n, floor:0n,
    ids:new Map([[a.id,{seq:1n,digest:await hash(a.blob)}]]), log:[{...a, seq:1n}], used:312
  })
  const other = await send(route,api.push(0),'POST',others)
  assert.equal(api.parseResponse(await other.bytes(),0n).head,0n)
})

test('a request is only good for a while, and the refusal says what time it is', async () => {
  let time = 1000000000000
  const send = setup({now:()=>time})
  const header = await sign(keys,'POST',route,api.push(0),time)
  for (const [seconds,status] of [[-301,401],[-300,200],[300,200],[301,401]]) {
    time = 1000000000000 + seconds * 1000
    const res = await send(route,api.push(0),'POST',header)
    assert.equal(res.status,status)
    assert.equal(res.headers.get('Zonu-Time'),status === 401 ? String(time/1000) : null)
  }
})

test('a first chunk at an unknown book creates a fresh epoch and rejects a stale commit', async () => {
  const send = setup({})
  const path = '/v1/snapshots/'+id()+'/'
  assert.equal((await send(path+0,api.upload(record(2)),'PUT')).status,204)
  assert.equal((await send(path+'commit',api.commit(1,1,id()))).status,412)
  assert.notEqual((await round(send)).epoch,api.NONE)
})

test('a reply with a positive head requires a nonzero epoch', () => {
  const reply = api.response({epoch:api.NONE,head:1n,acks:[1n],records:[],more:false,floor:0n})
  assert.throws(()=>api.parseResponse(reply,0n),RangeError)
})

test('file restart, incomplete and superseded snapshots, receipts, delete', async t => {
  const dir = mkdtempSync(join(tmpdir(),'zonu-sync-'))
  t.after(() => rmSync(dir,{recursive:true,force:true}))
  let time = 1000000000000
  const restart = () => setup({store:new FileStore(dir), now:()=>time})
  let send = restart()
  const a = record(), b = record()
  const {epoch} = await round(send,[a,b])
  assert.deepEqual(readdirSync(dir),[keys.book])
  assert.ok(!readFileSync(join(dir,keys.book),'utf8').includes(keys.publicKey))
  const path = '/v1/snapshots/'+id()+'/'
  const chunk = api.upload(record(2))
  const commit = () => send(path+'commit',api.commit(1,2,epoch))
  assert.equal((await send(path+0,chunk,'PUT')).status,204)
  assert.equal((await send(path+0,undefined,'GET')).status,404)
  assert.equal((await commit()).status,409)
  assert.equal((await round(send)).records.length,2)
  assert.equal((await send(path+1,api.upload(record(2)),'PUT')).status,204)
  assert.equal((await send(path+'commit',api.commit(3,2,epoch))).status,409)
  assert.equal((await commit()).status,204)
  send = restart()
  assert.equal((await commit()).status,204)
  assert.deepEqual(await (await send(path+0,undefined,'GET')).bytes(),chunk)
  const stale = await round(send,[record()])
  assert.equal(stale.snapshot.count,2)
  assert.deepEqual(stale.acks,[])
  const replay = await round(send,[a],1n)
  assert.deepEqual(replay.acks,[1n])
  assert.deepEqual(replay.records,[{...b,seq:2n}])
  const newer = '/v1/snapshots/'+id()+'/'
  await send(newer+0,api.upload(record(2)),'PUT')
  assert.equal((await send(newer+'commit',api.commit(2,1,epoch,stale.snapshot.id))).status,204)
  assert.equal((await send(path+0,undefined,'GET')).status,404)
  assert.equal((await send('/v1/book',undefined,'DELETE')).status,204)
  assert.deepEqual(new FileStore(dir).load(keys.book),{deleted:true})
  send = restart()
  time += 1000 * 86400000
  for (const [path,method,body] of [[route,'POST',api.push(0,[record()])],
    ['/v1/events','GET'], [newer+0,'GET'],[newer+0,'PUT',chunk],
    [newer+'commit','POST',api.commit(2,1,epoch,stale.snapshot.id)], ['/v1/book','DELETE']]) {
    const res = await send(path,body,method)
    assert.equal(res.status,410)
    assert.equal(hex(await res.bytes()),keys.book)
  }

})

test('reject malformed bodies, over-limit counts, sizes and quota atomically', async () => {
  const send = setup({quota:550})
  for (const data of [api.push(0,[record(2)]), api.push(0,[record(1,257)]),
    api.push(0,Array.from({length:257},()=>record())), Uint8Array.of(0,0,0)]) {
    assert.equal((await send(route,data)).status,400)
  }
  for (const data of [new Uint8Array(1048577),api.push(0,[record(1,262145)])])
    assert.equal((await send(route,data)).status,413)
  assert.equal((await send(route,api.push(0,[record(),record()]))).status,507)
  assert.equal((await round(send)).head,0n)
  const {epoch} = await round(send,[record()])
  const path = '/v1/snapshots/'+id()+'/'
  for (const n of [0,1]) assert.equal((await send(path+n,api.upload(record(2)),'PUT')).status,204)
  assert.equal((await send(path+2,api.upload(record(2)),'PUT')).status,413)
  assert.equal((await send(path+'commit',api.commit(1,2,epoch))).status,507)
  assert.equal((await round(send)).records.length,1)
})

test('IP and book buckets refill independently', async () => {
  for (const bucket of ['ip','book']) {
    let time = 0
    const send = setup({[bucket]:[1,0.5],now:()=>time})
    await round(send)
    const res = await send(route,api.push(0),'POST',bucket === 'ip' ? others : keys,
      bucket === 'ip' ? undefined : '127.0.0.2')
    assert.equal(res.status,429)
    assert.equal(res.headers.get('Retry-After'),'2')
    time += 2000
    await round(send)
  }
})

test('1 MiB pull limit includes response framing and permits progress', async () => {
  const send = setup({})
  for (let n=0; n<4; n++) await round(send,[record(1,262144)],BigInt(n))
  const res = await send(route,api.push(0))
  const bytes = await res.bytes()
  assert.equal(bytes.length,786532)
  assert.ok(bytes.length <= api.MAX_BYTES)
  const page = api.parseResponse(bytes,0n)
  assert.equal(page.more,true)
  assert.deepEqual(page.records.map(r=>r.seq),[1n,2n,3n])
  const last = await round(send,[],3n)
  assert.deepEqual(last.records.map(r=>r.seq),[4n])
  assert.equal(last.more,false)
})

test('independent staging, expiry and receipt lifetime start at the right transitions', async () => {
  let time = 0
  const day = 86400000
  const store = new MemoryStore()
  const send = setup({store,now:()=>time,quota:650})
  const a = record()
  const {epoch} = await round(send,[a])
  time += 31 * day
  assert.deepEqual((await round(send,[a])).acks,[1n])
  const expired = '/v1/snapshots/'+id()+'/'
  const good = '/v1/snapshots/'+id()+'/'
  const blob = api.upload(record(2))
  assert.equal((await send(expired+0,blob,'PUT')).status,204)
  time += day-1
  assert.equal((await send(expired+0,blob,'PUT')).status,204)
  assert.equal((await send(good+0,api.upload(record(2)),'PUT')).status,204)
  time++
  assert.equal((await send(expired+'commit',api.commit(1,1,epoch))).status,409)
  assert.equal((await send(good+'commit',api.commit(1,1,epoch))).status,204)
  assert.equal(store.load(keys.book).used,328)
  time += 30*day - 1
  assert.deepEqual((await round(send,[a],1n)).acks,[1n])
  time++
  assert.deepEqual((await round(send,[a],1n)).acks,[2n])
  assert.equal(store.load(keys.book).used,584)
})

test('a stale competing publisher cannot replace an uninspected snapshot', async () => {
  for (const first of [1,2]) {
    const send = setup({})
    const {epoch} = await round(send,[record(),record()])
    const paths = [null,'/v1/snapshots/'+id()+'/', '/v1/snapshots/'+id()+'/']
    const commit = n => send(paths[n]+'commit',api.commit(n,1,epoch))
    for (const n of [2,1]) assert.equal((await send(paths[n]+0,api.upload(record(2)),'PUT')).status,204)
    assert.equal((await commit(first)).status,204)
    assert.equal((await commit(3-first)).status,412)
    assert.equal((await round(send)).floor,BigInt(first))
    assert.equal((await send(paths[3-first]+0,undefined,'GET')).status,404)
    assert.equal((await send(paths[first]+0,undefined,'GET')).status,200)
  }
})

test('delete before the first push prevents later creation', async () => {
  const store = new MemoryStore()
  const send = setup({store})
  assert.equal((await send('/v1/book',undefined,'DELETE')).status,204)
  assert.equal((await send(route,api.push(0,[record()]))).status,410)
})

test('byte conflicts survive snapshot replacement', async () => {
  const send = setup({})
  const a = record(), conflict = {...a,blob:a.blob.with(14,1)}
  const {epoch} = await round(send,[a])
  for (const n of [0,1,2]) {
    if (n) {
      const path = '/v1/snapshots/'+id()+'/'
      await send(path+0,api.upload(record(2)),'PUT')
      const previous = (await round(send,[],1n)).snapshot?.id
      assert.equal((await send(path+'commit',api.commit(1,1,epoch,previous))).status,204)
    }
    const res = await send(route,api.push(1,[conflict]))
    assert.equal(res.status,422)
    assert.deepEqual((await round(send,[a],1n)).acks,[1n])
  }
})
