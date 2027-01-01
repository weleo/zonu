// The SQL-over-HTTP proxy takes the same connection string as Postgres.
// Raw text + array mode gives exactly one row with one JSON string.
const query = 'select zonu.run($1::text, $2::jsonb, $3::jsonb, $4::boolean)::text'
const statuses = new Set([200, 204, 404, 409, 410, 412, 413, 422, 428, 507])
// A commit can clear a full book. Allow for a cold primary and the book
// lock, leaving 5 s for Redis and 5 s for transport in the Mac's 30 s.
const commitTimeout = 20000

function encode(key, value) {
  if (typeof value === 'bigint') return String(value)
  if (key === 'blob') return value.toBase64()
  return value
}

function decode(key, value) {
  if (key === 'blob') return Uint8Array.fromBase64(value)
  if (['head', 'floor', 'seq'].includes(key)) return BigInt(value)
  if (key === 'acks') return value.map(BigInt)
  return value
}

export class Neon {
  constructor(connection, fetch = globalThis.fetch) {
    const url = new URL(connection)
    if (!['postgres:', 'postgresql:'].includes(url.protocol) || !url.username || !url.password ||
        !/^ep-[a-z0-9-]+\.[a-z0-9.-]+\.neon\.tech$/.test(url.hostname))
      throw new Error('Invalid database configuration')
    this.url = 'https://api.' + url.hostname.split('.').slice(1).join('.') + '/sql'
    this.fetch = fetch
    this.headers = {
      'Content-Type': 'application/json', 'Neon-Connection-String': connection,
      'Neon-Array-Mode': 'true', 'Neon-Raw-Text-Output': 'true'
    }
  }

  async execute(name, op, { quota, records, receiptMs, stagingMs }, create) {
    const params = [name, JSON.stringify(op, encode),
      JSON.stringify({ quota, records, receiptMs, stagingMs }), String(create)]
    const res = await this.fetch(this.url, {
      method: 'POST', headers: this.headers, body: JSON.stringify({ query, params }),
      redirect: 'error', signal: AbortSignal.timeout(op.type === 'commit' ? commitTimeout : 10000)
    })
    if (!res.ok) {
      await res.body?.cancel()
      throw new Error('Storage unavailable')
    }
    const { rows } = await res.json()
    const result = JSON.parse(rows[0][0], decode)
    const success = ['head', 'sync', 'get'].includes(op.type) ? 200 : 204
    if (!statuses.has(result.status) || (result.status < 400 && result.status !== success))
      throw new Error('Invalid storage response')
    return result
  }
}
