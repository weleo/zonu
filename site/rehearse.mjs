// Answers as Vercel would, on this Mac only, from what `vercel build` made of vercel.json: site/rehearse.sh starts it.
//   node site/rehearse.mjs PORT HOST=FOLDER...
// Knows only those kinds of rules that Zonu's two files have, and stops at any other instead of guessing.
import { createServer } from 'node:http'
import { existsSync, readFileSync, statSync } from 'node:fs'
import { extname, join } from 'node:path'

const TYPES = {
  '.html': 'text/html; charset=utf-8', '.xml': 'application/xml', '.txt': 'text/plain; charset=utf-8', '.json': 'application/json; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.webp': 'image/webp', '.mp4': 'video/mp4', '.jpg': 'image/jpeg', '.png': 'image/png',
  '.svg': 'image/svg+xml', '.ico': 'image/vnd.microsoft.icon', '.woff2': 'font/woff2', '.m4a': 'audio/mp4', '.webmanifest': 'application/manifest+json; charset=utf-8',
}
const KNOWN = ['src', 'headers', 'status', 'continue', 'has', 'missing', 'handle', 'dest']

const [port, ...pairs] = process.argv.slice(2)
const sites = pairs.map(pair => {
  const [host, folder] = pair.split('=')
  const { routes = [] } = JSON.parse(readFileSync(join(folder, '.vercel/output/config.json')))
  for (const route of routes) for (const key of Object.keys(route)) if (!KNOWN.includes(key)) throw new Error(`${folder}: this can't rehearse "${key}"`)
  const lost = routes.findIndex(route => route.handle)
  if (lost >= 0 && routes[lost].handle !== 'error') throw new Error(`${folder}: this can't rehearse "${routes[lost].handle}"`)
  return { host: new RegExp(`^(?:${host})$`), files: join(folder, '.vercel/output/static'), rules: routes.slice(0, lost < 0 ? undefined : lost), errors: lost < 0 ? [] : routes.slice(lost + 1) }
})

function fits({ type, key, value }, host, query) {
  const has = type === 'host' ? host : type === 'query' ? query.get(key) : undefined
  if (type !== 'host' && type !== 'query') throw new Error(`this can't rehearse a rule about a ${type}`)
  return has != null && (value === undefined || new RegExp(`^(?:${value})$`).test(has))
}

createServer((request, response) => {
  const host = request.headers.host.replace(/:\d+$/, '')
  const site = sites.find(site => site.host.test(host))
  if (!site) return response.writeHead(421).end()
  const { pathname: path, searchParams: query, search } = new URL(request.url, 'http://x')
  const headers = {}
  for (const rule of site.rules) {
    const found = new RegExp(rule.src).exec(path)
    if (!found || !(rule.has ?? []).every(one => fits(one, host, query)) || (rule.missing ?? []).some(one => fits(one, host, query))) continue
    const own = Object.fromEntries(Object.entries(rule.headers ?? {}).map(([key, value]) => [key, value.replace(/\$(\d)/g, (_, n) => found[n] ?? '')]))
    if (rule.status) {
      // Vercel hands the query on.
      if (own.Location) own.Location += search
      return response.writeHead(rule.status, { ...headers, ...own }).end()
    }
    Object.assign(headers, own)
    if (!rule.continue) break
  }
  const at = [path, `${path}/index.html`].map(name => join(site.files, decodeURIComponent(name))).find(name => existsSync(name) && statSync(name).isFile())
  const lost = at ? undefined : site.errors.find(rule => new RegExp(rule.src).test(path) && existsSync(join(site.files, rule.dest)))
  const file = at ?? (lost && join(site.files, lost.dest))
  const body = file ? readFileSync(file) : Buffer.from('The page could not be found\n')
  response.writeHead(at ? 200 : lost?.status ?? 404, {
    'Content-Type': file ? TYPES[extname(file)] ?? 'application/octet-stream' : 'text/plain; charset=utf-8',
    'Cache-Control': 'public, max-age=0, must-revalidate', ...headers, 'Content-Length': body.length,
  })
  response.end(request.method === 'HEAD' ? undefined : body)
}).listen(Number(port), '127.0.0.1')
