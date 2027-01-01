// In-memory Upstash REST double. Interpret the three EVAL calls by their
// contract, without running Lua. Charge EVAL and each inner Redis command.
export class FakeRedis {
  calls = []
  billed = 0
  subscribers = new Set()
  leases = new Map()
  buckets = new Map()
  latest = new Map()

  constructor(now = Date.now) { this.now = now }

  async fetch(url, { method, headers, signal, body }) {
    signal.throwIfAborted()
    const h = new Headers(headers)
    if (h.get('authorization') !== 'Bearer fake') return new Response(null, { status: 401 })
    if (method !== 'POST') return new Response(null, { status: 405 })
    if (url === 'https://redis.invalid/subscribe/zonu-v1' && h.get('accept') === 'text/event-stream') {
      this.calls.push('SUBSCRIBE')
      this.billed++
      const subscribers = this.subscribers
      let send
      const stream = new ReadableStream({
        start(controller) {
          send = text => {
            const bytes = new TextEncoder().encode('data: ' + text + '\r\n\r\n')
            controller.enqueue(bytes.slice(0, 10))
            controller.enqueue(bytes.slice(10))
          }
          subscribers.add(send)
          signal.addEventListener('abort', () => {
            if (subscribers.delete(send)) controller.close()
          }, { once: true })
          send('subscribe,zonu-v1,1')
        },
        cancel() { subscribers.delete(send) }
      })
      return new Response(stream, { headers: { 'Content-Type': 'text/event-stream' } })
    }
    if (new URL(url).href !== 'https://redis.invalid/' || h.get('content-type') !== 'application/json')
      return new Response(null, { status: 400 })
    const [command, value, n, ...params] = JSON.parse(body)
    this.calls.push(command)
    this.billed++
    if (command === 'PUBLISH' && value === 'zonu-v1') {
      return Response.json({ result: this.publish(n) })
    }
    if (command === 'EVAL') {
      const keys = params.slice(0, +n), args = params.slice(+n)
      if (value.includes("'ZADD'")) return Response.json({ result: this.lease(keys, args) })
      if (value.includes("'GET'")) return Response.json({ result: this.limit(keys, args) })
      if (value.includes("'ZREM'")) {
        for (const key of keys) for (const end of ['', ':old']) this.leases.get(key)?.delete(args[0] + end)
        this.billed += keys.length
        return Response.json({ result: 1 })
      }
    }
    return Response.json({ error: 'ERR unsupported command' }, { status: 400 })
  }

  limit(keys, [time, ...limits]) {
    for (const [i, key] of keys.entries()) {
      this.billed++
      const capacity = +limits[2*i], rate = +limits[2*i+1]
      const prev = this.buckets.get(key)
      const left = prev && prev.expires > this.now()
        ? Math.min(capacity, prev.left + (+time - prev.time) * rate / 1000) : capacity
      if (left < 1) return Math.ceil((1 - left) / rate)
      this.billed++
      this.buckets.set(key, {
        time: +time, left: left - 1, expires: this.now() + Math.ceil((capacity - left + 1) * 1000 / rate)
      })
    }
    return 0
  }

  publish(text) {
    for (const send of this.subscribers) send('message,zonu-v1,' + text)
    return this.subscribers.size
  }

  lease(keys, [ttl, id, again, ...capacities]) {
    const latest = again && keys.pop()
    this.billed++
    const time = this.now()
    const sets = keys.map(key => {
      if (!this.leases.has(key)) this.leases.set(key, new Map())
      return this.leases.get(key)
    })
    if (!again) {
      for (const leases of sets) {
        this.billed++
        if (!(leases.get(id) > time)) return 0
      }
    } else {
      this.billed++
      if (again === '0') this.latest.set(latest, id)
      else if (this.latest.get(latest) !== id) return 0
      for (const leases of sets) {
        this.billed++
        for (const [name, expires] of leases) if (expires <= time) leases.delete(name)
      }
      this.billed++
      let full = 0
      for (const member of [...sets[0].keys()].filter(x => x.startsWith(id.slice(0, 33)))) {
        full = 2
        if (again === '1') continue
        const old = member.slice(0, id.length)
        this.billed++
        this.publish(keys[0].slice(-64) + ':' + old)
        for (const leases of sets) {
          this.billed++
          const expires = leases.get(old)
          if (!expires) continue
          this.billed += 2
          leases.delete(old)
          leases.set(old + ':old', expires)
        }
      }
      for (const [i, leases] of sets.entries()) {
        this.billed++
        if (leases.size >= +capacities[i]) return full
      }
    }
    for (const leases of sets) {
      this.billed += 2
      leases.set(id, time + +ttl)
    }
    return 1
  }
}
