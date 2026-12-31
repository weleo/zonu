import { utf8 } from '../js/wire.mjs'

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

export async function events(bus, name, ip, since, readHead, signal, limits) {
  const { heartbeat, duration, streams } = limits
  const started = performance.now()
  let release, unsubscribe, timer, end, controller, stopped = false
  let latest = since, sent = since
  function send() {
    if (latest > sent && controller?.desiredSize > 0) {
      sent = latest
      controller.enqueue(utf8('data: ' + sent + '\n\n'))
    }
  }
  function stop() {
    clearInterval(timer)
    clearTimeout(end)
    signal.removeEventListener('abort', close)
    unsubscribe?.()
    unsubscribe = undefined
    const done = release
    release = undefined
    return done?.().catch(() => {}) // A crashed instance's lease expires too.
  }
  function close() {
    stopped = true
    controller?.close()
    controller = undefined
    return stop()
  }
  try {
    if (bus.acquire) {
      release = await bus.acquire([['book:' + name, streams.book], ['ip:' + ip, streams.ip]], duration + 20000)
      if (!release) throw new Response(null, { status: 429, headers: { 'Retry-After': '15' } })
    }
    unsubscribe = await bus.subscribe(name, head => {
      if (head === null) return close()
      if (head > latest) latest = head
      send()
    })
    const { head } = await readHead()
    if (since > head) throw new Response(null, { status: 409 })
    if (head > latest) latest = head
    const stream = new ReadableStream({
      start(c) {
        controller = c
        if (stopped || signal.aborted) return close()
        signal.addEventListener('abort', close, { once: true })
        timer = setInterval(() => {
          if (c.desiredSize > 0) c.enqueue(utf8(': ping\n\n'))
        }, heartbeat)
        if (duration) end = setTimeout(close, duration - (performance.now() - started))
        send()
        if (c.desiredSize > 0) c.enqueue(utf8(': open\n\n'))
      },
      pull: send,
      cancel() { controller = undefined; return stop() }
    })
    return new Response(stream, { headers: { 'Content-Type': 'text/event-stream' } })
  } catch (err) {
    await stop()
    throw err
  }
}
