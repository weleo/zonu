// Checks on a deployed sync server that the local doubles can't answer. Scratch data only.
// node sync/bench/live.mjs --scratch https://sync.zo.nu slots|hold|edits|refusals [seconds or edits]
// Each check stands alone, so they can run at the same time. Time edits without the others.
import assert from 'node:assert/strict'
import { setTimeout as pause } from 'node:timers/promises'
import { Client } from '../js/client.mjs'
import { sign } from '../js/auth.mjs'
import * as api from '../js/api.mjs'
import { hex, id, random, utf8 } from '../js/wire.mjs'
import { scratch } from './target.mjs'

const target = scratch(process.argv.slice(2))
const [check, amount] = target?.rest ?? []
const checks = { slots, hold, edits, refusals }
if (!Object.hasOwn(checks, check ?? '')) {
  console.error('Usage: node sync/bench/live.mjs --scratch https://sync.zo.nu slots|hold|edits|refusals [N]\n' +
    'Another scratch host also needs --allow-host HOST.')
  process.exit(2)
}
const say = (...args) => console.log(check + ':', ...args)
const ms = n => Math.round(n) + ' ms'
const since = start => performance.now() - start
const secret = random(16)
// Each device has a name of its own, and sends it with every request, whatever its client does.
function device(key = secret) {
  const name = id()
  const transport = (url, init) => fetch(url, { ...init, headers: { ...init.headers, 'Zonu-Listener': name } })
  return Client.create(target.origin, key, { transport })
}

// One listener that has its place and has heard the server.
async function listen(client) {
  const stop = new AbortController()
  const res = await client.request('events', 'GET', undefined, AbortSignal.any([stop.signal, AbortSignal.timeout(30000)]))
  const reader = res.body.getReader()
  assert.equal((await reader.read()).done, false)
  return { close() { reader.read().catch(() => {}); stop.abort() } }
}
// How long until each of these devices has a place. Leases last 45 s, so anything much faster was released.
async function room(devices, most = 15000) {
  const start = performance.now(), open = []
  while (open.length < devices.length) {
    try { open.push(await listen(devices[open.length])) } catch (err) {
      if (err.status !== 429 || since(start) > most) throw err
      await pause(200)
    }
  }
  return { open, took: since(start) }
}
const devices = (n, key) => Promise.all(Array.from({ length: n }, () => device(key)))

async function removed(client) {
  for (let left = 3; ; left--) {
    try { await client.request('book', 'DELETE'); break } catch (err) {
      if (err.status === 410) break
      if (left === 1) throw err
      await pause(3000)
    }
  }
  await assert.rejects(client.request('sync', 'POST', api.push(0)), { status: 410 })
  say('deleted the book')
}

// Nothing is pushed, so there is no book to delete.
async function slots() {
  const all = await devices(9), eight = all.slice(0, 8), ninth = all[8]
  const start = performance.now()
  let count = 0
  for (; count < 20; count++) (await listen(ninth)).close()
  say(count, 'reconnects one after another, none refused')
  let { open } = await room(eight)
  for (let round = 1; round <= 2; round++) {
    open.forEach(s => s.close())
    const next = await room(eight)
    say('8 closed at once, 8 new ones in place after', ms(next.took))
    open = next.open
  }
  count += 24
  assert.ok(since(start) < 45000, 'leases could have expired, so this proves nothing')
  say(count, 'connections in', ms(since(start)))

  const refused = await listen(ninth).then(() => assert.fail('a ninth listener got in'), err => err)
  assert.equal(refused.status, 429)
  assert.equal(refused.retryAfter, 15000)
  const apart = await listen(await device(random(16)))
  say('a ninth at the same time got 429, another book did not')
  apart.close()
  open.pop().close()
  const last = await room([ninth])
  say('after one left the ninth got in after', ms(last.took))
  for (const s of [...open, ...last.open]) s.close()

  // Vercel doesn't always tell the Function about a device that left before the answer. Its next
  // connection has to take the place over. Bursts make that likely, so leave 3 times 16 at once.
  const [unlucky, ...others] = await devices(8, random(16))
  let left = 0
  for (let round = 0; round < 3; round++) {
    await Promise.all(Array.from({ length: 16 }, async (_, i) => {
      try {
        const res = await unlucky.request('events', 'GET', undefined, AbortSignal.timeout(80 + i * 20))
        await res.body.cancel()
      } catch (err) { if (!err.status) left++ }
    }))
    await pause(1000)
  }
  const again = await room([unlucky, ...others])
  say(left, 'of 48 left before the answer, then that device and 7 more had places after', ms(again.took))
  again.open.forEach(s => s.close())
}

// Renewals are 30 s apart. 200 s covers six.
async function hold() {
  const seconds = Number(amount ?? 200)
  const a = await device(), b = await device()
  const todo = id()
  const write = n => a.edit(3, todo, [{ number: 5, wire: 0, value: String(n) }])
  try {
    await write(0)
    const stop = new AbortController()
    let pings = 0
    const news = b.events(stop.signal, undefined, () => pings++)
    assert.equal((await news.next()).value, 1n)
    let ended = false
    const next = news.next()
    next.then(r => ended = r.done, () => ended = true)
    const start = performance.now()
    while (since(start) < seconds * 1000) {
      await pause(1000)
      assert.ok(!ended, 'the stream ended after ' + ms(since(start)))
    }
    say('open for', Math.round(since(start) / 1000), 's,', pings, 'signs of life')
    const [ninth, ...more] = await devices(8)
    const { open } = await room(more, 0)
    await assert.rejects(listen(ninth), { status: 429 })
    open.forEach(s => s.close())
    say('it still has its place: 7 more fit, an eighth got 429')
    const sent = performance.now()
    await write(1)
    const event = await Promise.race([next, pause(10000)])
    assert.equal(event?.value, 2n)
    say('the change arrived', ms(since(sent)), 'after the edit')
    await b.sync()
    assert.equal(b.state.get(3 + todo).fields.get(5).value, '1')
    const closed = news.next()
    await removed(a)
    assert.equal((await Promise.race([closed, pause(10000)]))?.done, true)
    say('deleting the book ended the stream')
    stop.abort()
  } catch (err) {
    await removed(a).catch(e => console.error('The book may still be there:', e.message))
    throw err
  }
}

async function edits() {
  const count = Number(amount ?? 50)
  const a = await device(), b = await device()
  const todo = id()
  const write = n => a.edit(3, todo, [{ number: 4, wire: 2, value: hex(utf8('Tea ' + n)) }])
  const times = { 'push acknowledged': [], 'wake-up arrived': [], 'edit on the other device': [] }
  const note = (name, start) => times[name].push(since(start))
  const stop = new AbortController()
  try {
    await write(0)
    const news = b.events(stop.signal)
    await news.next()
    await b.sync()
    for (let i = 1; i <= count; i++) {
      const start = performance.now()
      const pushed = write(i).then(() => note('push acknowledged', start))
      const event = await Promise.race([news.next(), pause(10000)])
      assert.ok(event?.value, 'no wake-up for edit ' + i)
      note('wake-up arrived', start)
      await b.sync()
      assert.equal(b.state.get(3 + todo).fields.get(4).value, hex(utf8('Tea ' + i)))
      note('edit on the other device', start)
      await pushed
      await pause(100 + Math.random() * 200)
    }
    for (const [name, list] of Object.entries(times)) {
      list.sort((x, y) => x - y)
      const at = p => ms(list[Math.ceil(p * list.length) - 1])
      say(name + ':', 'median', at(.5), 'p95', at(.95), 'min', at(.01), 'max', at(1), '(' + list.length + ')')
    }
  } finally {
    stop.abort()
    await removed(a)
  }
}

async function refusals() {
  const client = await device()
  const { keys } = client
  const expected = new Set(['age', 'cache-control', 'connection', 'content-length', 'content-type', 'date', 'retry-after',
    'content-encoding', 'server', 'strict-transport-security', 'transfer-encoding', 'x-vercel-cache', 'x-vercel-id', 'zonu-time'])
  const seen = new Set()
  async function ask(label, method, path, status, { headers, body, time = false } = {}) {
    const res = await fetch(target.origin + path, { method, headers, body, redirect: 'manual' })
    const text = await res.bytes()
    assert.equal(res.status, status, label)
    // Vercel's own refusals carry a page, a cookie or an error header. Ours are empty.
    if (status >= 400) assert.equal(text.length, 0, label)
    assert.equal(res.headers.get('cache-control'), 'no-store', label)
    assert.equal(res.headers.has('zonu-time'), time, label)
    for (const name of res.headers.keys()) {
      seen.add(name)
      assert.ok(expected.has(name), label + ' sent ' + name)
    }
    say(status, label)
  }
  const push = api.push(0), commit = '/v1/snapshots/' + id()
  for (const [method, path, body] of [['GET', '/v1/events'], ['POST', '/v1/sync', push], ['DELETE', '/v1/book'],
    ['PUT', commit + '/0', push], ['GET', commit + '/0'], ['POST', commit + '/commit', push]])
    await ask('unsigned ' + method + ' ' + path.replace(/[0-9a-f]{32}/, 'ID'), method, path, 401, { body })
  await ask('unknown address', 'GET', '/v1/nothing', 404)
  await ask('made-up address of the device', 'GET', '/v1/events', 401, { headers: { 'x-vercel-forwarded-for': 'nonsense' } })
  const signed = async (method, path, body, at) => ({ Authorization: await sign(keys, method, path, body, at) })
  await ask('signed for another path', 'DELETE', '/v1/book', 401, { headers: await signed('POST', '/v1/sync', push) })
  await ask('signed for another body', 'POST', '/v1/sync', 401, { headers: await signed('POST', '/v1/sync'), body: push })
  await ask('signed an hour ago', 'POST', '/v1/sync', 401,
    { headers: await signed('POST', '/v1/sync', push, Date.now() - 3600000), body: push, time: true })
  await ask('signed properly', 'POST', '/v1/sync', 200, { headers: await signed('POST', '/v1/sync', push), body: push })
  say('headers seen:', [...seen].sort().join(', '))
}

await checks[check]()
say('passed')
process.exit()
