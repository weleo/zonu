import test from 'node:test'
import assert from 'node:assert/strict'
import { setImmediate } from 'node:timers/promises'
import { backend } from './testing/hosted.mjs'
import { derive } from '../js/crypto.mjs'
import { sign } from '../js/auth.mjs'
import { id, random, hex } from '../js/wire.mjs'
import * as api from '../js/api.mjs'

const keys = await derive(random(16))
const stranger = () => derive(random(16))
const record = (size = 256, kind = 1) => ({ id: id(), kind, blob: new Uint8Array(size) })
const sync = '/sync', stream = '/events'
const listen = { path: stream, method: 'GET' }
async function send(handle, { path = sync, auth = keys, ip = '192.0.2.1',
  headers = {}, method = 'POST', body = method === 'POST' ? api.push(0) : undefined, signal } = {}) {
  const signed = body instanceof Uint8Array ? body : undefined
  const authorization = auth && await sign(auth, method, '/v1' + path, signed)
  return handle(new Request('https://sync.invalid/v1' + path, {
    method, body, duplex: 'half', signal,
    headers: { authorization, 'x-vercel-forwarded-for': ip, ...headers }
  }))
}
async function status(request, expected) {
  const response = await request
  assert.equal(response.status, expected)
  assert.equal(response.headers.get('cache-control'), 'no-store')
  if (expected >= 400) assert.equal(hex(await response.bytes()), expected === 410 ? keys.book : '')
  return response
}

test('only the hash of the public key reaches the providers', async () => {
  const db = backend()
  const sent = []
  const serve = db.instance((url, init) => {
    sent.push(JSON.stringify([url,init.headers,init.body]))
    return db.request(url, init)
  })
  await status(send(serve, { body: api.push(0,[record()]) }), 200)
  assert.ok(sent.every(x => !x.includes(keys.publicKey) && !x.includes('192.0.2.1')))
  assert.ok(db.calls.every(call => call.name === keys.book))
  assert.ok(sent.some(x => x.includes('book:' + keys.book)))
  await status(send(serve, { path: '/book', method: 'DELETE', headers: { authorization: await sign(keys, 'POST', '/v1/sync') } }), 401)
  await status(send(serve, { ip: '192.0.2.1, 192.0.2.2' }), 503)
  assert.equal(db.store.books.size, 1)
})

test('rotating numbers and spoofed XFF cannot bypass admission, deletion and address limits', async () => {
  const db = backend({ creates: [1, 1/60], deletes: [1, 1/60] })
  const a = db.instance(), b = db.instance()
  const write = { body: api.push(0,[record()]) }
  const spoof = { auth: await stranger(), headers: { 'x-forwarded-for': '192.0.2.2' } }
  await status(send(a, write), 200)
  await status(send(b, spoof), 200)
  await status(send(b, { ...write, ...spoof }), 429)
  const upload = { method: 'PUT', path: '/snapshots/' + id() + '/0', body: api.upload(record(256,2)) }
  const denied = await status(send(b, { ...upload, ...spoof }), 429)
  assert.equal(denied.headers.get('retry-after'), '60')
  await status(send(b, { body: api.push(0,[record()]) }), 200)
  assert.equal(db.store.books.size, 1)
  const del = { path: '/book', method: 'DELETE' }
  await status(send(a, { ...del, ...spoof }), 204)
  await status(send(b, { ...del, auth: await stranger() }), 429)
  assert.equal(db.store.books.size, 2)
  const closed = db.instance(undefined, { ZONU_CLOSE_SIGNUPS: '1' })
  await status(send(closed, { ...write, auth: await stranger() }), 503)
  await status(send(closed, write), 200)
  const strict = backend({ ip: [1, 1] }).instance()
  await status(send(strict, { ip: '2001:db8::1:2:3:4:5' }), 200)
  await status(send(strict, { ip: '2001:db8:0:1:ffff::1' }), 429)
  await status(send(strict, { ip: '2001:db8:0:2::1' }), 200)
  await status(send(strict, { auth: '' }), 401)
  await status(send(strict, spoof), 429)
})

test('a body is refused by the limit of its route before it is read', async () => {
  const db = backend(), serve = db.instance()
  const upload = '/snapshots/' + id() + '/'
  for (const [method, path, size] of [['PUT', upload + 0, 262165], ['POST', upload + 'commit', 45], ['DELETE', '/book', 1]]) {
    let read = 0
    const body = new ReadableStream({ pull(c) { read++; c.enqueue(new Uint8Array(size)) } }, { highWaterMark: 0 })
    await status(send(serve, { method, path, body }), 413)
    await status(send(serve, { method, path, body: new Uint8Array(size), headers: { 'content-length': String(size) } }), 413)
    assert.equal(read, 1)
  }
  assert.equal(db.calls.length, 0)
})

test('declared and streamed oversize requests stop before SQL, and a full page still progresses', async () => {
  const db = backend(), serve = db.instance()
  await status(send(serve, { headers: { 'content-length': '1048577' } }), 413)
  let reads = 0
  const body = new ReadableStream({ pull(c) { reads++; c.enqueue(new Uint8Array(65536)) } })
  await status(send(serve, { body }), 413)
  assert.ok(reads <= 18)
  assert.equal(db.calls.length, 0)
  const records = [262144,262144,262144,196608,32768,16384,8192,4096,2048,1024,512,256].map(n => record(n))
  const bytes = api.push(0,records)
  assert.ok(bytes.length > 1048500 && bytes.length <= api.MAX_BYTES)
  await status(send(serve, { body: bytes }), 200)
  const reply = await status(send(serve), 200)
  const page = api.parseResponse(await reply.bytes(), 0n)
  assert.ok(page.more)
  assert.equal(page.records.length, records.length-1)
  assert.ok(Math.max(...db.calls.flatMap(c => [c.in, c.out])) < 1450000)
  const path = '/snapshots/' + id() + '/'
  const chunk = api.upload(record(262144, 2))
  await status(send(serve, { method: 'PUT', path: path+0, body: chunk }), 204)
  await status(send(serve, { path: path+'commit', body: api.commit(page.head, 1, page.epoch) }), 204)
  const got = await status(send(serve, { path: path+0, method: 'GET' }), 200)
  assert.deepEqual(await got.bytes(), chunk)
})

test('deletion wins between admission check and first push', async () => {
  const db = backend(), other = db.instance()
  const serve = db.instance(async (url, init) => {
    const res = await db.request(url,init)
    if (url.endsWith('/sql') && db.calls.at(-1).status === 428)
      await status(send(other, { path: '/book', method: 'DELETE' }), 204)
    return res
  })
  await status(send(serve, { body: api.push(0,[record()]) }), 410)
  assert.deepEqual(db.store.load(keys.book), { deleted: true })
})

test('only a snapshot commit can take over 10 seconds, and a timed-out commit can be retried', async t => {
  t.mock.timers.enable({ apis: ['setTimeout'] })
  // Node's native AbortSignal.timeout uses an internal clock.
  t.mock.method(AbortSignal, 'timeout', ms => {
    const controller = new AbortController()
    setTimeout(() => controller.abort(), ms)
    return controller.signal
  })
  const db = backend()
  const serve = db.instance()
  const delayed = ms => db.instance(async (url, init) => {
    const response = await db.request(url, init)
    if (url.endsWith('/sql')) {
      t.mock.timers.tick(ms)
      init.signal.throwIfAborted()
    }
    return response
  })
  const change = record()
  const response = await status(send(serve, { body: api.push(0,[change]) }), 200)
  const { head, epoch } = api.parseResponse(await response.bytes(), 0n)
  await status(send(delayed(11000)), 503)
  const path = '/snapshots/' + id() + '/'
  await status(send(serve, { method: 'PUT', path: path+0, body: api.upload(record(256,2)) }), 204)
  const commit = { path: path+'commit', body: api.commit(head, 1, epoch) }
  await status(send(delayed(21000), commit), 503)
  await status(send(delayed(11000), commit), 204)
  const replay = await status(send(serve, { body: api.push(1,[change]) }), 200)
  const result = api.parseResponse(await replay.bytes(), 1n)
  assert.equal(result.floor, head)
  assert.deepEqual(result.acks, [1n])
})

test('lost SQL response, concurrent replay and lost wake-up leave one committed edit', async () => {
  const db = backend()
  const write = { body: api.push(0,[record()]) }
  const lost = db.instance(async (url, init) => {
    const res = await db.request(url,init)
    if (url.endsWith('/sql') && db.calls.at(-1).status === 200) throw new Error('lost')
    return res
  })
  await status(send(lost, write), 503)
  assert.ok(!db.redis.calls.includes('PUBLISH'))
  const replicas = Array.from({length:4}, () => db.instance())
  const replies = await Promise.all(Array.from({length:64}, (_,i) => send(replicas[i%4], write)))
  for (const reply of replies) assert.deepEqual(api.parseResponse(await reply.bytes(), 0n).acks, [1n])
  assert.ok(db.redis.calls.includes('PUBLISH'))
  const outage = db.instance((url,init) => init.body?.startsWith('["PUBLISH"')
    ? new Response(null,{status:500}) : db.request(url,init))
  await status(send(outage, { body: api.push(0,[record()]) }), 200)
  const reply = await send(replicas[0])
  assert.equal(api.parseResponse(await reply.bytes(), 0n).head, 2n)
  const down = db.instance(async () => new Response('private provider error', { status: 401 }))
  await status(send(down, write), 503)
})

test('subscribe before reading, retain newer hints during head read, release on abort and timeout',
  { timeout: 3000 }, async () => {
    const db = backend({ streams: { book: 1, ip: 1 } })
    const other = db.instance()
    const serve = db.instance(async (url, init) => {
      const res = await db.request(url,init)
      if (url.endsWith('/sql')) {
        assert.equal(db.redis.subscribers.size, 1)
        await status(send(other, { body: api.push(0,[record()]) }), 200)
        await setImmediate()
      }
      return res
    })
    const abort = new AbortController()
    const response = await status(send(serve, { ...listen, signal: abort.signal }), 200)
    const reader = response.body.getReader()
    assert.equal(new TextDecoder().decode((await reader.read()).value), 'data: 1\n\n')
    await status(send(other, { ...listen, ip: '192.0.2.2' }), 429)
    await status(send(other, { ...listen, auth: await stranger() }), 429)
    abort.abort()
    assert.ok((await reader.read()).done)
    assert.equal(db.redis.subscribers.size, 0)
    const short = backend({ duration: 10 })
    const timed = await status(send(short.instance(), listen), 200)
    assert.equal(await timed.text(), ': open\n\n')
    assert.equal(short.redis.subscribers.size, 0)
    for (const group of short.redis.leases.values()) assert.equal(group.size, 0)
  })

test('Vercel waits for release even on disconnect during acquisition', { timeout: 3000 }, async t => {
  const symbol = Symbol.for('@vercel/request-context')
  const original = globalThis[symbol]
  t.after(() => { if (original) globalThis[symbol] = original; else delete globalThis[symbol] })
  const db = backend()
  for (const disconnect of ['open', 'acquiring', 'lost reply']) {
    const abort = new AbortController()
    const gate = Promise.withResolvers(), releasing = Promise.withResolvers()
    const pending = []
    let registered, finished = false, releases = 0
    globalThis[symbol] = { get: () => ({ waitUntil(p) { pending.push(p.then(() => { finished = true })) } }) }
    const serve = db.instance(async (url, init) => {
      if (init.body?.includes("'ZADD'")) {
        registered = pending.length
        if (disconnect !== 'open') abort.abort()
        if (disconnect === 'lost reply') {
          await db.request(url, init)
          throw new Error('Lost the Redis reply after acquiring both places')
        }
      }
      if (init.body?.includes("'ZREM', key, ARGV[1]")) {
        releases++
        releasing.resolve()
        await gate.promise
      }
      return db.request(url, init)
    })
    const open = send(serve, { ...listen, signal: abort.signal })
    if (disconnect === 'open') {
      await status(open, 200)
      delete globalThis[symbol] // The abort callback no longer has the request context.
      abort.abort()
    }
    await releasing.promise
    await setImmediate()
    assert.equal(registered, 1)
    assert.equal(releases, 1)
    assert.equal(finished, false)
    gate.resolve()
    await Promise.all([open, ...pending])
    assert.equal(finished, true)
    assert.equal(db.redis.subscribers.size, 0)
    for (const group of db.redis.leases.values()) assert.equal(group.size, 0)
  }
})

test('a healthy stream renews both places and a lost lease closes it', async t => {
  t.mock.timers.enable({ apis: ['Date', 'setTimeout', 'setInterval'] })
  const db = backend({ streams: { book: 1, ip: 1 } })
  const active = await status(send(db.instance(), listen), 200)
  const other = db.instance()
  t.mock.timers.tick(30000)
  await setImmediate()
  t.mock.timers.tick(20000)
  await status(send(other, { ...listen, ip: '192.0.2.2' }), 429)
  await status(send(other, { ...listen, auth: await stranger() }), 429)
  for (const [key, leases] of db.redis.leases) if (key.includes(':ip:')) leases.clear()
  t.mock.timers.tick(10000)
  await setImmediate()
  assert.equal(db.redis.subscribers.size, 0)
  for (const group of db.redis.leases.values()) assert.equal(group.size, 0)
  assert.match(await active.text(), /: open/)
  await (await status(send(other, listen), 200)).body.cancel()
})

test('even eight failed releases leave room to reconnect after 45 seconds', async t => {
  t.mock.timers.enable({ apis: ['Date', 'setTimeout', 'setInterval'] })
  const db = backend()
  const down = db.instance((url, init) => init.body?.includes("'ZREM', key, ARGV[1]")
    ? new Response(null, { status: 503 }) : db.request(url, init))
  const other = db.instance()
  for (let i=0; i<8; i++) await (await status(send(down, listen), 200)).body.cancel()
  t.mock.timers.tick(44999)
  await status(send(other, listen), 429)
  t.mock.timers.tick(1)
  await (await status(send(other, listen), 200)).body.cancel()
  for (const group of db.redis.leases.values()) assert.equal(group.size, 0)
})

test('a device takes over the place it left behind, and nobody else does', async t => {
  t.mock.timers.enable({ apis: ['Date', 'setTimeout', 'setInterval'] })
  const db = backend({ streams: { book: 1, ip: 1 } })
  const as = listener => ({ ...listen, headers: { 'zonu-listener': listener } })
  const mine = 'a'.repeat(32)
  // Vercel never said that this one has gone.
  const left = await status(send(db.instance(), as(mine)), 200)
  for (const other of ['b'.repeat(32), 'a'.repeat(31), 'a'.repeat(33), ''])
    await status(send(db.instance(), as(other)), 429)
  const back = await status(send(db.instance(), as(mine)), 200)
  for (const group of db.redis.leases.values()) assert.equal(group.size, 1)
  t.mock.timers.tick(30000)
  await setImmediate()
  assert.match(await left.text(), /: open/) // It has ended.
  assert.equal(db.redis.subscribers.size, 1)
  for (const group of db.redis.leases.values()) assert.equal(group.size, 1)
  await back.body.cancel()
  for (const group of db.redis.leases.values()) assert.equal(group.size, 0)
})

test('giving up a takeover never lets a change reach nine listeners', { timeout: 5000 }, async t => {
  const db = backend()
  const as = i => ({ ...listen, headers: { 'zonu-listener': String(i).repeat(32) } })
  const readers = []
  t.after(() => Promise.all(readers.map(r => r.cancel())))
  async function open(i) {
    const response = await status(send(db.instance(), as(i)), 200)
    const reader = response.body.getReader()
    readers.push(reader)
    assert.equal((await reader.read()).done, false)
  }
  for (let i = 0; i < 8; i++) await open(i)
  await status(send(db.instance(), as(8)), 429)
  // The first device connects again on another instance and leaves as soon as Redis has given it the place.
  const stop = new AbortController()
  const again = db.instance(async (url, init) => {
    const response = await db.request(url, init)
    if (init.body?.includes("'ZADD'")) stop.abort()
    return response
  })
  await status(send(again, { ...as(0), signal: stop.signal }), 503)
  await open(8)
  await status(send(db.instance(), { body: api.push(0, [record()]) }), 200)
  const heard = await Promise.all(readers.map(async r => {
    const { done, value } = await r.read()
    return done ? 'ended' : new TextDecoder().decode(value)
  }))
  assert.deepEqual(heard, ['ended', ...Array(8).fill('data: 1\n\n')])
  for (const group of db.redis.leases.values()) assert.equal(group.size, 8)
})
