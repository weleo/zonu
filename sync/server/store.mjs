import { mkdirSync, readFileSync, writeFileSync, renameSync, openSync, closeSync, fsyncSync, readdirSync } from 'node:fs'
import { id } from '../js/wire.mjs'
import { join } from 'node:path'

// A single local Node process owns the store. Transactions are synchronous from
// load through save. Copy on write so a rejected transaction cannot change memory.
export class MemoryStore {
  books = new Map()
  load(book) { return this.books.get(book) }
  save(book, value) { this.books.set(book, value) }
  rotateEpochs() { rotate(this, this.books.keys()) }
}

function encode(_, value) {
  if (typeof value === 'bigint') return { integer: String(value) }
  if (value instanceof Uint8Array) return { bytes: value.toBase64() }
  if (value instanceof Map) return { entries: [...value] }
  return value
}

function decode(_, value) {
  if (value?.integer) return BigInt(value.integer)
  if (value?.bytes) return Uint8Array.fromBase64(value.bytes)
  if (Array.isArray(value?.entries)) return new Map(value.entries)
  return value
}

export class FileStore {
  constructor(dir) {
    this.dir = dir
    mkdirSync(dir, { recursive: true, mode: 0o700 })
  }
  path(book) {
    if (!/^[a-f0-9]{64}$/.test(book)) throw new Error('bad book id')
    return join(this.dir, book)
  }
  load(book) {
    try { return JSON.parse(readFileSync(this.path(book), 'utf8'), decode) }
    catch (err) { if (err.code !== 'ENOENT') throw err }
  }
  save(book, value) {
    const dest = this.path(book)
    writeFileSync(dest + '.part', JSON.stringify(value, encode), { mode: 0o600, flush: true })
    renameSync(dest + '.part', dest)
    const directory = openSync(this.dir, 'r')
    try { fsyncSync(directory) } finally { closeSync(directory) }
  }
  rotateEpochs() { rotate(this, readdirSync(this.dir).filter(x => /^[a-f0-9]{64}$/.test(x))) }
}

// Run offline on a restored store before accepting any connections.
function rotate(store, books) {
  for (const name of books) {
    const book = store.load(name)
    if (!book.deleted) store.save(name, { ...book, epoch: id(), pending: undefined })
  }
}
