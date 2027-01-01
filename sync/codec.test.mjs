import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'
import { random, id, utf8 } from './js/wire.mjs'
import { derive, format, parse, seal, open, pad, unpad, MAX_BODY } from './js/crypto.mjs'
import { sign, verify } from './js/auth.mjs'
import numbers from './vectors/id.json' with { type: 'json' }
import { between, tick } from './js/state.mjs'

test('regenerate and decode every vector', () => {
  execFileSync(process.execPath, [fileURLToPath(new URL('generate.mjs', import.meta.url)), '--check'])
})

test('Sync ID check catches every single substitution and transposition', () => {
  let power = 1
  for (let k = 1; k <= 4092; k++) {
    power = power * 32 % 4093
    assert.equal(power === 1, k === 4092)
  }
  for (const { formatted } of numbers.valid) {
    const chars = [...formatted.replaceAll(' ', '')]
    for (const [i, a] of chars.entries()) {
      for (const b of '0123456789ABCDEFGHJKMNPQRSTVWXYZ') {
        if (a !== b) assert.throws(() => parse(chars.with(i, b).join('')), { reason: 'check' })
      }
      for (let j = i + 1; j < chars.length; j++) {
        if (a !== chars[j]) assert.throws(() => parse(chars.with(i, chars[j]).with(j, a).join('')), { reason: 'check' })
      }
    }
  }
})

test('Sync ID round trip', () => {
  assert.equal(parse(format()).length, 16)
  for (let i = 0; i < 50; i++) {
    const secret = random(16)
    assert.deepEqual(parse(format(secret)), secret)
  }
})

test('a failed generator gives no Sync ID', t => {
  t.mock.method(crypto, 'getRandomValues', () => { throw new Error('no randomness') })
  assert.throws(() => format(), /no randomness/)
})

test('all bucket boundaries and maximum body', () => {
  for (let size = 256; size <= 262144; size += Math.min(size, 65536)) {
    const last = size - (size <= 16384 ? 36 : 37)
    const bytes = new Uint8Array(last)
    assert.equal(pad(bytes).length + 33, size)
    assert.deepEqual(unpad(pad(bytes)), bytes)
    if (last < MAX_BODY) assert.ok(pad(new Uint8Array(last + 1)).length + 33 > size)
  }
  assert.throws(() => pad(new Uint8Array(MAX_BODY + 1)))
})

test('authenticate header, record, ciphertext and tag', async () => {
  const key = await derive(random(16))
  const record = id()
  const data = random(80)
  const blob = await seal(key, 1, record, data)
  assert.deepEqual(await open(key, 1, record, blob), data)
  for (const at of [0, 1, 4, 5, 17, blob.length - 1]) {
    const bad = blob.slice()
    bad[at] ^= 1
    await assert.rejects(open(key, 1, record, bad))
  }
  await assert.rejects(open(key, 2, record, blob))
  await assert.rejects(open(key, 1, id(), blob))
  await assert.rejects(open(await derive(random(16)), 1, record, blob))
  await assert.rejects(open({ ...key, book: 'ab'.repeat(32) }, 1, record, blob))
})

test('a signature holds for one method, path, time and body of one key', async () => {
  const keys = await derive(random(16))
  const header = await sign(keys, 'POST', '/v1/sync', utf8('a'), 5000)
  assert.equal((await verify(header, 'POST', '/v1/sync')).book, keys.book)
  assert.equal(await verify(header, 'DELETE', '/v1/sync'), undefined)
  assert.equal(await verify(header, 'POST', '/v1/book'), undefined)
  const parts = header.slice(5).split('.')
  const other = (await sign(await derive(random(16)), 'POST', '/v1/sync', utf8('b'), 6000)).slice(5).split('.')
  for (const i of parts.keys()) assert.equal(await verify('Zonu ' + parts.with(i, other[i]).join('.'), 'POST', '/v1/sync'), undefined)
  for (const bad of [null, '', header + '=', header.replace('Zonu', 'Bearer'), header.replace('.5.', '.05.')])
    assert.equal(await verify(bad, 'POST', '/v1/sync'), undefined)
  for (const key of [keys.signer, keys.key]) assert.equal(key.extractable, false)
  // Well formed even by an absurd clock, so that the server can answer with the time.
  for (const [now, time] of [[-1e15, 0], [1e18, 999999999999]])
    assert.equal((await verify(await sign(keys, 'GET', '/v1/events', undefined, now), 'GET', '/v1/events')).time, time)
})

test('counter carry and dense byte order', () => {
  assert.equal(tick(65535n, 0), 65536n)
  let lo = '80ff'
  let hi = '81'
  for (let n = 0; n < 200; n++) {
    const mid = between(lo, hi)
    assert.ok(lo < mid && mid < hi)
    if (n % 2) lo = mid
    else hi = mid
  }
})

test('open ends stay compact and tied siblings have no room', () => {
  assert.equal(between('80','80'),null)
  let first = null, last = null
  for (let i = 0; i < 10000; i++) {
    const before = between(null,first)
    const after = between(last,null)
    assert.ok(!i || (before < first && after > last))
    assert.ok(before.length <= 10 && after.length <= 10)
    first = before
    last = after
  }
  assert.equal(between('ffffffff',null),'ffffffff0000000180')
  assert.equal(between(null,'0000000001'),'0000000000ffffff80')
})
