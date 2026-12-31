// Run only on a scratch deployment. This writes a full synthetic book,
// then deletes it. The server keeps the usual permanent deletion mark.
import assert from 'node:assert/strict'
import { setTimeout as pause } from 'node:timers/promises'
import * as api from '../js/api.mjs'
import { Client } from '../js/client.mjs'
import { id, random } from '../js/wire.mjs'
import { defaults } from '../server/handler.mjs'

const target = URL.parse(process.argv[3])
if (process.argv.length !== 4 || process.argv[2] !== '--scratch' || !target ||
    target.href !== target.origin + '/' ||
    !(target.protocol === 'https:' || (target.protocol === 'http:' && target.hostname === '127.0.0.1'))) {
  console.error('Usage: node sync/bench/snapshot.mjs --scratch https://SCRATCH-SYNC-HOST')
  process.exit(2)
}

const client = await Client.create(target.origin, random(16))
const stop = new AbortController()
process.once('SIGINT', () => stop.abort())
const change = () => ({ id: id(), kind: 1, blob: random(256) })
const count = Math.floor(defaults.quota / (256 + 56))
const parts = api.MAX_CHUNKS
const snapshot = id()
const path = 'snapshots/' + snapshot + '/'

async function request(route, method, body, label) {
  // Time only the commit request, excluding any pause for a rate limit.
  const send = async () => {
    const timeout = AbortSignal.timeout(30000)
    const signal = method === 'DELETE' ? timeout : AbortSignal.any([stop.signal, timeout])
    const start = performance.now()
    try {
      return await client.request(route, method, body, signal)
    } finally {
      if (label) console.log('%s HTTP time: %d ms', label, Math.round(performance.now() - start))
    }
  }
  try { return await send() } catch (err) {
    if (err.status !== 429 || !err.retryAfter) throw err
    if (label) console.log('Rate limited, repeating that measurement')
    await pause(err.retryAfter)
    return send()
  }
}
async function push(since, records) {
  const res = await request('sync?since=' + since, 'POST', api.push(records))
  return api.parseResponse(await res.bytes(), BigInt(since))
}

assert.equal((await push(0, [])).epoch, api.NONE)
try {
  console.log('Filling a scratch book with %d changes', count)
  let first, epoch, last
  for (let since = 0; since < count; since += api.MAX_RECORDS) {
    const records = Array.from({ length: Math.min(api.MAX_RECORDS, count - since) }, change)
    first ??= records[0]
    const page = await push(since, records)
    epoch ??= page.epoch
    assert.equal(page.epoch, epoch)
    assert.equal(page.head, BigInt(since + records.length))
  }
  await assert.rejects(push(count, [change()]), { status: 507 })
  console.log('Staging %d parts', parts)
  for (let i = 0; i < parts; i++) {
    last = api.upload({ id: id(), kind: 2, blob: random(8192) })
    assert.equal((await request(path + i, 'PUT', last)).status, 204)
  }
  const commit = api.commit(count, parts, epoch)
  for (const label of ['Full commit', 'Identical retry'])
    assert.equal((await request(path + 'commit', 'POST', commit, label)).status, 204)
  const page = await push(count, [first])
  assert.equal(page.head, BigInt(count))
  assert.equal(page.floor, page.head)
  assert.deepEqual(page.snapshot, { id: snapshot, count: parts })
  assert.deepEqual(page.acks, [1n])
  assert.deepEqual(await (await request(path + (parts - 1), 'GET')).bytes(), last)
  console.log('Verified the floor, receipt and last part')
} finally {
  // A commit that timed out can still hold the book's lock. Try again, and
  // never let a failed deletion hide what went wrong before it.
  for (let left = 3; left; left--) {
    try {
      // 410 means an earlier try got through and only its reply was lost.
      await request('book', 'DELETE').catch(err => { if (err.status !== 410) throw err })
      console.log('Deleted the scratch book')
      break
    } catch (err) {
      console.error('Deleting the scratch book failed: %s', err.message)
      if (left > 1) await pause(5000)
      else {
        console.error('It may still be there. Clear the scratch store by hand.')
        process.exitCode = 1
      }
    }
  }
}
