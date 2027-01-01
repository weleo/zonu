import assert from 'node:assert/strict'
import { hosted } from '../../api/index.mjs'
import { MemoryStore } from '../store.mjs'
import { local } from '../local.mjs'
import { FakeRedis } from './redis.mjs'

const env = {
  DATABASE_URL: 'postgresql://test:fake@ep-test.eu-central-1.aws.neon.tech/books',
  UPSTASH_REDIS_REST_URL: 'https://redis.invalid',
  UPSTASH_REDIS_REST_TOKEN: 'fake'
}

// The SQL proxy speaks raw text in array mode. Stand in for zonu.run with
// the reference transactions so tests can also inject restores and damage.
// This exercises the HTTP adapters, not a Postgres or Lua interpreter.
export function backend({ store = new MemoryStore(), now = Date.now, ...options } = {}) {
  const sql = local(store, now)
  const redis = new FakeRedis(now)
  const calls = []
  async function request(url, init) {
    const h = new Headers(init.headers)
    if (url.startsWith(env.UPSTASH_REDIS_REST_URL)) return redis.fetch(url, init)
    assert.equal(url, 'https://api.eu-central-1.aws.neon.tech/sql')
    assert.equal(init.method, 'POST')
    assert.equal(h.get('content-type'), 'application/json')
    assert.equal(h.get('neon-connection-string'), env.DATABASE_URL)
    assert.equal(h.get('neon-raw-text-output'), 'true')
    assert.equal(h.get('neon-array-mode'), 'true')
    assert.equal(h.get('authorization'), null)
    const { query, params } = JSON.parse(init.body)
    assert.equal(query, 'select zonu.run($1::text, $2::jsonb, $3::jsonb, $4::boolean)::text')
    const [name, json, config, admit] = params
    assert.match(name, /^[a-f0-9]{64}$/)
    assert.match(admit, /^(true|false)$/)
    const op = JSON.parse(json, (k,v) => {
      if (k === 'since' || k === 'covers') return BigInt(v)
      if (k === 'blob') return Uint8Array.fromBase64(v, { lastChunkHandling: 'strict' })
      return v
    })
    let result
    try {
      result = sql.execute(name, op, JSON.parse(config), admit === 'true')
    } catch (err) {
      if (!(err instanceof Response)) throw err
      result = { status: err.status }
    }
    const row = JSON.stringify(result, (k,v) => {
      if (typeof v === 'bigint') return v.toString()
      if (v instanceof Uint8Array) return v.toBase64()
      return v
    })
    const body = JSON.stringify({
      command: 'SELECT', rowCount: 1, rows: [[row]],
      fields: [{ name: 'run', dataTypeID: 25, format: 'text' }]
    })
    calls.push({ name, type: op.type, in: init.body.length, out: body.length, status: result.status })
    return new Response(body, { headers: { 'Content-Type': 'application/json' } })
  }
  function instance(fetch = request, extra = {}) {
    return hosted({ ...env, ...extra }, fetch, { now, ...options })
  }
  return { calls, store, redis, request, instance }
}

export function testHandler(options) {
  const handle = backend(options).instance()
  return (request, ip = '127.0.0.1') => {
    request.headers.set('x-vercel-forwarded-for', ip)
    return handle(request)
  }
}
