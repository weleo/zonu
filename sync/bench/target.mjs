// Which server a trial may run against. It writes and deletes books, and must never reach another site by a slip.
const own = ['sync.zo.nu']
function website(hostname) {
  const host = hostname.replace(/\.+$/, '')
  // Include Vercel's project and deployment aliases. The sync project is zonu-sync.
  return host === 'zo.nu' || host === 'www.zo.nu' ||
    (/^zonu(?:-[^.]+)?\.vercel\.app$/.test(host) && !/^zonu-sync[.-]/.test(host))
}

// Gives the origin and the other arguments, or undefined if the address isn't allowed.
// Any other scratch host has to be named twice: --scratch https://HOST --allow-host HOST
export function scratch(args, loopback = false) {
  const rest = args.slice()
  const take = name => {
    const at = rest.indexOf(name)
    return at < 0 ? undefined : rest.splice(at, 2)[1] ?? ''
  }
  const url = URL.parse(take('--scratch')), allowed = take('--allow-host')
  if (!url || url.href !== url.origin + '/') return
  const local = loopback && url.protocol === 'http:' && url.hostname === '127.0.0.1'
  const remote = url.protocol === 'https:' && !url.port && !website(url.hostname) &&
    (own.includes(url.hostname) || url.hostname === allowed)
  if (local || remote) return { origin: url.origin, rest }
}
