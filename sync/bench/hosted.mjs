// node sync/bench/hosted.mjs. All HTTP backends are in memory.
// Count actual client HTTP/1.1 bytes, both ways, excluding TCP/IP and TLS.
import assert from 'node:assert/strict'
import { Client } from '../js/client.mjs'
import { digest } from '../js/state.mjs'
import { derive } from '../js/crypto.mjs'
import { sign } from '../js/auth.mjs'
import { random, id } from '../js/wire.mjs'
import { listen } from '../server/main.mjs'
import { backend } from '../server/testing/hosted.mjs'

async function trial(hosted) {
  const options = { book: [1000,100], ip: [1000,200] }
  const db = backend(options)
  const instance = db.instance()
  const handle = (req,ip) => {
    req.headers.set('x-vercel-forwarded-for',ip)
    return instance(req)
  }
  const { server, url } = await listen(options, 0, hosted ? handle : undefined)
  const sockets = new Set()
  let count = 0
  server.on('request', () => count++)
  server.on('connection', socket => sockets.add(socket))
  const bytes = () => [...sockets].reduce((n,s) => n+s.bytesRead+s.bytesWritten, 0)
  const stop = new AbortController()
  try {
    const secret = random(16), item = id()
    const a = await Client.create(url,secret), b = await Client.create(url,secret)
    const edit = n => a.edit(3,item,[{number:5,wire:0,value:String(n%2)}])
    await edit(0)
    await b.sync()
    const ready = Promise.withResolvers()
    const stream = b.events(stop.signal, ready.resolve)
    let next = stream.next()
    await ready.promise
    // It begins with the head as it is.
    await next
    next = stream.next()
    await b.sync()
    const before = bytes(), start = count, commands = db.redis.billed, rest = db.redis.calls.length
    db.calls.length = 0
    const edits = 100
    for (let i=1; i<=edits; i++) {
      await edit(i)
      assert.equal((await next).value, a.cursor)
      await b.sync()
      next = stream.next()
    }
    assert.equal(await digest(a.state),await digest(b.state))
    assert.equal(count-start, edits*2)
    const cost = {
      edits, sockets:sockets.size, requests:(count-start)/edits, bytes:(bytes()-before)/edits,
      sql:db.calls.length/edits, sqlJSON:db.calls.reduce((n,c) => n+c.in+c.out,0)/edits,
      rest:(db.redis.calls.length-rest)/edits, commands:(db.redis.billed-commands)/edits
    }
    console.log(hosted ? 'Function' : 'Local',cost)
    stop.abort()
    await next.catch(err => assert.equal(err.name, 'AbortError'))
  } finally {
    stop.abort()
    server.close()
    server.closeAllConnections()
  }
}

async function load() {
  const db = backend()
  const instances = Array.from({length:4}, () => db.instance())
  const start = performance.now()
  const streams = await Promise.all(Array.from({length:1000}, async (_,i) => {
    const response = await instances[i%4](new Request('https://sync.invalid/v1/events', {
      headers: { authorization: await sign(await derive(random(16)), 'GET', '/v1/events'),
        'x-vercel-forwarded-for': '192.0.2.' + (1+Math.floor(i/10)) }
    }))
    assert.equal(response.status,200)
    return response.body
  }))
  assert.equal(db.redis.subscribers.size,4)
  assert.equal(db.store.books.size,0)
  assert.equal(db.calls.length,streams.length)
  const peak = db.redis.subscribers.size
  await Promise.all(streams.map(s => s.cancel()))
  assert.equal(db.redis.subscribers.size,0)
  for (const group of db.redis.leases.values()) assert.equal(group.size,0)
  console.log('Function idle streams', { streams:streams.length, upstream:peak, sql:db.calls.length,
    redis:db.redis.calls.length, commands:db.redis.billed, openAndCloseMs:Math.round(performance.now()-start) })
}

await trial(false)
await trial(true)
await load()
