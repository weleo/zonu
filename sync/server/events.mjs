import { utf8 } from '../js/wire.mjs'

// Leave 15 seconds for a renewal. Each Redis request times out after 5.
const leaseMs = 45000, renewMs = 30000

export function localEvents() {
  const listeners = new Map()
  return {
    subscribe(name, send) {
      const group = listeners.get(name) ?? new Set()
      listeners.set(name, group)
      group.add(send)
      return () => {
        group.delete(send)
        if (!group.size) listeners.delete(name)
      }
    },
    publish(name, head) { listeners.get(name)?.forEach(send => send(head)) }
  }
}

export async function events(bus, name, ip, listener, since, readHead, signal, limits) {
  const { heartbeat, duration, streams, waitUntil } = limits
  const started = performance.now()
  const cleanup = Promise.withResolvers()
  let lease, renewal, unsubscribe, timer, end, controller, stopped = false
  let latest = since, sent = since
  function send() {
    if (latest > sent && controller?.desiredSize > 0) {
      sent = latest
      controller.enqueue(utf8('data: ' + sent + '\n\n'))
    }
  }
  async function renew() {
    try {
      if (await lease.renew()) {
        if (!stopped) renewal = setTimeout(renew, renewMs)
        return
      }
    } catch {}
    close() // A stream without both places must reconnect.
  }
  function close() {
    controller?.close()
    controller = undefined
    if (stopped) return cleanup.promise
    stopped = true
    clearTimeout(renewal)
    clearInterval(timer)
    clearTimeout(end)
    signal.removeEventListener('abort', close)
    unsubscribe?.()
    cleanup.resolve(lease?.release().catch(() => {})) // On failure the lease expires.
    return cleanup.promise
  }
  try {
    signal.throwIfAborted()
    if (bus.acquire) {
      // Register before reserving a place. Even an abort during acquisition
      // must keep the invocation alive until Redis answers the release.
      waitUntil?.(cleanup.promise)
      lease = await bus.acquire([['book:' + name, streams.book], ['ip:' + ip, streams.ip]], leaseMs, listener)
      if (!lease) throw new Response(null, { status: 429, headers: { 'Retry-After': '15' } })
      signal.throwIfAborted()
      renewal = setTimeout(renew, renewMs)
    }
    signal.addEventListener('abort', close, { once: true })
    unsubscribe = await bus.subscribe(name, head => {
      if (head === null) return close()
      if (head > latest) latest = head
      send()
    })
    if (stopped) {
      unsubscribe()
      throw new Response(null, { status: 503 })
    }
    const { head } = await readHead()
    if (since > head) throw new Response(null, { status: 409 })
    if (head > latest) latest = head
    const stream = new ReadableStream({
      start(c) {
        controller = c
        if (stopped) return close()
        timer = setInterval(() => {
          if (c.desiredSize > 0) c.enqueue(utf8(': ping\n\n'))
        }, heartbeat)
        if (duration) end = setTimeout(close, duration - (performance.now() - started))
        send()
        if (c.desiredSize > 0) c.enqueue(utf8(': open\n\n'))
      },
      pull: send,
      cancel() { controller = undefined; return close() }
    })
    return new Response(stream, { headers: { 'Content-Type': 'text/event-stream' } })
  } catch (err) {
    await close()
    throw err
  }
}
