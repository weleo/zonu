import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'
import { random, id } from './js/wire.mjs'
import { aes, aad, damm, format, parse, seal, open, pad, unpad, MAX_BODY } from './js/crypto.mjs'
import { between, tick } from './js/state.mjs'

test('regenerate and decode every vector', () => {
  execFileSync(process.execPath, [fileURLToPath(new URL('generate.mjs', import.meta.url)), '--check'])
})

test('Damm check and leading zeros', () => {
  assert.equal(damm('572'), '4')
  for (let i = 0; i < 50; i++) {
    const secret = random(16)
    assert.deepEqual(parse(format(secret)), secret)
  }
})

test('all bucket boundaries and maximum body', () => {
  for (let size = 256; size <= 262144; size += Math.min(size, 65536)) {
    const last = size - (size <= 16384 ? 33 : 34)
    const bytes = new Uint8Array(last)
    assert.equal(pad(bytes).length + 30, size)
    assert.deepEqual(unpad(pad(bytes)), bytes)
    if (last < MAX_BODY) assert.ok(pad(new Uint8Array(last + 1)).length + 30 > size)
  }
  assert.throws(() => pad(new Uint8Array(MAX_BODY + 1)))
})

test('authenticate header, record, ciphertext and tag', async () => {
  const key = await aes(random(32))
  const record = id()
  const data = random(80)
  const blob = await seal(key, 1, record, data)
  assert.deepEqual(await open(key, 1, record, blob), data)
  for (const at of [0, 1, 2, 14, blob.length - 1]) {
    const bad = blob.slice()
    bad[at] ^= 1
    await assert.rejects(open(key, 1, record, bad))
  }
  await assert.rejects(open(key, 2, record, blob))
  await assert.rejects(open(key, 1, id(), blob))
  await assert.rejects(open(await aes(random(32)), 1, record, blob))
  await assert.rejects(crypto.subtle.decrypt({
    name: 'AES-GCM', iv: blob.slice(2, 14), additionalData: aad(1, record, 1)
  }, key, blob.slice(14)))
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
