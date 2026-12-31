import { check, raw, hex, utf8, random, Writer, read } from './wire.mjs'

const table = [
  '0317598642', '7092154863', '4206871359', '1750983426', '6123045978',
  '3674209581', '5869720134', '8945362017', '9438617205', '2581436790'
]

export function damm(digits) {
  let d = '0'
  for (const x of digits) d = table[d][x]
  return d
}

export function format(secret = random(16)) {
  check(secret.length === 16)
  const digits = BigInt('0x' + hex(secret)).toString().padStart(39, '0')
  return (digits + damm(digits)).match(/..../g).join(' ')
}

export function parse(s) {
  const digits = s.replace(/[ -]/g, '')
  check(digits.length === 40 && !/\D/.test(digits) && damm(digits) === '0')
  const n = BigInt(digits.slice(0, 39))
  check(n < 1n << 128n)
  return raw(n.toString(16).padStart(32, '0'))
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
