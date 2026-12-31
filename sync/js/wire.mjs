// Byte strings in the public model are hex. Integers on the wire are always exact.
export function check(ok, why = 'invalid encoding') {
  if (!ok) throw new RangeError(why)
}

export const raw = hex => Uint8Array.fromHex(hex)
export const hex = bytes => bytes.toHex()
export const utf8 = text => new TextEncoder().encode(text)
const decoder = new TextDecoder('utf-8', { fatal: true, ignoreBOM: true })
export const text = bytes => decoder.decode(bytes)
export const random = n => crypto.getRandomValues(new Uint8Array(n))
export const id = () => hex(random(16))
export const MAX = (1n << 64n) - 1n

export class Writer {
  data = new Uint8Array(128)
  length = 0

  reserve(n) {
    if (this.length + n <= this.data.length) return
    const next = new Uint8Array(Math.max(this.length + n, this.data.length * 2))
    next.set(this.data)
    this.data = next
  }

  byte(n) {
    check(Number.isInteger(n) && n >= 0 && n < 256)
    this.reserve(1)
    this.data[this.length++] = n
    return this
  }

  raw(bytes) {
    this.reserve(bytes.length)
    this.data.set(bytes, this.length)
    this.length += bytes.length
    return this
  }

  id(s, size = 16) {
    check(s.length === size * 2)
    return this.raw(raw(s))
  }

  u(value) {
    check(typeof value !== 'number' || Number.isSafeInteger(value))
    let n = BigInt(value)
    check(n >= 0n && n <= MAX)
    while (n >= 128n) {
      this.byte(Number(n & 127n) | 128)
      n >>= 7n
    }
    return this.byte(Number(n))
  }

  i(value) {
    check(typeof value !== 'number' || Number.isSafeInteger(value))
    const n = BigInt(value)
    return this.u(n < 0n ? -2n * n - 1n : 2n * n)
  }

  bool(b) { check(typeof b === 'boolean'); return this.byte(+b) }
  bytes(b) { return this.u(b.length).raw(b) }
  str(s) { check(s.isWellFormed()); return this.bytes(utf8(s)) }
  finish() { return this.data.slice(0, this.length) }
}

export class Reader {
  offset = 0
  constructor(data) { this.data = data }
  end() { check(this.offset === this.data.length, 'trailing bytes') }
  byte() {
    check(this.offset < this.data.length, 'truncated')
    return this.data[this.offset++]
  }

  raw(n) {
    check(Number.isSafeInteger(n) && n >= 0 && n <= this.data.length - this.offset)
    const start = this.offset
    this.offset += n
    return this.data.subarray(start, this.offset)
  }

  u() {
    let n = 0n
    for (let shift = 0n; shift <= 63n; shift += 7n) {
      const x = this.byte()
      check(shift < 63n || x <= 1, 'overflow')
      n |= BigInt(x & 127) << shift
      if (x < 128) {
        check(!shift || x, 'non-minimal varint')
        return n
      }
    }
  }

  i() {
    const n = this.u()
    return n & 1n ? -(n >> 1n) - 1n : n >> 1n
  }

  number(max = Number.MAX_SAFE_INTEGER) {
    const n = Number(this.u())
    check(n <= max)
    return n
  }

  list(read, max = this.data.length) {
    const count = this.number(max)
    const items = []
    for (let i = 0; i < count; i++) items.push(read(this))
    return items
  }

  bool() { const b = this.byte(); check(b < 2); return !!b }
  id(n = 16) { return hex(this.raw(n)) }
  bytes() { return this.raw(this.number()) }
  str() { return text(this.bytes()) }
}

export function read(data, parse) {
  const r = new Reader(data)
  const value = parse(r)
  r.end()
  return value
}
