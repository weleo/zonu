// Every request is signed with an Ed25519 key that only holders of the Sync ID can derive. The server learns the
// public half, stores just its hash, and nothing in a request can be used for another one.
import { utf8 } from './wire.mjs'
import { base64, hash, sha256 } from './crypto.mjs'

const subtle = crypto.subtle
// Seconds a signature may be away from the server's clock, either way.
export const WINDOW = 300

export const statement = (method, path, time, digest) =>
  utf8(['zonu-sync-v1 request', method, path, time, digest].join('\n'))

export async function sign({ signer, publicKey }, method, path, body = new Uint8Array(), now = Date.now()) {
  // A clock before 1970 still has to make a well-formed request, or it never hears the right time.
  const time = Math.min(Math.max(Math.floor(now / 1000), 0), 999999999999)
  const digest = base64(await sha256(body))
  const signature = await subtle.sign('Ed25519', signer, statement(method, path, time, digest))
  return `Zonu ${publicKey}.${time}.${digest}.${base64(new Uint8Array(signature))}`
}

function decode(text) {
  const bytes = Uint8Array.fromBase64(text, { alphabet: 'base64url' })
  if (base64(bytes) !== text) throw new RangeError('not canonical')
  return bytes
}

// Who signed exactly this method and path, when, and for which body. Undefined if nobody did. The caller still has
// to compare the time and, once it is there, the body.
export async function verify(header, method, path) {
  const parts = header?.match(/^Zonu ([\w-]{43})\.(0|[1-9]\d{0,11})\.([\w-]{43})\.([\w-]{86})$/)
  if (!parts) return
  const [, publicKey, time, digest, signature] = parts
  try {
    const raw = decode(publicKey)
    decode(digest)
    const key = await subtle.importKey('raw', raw, 'Ed25519', false, ['verify'])
    if (!await subtle.verify('Ed25519', key, decode(signature), statement(method, path, time, digest))) return
    return { book: await hash(raw), time: Number(time), digest }
  } catch {
    // Not canonical, or not a point on the curve.
  }
}
