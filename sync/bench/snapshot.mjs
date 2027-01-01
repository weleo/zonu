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
  const res = await request('sync', 'POST', api.push(since, records))
  return api.parseResponse(await res.bytes(), BigInt(since))
}

assert.equal((await push(0, [])).epoch, api.NONE)
try {
  console.log('Filling a scratch book with %d changes', count)
  const first = change()
  let last, sent = 0, head = 0n
  const { epoch } = await push(0, [first])
  sent++
  // 4 batches at a time. Each asks from the newest head it knows, so replies stay small.
  async function fill() {
    while (sent < count) {
      const records = Array.from({ length: Math.min(api.MAX_RECORDS, count - sent) }, change)
      sent += records.length
      const page = await push(head, records)
      assert.equal(page.epoch, epoch)
      if (page.head > head) head = page.head
    }
  }
  await Promise.all(Array.from({ length: 4 }, fill))
  assert.equal(head, BigInt(count))
  await assert.rejects(push(count, [change()]), { status: 507 })
  console.log('Staging %d parts', parts)
  // The first part starts the upload. The rest can go 8 at a time, and the commit still runs alone.
  let next = 0
  async function stage() {
    while (next < parts) {
      const i = next++
      const part = api.upload({ id: id(), kind: 2, blob: random(8192) })
      if (i === parts - 1) last = part
      const res = await request(path + i, 'PUT', part)
      assert.equal(res.status, 204)
      if (!i) return
    }
  }
  await stage()
  await Promise.all(Array.from({ length: 8 }, stage))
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
