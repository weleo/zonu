import test from 'node:test'
import assert from 'node:assert/strict'
import { setImmediate } from 'node:timers/promises'
import { Redis } from './redis.mjs'
import { FakeRedis } from './testing/redis.mjs'

const options = { url: 'https://redis.invalid', token: 'fake' }
const book = 'b'.repeat(64), other = 'a'.repeat(64)

function setup() {
  let time = Date.now()
  const now = () => time
  const backend = new FakeRedis(now)
  const instance = () => new Redis({ ...options, now, fetch: backend.fetch.bind(backend) })
  return { backend, a: instance(), b: instance(), advance: ms => time += ms }
}

test('one IP cannot open unlimited book buckets on different instances', async () => {
  const { a, b, backend, advance } = setup()
  const limits = name => [['ip', 2, 0.5], [name, 10, 1]]
  assert.equal(await a.limit(limits(book)), 0)
  assert.equal(await b.limit(limits(book)), 0)
  assert.equal(await a.limit(limits(other)), 2)
  assert.equal(backend.buckets.size, 2)
  advance(1000)
  assert.equal(await b.limit(limits(other)), 1)
  advance(1000)
  assert.equal(await b.limit(limits(other)), 0)
})

test('renew only a live lease in both sets, never a replacement or a released lease', async () => {
  const { a, b, advance } = setup()
  const limits = [[book, 1], ['ip', 1]]
  const [first, refused] = await Promise.all([a.acquire(limits, 1000), b.acquire(limits, 1000)])
  assert.equal(refused, null)
  advance(600)
  assert.equal(await first.renew(), true)
  advance(400)
  assert.equal(await b.acquire([[book, 1], ['ip2', 1]], 1000), null)
  assert.equal(await b.acquire([[other, 1], ['ip', 1]], 1000), null)
  const independent = await b.acquire([[other, 1], ['ip2', 1]], 1000)
  await independent.release()
  assert.equal(await independent.renew(), false)
  advance(600)
  assert.equal(await first.renew(), false)
  const newer = await b.acquire(limits, 1000)
  await first.release()
  assert.equal(await a.acquire(limits, 1000), null)
  await newer.release()
  await (await a.acquire(limits, 1000)).release()
})

test('the same listener name in another book cannot take over an IP place', async () => {
  const { a, b } = setup()
  const listener = '1'.repeat(32)
  const places = name => [[name, 1], ['ip', 1]]
  const first = await a.acquire(places(book), 45000, listener)
  assert.equal(await b.acquire(places(other), 45000, listener), null)
  assert.equal(await first.renew(), true)
  await first.release()
  const next = await b.acquire(places(other), 45000, listener)
  assert.equal(await next.renew(), true)
  await next.release()
})

test('shared subscriptions demultiplex split data across instances until last cancellation', async () => {
  const { a, b, backend } = setup()
  const x = [], y = [], z = []
  const [offX, offY, offZ] = await Promise.all([
    a.subscribe(book, head => x.push(head)), a.subscribe(other, head => y.push(head)),
    b.subscribe(book, head => z.push(head))
  ])
  assert.equal(backend.subscribers.size, 2)
  const head = (1n << 64n) - 1n
  await b.publish(book, head)
  await b.publish(book, null)
  await setImmediate()
  assert.deepEqual(x, [head, null])
  assert.deepEqual(z, x)
  assert.deepEqual(y, [])
  offX()
  offZ()
  assert.equal(backend.subscribers.size, 1)
  await b.publish(other, 3n)
  await setImmediate()
  assert.deepEqual(y, [3n])
  offY()
  assert.equal(backend.subscribers.size, 0)
})

test('wait for subscribe acknowledgement and close all streams on disconnect', async () => {
  let upstream
  const fetch = async () => new Response(new ReadableStream({
    start(c) { upstream = c }
  }), { headers: { 'Content-Type': 'text/event-stream' } })
  const instance = new Redis({ ...options, fetch })
  const received = []
  const open = instance.subscribe(book, value => received.push(value)).then(() => received.push('ready'))
  await setImmediate()
  assert.deepEqual(received, [])
  upstream.enqueue(new TextEncoder().encode('data: subscribe,zonu-v1,1\n\n'))
  await open
  upstream.error(new Error('lost connection'))
  await setImmediate()
  assert.deepEqual(received, ['ready', null])
  const failed = instance.subscribe(book, () => {})
  upstream.close()
  await assert.rejects(failed, /subscription failed/)
})

test('Redis errors never grant access or follow redirects', async () => {
  for (const response of [
    () => new Response(null, { status: 503 }),
    () => Response.json({ error: 'ERR' }),
    () => Response.json({ result: null })
  ]) {
    const instance = new Redis({ ...options, fetch: async (_, init) => {
      assert.equal(init.redirect, 'error')
      return response()
    } })
    await assert.rejects(instance.limit([[book, 1, 1]]), /Redis/)
    await assert.rejects(instance.acquire([[book, 1]], 1000), /Redis/)
    await assert.rejects(instance.subscribe(book, () => {}), /Redis/)
  }
})

test('a displaced lease cannot renew, still counts, and a release removes only its own id', async () => {
  const { a, b, backend } = setup()
  const limits = [[book, 3], ['ip', 3]], mine = 'c'.repeat(32)
  const ids = () => [...backend.leases.values()].map(x => [...x.keys()].sort())
  const old = await a.acquire(limits, 45000, mine), other = await b.acquire(limits, 45000)
  const next = await b.acquire(limits, 45000, mine)
  assert.deepEqual([await old.renew(), await other.renew(), await next.renew()], [false, true, true])
  const all = [old.id + ':old', other.id, next.id].sort()
  assert.deepEqual(ids(), [all, all])
  assert.equal(await a.acquire(limits, 45000), null)
  await old.release()
  const left = [other.id, next.id].sort()
  assert.deepEqual(ids(), [left, left])
  await next.release()
  assert.deepEqual(ids(), [[other.id], [other.id]])
  await other.release()
})
