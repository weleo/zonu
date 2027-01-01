# Zonu sync v1

## Changes

Revision 6. Nobody has used an earlier one, as sync has never been switched on. Update id.json, order.json and merge.json.
Keys and envelope are unchanged.

- Write the same 16 bytes of the Sync ID in 28 base32 characters with a check. Update id.json with typing
  variants and reasons for refusing an input.
- Next occurrences and copied children: hash the previous ID instead of counting up, so two series can't meet under one ID.
- Write a reminder (10) as a moment or as a time on the start day. Project 22 (reminded) is reserved: each device rings by itself.
- Add [the Logbook and the last look at Today](#the-logbook-and-the-last-look-at-today): pending (36) alone says whether a
  finish waits, book 6 (logged) is reserved, and of two values of book 5 (seen_day) the later day wins. Update merge.json.
- Add to-do 40 (previous), since that can't be told from the ID, and 41 (repeat day, with its due date) for projects and to-dos.

Revision 5 corrections to f537b48. No layout changes.

- A, E: inspect even your own snapshot and save repair owed on every merge.
- B: omit completion and next on first creation too. A later offline copy must not
  reopen a peer’s completed occurrence. Update merge.json and add this example.
- C, D: allow replacement after reported damage at or past the floor and after an
  explicit record skip. Protect unknown versions, key IDs and kinds from replacement.

Revision 5 supersedes 5ec3279. Schema and envelope versions remain 1.

- R1–R3: name the snapshot in every reply and condition commits on epoch and prior ID.
  Inspect even at head and block publication over gaps to prevent losing a peer's repairs.
- R4: save repair owed with the cursor so a restart cannot cancel repair.
- R6: leave completion and next link intact on occurrence reuse to protect later completions.
- R7: retire even an unwritten book to close the race with its first push.
- R8–R9: include equal-stamp winners in repair, retain held edits with stamps and pull
  before compacting a full book so a blocked outbox can retry.
- T3, T6–T7: define explicit damaged snapshot recovery, node reuse, child collisions,
  kind 2 in the log and pre-1970 clocks. Add invalid replies. Retry failed reconnect pulls.

Revision 4 superseded 14320d7.

- S1–S2: prepend a book epoch to sync replies to detect restores even after head catches up.
  Rejoin on epoch change or cursor ahead. Repair missing and older registers with original stamps.
- S3: overwrite the entire next occurrence on ID reuse and retire omitted children.
- S4–S5: bind receipts to the blob hash, distinguish conflicts and allow snapshot replacement
  at the same floor so a damaged checkpoint can be repaired.
- S6–S8: retain good prefixes on damage, bound HLC, pass reserved fields through and pin
  invalid encodings and empty cases. Split large edits by value. Distinguish oversized snapshots.
- S10–S11: no marker for an absent book. Flush the containing directory after a file rename.

Revision 3 superseded 8a2ff6d.

- F1–F3: keep tombstones, all fields and all children forever within a book. Plain LWW
  snapshot merge prevents stale retries and offline copies from reviving deleted work.
  Compacted receipts may expire after 30 days.
- F4–F5: stop on damaged records, remember skipped sequences, check gapless coverage and
  the whole snapshot manifest before advancing. Added invalid replies and mixed acks.
- F7: derive copied child IDs to prevent duplicates. Made uses local IDs and stays local.
- F9: remember deleted book hashes permanently to prevent accidental recreation.
- F10–F11: define the single-value limit, separate staging allowance, expiry, concurrent
  commits and retry rules. This keeps a large edit or interrupted upload from blocking sync.
- F12: subscribe before reading head. Reconnect on silence and pull periodically to catch missed events.

Revision 2 introduced counted open ends, tied positions, byte tie-breaking, local-only folder 5
and to-do 11, derived next IDs, future kinds, cursor and deletion errors and bounded pull pages.
The rules below replace all earlier versions.

Run `node sync/generate.mjs` from the root. JSON uses lower-case hex for bytes, decimal strings for
64-bit integers. Fixed secrets and nonces are for tests only. All counts and lengths count items
and bytes respectively. Reject trailing bytes, truncation and any non-canonical encoding.

## Scalars

- U = minimal unsigned LEB128, 0 through 2^64−1. I = signed i64 as U, zigzag
  (2n for n ≥ 0, −2n−1 otherwise). B = U length then raw bytes. S = B of strict UTF-8, preserve BOM.
  Bool = byte 0 or 1. ID = 16 raw bytes, node = 8 raw bytes. Compare bytes unsigned, prefix first.
- Sync ID = 16 bytes from the system's secure random generator. Stop if it fails.
  Read them as a big-endian unsigned integer S. Take c = (1 − 4096 × S) mod 4093 in 0..4092.
  Write N = 4096 × S + c in exactly 28 base32 characters, most significant first, including
  leading zeros. Values 0..31 in order are `0123456789ABCDEFGHJKMNPQRSTVWXYZ`. Separate the
  seven groups of four with one ASCII space. All 140 bits count, with no padding.
  On input ignore ASCII space, hyphen, tab, CR and LF anywhere. Fold ASCII lower case to
  upper case, then read I and L as 1 and O as 0. Refuse the first other character outside
  the alphabet (`character`, `found` = that Unicode scalar, `at` = zero-based byte offset
  in the original UTF-8). Only then check the count of significant characters (`short`
  with `have` = count below 28, `long` above 28). Refuse with `check` unless N mod 4093 = 1
  **and** N mod 4096 < 4093. Otherwise c + 4093 could spell the same secret when c ≤ 2.
  Recover S = floor(N / 4096) as exactly 16 bytes. Derive keys from these bytes alone.
- HKDF-SHA256(secret, salt "zonu-sync-v1", info "token" or "key/0"), 32 bytes each.
  Book = SHA-256(token). Strings here are ASCII. Bearer = unpadded base64url of token.
- HLC = U of UTC milliseconds × 65536 + counter. Receive takes max(last, remote).
  Clamp pre-1970 wall time to zero. Tick takes max(last + 1, now × 65536).
  Node 0 means nobody: the value was only copied into the next occurrence of a repeating to-do. A stamp
  with node 0 is below every other one. Otherwise compare stamps by HLC, then node. No client may use node 0 as its own. Change the installation node ID only on receiving
  its own ID with HLC above the highest it issued. Repairs can return older stamps.
  Maximum HLC is 0xbfffffffffffffff (13835058055282163711). Reject larger stamps in
  batches and states as damage. If a tick would exceed it, report a clock error without
  updating last. The addition itself always fits u64.

## Fields

Key = U of 8 × number + wire. Number 1..536870911. Wires 0 U (including bool), 1 I, 2 B
(including S and references), 3 null (no payload). Only ? fields take null. Omission leaves the
register alone. Preserve unknown fields in these wires. JSON fields use number, wire and value
(raw bytes for wire 2, even for S). References are B of one ID. Inbox = 00000000000000000000000000000001,
always present, named locally. Other entity IDs are random except as described below.

| Kind | Fields |
| --- | --- |
| all | 1 alive bool, 2 parent reference?, 3 pos B |
| 1 folder | 4 name S, 5 reserved |
| 2 list | 4 name S |
| 3 to-do | 4 title S, 5 starred bool, 6 created I, 7 done_at I?, 8 due I?, 9 repeat B?, 10 remind I?, 11 reserved, 12 note S, 13 next reference?, 14 withdrawn by B?, 37 stopped bool, 40 previous reference? |
| 4 step | 4 title S, 5 done bool |
| 5 comment | 4 text S, 5 at I |
| 6 file | 4 name S, 5 path S |
| 7 tag | 4 name S, 5 key S, parent is another tag or null |
| 8 heading | 4 title S, 5 archived I?, parent is a list |
| 9 book, ID = Inbox | 5 seen_day I?, 6 reserved, 7 reminders J, 8 log J, 9 group_today J, 10 badge J, 11 theme J, 12 text_size J, 13 week_start J, 14 next_steps J, 18 someday_shut J, 19 quick_today J |
| 10 tag assignment | 5 parent kind I, 6 tag reference? |
| 11 Today entry | 5 parent kind I |
| 12 calendar | 4 identifier S |
| 13 saved extension | 4 one comma-prefixed JSON member S, 5 parent kind I, 6 scope I |

Additional registers, with the same per-field stamps and default omission as above

| Kind | Fields |
| --- | --- |
| 2 | 6 created I?, 7 done_at I?, 8 due I?, 9 repeat B?, 10 remind I?, 12 note S, 21 loose bool, 22 reserved |
| 3 | 18 heading reference?, 19 fresh bool |
| 4 | 16 canceled bool |
| 2, 3 | 15 when J, 16 canceled bool, 17 changed I?, 20 template reference? of the same kind |
| 2, 3 | 23 has rule bool, 24 on J, 25 from J, 26 ends J, 27 sets J, 28 paused bool, 29 moved I? |
| 2, 3 | 31 trashed I?, 32 is template bool, 33 next template day I?, 36 pending bool, 38 day the template made it for I?, 39 copy it follows reference? of the same kind, 41 repeat day I? |

J is S containing the JSON encoding of one [saved field](../../docs/data-format.md), or the empty string
for its default. Extensions are the comma-prefixed unknown members of that object in saved order, including
repeated names. A project in Trash or templates still owns its headings and to-dos. Its position is among
the other projects in that collection. A separate trashed to-do may have null parent. Only permanent removal
sets alive to false.

Within each of kinds 10–13 the ID is the first 16 bytes of BLAKE3 over the one-byte parent kind,
parent ID, 16-byte target, U occurrence and name as raw UTF-8 without length. Order each row by pos then ID.

- Tag assignments use the tag ID as target. Today and calendars use a zero target.
- Calendars use the list kind and Inbox ID in the hash, with the identifier as name.
- Extensions use the decoded member name and the scope as a big-endian 128-bit target.
  Scope 35 is the object itself, 30 its rule, 34 its Trash or template wrapper,
  15 the book’s prefs, 16 its Trash and 17 its templates.
- The name is empty where unused. Occurrence counts earlier instances of the same name
  in the same row, starting at zero, so repeated names and calendar identifiers stay distinct.

A loose list (kind 2, field 21 true) has the ID that the same hash gives for parent kind 1, its folder's ID (sixteen zero
bytes outside all folders), a zero target, occurrence 0 and the name `loose`. A device never draws a random ID for one, so
two that were offline write the same list. To-dos in a loose list with another ID show in the derived one of the same folder
as soon as that is there, also if the other one is deleted. Nobody writes their parent for it.

Repeat payload = U every (Day 0, Week 1, Month 2, Year 3), U n (1..999), U anchor (0..31).
Repeat day (41) is 32 times the due date it was written for, plus the day (0..31). If it is there and not null, it counts in place
of that anchor: for that due date the day in it, and for any other the day of the month of the due date. Without a due date, the
day in it. Write it with every new repeat, with every due date of something that repeats and when only the day changes. Write
repeat (9) only when every or n does. So a new date never takes an older repeat along. `repeatDays` in order.json has examples.
Remind (10) is even for a moment: twice the local minute. It is odd for a reminder on the day of a start (15): twice the minute
of that day plus 1. Such a one rings on whatever day the start has, and is silent while that has none. `reminders` in order.json has
examples. Don't write it when only the start changed, unless it would say something else than the app shows then.
What the app changes by itself along with a choice (the place of what was in something deleted, Anytime on leaving a project, the
first date of a repeat if the user named none, a reminder after its start) gets the HLC of the value it replaces and node 2^64 - 1, or that HLC plus 1 if
its node is that already. If that value is missing or a copy, write it as a copy (node 0). If another value has arrived already,
write nothing.
Times are local minutes, due is days, both since 1970. Null maps to absent, folder 0 or next 0.
Parent gives folder of list, list of to-do or to-do of child. Top level has null parent.
Local IDs, next_id, version and the preferences present in 0.3.0 stay local. File contents stay local.
Folder open, reminded, made, starter, given and logged stay local. Never originate folder 5, to-do 11, project 22 or book 6.
If received, preserve and pass through these registers like unknown ones. Never display them.
A client without repeats passes to-do 14, 37, 40 and 41 through in the same way, as the JavaScript one does.
Reopening a repeating to-do deletes an untouched next occurrence: write alive = false and
withdrawn by = the reopened to-do, both with one stamp. The value is its 16-byte ID, then 16 bytes
(HLC and node, both u64 big-endian) for each stamp of an edit in the occurrence, its children or
tags that this client had shown. An edit is any register whose stamp has another node than 0 and
isn't on that list. When completing again brings the occurrence back, write alive = true and withdrawn
by = absent with one stamp. Other fields written with that stamp are no edits, and fields others edited
stay as they are. A client making an occurrence for the first time writes no empty fields.
Write what completing copies into an occurrence, its children and its tags with node 0, in a change of
its own. The exceptions carry the client's node: alive and withdrawn by of the to-do, and any register
that already has an edit known to the client and now gets another value. Leave a register with the same value alone.
A repeating to-do shows without its repeat while stopped (37) is true. Write stopped = true when reopening
a to-do whose next occurrence stays, and false only when the user gives it a repeat after it showed none.
At the head, a withdrawn occurrence that was changed or completed elsewhere, or whose reopened to-do can't carry the series on,
returns: write alive = true on it and stopped = true on the reopened one, both with that same
stamp. Recompute reminded locally when a remote reminder changes, including reminders already past.
For a repeating to-do the ID is the first 16 bytes of SHA-256 over the ASCII label `zonu-sync-v1/next`, the previous
ID and U n, with n = 0. If the book shows a live to-do other than the linked next under it, try n = 1 to 15 in turn.
After those draw a fresh unused random ID. Write previous (40) = the previous ID with it, as a copy.
Key local children by parent, kind and local number. For each copied child of the next occurrence the ID is the first
16 bytes of SHA-256 over the ASCII label `zonu-sync-v1/copy`, the kind as one byte, the ID of the next occurrence and
that of the child it was copied from.
Only what a person changed in the next occurrence before the client first compared it is an edit, field by field and
child by child. Never give a copied register the client's node because another one was edited.
Reuse a live child ID if its parent is the new occurrence. A live collision under a
different parent needs a fresh unused ID. When an ID is reused, every synced
field gets the value of the copy, including defaults, nulls and alive, except done_at (7), canceled (16), pending (36) and next (13). Leave those
four registers alone even on first creation. Absent means empty. If later occurrences
were completed and deleted, reuse can bring back a completed to-do and end the series.
Write alive=0 for known children omitted from the new copy.

A copy that a template gives has the ID of a kind 10–13 member with the copy's own kind as parent kind, the ID of what it was
copied from as parent ID, a zero target, occurrence 0 and the name `copy D`, where D is register 38 in decimal. In a
project that goes for its headings and to-dos too, and in a to-do for its steps and files. Write what the template gave with
the stamp HLC 1 and node 1, only into registers that are absent, and no defaults. Never write alive over a stored alive=0 that way. What
differs from the template is an edit with a usual stamp. If a visible object has the ID already, draw a random one.
If the previous copy was deleted locally between observations, record its deletion before reusing the ID.
An automatic copy appearing outside the Trash does not count as a restore. If a person edited the replacement,
keep those edits on the derived ID. For a project with an unchanged template layout the order of the allocated
numbers identifies even a child that was renamed or removed before its first observation.

If the rule counts after completion (25), the ID has the ID of the copy before it as target and the name `after` instead, also for
what is in it. If the ID is reserved or belongs to an unrelated live row (its predecessor is different or absent),
try occurrence 1, 2 and so on with the same target. Use that occurrence for the contents too. The copy before is the last one that nothing follows yet; if none is left in the book, the deleted one with the
greatest 38, then ID. If the ID that this gives belongs to a copy that was deleted, or that the book has already, take that as the
copy before and go on. Without any copy before, use `copy D`. Register 39 names the copy before. It counts only with 20, and stays as
it is when 20 is cleared. Show the nearest one along 39 that is alive.

S(day) = 65,536 − day, with the day limited to 0–65,535. For such copies:

- What the template gave has the stamp HLC 1 + S(start day) and node 1. It also replaces what is there with a lesser stamp.
- Finishing (7, 16 and 36) or trashing (31) one that was open has the greatest HLC among those registers plus S(day), at most that
  of an edit now, and the device's node. If another device's finish has come but isn't in the book yet, keep that if its day is the
  same or earlier. Otherwise leave its S out of the greatest HLC first.
- When the template moves on, k is S(next day) if it has one.
- If the earlier completion has a pending turn and only the later completion produced a copy, apply the earlier turn
  to that open successor with the same automatic stamp as if both devices had made it. Preserve explicit date edits.

When the app moves a template on by k turns, write the whole rule and 33 with the greatest HLC among
9, 23–29 and 33 plus k, and the advancing device’s node. Reserve room for automatic advances before stamping
a person’s edits. On observing a changed series, the edit stamp is at least that prior greatest HLC plus
2 × FAR + 2 (8,000,002 ticks), capped at MAX_CLOCK. A clock correction thus cannot put a manual edit behind
a device catching up with the previous schedule.

Write done_at (7) and canceled (16) of a list or to-do together whenever either changes, and likewise done (5) and
canceled (16) of a step. Do not write them for a new object that has neither. When the finish minute changes or
the item reopens, write pending (36) with it. A change to pending alone leaves both finish fields alone.
Pending alone says whether a finish waits for the Logbook: write it for everything that waits. A finish without it, also
one that never had the field, is in the Logbook. See [the Logbook and the last look at Today](#the-logbook-and-the-last-look-at-today).
When repeat (9), a rule register 23–29 or, on a template, the next day (33) changes, write all of them with what the
book shows, also defaults. Not for a new object. When the parent of a to-do changes, do so for heading (18). Restoring from Trash clears trashed (31) and writes alive=1 for the item and, for a
project, its headings and to-dos, so that it beats an earlier permanent removal. Compare J values by meaning. Leave
one that differs only in wording, or that can't be read, as it is until the user changes that field.

Array and sidebar order use sibling pos then ID. Positions are nonempty and never end in zero.
- With neither bound use 80 (hex). Two equal positions give null (no room). Reposition
  the later tied siblings before inserting.
- With one bound count down before it or up after it. Read successive four-byte big-endian
  blocks from the left, filling missing bytes with zero. Copy each saturated block (00000000
  counting down, ffffffff counting up). At the first other block subtract or add one, emit
  its four bytes then 80 and stop. Discard any remaining suffix. Worst case for a neighbour
  of N bytes is 4 × floor(N / 4) + 5 bytes, attained counting up past all ff blocks.
  From empty, 10000 consecutive prepends or appends take at most five bytes each.
- Between distinct ordered bounds, read left digits with zero fill and right with 256 fill.
  Copy left digits until the gap exceeds one, then append the floor midpoint. After copying
  across a gap of one discard the right suffix and use 256 fill. At most one byte longer
  than the longer bound. There is no fixed maximum over unbounded insertions.

## Bodies

- Change = node, U op count, then each op in delivery order as kind byte, ID, U HLC,
  U field count, fields (key then payload) in strictly increasing number order.
  Zero ops is valid. Each op has at least one field. Unknown entity kinds (any other byte)
  have self-describing fields. Preserve them without interpreting or displaying them, including
  in snapshots. Sort kinds numerically.
- State = U entity count, then each entity as kind byte, ID, U field count, fields in the same
  order, each field immediately followed by its U HLC and node. Entities strictly increasing
  by (kind, ID), no empty entities. Digest = SHA-256 of state.
- Chunk = snapshot ID, U index (zero based), U count (1..4096), U covers_seq, B slice.
  An empty slice is valid. Concatenate slices in index order to get state. Check every header against the same manifest.
- Keep the greatest stamp per field, except for [seen_day](#the-logbook-and-the-last-look-at-today). On exact ties choose the greater encoded value
  bytewise. Null is below everything. Otherwise compare wire byte then canonical payload
  (including the length for B). Only alive=1 shows. Edits leave alive alone, undo writes 1.
  Show orphans in Inbox, hide children of absent or dead to-dos. Keep original references.
  Every snapshot includes every entity and register, including deleted entities and their
  children. Merge by the same rule. Absence never deletes a local register.
  After merging a snapshot and its tail to head, repair as described below.

### The Logbook and the last look at Today

**Don't let a client that writes near a real book before it does all of this.** The one in `sync/js` merges by these rules, but
it has no to-do logic yet, so whoever builds a writer on it has to add them. What a wrong writer sends reaches every device.

- **Pending (36) alone says whether a finish waits** in its list (true) or is in the Logbook (false, null or absent). If the
  user's setting logs by the day or by hand, write 36 = true with each new finish. With at once, write false. Log Completed
  writes false to everything that waits, and nothing else. Taking it back writes true again.
- A finish without 36 is in the Logbook for everybody, whenever it was. No receiver adds the mark or guesses from a time.
  So a writer that leaves it out sends its finishes straight to the Logbook. Nothing gets lost, but nothing waits either.
- Book 6 is reserved. It was the minute of the last logged finish, which can't mean the same on every device. Nobody writes
  it. Receivers keep it, pass it on and never go by it.
- **Of two values of seen_day (book 5) the later day wins**, whatever their stamps and whoever wrote them. Null is before any
  day. Only equal values go by the stamp. Merge like that everywhere: in changes, in snapshots and in their repair. See "the
  last look at Today never goes back" in merge.json. Never write an earlier day than the one you know, as no one would take it.

## Envelope

Header = byte 1, U key id (only 0), random 12-byte nonce. Append AES-256-GCM ciphertext
and 16-byte tag. AAD = raw ASCII "zonu-sync", byte 1, U key id, kind byte (1 change, 2 chunk),
record ID. Cleartext = U 1, B body, zero bytes to the smallest envelope bucket that fits.
Buckets are powers of two from 256 through 65536, then multiples of 65536 through 262144.
Maximum body 262110 bytes. Check bucket and every pad byte. The v1 sending limit for one
B or S payload is **262069 bytes**. A one-field batch needs 8 node + 1 count + 1 kind +
16 ID + 10 HLC + 1 count + 1 key + 3 length = 41 bytes at maximum HLC. Use this fixed limit
even with shorter stamps. Larger keys need their extra bytes too. Split batches as needed.
Keep a larger value local, report entity and field, and sync the rest. Never truncate it.
Retain its edit stamp locally. Compare it by normal LWW on receive. Use only the last
synced register in snapshots and repairs. State can span chunks, so received snapshot
values need no such limit.

## HTTP

All requests carry Authorization: Bearer as above. Binary bodies, gapless U sequences per book starting at 1,
cursor 0 before the first record. Paths use lower-case hex IDs and unsigned decimal numbers.
Record = ID, kind byte, B envelope. No more than 256 records or 1048576 bytes per request.

- POST /v1/sync?since=C sends U count then change records. Reply = epoch ID, U head, U ack count,
  U seq per input in order, U pull count, then (U seq, record) pairs in increasing order
  after C excluding pushed IDs, bool more, U floor, snapshot ID. **Always** include the
  16-byte ID. All zero means no snapshot and requires floor zero. Only a nonzero ID is
  followed by U chunk count (1..4096). When more, continue from the last returned pair,
  otherwise from head. If C < floor, no writes, both counts and more zero. Recover at floor
  and retry. C > head returns 409.
  Epoch is 16 raw bytes, zero for an unwritten book. Reject a zero epoch when head
  is above zero. Choose a random nonzero epoch at first write. After restoring storage,
  replace every live epoch and drop staging before serving requests.
  Persist epoch with cursor. On mismatch or cursor-ahead 409 keep local state and outbox,
  rejoin at 0, read through head and repair. A 410 stops sync permanently.
- Whenever the current ID is new to this device, including its own upload and even
  at or past the floor, fetch and
  inspect it before publishing. Merge, read the tail again from floor through head and
  repair. Persist repair owed with the cursor at the start of rejoin or snapshot merge.
  Clear only when repairs are saved in the outbox. Restart at cursor 0 if still owed.
- Repair by comparing the server state (checkpoint plus tail, or entire log) with local
  state. Send each missing or losing remote register as an ordinary change using the
  original winning HLC and node. Include winners at equal stamps by the value tie rule.
  Group by writing node. Never restamp. Include tombstones.
- Each sync reply holds at most 256 records and fits 1048576 bytes.
  Return at least one eligible record if any remain,
  with more set if some were deferred. api.json pages assume C and floor zero, no push,
  sequential records starting at 1 and head equal to their count.
- Before advancing from C to D, require one ack per input. The union of acks and returned
  records must cover every sequence in (C,D]. Ignore acks outside this interval for coverage.
  Duplicate inputs can share an ack. No pushed sequence may also appear as a pulled record.
  On a gap fail without advancing. The server can still withhold history, roll back, fork
  views or falsely acknowledge writes.
- Authentication or decoding failure for a known record fails the round. Report
  `damaged record at seq N`. Apply the good prefix and advance only to N−1. Allow further
  pushes. Kind 2 in the change log is damage. Only an explicit human choice can skip a
  damaged sequence. Consume unknown kinds without opening them. Retain skipped sequences.
  Resume from one before the earliest unknown on upgrade. A skipped unknown kind blocks
  publication until recovered by replay or covered by a verified snapshot. An explicit
  skip of a damaged record allows publication. On an epoch change forget that choice
  and ask again if the record is still damaged.
- GET /v1/events?since=C subscribes before reading head. Stream SSE `data: N\n\n` for
  heads above C with comment heartbeats. Pull on connect, reconnect, notification and every
  15 minutes while connected. Reconnect after two heartbeat intervals without activity.
- Publish only at head after inspecting the current snapshot and with no unresolved skips.
  PUT /v1/snapshots/ID/index sends one chunk record, starting at 0. Use a fresh nonzero ID.
  POST /v1/snapshots/ID/commit sends U covers_seq, U count, epoch ID, previous snapshot ID
  (all zero for none). Freeze both IDs before upload. Require every index exactly once
  (identical retries allowed) and floor ≤ covers_seq ≤ head. Compare epoch and previous ID
  with the current pair and publish and compact in one transaction. A mismatch drops that
  upload and returns 412. An identical retry of the current commit succeeds again. Concurrent
  uploads can stage together. After a competing commit, refresh and start over.
- GET /v1/snapshots/ID/index returns one committed record. Authenticate every chunk before
  merging. Verify the same snapshot ID, count and covers_seq = floor in every header, and
  exactly one of each index 0..count−1 at its requested index. Decode the entire state
  before merging and advancing to floor. On supersession (404) pull again. Report damage. In the
  same epoch at or past floor, continue and allow replacement naming that ID. Below
  floor, on join or rejoin, stop. Only on explicit human choice treat it as empty,
  pull from floor, repair and allow replacement. This cannot fill earlier skipped gaps.
  An unknown envelope version or key ID requires an upgrade. Never replace it.
- DELETE /v1/book permanently retires the hash even if the book is absent. All later
  requests get 410.
  Use a new Sync ID for a new book. Successful writes other than sync return 204.

## Trial defaults and retries

- Keep the same ID and bytes across retries. Seal once. Store SHA-256 of the exact envelope
  in the receipt. Identical retries return the original sequence. Different bytes for
  the same live receipt fail the whole push with 422, including after compaction.
  Keep receipts as long as the record exists and for 30 days after compaction. A later retry
  may get a new sequence. LWW still makes it harmless.
- Allow 64 MiB per book plus 64 MiB shared by its uncommitted uploads. Staging expires 24 hours
  after its first chunk. An upload or commit exceeding the quota on its own gets 413.
  Aggregate storage or staging pressure gets 507. SSE heartbeat every 15 seconds.
- Retry transient network errors and 5xx with backoff, except 507. For 429
  wait Retry-After seconds. On snapshot conflict (409 or 412) refresh and restart if needed.
  On push 507 keep the outbox, pull to head without pushing, publish if eligible to free
  space, then retry once. The snapshot may include unsent edits but never held values.
  Report another 507 to the caller. If a snapshot alone is too large, more room or a new book is needed.
  Deleting to-dos frees nothing.
  On 410 keep local data and report the status. Other 4xx errors
  need correction before retry. Error bodies are empty.
