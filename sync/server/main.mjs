import { createServer } from 'node:http'
import { once } from 'node:events'
import { Readable } from 'node:stream'
import { handler } from './handler.mjs'
import { FileStore } from './store.mjs'

export async function listen(options = {}, port = 0) {
  const handle = handler(options)
  const server = createServer(async (req, res) => {
    const abort = new AbortController()
    res.on('close', () => abort.abort())
    try {
      const init = { headers: req.headers, method: req.method, signal: abort.signal }
      if (req.method !== 'GET' && req.method !== 'HEAD') {
        init.body = req.iterator({ destroyOnReturn: false })
        init.duplex = 'half'
      }
      const request = new Request('http://127.0.0.1' + req.url, init)
      const response = await handle(request, req.socket.remoteAddress)
      req.resume()
      if (res.destroyed) {
        await response.body?.cancel()
        return
      }
      res.writeHead(response.status, Object.fromEntries(response.headers))
      if (!response.body) return res.end()
      res.flushHeaders()
      Readable.fromWeb(response.body).on('error', () => res.destroy()).pipe(res)
    } catch {
      if (!res.headersSent) res.writeHead(500)
      res.end()
    }
  })
  server.listen(port, '127.0.0.1')
  await once(server, 'listening')
  return { server, url: 'http://127.0.0.1:' + server.address().port }
}

if (import.meta.main) {
  const store = process.argv[2] ? new FileStore(process.argv[2]) : undefined
  const { url } = await listen({ store }, 8787)
  console.log(url)
}
