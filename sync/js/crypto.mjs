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
export const hash = async bytes => hex(new Uint8Array(await subtle.digest('SHA-256', bytes)))

export async function derive(secret) {
  check(secret.length === 16)
  const ikm = await subtle.importKey('raw', secret, 'HKDF', false, ['deriveBits'])
  async function get(info) {
    const params = { name: 'HKDF', hash: 'SHA-256', salt: utf8('zonu-sync-v1'), info: utf8(info) }
    return new Uint8Array(await subtle.deriveBits(params, ikm, 256))
  }
  const token = await get('token')
  const bearer = token.toBase64({ alphabet: 'base64url', omitPadding: true })
  return { token, bearer, book: await hash(token), key: await get('key/0') }
}

export const aes = key => subtle.importKey('raw', key, 'AES-GCM', false, ['encrypt', 'decrypt'])
export const MAX_BODY = 262110

export function bucket(length) {
  check(length >= 0 && length <= MAX_BODY, 'body too large')
  const size = 31 + new Writer().u(length).length + length
  let n = 256
  while (n < size) n += Math.min(n, 65536)
  return n
}

export function pad(body) {
  const out = new Uint8Array(bucket(body.length) - 30)
  out.set(new Writer().u(1).bytes(body).finish())
  return out
}

export function unpad(data) {
  return read(data, r => {
    check(r.u() === 1n)
    const body = r.bytes()
    check(bucket(body.length) === data.length + 30)
    check(!r.raw(data.length - r.offset).some(x => x))
    return body
  })
}

export function aad(kind, id, keyId = 0) {
  check(kind === 1 || kind === 2)
  return new Writer().raw(utf8('zonu-sync')).byte(1).u(keyId).byte(kind).id(id).finish()
}

export async function seal(key, kind, id, body, iv = random(12)) {
  check(iv.length === 12 && key.algorithm.length === 256)
  const params = { name: 'AES-GCM', iv, additionalData: aad(kind, id) }
  const data = await subtle.encrypt(params, key, pad(body))
  return new Writer().byte(1).u(0).raw(iv).raw(new Uint8Array(data)).finish()
}

export async function open(key, kind, id, blob) {
  check(blob.length <= 262144 && blob[0] === 1 && blob[1] === 0 && key.algorithm.length === 256)
  const params = { name: 'AES-GCM', iv: blob.subarray(2, 14), additionalData: aad(kind, id) }
  return unpad(new Uint8Array(await subtle.decrypt(params, key, blob.subarray(14))))
}
