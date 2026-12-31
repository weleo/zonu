import { isIP } from 'node:net'
import { createHash } from 'node:crypto'
import { handler } from '../server/handler.mjs'
import { Neon } from '../server/neon.mjs'
import { Redis } from '../server/redis.mjs'

const unavailable = () => new Response(null, { status: 503, headers: { 'Cache-Control': 'no-store' } })

// One instance serves many requests. Neither a database connection nor the
// subscription survives by correctness requirement. Only reuse when warm.
export function hosted(env, fetch = globalThis.fetch, options = {}) {
  const { DATABASE_URL, UPSTASH_REDIS_REST_URL: url, UPSTASH_REDIS_REST_TOKEN: token,
    ZONU_CLOSE_SIGNUPS: closed = '0' } = env
  if (!['0', '1'].includes(closed)) throw new Error('Invalid admission setting')
  const handle = handler({
    creates: [5, 1/60], deletes: [5, 1/60], streams: { book: 8, ip: 32 }, duration: 780000,
    closed: closed === '1', ...options,
    store: new Neon(DATABASE_URL, fetch), redis: new Redis({ url, token, fetch, now: options.now })
  })
  return request => {
    // Only behind Vercel's own proxy. Never trust a client-supplied XFF list.
    const ip = request.headers.get('x-vercel-forwarded-for')
    if (!ip || !isIP(ip)) return unavailable()
    const address = isIP(ip) === 6 ? new URL('http://[' + ip + ']').hostname : ip
    return handle(request, createHash('sha256').update(address).digest('hex'))
  }
}

let serve
export default {
  async fetch(request) {
    try {
      serve ??= hosted(process.env)
      return await serve(request)
    } catch {
      return unavailable()
    }
  }
}
