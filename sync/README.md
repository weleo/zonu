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

- `edit` starts a push at once. `queue` records an offline edit. `sync` drains the outbox
  and pulls through the last page. Retry transient failures on the same client. Sealed
  records keep their exact bytes until acknowledged. Large edits span envelopes.
  One synced value can carry up to 262069 bytes with a one-byte key. Larger values
  stay in `client.held`. Pass `onHeld` to receive the entity, field and value.
  Snapshots and repairs use the last synced register. They never include a held edit.
- Keep the greatest stamp issued by this installation alongside its node ID. A repair
  can carry our own node ID back to us. Choose a new random node ID only when a received
  change or snapshot uses that ID with a stamp greater than any we have issued.
  Already queued edits retain their original node and stamp.
- `client.watch(signal)` pulls on connect, on new heads and every 15 minutes while
  connected. It reconnects after 30 seconds of silence. Abort the signal to stop it.
  `client.events(signal)` gives raw head numbers for tests and benchmarks.
- Snapshots include every register, including every deleted to-do and its children.
  A device verifies the manifest and all chunks before merging. After the tail it
  sends missing or older server fields under the original writers and clocks.
  A 409 for a cursor ahead of the head or an epoch change starts this comparison
  from cursor zero. Deleting an existing book permanently retires its token hash.
  A 410 sets `client.stopped` and keeps local data. Start anew with another Sync ID.
- Unknown entities and received reserved fields survive snapshots. Unknown records
  block snapshot publication. After upgrading, call `client.replay()` to pull again
  from the first unknown record. A damaged known record raises an error with its
  sequence and keeps the good prefix. Later pushes can still go out. Recover with
  a snapshot from a device that read the record. Only on explicit human instruction
  use `client.skipDamaged(seq)` to accept losing that change.
- Different snapshot IDs can stage concurrently. Start each at chunk 0. The higher
  coverage wins. A replacement at the same floor can repair a damaged snapshot.
  A stale commit gets 409. The server cannot verify encrypted content or completeness.

## Restore a test store

One local process owns the directory. Writes flush a temporary file, rename it and flush
the directory. The server keeps public metadata, hashes and opaque records. It cannot
detect withheld writes or recover a change that no device kept. A client restart loses
its in-memory state, including the outbox.

After restoring server files, **before serving any requests**, rotate all live epochs.
Stop the server and any uploads first. Preserve permanent deletion markers separately
if restoring a backup that predates a book deletion. Use the restored scratch directory
as the last argument.

    node --input-type=module -e 'import {FileStore} from "./sync/server/store.mjs"; new FileStore(process.argv[1]).rotateEpochs()' /path/to/restored-store

This drops unfinished uploads and tells devices to rejoin even if the restored head has
already caught up. The server cannot infer a restore from sequence numbers alone.

## Limits

Pass options to `handler(options)` or `listen(options, port)`. For example,
`listen({ quota: 8 * 1024 * 1024, book: [30, 10] })` gives each book 8 MiB, a burst
of 30 requests and 10 more each second. Rate limits apply to opening a stream too.

| Option | Default |
| --- | --- |
| bytes | 1048576 per request |
| records | 256 per push and per pull page |
| envelope | 262144 bytes including header and tag |
| quota | 67108864 bytes per book plus the same amount for all its staged uploads |
| stagingMs | 86400000 ms from first chunk |
| receiptMs | 2592000000 ms from compaction |
| book | 200 requests, refill 100/s |
| ip | 400 requests, refill 200/s |
| heartbeat | 15000 ms between SSE comments |

A sync response fits 1 MiB including framing. A snapshot has 1 to 4096 chunks.
Count padded blobs, 16 bytes per chunk ID and 56 per change receipt (ID, sequence,
SHA-256 of blob). The store drops expired receipts and staged uploads on next access.
Correct malformed requests (400), bad bearer syntax (401), oversized bodies or snapshots
(413) and reused record IDs with different bytes (422) before retry. Refresh a missing
chunk (404) by pulling again. Respect Retry-After on 429. Space pressure gets 507.

These are local trial defaults. Hosting still needs indexed receipts, transactional
storage across processes, limits on book creation and concurrent streams, and a
trusted source of client addresses behind a proxy. Today any fresh token can start
a book. A push copies the receipt map and log, and the file store rewrites the book.

## Measure

    node sync/bench/run.mjs
    node sync/bench/run.mjs /tmp/my-zonu-result.json

The first command writes `zonu-sync-bench.json` in the system temporary directory.
Both print the table and save machine details, methods and all 100 delivery times.
The harness starts a separate memory server on a free loopback port. It raises the
book and IP limits to keep throttling out of the measurement. The two JS clients share one Node
process and its HTTP/1.1 connection pool. Socket byte counts include headers and framing in both directions, excluding
TCP/IP overhead. An incremental edit includes push, SSE notification and pull over
warm connections. Time stops when the second client has merged the change.

The initial upload starts with 10000 prepared to-dos with 12 synced fields, five-byte positions and random IDs.
It includes queueing, coalescing, splitting, encoding, encryption and acknowledgement.
Download includes decryption and merge. Both exclude key derivation. The isolated encode
and merge rows use one in-memory batch, outside envelope limits. Peak RSS includes Node.
The CPU row uses 100 pushes on a nearly new book with few receipts.
This measures the JS reference on one Mac. It does not time a Blood diff, disk I/O or a WAN.
