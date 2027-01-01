// The stream hints that a pull may find work. Connection and periodic pulls
// also close gaps left by lost notifications or server restores.
function pause(ms, signal) {
  return new Promise(resolve => {
    const timer = setTimeout(done, ms)
    function done() {
      clearTimeout(timer)
      signal.removeEventListener('abort', done)
      resolve()
    }
    signal.addEventListener('abort', done, { once:true })
    if (signal.aborted) done()
  })
}

export async function watch(client, signal, { heartbeat = 15000, poll = 900000, retry = 1000 } = {}) {
  let delay = retry
  while (!signal.aborted) {
    const connection = new AbortController()
    const active = AbortSignal.any([signal, connection.signal])
    let timeout, interval, failure
    function reset() {
      clearTimeout(timeout)
      timeout = setTimeout(() => connection.abort(), 2 * heartbeat)
    }
    async function connected() {
      await client.sync()
      delay = retry
      interval = setInterval(() => {
        client.sync().catch(err => {
          failure = err
          connection.abort()
        })
      }, poll)
    }
    reset()
    try {
      for await (const head of client.events(active, connected, reset)) {
        if (head > client.cursor) {
          await client.sync()
          // The event may have raced a round that had already read its head.
          if (head > client.cursor) await client.sync()
        }
      }
    } catch (err) {
      if (!active.aborted) failure = err
    } finally {
      clearTimeout(timeout)
      clearInterval(interval)
      connection.abort()
    }
    if (signal.aborted) return
    if (failure && !failure.retry && !(failure instanceof TypeError)) throw failure
    await pause(Math.max(failure?.retryAfter ?? 0, delay), signal)
    delay = Math.min(delay * 2, 30000)
  }
}
