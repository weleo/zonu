# Try Zonu sync locally

This is a reference implementation for tests and measurements. The JS client holds its
state in memory. Web storage and UI come in stage 2. Nothing here reads the Mac app's book.

Run from the repository root with Node 26. No packages to install.

    node --test
    node sync/generate.mjs --check
    node sync/server/main.mjs
    node sync/server/main.mjs "$(mktemp -d)"   # instead, keep a book across restarts

Either server command listens on http://127.0.0.1:8787. Use scratch data only. To try two
clients with the server running, start `node` in the repository root.

    const { Client } = await import('./sync/js/client.mjs')
    const { format, parse } = await import('./sync/js/crypto.mjs')
    const { id, utf8, hex, text, raw } = await import('./sync/js/wire.mjs')
    const secret = parse(format())
    const a = await Client.create('http://127.0.0.1:8787', secret)
    const b = await Client.create(a.url, secret)
    const todo = id()
    await a.edit(3, todo, [{number:1, wire:0, value:'1'}, {number:4, wire:2, value:hex(utf8('Tea'))}])
    await b.sync()
    text(raw(b.state.get(3 + todo).fields.get(4).value))
    await a.snapshot()

See the [wire rules and examples](vectors/README.md). Only the generator, tests, server and
benchmark use Node APIs. The modules in `js/` use WebCrypto, fetch, streams and modern
Uint8Array hex and base64 methods. In a browser use a secure context and same origin.
Keep the Sync ID private. Anyone who knows it can read, change and delete the book.

## What to expect

- `edit` starts a push at once. `queue` records an offline edit. `sync` drains pending
  work and pulls through the last page. On a transient failure retry `sync` on the same client.
  A single edit must fit one envelope. Several edits may span records and requests.
- Iterate `client.events(signal)` for head numbers. Call `sync` when behind and reopen
  the stream after disconnect. A signal can stop the listener. The stream carries no edits.
- A checkpoint covers a synced prefix. Upload chunk 0 first. A new snapshot's chunk 0
  replaces any unfinished upload. A commit needs every index and must advance the floor
  without passing the head. It drops the previous snapshot and covered blobs in one save.
  A competing uploader can get 409 and start again. The server cannot verify encrypted
  content or coverage. Only publish a complete, trusted snapshot.
- Recovery verifies every chunk before replacing state, pulls the tail and reapplies pending
  edits. Keep retries byte-identical. A compacted change retains its ID and sequence.
  A replica keeps missing entities and sends them again with their children unless both
  clocks show more than 90 days away and the checkpoint covers its cursor. Before dropping
  stale clean copies it saves the previous book in memory as `client.backup`. Pending
  changes survive. Snapshot expiry uses the earlier of local time and the server Date.
- Future entities stay in snapshots. After skipping an unknown log record the client
  refuses to compact until it has recovered a snapshot covering that sequence. Otherwise
  it could erase a change it did not understand.
- Deleting a book replaces its contents with the hash and a 90-day expiry. All requests
  during that interval get 410. The store removes expired markers on access. A 410 or
  a cursor-ahead 409 sets `client.stopped`, raises the HTTP error and keeps local data.
- The store sees only the token hash, public metadata and opaque records. The file store
  uses one directory per server process. It rewrites a whole book to a temporary file then
  renames it. This is for small local trials. A client restart loses its outbox.

## Limits

Pass options to `handler(options)` or `listen(options, port)`. For example,
`listen({ quota: 8 * 1024 * 1024, book: [30, 10] })` gives each book 8 MiB, a burst
of 30 requests and 10 more each second. Rate limits apply to opening a stream too.

| Option | Default |
| --- | --- |
| bytes | 1048576 per request |
| records | 256 per push and per pull page |
| envelope | 262144 bytes including header and tag |
| quota | 67108864 bytes per book |
| book | 200 requests, refill 100/s |
| ip | 400 requests, refill 200/s |
| heartbeat | 15000 ms between SSE comments |

A sync reply fits 1 MiB including framing. Use lower limits for tests. Wire maxima still apply. A snapshot has 1 to 4096 chunks.
Quota counts padded blobs, including staged and committed chunks, 16 bytes per chunk ID,
and 24 bytes per change receipt even after compaction. Leave room to stage a new snapshot.
A malformed request gets 400, bad bearer syntax 401, missing chunk 404, sequence or upload
conflict 409, excess bytes 413, rate limit 429 with Retry-After in seconds, quota 507.
Any well-formed token addresses a book. A fresh one pulls an empty log.

## Measure

    node sync/bench/run.mjs
    node sync/bench/run.mjs /tmp/my-zonu-result.json

The first command writes `zonu-sync-bench.json` in the system temporary directory.
Both print the table and save machine details, methods and all 100 delivery times.
The harness starts a separate memory server on a free loopback port. It raises the
book and IP limits to keep throttling out of the measurement. Two JS clients use
HTTP/1.1. Socket byte counts include headers and framing in both directions, excluding
TCP/IP overhead. An incremental edit includes push, SSE notification and pull over
warm connections. Time stops when the second client has merged the change.

The initial upload starts with 10000 prepared to-dos with 13 synced fields, five-byte positions and random IDs.
It includes queueing, coalescing, splitting, encoding, encryption and acknowledgement.
Download includes decryption and merge. Both exclude key derivation. The isolated encode
and merge rows use one in-memory batch, outside envelope limits. Peak RSS includes Node.
This measures the JS reference on one Mac. It does not time a Blood diff, disk I/O or a WAN.
