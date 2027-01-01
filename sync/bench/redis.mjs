// The Redis scripts and messages on a real Upstash store, next to the local double.
// UPSTASH_REDIS_REST_URL=… UPSTASH_REDIS_REST_TOKEN=… node sync/bench/redis.mjs --scratch
// It uses random names, and every key it makes expires by itself within a minute.
import assert from 'node:assert/strict'
import { setTimeout as pause } from 'node:timers/promises'
import { Redis } from '../server/redis.mjs'
import { FakeRedis } from '../server/testing/redis.mjs'
import { hex, random } from '../js/wire.mjs'

const { UPSTASH_REDIS_REST_URL: url, UPSTASH_REDIS_REST_TOKEN: token } = process.env
// A sync host or the website must never receive the store's bearer token.
const endpoint = URL.parse(url)
if (process.argv.length !== 3 || process.argv[2] !== '--scratch' || !token ||
    endpoint?.protocol !== 'https:' || !endpoint.hostname.endsWith('.upstash.io') ||
    endpoint.port || endpoint.href !== endpoint.origin + '/') {
  console.error('Usage: UPSTASH_REDIS_REST_URL=… UPSTASH_REDIS_REST_TOKEN=… node sync/bench/redis.mjs --scratch')
  process.exit(2)
}

async function trial(instance) {
  const results = {}
  const name = () => hex(random(32))

  let time = Date.now()
  const now = () => time
  const a = instance(now), b = instance(now)
  const ip = 'ip:' + name(), book = 'book:' + name(), other = 'book:' + name()
  const limits = key => [[ip, 3, 0.5], [key, 2, 1]]
  results.limits = []
  for (const key of [book, book, book, other]) results.limits.push(await a.limit(limits(key)))
  time += 2000
  results.limits.push(await b.limit(limits(other)), await b.limit(limits(other)))
  const crowd = [['ip:' + name(), 10, 0.5]]
  results.crowd = (await Promise.all(Array.from({ length: 30 }, (_, i) => (i % 2 ? a : b).limit(crowd)))).sort()

  const c = instance(), d = instance()
  const places = [[book, 8], [ip, 32]]
  const all = await Promise.all(Array.from({ length: 12 }, (_, i) => (i % 2 ? c : d).acquire(places, 20000)))
  const held = all.filter(Boolean)
  results.places = held.length
  await held[0].release()
  results.releasedCannotRenew = await held[0].renew()
  results.freed = !!await c.acquire(places, 20000)
  results.full = await d.acquire(places, 20000)
  await Promise.all(held.map(x => x.release()))

  const single = [[other, 1], ['ip:' + name(), 1]]
  const lease = await c.acquire(single, 3000)
  await pause(2000)
  results.renewed = await lease.renew()
  await pause(2000) // Past the first expiry, within the second.
  results.stillHeld = await d.acquire(single, 3000)
  await pause(2000)
  results.expiredCannotRenew = await lease.renew()
  const next = await d.acquire(single, 3000)
  await lease.release()
  results.lateReleaseIsHarmless = await c.acquire(single, 3000)
  await next.release()

  // The old stream of a listener is told to end, and counts until it has.
  const book2 = name(), named = [['book:' + book2, 3], ['ip:' + name(), 3]], listener = hex(random(16))
  const told = []
  const quiet = await c.subscribe(book2, id => told.push(id))
  const before = await c.acquire(named, 20000, listener)
  const neighbour = await d.acquire(named, 20000)
  const after = await d.acquire(named, 20000, listener)
  results.displaced = [!!before, !!neighbour, !!after]
  results.renewable = [await before.renew(), await neighbour.renew(), await after.renew()]
  results.stillCounts = await c.acquire(named, 20000)
  await pause(1000)
  results.told = told.map(id => id === before.id)
  await before.release()
  const third = await c.acquire(named, 20000)
  results.freedByItsEnd = !!third
  const waiting = d.acquire(named, 20000, listener) // Full, so this waits for the old one.
  await pause(300)
  await after.release()
  const last = await waiting
  results.waited = [!!last, await after.renew(), told.includes(after.id)]
  quiet()
  await Promise.all([neighbour, third, last].map(x => x.release()))

  const [x, y] = [name(), name()], heard = { cx: [], dx: [], cy: [] }
  const hear = key => head => heard[key].push(String(head))
  const off = await Promise.all([c.subscribe(x, hear('cx')), d.subscribe(x, hear('dx')), c.subscribe(y, hear('cy'))])
  const heads = [1n, 2n, (1n << 64n) - 1n, null]
  for (const head of heads) await d.publish(x, head)
  await pause(1000)
  off[0]()
  await c.publish(x, 3n)
  await c.publish(y, 4n)
  await pause(1000)
  off[1]()
  off[2]()
  await pause(200)
  await c.publish(x, 5n)
  await pause(500)
  results.heard = heard
  return results
}

const fake = new FakeRedis()
const [real, double] = await Promise.all([
  trial(now => new Redis({ url, token, now })),
  trial(now => new Redis({ url: 'https://redis.invalid', token: 'fake', now, fetch: fake.fetch.bind(fake) }))
])
console.log(real)
assert.deepEqual(real, double)
console.log('Upstash and the local double agree')
process.exit()
