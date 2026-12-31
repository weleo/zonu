import { isIP } from 'node:net'
import { createHash } from 'node:crypto'
import { handler } from '../server/handler.mjs'
import { Neon } from '../server/neon.mjs'
import { Redis } from '../server/redis.mjs'

const unavailable = () => new Response(null, { status: 503, headers: { 'Cache-Control': 'no-store' } })

// Same per-request hook as @vercel/functions. Never cache an invocation's
// context on the shared instance or look it up from a subscription callback.
function waitUntil(promise) {
  globalThis[Symbol.for('@vercel/request-context')]?.get?.()?.waitUntil?.(promise)
}

// Whoever has one IPv6 address has at least the other 2^64 in its /64 too.
// So count them as one, or they would get around every limit per address.
function network(ip) {
  if (isIP(ip) === 4) return ip
  const full = new URL('http://[' + ip + ']').hostname.slice(1, -1)
  if (full.startsWith('::ffff:')) return full // IPv4 inside IPv6
  const [groups, end] = full.split('::').map(x => x ? x.split(':') : [])
  if (end) groups.push(...Array(8 - groups.length - end.length).fill('0'), ...end)
  return groups.slice(0, 4).join(':')
}

// One instance serves many requests. Only the Redis subscription
// is held open, and only while this instance has listeners.
export function hosted(env, fetch = globalThis.fetch, options = {}) {
  const { DATABASE_URL, UPSTASH_REDIS_REST_URL: url, UPSTASH_REDIS_REST_TOKEN: token,
    ZONU_CLOSE_SIGNUPS: closed = '0' } = env
  if (!['0', '1'].includes(closed)) throw new Error('Invalid admission setting')
  const handle = handler({
    creates: [5, 1/60], deletes: [5, 1/60], streams: { book: 8, ip: 32 }, duration: 780000,
    closed: closed === '1', waitUntil, ...options,
    store: new Neon(DATABASE_URL, fetch), redis: new Redis({ url, token, fetch, now: options.now })
  })
  return request => {
    // Only behind Vercel's own proxy. Never trust a client-supplied XFF list.
    const ip = request.headers.get('x-vercel-forwarded-for')
    if (!ip || !isIP(ip)) return unavailable()
    return handle(request, createHash('sha256').update(network(ip)).digest('hex'))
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
