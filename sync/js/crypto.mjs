import { check, raw, hex, utf8, random, Writer, read } from './wire.mjs'

const alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ'

export function format(secret = random(16)) {
  check(secret.length === 16)
  let n = BigInt('0x' + hex(secret)) << 12n
  n += (4094n - n % 4093n) % 4093n
  let digits = ''
  for (let i = 0; i < 28; i++, n >>= 5n) digits = alphabet[Number(n & 31n)] + digits
  return digits.match(/..../g).join(' ')
}

function wrong(reason, message, detail) {
  throw Object.assign(new RangeError(message), { reason }, detail)
}

export function parse(s) {
  let n = 0n, have = 0, at = 0
  // Everything before the first bad character is ASCII, so at counts bytes.
  for (const found of s) {
    if (!' -\t\r\n'.includes(found)) {
      const upper = found >= 'a' && found <= 'z' ? found.toUpperCase() : found
      const digit = upper === 'O' ? 0 : upper === 'I' || upper === 'L' ? 1 : alphabet.indexOf(upper)
      if (digit < 0) wrong('character', `Unexpected character at position ${at + 1}.`, { at, found })
      if (++have <= 28) n = n * 32n + BigInt(digit)
    }
    at++
  }
  if (have < 28) wrong('short', `Only ${have} of 28 characters entered.`, { have })
  if (have > 28) wrong('long', 'More than 28 characters entered.')
  if (n % 4093n !== 1n || (n & 4095n) >= 4093n) wrong('check', 'Check the number for a typing mistake.')
  return raw((n >> 12n).toString(16).padStart(32, '0'))
}

const subtle = crypto.subtle
const base64url = { alphabet: 'base64url', omitPadding: true }
export const base64 = bytes => bytes.toBase64(base64url)
export const sha256 = async bytes => new Uint8Array(await subtle.digest('SHA-256', bytes))
export const hash = async bytes => hex(await sha256(bytes))

// Sealed by a newer Zonu, or with a key we don't have. That is not damage: never skip or replace it.
export class UpgradeRequiredError extends Error {
  name = 'UpgradeRequiredError'
}

// Raw secrets. Only derive and the test vectors need them.
export async function material(secret) {
  check(secret.length === 16)
  const ikm = await subtle.importKey('raw', secret, 'HKDF', false, ['deriveBits'])
  async function get(info) {
    const params = { name: 'HKDF', hash: 'SHA-256', salt: utf8('zonu-sync-v1'), info: utf8(info) }
    return new Uint8Array(await subtle.deriveBits(params, ikm, 256))
  }
  return { seed: await get('auth'), content: await get('key/0') }
}

// What a device keeps while it syncs. Neither private key can be read out again.
export async function derive(secret) {
  const { seed, content } = await material(secret)
  const pkcs8 = new Writer().raw(raw('302e020100300506032b657004220420')).raw(seed).finish()
  try {
    // Web Crypto gives the public half only with an export of the whole key.
    const whole = await subtle.importKey('pkcs8', pkcs8, 'Ed25519', true, ['sign'])
    const { x: publicKey } = await subtle.exportKey('jwk', whole)
    return {
      publicKey, book: await hash(Uint8Array.fromBase64(publicKey, base64url)),
      signer: await subtle.importKey('pkcs8', pkcs8, 'Ed25519', false, ['sign']),
      key: await contentKey(content)
    }
  } finally {
    for (const bytes of [seed, content, pkcs8]) bytes.fill(0)
  }
}

export const contentKey = bytes => subtle.importKey('raw', bytes, 'HKDF', false, ['deriveKey'])

// Each record has an AES key of its own, so the limit for random nonces counts per record ID, not per book.
function recordKey(key, id, use) {
  const params = { name: 'HKDF', hash: 'SHA-256', salt: raw(id), info: utf8('zonu-sync-record-v1') }
  return subtle.deriveKey(params, key, { name: 'AES-GCM', length: 256 }, false, [use])
}

// Version and key ID. The nonce follows.
const HEADER = Uint8Array.of(1, 0, 0, 0, 0)
const HEAD = HEADER.length + 12
const OVERHEAD = HEAD + 16
export const MAX_ENVELOPE = 262144
export const MAX_BODY = 262107

export function bucket(length) {
  check(length >= 0 && length <= MAX_BODY, 'body too large')
  const size = OVERHEAD + 1 + new Writer().u(length).length + length
  let n = 256
  while (n < size) n += Math.min(n, 65536)
  return n
}
export const isBucket = n => n >= 256 && n <= MAX_ENVELOPE && !(n <= 65536 ? n & (n - 1) : n % 65536)

export function pad(body) {
  const out = new Uint8Array(bucket(body.length) - OVERHEAD)
  out.set(new Writer().u(1).bytes(body).finish())
  return out
}

export function unpad(data) {
  return read(data, r => {
    if (r.u() !== 1n) throw new UpgradeRequiredError('schema requires upgrade')
    const body = r.bytes()
    check(bucket(body.length) === data.length + OVERHEAD)
    check(!r.raw(data.length - r.offset).some(x => x))
    return body
  })
}

export function aad(book, kind, id) {
  check(kind === 1 || kind === 2)
  return new Writer().raw(utf8('zonu-sync')).raw(HEADER).byte(kind).id(id).id(book, 32).finish()
}

const gcm = ({ book }, kind, id, iv) =>
  ({ name: 'AES-GCM', iv, additionalData: aad(book, kind, id), tagLength: 128 })

export async function seal(keys, kind, id, body, iv = random(12)) {
  check(iv.length === 12)
  const key = await recordKey(keys.key, id, 'encrypt')
  const data = await subtle.encrypt(gcm(keys, kind, id, iv), key, pad(body))
  return new Writer().raw(HEADER).raw(iv).raw(new Uint8Array(data)).finish()
}

export async function open(keys, kind, id, blob) {
  const fits = isBucket(blob.length)
  const known = HEADER.every((x, i) => blob[i] === x)
  // Too short for any version, zeros where there never was a version 0, or not a size of this one.
  check(blob.length >= 16 && blob[0] !== 0 && (fits || blob[0] !== 1))
  let plain
  if (fits) {
    const key = await recordKey(keys.key, id, 'decrypt')
    const params = gcm(keys, kind, id, blob.subarray(HEADER.length, HEAD))
    try { plain = new Uint8Array(await subtle.decrypt(params, key, blob.subarray(HEAD))) }
    catch (err) { if (known) throw err }
  }
  if (known) return unpad(plain)
  // The tag covers the header we would have written. If it fits, only the header was damaged.
  plain?.fill(0)
  check(!plain, 'damaged header')
  throw new UpgradeRequiredError('envelope requires upgrade')
}
