# Zonu sync v1

## Changes

- Initial format. No departures from the seed.

Run `node sync/generate.mjs` from the root. JSON uses lower-case hex for bytes, decimal strings for
64-bit integers. Fixed secrets and nonces are for tests only. All counts and lengths count items
and bytes respectively. Reject trailing bytes, truncation and any non-canonical encoding.

## Scalars

- U = minimal unsigned LEB128, 0 through 2^64−1. I = signed i64 as U, zigzag
  (2n for n ≥ 0, −2n−1 otherwise). B = U length then raw bytes. S = B of strict UTF-8, preserve BOM.
  Bool = byte 0 or 1. ID = 16 raw bytes, node = 8 raw bytes. Compare bytes unsigned, prefix first.
- Sync ID = random ID as a big-endian integer, 39 decimal digits with leading zeros, then the
  Damm interim digit (table in crypto.mjs, start 0). Group by fours with spaces. Strip only
  ASCII spaces and hyphens on input. Check length, digits, Damm and range.
- HKDF-SHA256(secret, salt "zonu-sync-v1", info "token" or "key/0"), 32 bytes each.
  Book = SHA-256(token). Strings here are ASCII. Bearer = unpadded base64url of token.
- HLC = U of UTC milliseconds × 65536 + counter. Receive takes max(last, remote).
  Tick takes max(last + 1, now × 65536). Compare stamps by HLC, then node.

## Fields

Key = U of 8 × number + wire. Number 1..536870911. Wires 0 U (including bool), 1 I, 2 B
(including S and references), 3 null (no payload). Only ? fields take null. Omission leaves the
register alone. Preserve unknown fields in these wires. JSON fields use number, wire and value
(raw bytes for wire 2, even for S). References are B of one ID. Inbox = 00000000000000000000000000000001,
always present, named locally. Other entity IDs are random.

| Kind | Fields |
| --- | --- |
| all | 1 alive bool, 2 parent reference?, 3 pos B |
| 1 folder | 4 name S, 5 open bool |
| 2 list | 4 name S |
| 3 to-do | 4 title S, 5 starred bool, 6 created I, 7 done_at I?, 8 due I?, 9 repeat B?, 10 remind I?, 11 reminded bool, 12 note S, 13 next reference?, 14 made S |
| 4 step | 4 title S, 5 done bool |
| 5 comment | 4 text S, 5 at I |
| 6 file | 4 name S, 5 path S |

Repeat payload = U every (Day 0, Week 1, Month 2, Year 3), U n (1..999), U anchor (0..31).
Times are local minutes, due is days, both since 1970. Null maps to absent, folder 0 or next 0.
Parent gives folder of list, list of to-do or to-do of child. Top level has null parent.
Local IDs, next_id, version and prefs stay local. File contents stay local.
Array and sidebar order use sibling pos then ID. Positions are nonempty and never end in zero.
Between two positions (missing bounds allowed), read left digits with zero fill and right
with 256 fill. Copy left digits until the gap exceeds one, then append the floor midpoint.
After copying across a gap of one, discard the right suffix and use 256 fill.

## Bodies

- Change = node, U op count, then each op in delivery order as kind byte, ID, U HLC,
  U field count, fields (key then payload) in strictly increasing number order.
  Each op has at least one field. A stamp for a given register denotes exactly one value.
- State = U entity count, then each entity as kind byte, ID, U field count, fields in the same
  order, each field immediately followed by its U HLC and node. Entities strictly increasing
  by (kind, ID), no empty entities. Digest = SHA-256 of state.
- Chunk = snapshot ID, U index (zero based), U count (1..4096), U covers_seq, B slice.
  Concatenate slices in index order to get state. Check every header against the same manifest.
- Keep the greatest stamp per field. Only alive=1 shows. Edits leave alive alone, undo writes 1.
  Show orphans in Inbox, hide children of absent or dead to-dos. Keep original references.
  At snapshot time omit entities with alive=0 older than 90 × 86400000 ms by its HLC.
  On recovery discard stale copies absent from the checkpoint except for pending edits.
  For those resend all fields, including alive, from the offline copy.

## Envelope

Header = byte 1, U key id (only 0), random 12-byte nonce. Append AES-256-GCM ciphertext
and 16-byte tag. AAD = raw ASCII "zonu-sync", byte 1, U key id, kind byte (1 change, 2 chunk),
record ID. Cleartext = U 1, B body, zero bytes to the smallest envelope bucket that fits.
Buckets are powers of two from 256 through 65536, then multiples of 65536 through 262144.
Maximum body 262110 bytes. Check bucket and every pad byte.

## HTTP

All requests carry Authorization: Bearer as above. Binary bodies, U sequences starting at 1,
cursor 0 before the first record. Paths use lower-case hex IDs and unsigned decimal numbers.
Record = ID, kind byte, B envelope. No more than 256 records or 1048576 bytes per request.

- POST /v1/sync?since=C sends U count then change records. Reply = U head, U ack count,
  U seq per input in order, U pull count, then (U seq, record) pairs in increasing order
  after C excluding pushed IDs, bool more, U floor. When more, continue from the last returned
  pair, otherwise from head. **If C < floor**, no writes, both counts and more zero, append
  snapshot ID and U chunk count. Recover at floor and retry. Reject C > head.
- GET /v1/events?since=C streams SSE `data: N\n\n` for heads above C with comment heartbeats.
- PUT /v1/snapshots/ID/index sends one chunk record. POST /v1/snapshots/ID/commit sends
  U covers_seq, U count. Publish all chunks and compact through covers_seq atomically.
  GET /v1/snapshots/ID/index returns one committed record. If superseded, pull again.
- DELETE /v1/book removes everything. Successful writes other than sync return 204.
