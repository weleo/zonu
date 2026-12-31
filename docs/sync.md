# How Zonu syncs

This is the design of sync between devices, stage 1. **No released Zonu syncs.** The engine is built behind a flag that is
off, nothing runs on a server, and what the README says about privacy stays true until stage 2.

The exact bytes are in `sync/vectors/README.md`, with test vectors beside it. Where this page and that one differ, that one
is right. Things that aren't settled are marked **To be confirmed** and collected [at the end](#to-be-confirmed). Weak points
of the design found while writing are in [Open points](#open-points), numbered O1 to O15.

## What it is

- **Local first.** Every device has all to-dos in its own `zonu.json` and works without a network. Sync only passes changes on.
- **A number instead of an account.** A random Sync ID is everything there is: no name, no email, no password. Whoever has it
  has the to-dos. Whoever loses it can't get it back from us.
- **A server that can't read.** Devices encrypt before they send. The server keeps sealed blobs and hands them on.
- **No lock-in.** No iCloud and no CloudKit. The Mac, the iPhone and a browser can all speak the same protocol.
- **No new dependencies.** The encoding is ours. The cryptography never is: it comes from CryptoKit, WebCrypto and Node.

It isn't a backup, sharing between people, or a way to move attached files. Files stay where they are; only their names and
paths travel.

| | Stage 1 | Stage 2 |
| --- | --- | --- |
| Engine in Blood, off by default | yes | switched on |
| JavaScript codec, test vectors, local test server, benchmarks | yes | |
| This design | yes | kept up to date |
| Pairing, warnings, settings, status in the window | designed here | built |
| iPhone and web client | | built |
| A public server | priced here | set up |

![The path of one edit from one Mac to another](sync-path.svg)

## The Sync ID

16 random bytes, 128 bits, from the system's generator. Written as **40 digits in ten groups of four**:

- The 16 bytes are read as one big number and written with exactly 39 digits, with zeros in front if needed.
- The 40th is a check digit after Damm. It catches every single wrong digit and every swap of two neighbours. Of other
  mistakes, about one in ten gets through.
- Spaces and hyphens don't matter when it is typed. A wrong length, a wrong check digit or a number of 2^128 and more is refused.

### Why this long, and why digits

The number isn't only a login, it is also the source of the key. A service that merely checks an account number can slow
guessing down. Someone who holds a copy of our database can guess on their own machines, as fast as those run. So the number
has to withstand that:

| Form | Strength | Verdict |
| --- | --- | --- |
| 16 digits, as Mullvad uses | 53 bits | Right for a login. As a key it falls in about 58 days, on average, to one machine that tries an assumed 10^9 per second |
| **40 digits** (39 and a check digit) | 128 bits | Chosen |
| Crockford base32, 26 characters and 2 to check | 128 bits | The alternative: shorter by 12, but needs a full keyboard |

Digits win because they can be typed on the phone's number pad, read out in any language and never look like a letter. Most
people will scan a code and never type it. This is one function on each side, so it can still change before stage 2 shows a
number to anyone, and not after.

### Losing it

**Without the number and without a device that still syncs, the data on the server is lost.** Nobody can reset it, us
included. To-dos already on a device stay there and stay readable: they are in `zonu.json` as always. The app has to say this
before it turns sync on ([wording](#wording)).

## Keys

Two values are derived from the Sync ID with HKDF-SHA256, salt `zonu-sync-v1`, 32 bytes each:

| Info | Result | Who sees it |
| --- | --- | --- |
| `token` | The access token `T`, sent as `Authorization: Bearer …` | The device, and the server while it answers a request |
| `key/0` | The encryption key `K0` for AES-256-GCM | Only the device |

The server computes `B = SHA-256(T)`, uses `B` as the name of the book and stores only that. From `T` nobody gets to `K0` or
the Sync ID, and from `B` nobody gets to `T`.

### On the device

The Sync ID goes into the Keychain, not synchronised with iCloud and only for this device. It is never in `zonu.json`, in the
sync file, in a backup or in a log.

On the Mac there are two keychains. Only the newer *data protection* keychain knows "this device only", and
[it needs a properly signed app](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains) with an
entitlement. A build without a Developer ID gets the old file-based one, where every update can look like a different app and
make macOS ask. **Sync should therefore ship only in builds with a Developer ID**, as automatic updates do.

Zonu and Zonu Nightly have separate folders and so separate sync files and Keychain entries. With the same number they are two
devices.

### Room for more keys

Every blob names its key by a **key id**. In stage 1 that is always 0, meaning `K0`, and a device refuses others. Later ids
stand for random keys that are handed to each device in wrapped form:

1. Each device makes a key pair of its own. P-256 is in CryptoKit, WebCrypto and Node alike.
2. A new content key gets the next key id and is wrapped once for every device that may read.
3. Leaving one out is how it is revoked. From then on, blobs carry the new id.

The Sync ID stays the owner's key. An AI agent or a lent device would never get it, only a wrapped key and a token of its own.
Revoking also needs the server to accept several tokens per book, which is an addition and not a change to the blobs.

Rotation protects what is written afterwards. What a device has already read it may have kept. And whoever knows the Sync ID
itself can't be locked out by rotation: that takes a new number and a fresh upload.

## Data format

Binary, compact, and with exactly one valid way to write each value. Decoders refuse anything else, including left-over bytes.

### The envelope

| Part | Size | |
| --- | --- | --- |
| Envelope version | 1 byte | 1 |
| Key id | varint | 0 in stage 1 |
| Nonce | 12 bytes | Random for each envelope |
| Ciphertext | n bytes | AES-256-GCM |
| Tag | 16 bytes | |

AES-256-GCM is the one authenticated cipher that CryptoKit, WebCrypto and Node share. The authenticated data next to it is
`zonu-sync`, the envelope version, the key id, the kind (1 change, 2 part of a snapshot) and the record id. So the server
can't pass one record off as another.

Random 96-bit nonces are safe up to 2^32 encryptions with one key
([NIST SP 800-38D](https://csrc.nist.gov/pubs/sp/800/38/d/final)). At 1,000 envelopes a day, that takes more than
11,000 years.

### Padding

Inside is the schema version, the length of the body, the body and then zeros, until the whole envelope has one of these sizes:
256, 512, 1024 and so on, doubling up to 65,536, then steps of 65,536 up to 262,144 bytes. Whoever watches sees "small", not
how long a title is. A body may have 223 bytes in the smallest envelope and 262,110 in the largest. A decoder checks that the
size is the smallest that fits and that every padding byte is zero.

Ticking off a to-do takes 41 bytes before sealing, and a new title fits the smallest envelope up to 184 bytes.

### Values

| Type | Written as |
| --- | --- |
| Whole number, true or false | Varint, 7 bits per byte, shortest form only |
| Number that may be negative | Zigzag, then varint |
| Text, bytes, reference to something | Length, then the bytes. Text is UTF-8 |
| Nothing | No bytes at all, only in fields that may be empty |

A field starts with `8 × field number + type`. The type says how long the value is, so a device can step over a field it
doesn't know.

### What is in a book

Everything is an *entity*: a kind, a random 16-byte id and numbered fields. Three fields are the same in all: 1 `alive`,
2 `parent`, 3 `pos` (its place among its siblings).

| Kind | Fields besides those | `parent` |
| --- | --- | --- |
| 1 folder | 4 name, 5 open | none |
| 2 list | 4 name | folder, or none |
| 3 to-do | 4 title, 5 starred, 6 created, 7 done at, 8 due, 9 repeat, 10 remind, 11 reminded, 12 note, 13 next, 14 made | list |
| 4 subtask | 4 title, 5 done | to-do |
| 5 comment | 4 text, 5 at | to-do |
| 6 file | 4 name, 5 path | to-do |

The meaning is that of [data-format.md](data-format.md). Times stay local minutes and `due` stays days. So a reminder for 17:00
rings at 17:00 wherever the device is. The Inbox has the same fixed id everywhere (fifteen zero bytes and a one), always exists
and is named by each device in its own language.

### The three things that are encrypted

- A **change** is one device's edits since its last push: the device's node id, then for each entity its id, a time stamp and
  only the fields that changed. Several edits of one field before the push go out as one.
- A **state** is the whole book: every entity, every field with its own stamp, in a fixed order. Two devices with the same
  data therefore have the same SHA-256 over it, which the tests use.
- A **snapshot** is a state cut into up to 4,096 parts. Each part names the snapshot, its place, the count and `covers_seq`,
  the last change it contains.

### How versions may change

| Number | Where | Changes when | A device that doesn't know it |
| --- | --- | --- | --- |
| Envelope version | In the clear | The cipher or the frame changes | Stops, keeps its cursor and asks for an update |
| Key id | In the clear | There is a new key | Asks for the key. In stage 1 it stops |
| Schema version | Inside | An old device would misread the meaning | Stops, keeps its cursor and asks for an update |
| Field number | Inside | Something is added | Keeps the field and passes it on unchanged |
| `/v1` | In the address | The requests change | The old address goes on working for a time |

- Field numbers are never reused, and a field never changes its meaning or type.
- A new field needs a value that stands for "missing", as in `zonu.json`.
- Unknown fields are kept in the sync file with their stamps. They survive merging and go into snapshots, so an old Mac doesn't
  erase what a new iPhone wrote.
- A device never writes a snapshot that covers a record it had to stop at. A blob whose tag is wrong is different: nobody will
  ever open it, so it is fetched once more, then skipped.
- Unknown *kinds* are refused today, which makes the first new kind a hard break (O11).

## Merging

Every field of every entity carries the stamp of its last change. **For each field, the greater stamp wins.** The order of
arrival and duplicates make no difference, so all devices that have seen the same changes show the same book.

A stamp is a *hybrid logical clock*: milliseconds since 1970 and a counter in one number, then the 8-byte node id of the
installation to break ties. A device takes its own clock, or one more than the greatest stamp it has seen, whichever is
greater. So an edit made after seeing another is always later, whatever the clocks say.

In the tables, time runs downwards and both devices start in sync.

### Different fields of one to-do

| Mac | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| Title becomes "Buy rye bread" | | |
| | Due tomorrow | "Buy rye bread", due tomorrow |

### The same field

| Mac | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| 10:00 title "Rye bread" | | |
| | 10:05 title "White bread" | "White bread" |

The later one wins and the other is gone. For a note that is the whole text, not single lines. Merging inside of a text is left
out on purpose: it would be the largest part of the engine for a rare case in a personal list.

### Edit against delete

| Mac | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| 10:00 deletes "Buy bread" | | |
| | 10:05 adds a note to it | Deleted. The note is merged unseen |
| 10:10 ⌘Z | | "Buy bread" is back, with the note |

Only `alive` decides whether something shows, and an edit doesn't touch `alive`. The delete wins in either order until someone
undoes it.

### A clock that is wrong

The iPhone's clock is a year ahead.

| Mac | iPhone (a year ahead) | Everyone ends up with |
| --- | --- | --- |
| | 10:00 title "Rye", stamped 2027 | |
| Receives it, clock moves to 2027 | | |
| 10:05 title "White", stamped 2027 plus one | | "White": the Mac had seen "Rye" |

It goes wrong only between edits that hadn't seen each other:

| Mac (offline) | iPhone (a year ahead) | Everyone ends up with |
| --- | --- | --- |
| | 10:00 title "Rye", stamped 2027 | |
| 10:05 title "White", stamped 2026 | | "Rye", although "White" was later |

A stamp from the future is accepted, because refusing it would lose an edit. The cost is that all devices then count on from
there. A clock that is behind does no harm once the device has synced. A wrong clock is dangerous in one other place: when old
deletes are cleared away (O3).

### After 90 days

| Mac | iPad (offline since January) | Everyone ends up with |
| --- | --- | --- |
| January: deletes "Paint hallway" | | |
| May: the delete is dropped from the snapshot | | |
| | May: comes back online with a changed note that was never sent | "Paint hallway" is back, with the iPad's fields |

An unsent edit brings back what nobody remembers deleting. Something reappearing is better than an edit lost in silence.
Without an unsent edit, the iPad lets the to-do go. Within the 90 days, the delete wins as above.

### Order

`pos` is a string of bytes, and siblings are sorted by it, then by id. Moving one to-do writes one field, not the whole list.
A new place is halfway between its neighbours. Bread is at `40`, Milk at `80`:

| Mac | iPhone (at the same time) | Everyone ends up with |
| --- | --- | --- |
| Puts Eggs between them: `60` | | |
| | Puts Tea between them: `60` | Bread, Eggs, Tea, Milk, or Tea before Eggs: the ids decide, the same everywhere |

If both devices add several in the same place, theirs can end up mixed. A new to-do between two that share a place needs new
places for its neighbours too (O9). Sorting a list by name changes the places of many to-dos, so the engine should move as few
as it can.

### Repairs aren't edits

After merging, a book can have something the app doesn't allow: a to-do in a deleted list, or a repeat without a due date. Each
device repairs what it *shows*, by fixed rules: orphans show in the Inbox, subtasks of a deleted to-do are hidden. The original
stays in the sync file. A repair must never be sent as a change, or two devices could correct each other forever.

## Deletes, snapshots and clearing up

A deleted entity stays as a *tombstone*, `alive = false`, so that a device which was away learns of it.

The server gives every change a number, its *seq*. A device remembers the last one it has: its *cursor*. When many changes have
piled up, a device that has all of them uploads a snapshot and says which seq it covers. After that:

| The server may drop | When |
| --- | --- |
| Changes up to `covers_seq` | Once all parts are there and the snapshot is committed, in one step |
| Older snapshots | At the same moment |
| Parts of a snapshot that was never committed | After a while. **To be confirmed** |
| Anything newer than the snapshot | Never |

`covers_seq` becomes the *floor*. A device whose cursor is below it gets no changes and its push is **not** accepted. It
fetches the snapshot, merges it like any change, sets its cursor to the floor and sends its own changes again.

Tombstones older than 90 days are left out of new snapshots. What a recovering device still has and the snapshot hasn't, it
drops, unless it holds unsent edits. In that case it sends the whole entity again, `alive` included. That rule deletes on the
word of a snapshot, so it needs two guards (O4).

When to make a snapshot is up to the engine. A sensible start is 1,000 changes or 1 MiB since the last one, plus a short random
wait so that two devices don't do it at once. **To be confirmed.**

**Later:** an encrypted sign of life per device, saying how far it has read. Tombstones could then wait for every known device
instead of 90 days. It can be a new record kind, without changing anything above.

## From today's `zonu.json`

`zonu.json` stays exactly as it is. The app keeps its small numbers as ids, and the array order as order. An older Zonu, or
one without sync, opens the file as before.

The engine keeps a **file of its own** beside it (name **to be confirmed**). It holds:

- which local number is which sync id,
- the stamp of every field, and tombstones,
- a *shadow*: what the book looked like when it was last in step,
- fields this version doesn't know,
- the cursor, the node id, and changes that haven't been sent.

The engine compares the book with the shadow and turns the differences into changes. That finds edits however they came about:
in the app, by hand in the JSON, or by an older Zonu. If the sync file is lost, the device joins again as if it were new.

### What stays on the device

| Not synced | Why |
| --- | --- |
| `prefs`: wallpaper, sounds, Dock icon, which smart lists show, hidden sidebar | A matter of the device |
| `version`, `next_id`, all local numbers | Bookkeeping |
| The Inbox's name | Follows the device's language |
| What is in attached files | Zonu never had it |
| **Synced, though it arguably shouldn't be:** folder `open`, `reminded` | O12 and O6 |

A file's `path` is synced as it is. On another device it normally leads nowhere: the row shows the name and says the file isn't
there. The other device must keep the path, because on the first one it still works.

### Two Macs that both have to-dos

Both turn sync on with the same number. The first uploads its book. The second joins:

| | What happens |
| --- | --- |
| To-dos and lists | Both sets are kept. Nothing is compared by title, nothing is thrown away |
| Inbox | One Inbox with the to-dos of both, thanks to the fixed id |
| Two lists called "Groceries" | Stay two lists. Merging them is quickly done by hand and hard to undo |
| Examples of a fresh install | Would be there twice. If the joining book is still nothing but untouched examples, it is replaced |
| The same file copied to both Macs earlier | Would double everything (O14) |
| Settings | Each Mac keeps its own |

Before joining, Zonu makes a backup of the book as it is.

### Backups

Backups stay local and contain neither the Sync ID nor the sync file. With sync on, **Restore from Backup** isn't a local
matter any more. The engine sees a book in which newer to-dos are missing and old texts are back, and sends that on:

| Mac | iPhone | Everyone ends up with |
| --- | --- | --- |
| Restores Monday's copy | Has a to-do from Tuesday | The state of Monday. Tuesday's to-do is deleted everywhere |

That is what restoring means, but it has to be said first: "This changes your other devices too." Tuesday's to-do is still in
the copy **Before restore**. The comparison has to run right after the restore, before the next edit, because the old book hands
out numbers again that the sync file already knows (O13).

A book that was **damaged or missing** is not a restore. Zonu may open an empty Inbox then, and comparing that with the shadow
would delete everything everywhere. In that case the engine must forget the shadow and join as a new device (O2).

## The server

HTTPS, binary bodies, `Authorization: Bearer` on every request. A record is an id, a kind and an envelope.

| Request | What it does |
| --- | --- |
| `POST /v1/sync?since=C` | Push and pull in one. Sends up to 256 changes, or none. The answer has the newest seq, the seq of each change sent, the changes after `C` that others made, whether there are more, and the floor |
| `GET /v1/events?since=C` | Stays open and says `data: 43` when there is something newer than `C`. Never any content |
| `PUT /v1/snapshots/ID/index` | Uploads one part |
| `POST /v1/snapshots/ID/commit` | Makes the snapshot valid and moves the floor, in one step |
| `GET /v1/snapshots/ID/index` | Fetches one part. If a newer snapshot has replaced it, pull again |
| `DELETE /v1/book` | Removes everything under this number |

If `C` is below the floor, `POST /v1/sync` writes nothing, acknowledges nothing and names the snapshot instead. A `C` beyond the
newest seq is refused: the server has lost or deleted something, and the device must not carry on as if nothing had happened
(O10).

**Sending twice is harmless.** The record id is made once per change and kept until the server has answered. The same id again
returns the seq it already has.

| Limit | Value |
| --- | --- |
| Envelope | 262,144 bytes |
| Request | 256 records and 1,048,576 bytes |
| Snapshot | 4,096 parts |
| Storage per book | **To be confirmed** |
| Requests per book and per IP address | **To be confirmed** |

Too many requests are answered with 429 and `Retry-After`. The other status codes are **to be confirmed**. After an error, a
device keeps its changes, waits, and doubles the wait each time with some chance added.

### What the server sees

| It sees | It doesn't see |
| --- | --- |
| The book's name `B`, and `T` during a request | The Sync ID, the key |
| Record ids, kinds and seqs | Titles, notes, dates, names of lists and files |
| Sizes, in steps | How long a text is, how many edits are in a change |
| When something arrives, and how often | Whether it was an edit, a tick or a delete |
| IP addresses, and so roughly the place, and which devices belong together | Names, email addresses, device names |
| The size of snapshots, and so roughly that of the book | How many to-dos there are |

This is little but not nothing: it shows when somebody is awake. The server should keep no request logs of its own beyond what
limiting needs. The host still sees IP addresses, and the privacy page has to say so.

## In real time

The channel says one thing only: "there is something new, up to 43". The data comes by a normal pull. So a lost message does no
harm, and any channel will do.

### What Vercel offers

Read on 31 December 2026:

| Question | Answer | Page |
| --- | --- | --- |
| Streaming and Server-Sent Events | Yes. Vercel suggests SSE for updates in one direction | [WebSockets, table of use cases](https://vercel.com/docs/functions/websockets) |
| WebSockets | Yes, on all plans. Generally available since 20 October 2026 | [Changelog](https://vercel.com/changelog/websocket-support-is-now-generally-available) |
| How long a connection lasts | Hobby 300 s. Pro 300 s by default and up to 800 s; 1,800 s in beta. The same for both kinds | [Limits](https://vercel.com/docs/functions/limitations#max-duration) |
| What it costs while idle | Memory for as long as the instance has any open request. CPU only while code runs | [WebSockets, pricing](https://vercel.com/docs/functions/websockets#limits-and-pricing) |
| Many connections on one instance | Yes, they share its memory. No number is published. All share 1,024 file descriptors | [Fluid compute](https://vercel.com/docs/fluid-compute#optimized-concurrency), [limits](https://vercel.com/docs/functions/limitations#file-descriptors) |
| Reaching other instances | Not built in. Two devices can be on different instances, so a store in between has to tell them | [WebSockets, state](https://vercel.com/docs/functions/websockets#manage-persistent-state) |

### Recommendation: Server-Sent Events

| | SSE | WebSocket | Asking regularly |
| --- | --- | --- | --- |
| Direction | Server to device, which is all we need | Both | |
| Cost and time limits on Vercel | The same | The same | Per request |
| Server code | Plain Node | Needs a package such as `ws`: Node has no WebSocket server built in | Plain Node |
| Token in a browser | `fetch` with a header and a stream | Can't set a header | `fetch` |
| Networks that get in the way | It is a normal answer | Some block the upgrade | Always works |

A WebSocket would pay off if edits themselves went through it. They don't need to: the push takes its own quick request.

- **The server ends the stream itself after about 780 seconds**, before Vercel cuts it off at 800. The device connects again
  with its cursor, after a short random wait. Nothing is missed, because the first thing the server does is compare cursors.
- **Connected only while it matters:** while Zonu is in front, and for five minutes after. Otherwise it pulls every 15 minutes,
  and at once when it comes to the front, the Mac wakes up or the network returns. [Cost](#hosting-and-cost) is the reason.
- **Fallback:** if the stream fails three times in a row, pull every 60 seconds while in front.
- If `EventSource` is used in a browser it can't send the token. The web client should read the stream with `fetch`.

### Between instances

| | Redis pub/sub | Postgres `LISTEN`/`NOTIFY` |
| --- | --- | --- |
| Needs | One more service | Nothing more |
| Connections | One per instance | One *direct* connection per instance: it doesn't work [through Neon's pool](https://neon.com/docs/connect/connection-pooling) |
| When the database sleeps | Not affected | [Listeners are forgotten](https://neon.com/docs/reference/compatibility) |
| Also useful for | Counting requests for the limits | |

Recommendation: Redis, one channel per book, subscribed only while a device of that book is connected to the instance. If a
message gets lost, the next pull brings the change. For the first test with few people, `LISTEN`/`NOTIFY` would do.

## Threats

| Who | Gets | Doesn't get |
| --- | --- | --- |
| Someone with a copy of the database | Sealed blobs, sizes, times, `B` | Content, `T`, write access |
| A curious server or host | The above, `T`, IP addresses and habits | Content |
| A malicious server | Can also delete, hold back or repeat | Content. It can't forge or alter an edit either |
| Someone on the network | That a device talks to Zonu, when and how much | Everything inside TLS |
| Someone with `T` alone | Can fetch sealed blobs, add junk, delete the book | Content |
| Someone with an unlocked device | Everything. `zonu.json` isn't encrypted; FileVault protects a Mac that is off | |
| **Someone with the Sync ID** | **Everything, from anywhere, unnoticed:** read, change, delete | |
| Someone who mistypes a number | An empty book, if the check digit fits by chance | Another person's book: the chance is about that of guessing a key |

A leaked number can't be blocked. The way out is a new number: upload the book under it, delete the old one, and pair the
devices again.

### What a bad server can do

| | Harm | Does the device notice? |
| --- | --- | --- |
| Change a blob, or swap two | None | Yes, the tag doesn't fit |
| Repeat old changes | None, merging twice changes nothing | Not needed |
| Send in a different order | None | Not needed |
| Hold back changes | Devices drift apart | **No.** Later: a digest of the state inside the encrypted records |
| Go back to an older state | New devices get old data | Yes on devices that were further on: the newest seq is below their cursor. No on a new device |
| Offer an old snapshot to a device that was away | Could make it drop newer to-dos | Yes with the check in O4, because `covers_seq` is inside the encryption |
| Delete everything | Nothing on the devices, sync stops | Yes |

The devices' own books are what counts. A bad server can stop sync, but with the guards of O2 and O4 it can't empty a Mac.

### A free service without accounts

Anyone can invent numbers and store sealed bytes. The answers:

- A quota per book, and limits per book and per address, checked before the body is read where possible.
- A separate, tighter limit for *new* books per address. Pulling never creates one, only a push does.
- What Vercel's firewall refuses isn't billed as a [CDN request or traffic](https://vercel.com/docs/vercel-firewall/vercel-waf/usage-and-pricing).
- Books that no device has asked for in 12 months are deleted. The to-dos are still on the devices.
- A spending limit at the host, so that an attack ends in a pause and not in a bill.

### Out of scope

A device controlled by malware, someone forcing the number out of a person, hiding *that* somebody uses Zonu, and quantum
computers (the symmetric parts hold up; wrapped keys would need another look). In the web client the server also delivers the
code, so one has to trust it more than with the app. That has to be said there.

## Pairing and the warning

Designed here, built in stage 2.

1. **Settings → Sync → Turn on sync.** Two ways: *This is my first device* and *I already have a number*.
2. **First device:** the warning, then the number with a code to scan. **Continue** works once it has been saved, printed or
   copied, or the box is ticked. Only then does anything leave the Mac.
3. **Another device:** scan the code inside Zonu or type the 40 digits. Each group is checked for length as it is typed, the
   whole at the end. If there is nothing under the number, Zonu says so and creates nothing.
4. If both have to-dos, Zonu shows how many there are on each side before it puts them together.

The code holds only the digits and no web address, so that a camera app can't send the number to a website or into its
history. 40 digits fit the smallest kind of QR code at its lowest level of error correction. The number is hidden in Settings until asked for, and a copied number is
cleared from the clipboard after a minute if it is still there.

**Save** writes a text file with the number, the date and one sentence on what it is for. **Print** puts the number and the code
on one page.

**Leaving** has two buttons. *Turn off on this device* forgets the number and the sync file and keeps the to-dos. *Delete from
the server* also removes the book there. The other devices then stop syncing and keep their to-dos.

### Wording

A proposal, in the style of `core/words.blood`:

| Where | English | German |
| --- | --- | --- |
| Name | Sync number | Sync-Nummer |
| Warning, title | This number is your only key | Diese Nummer ist dein einziger Schlüssel |
| Warning, text | Your to-dos are encrypted with it before they leave this Mac. We don't know the number and can't reset it. If you lose it and have no device left that syncs, what is on the server is gone. | Damit werden deine To-dos verschlüsselt, bevor sie diesen Mac verlassen. Wir kennen die Nummer nicht und können sie nicht zurücksetzen. Verlierst du sie und hast kein Gerät mehr, das synchronisiert, sind die Daten auf dem Server verloren. |
| Warning, second text | Anyone who has it can read and change all your to-dos. Keep it like a house key. | Wer sie hat, kann alle deine To-dos lesen und ändern. Pass auf sie auf wie auf einen Hausschlüssel. |
| Tick box | I've put the number in a safe place | Ich habe die Nummer sicher aufbewahrt |
| Buttons | Save… · Print… · Copy | Sichern … · Drucken … · Kopieren |
| Nothing found | There is nothing under this number yet. Check it, or start on your first device. | Unter dieser Nummer ist noch nichts. Prüf sie, oder fang auf deinem ersten Gerät an. |
| Typing mistake | That number isn't right. Check the digits. | Diese Nummer stimmt nicht. Schau die Ziffern nochmals durch. |
| Joining | This Mac has 42 to-dos, the other devices have 120. Zonu keeps them all. | Auf diesem Mac sind 42 To-dos, auf den anderen Geräten 120. Zonu behält alle. |
| Restore | This changes your other devices too. | Das ändert auch deine anderen Geräte. |
| Turn off | Turn off on this device. Your to-dos stay here. | Auf diesem Gerät ausschalten. Deine To-dos bleiben hier. |
| Delete | Delete from the server. Your devices keep their to-dos and stop syncing. | Vom Server löschen. Deine Geräte behalten ihre To-dos und synchronisieren nicht mehr. |

## Speed

There is no timer on the fast path. The first edit goes out at once. What piles up during that round trip goes out together
as the next change. The answer to a push already carries what others have done.

These are **targets, not results**:

| What | Target | How it is measured |
| --- | --- | --- |
| Edit on one device until the other has it, same Mac | p50 10 ms, p95 30 ms | Two engines and the test server over loopback, 1,000 edits, from the edit to the merged book |
| The same over the internet | p50 150 ms, p95 400 ms | In stage 2, from a home connection to the chosen region |
| Bytes for one small edit, bodies only | At most 300 up, 300 down | Counted by the server |
| Time for one incremental sync, same Mac | p95 10 ms | As above, one request |
| First sync of a book with 10,000 to-dos | 1 s and 5 MB | An empty device with a made-up, repeatable book |
| Server CPU per push | 1 ms | CPU time of the process over 10,000 pushes, without the store |
| Encryption | 500 MB/s | Envelopes of 262,144 bytes, one thread, CryptoKit and WebCrypto separately |
| Comparing a book of 10,000 with its shadow | 8 ms | Engine alone, one edit in it. This may run on the main thread, so it has to fit into a frame at 120 Hz |
| Merging a state of 10,000 to-dos | 50 ms | Engine alone, off the main thread |

By the layout, one small edit is a 276-byte body up and 6 to 40 bytes back. HTTP headers come on top and are larger than one
would like; keeping the connection open is what helps.

Every number names the Mac, the system, the versions and the method, as in [benchmarks.md](benchmarks.md). Benchmarks take
seconds and don't run on GitHub.

### Measured

**Nothing yet. To be confirmed:** the numbers come from the engine and from `sync/bench`.

| What | Result | Mac, versions, date |
| --- | --- | --- |
| Edit to other device, p50 and p95 | | |
| Bytes and time for one incremental sync | | |
| First sync of 10,000 to-dos, bytes and time | | |
| Server CPU per push | | |
| Encryption | | |
| Comparing and merging 10,000 to-dos | | |

## Hosting and cost

The plan: one Vercel project of its own at an address like `sync.zo.nu`, separate from the website, so that neither can take the
other down. Region Frankfurt. Changes, snapshots and seqs in Neon Postgres in the same region, Redis from Upstash for messages
and limits. Nothing of this exists yet.

Postgres because giving out seqs, storing changes and moving the floor have to happen in one transaction. Vercel Blob would be
cheaper per gigabyte, but storage isn't what costs money here.

### Prices

All read on **31 December 2026**, in US dollars without tax, Vercel for Frankfurt (fra1):

| What | Price | Source |
| --- | --- | --- |
| Vercel Pro | $20 a month with one seat, including $20 of usage | [Pro plan](https://vercel.com/docs/plans/pro-plan) |
| Active CPU | $0.184 per hour | [Frankfurt](https://vercel.com/docs/pricing/regional-pricing/fra1), [Functions](https://vercel.com/docs/functions/usage-and-pricing) |
| Provisioned memory | $0.0152 per GB and hour. An instance has [2 GB](https://vercel.com/docs/functions/configuring-functions/memory) or more | The same |
| Invocations | $0.60 per million | [Functions](https://vercel.com/docs/functions/usage-and-pricing) |
| CDN requests | $2.60 per million | [Frankfurt](https://vercel.com/docs/pricing/regional-pricing/fra1) |
| Data to the device | $0.15 per GB | The same |
| Data between CDN and function | $0.06 per GB | The same |
| Both CDN items at a flat rate instead | $20 for 10 million requests, $100 for 50, $300 for 150 | [Flat Rate CDN](https://vercel.com/docs/pricing/flat-rate-cdn) |
| Firewall rate limiting, optional | $0.65 per million requests let through | [Frankfurt](https://vercel.com/docs/pricing/regional-pricing/fra1) |
| Vercel Blob, for comparison | $0.025 per GB, $5.40 per million writes | The same |
| Neon Launch | $0.106 per CU and hour, $0.35 per GB and month, $0.20 per GB for restoring. 500 GB of traffic included | [Neon](https://neon.com/pricing) |
| Upstash Redis | $0.20 per 100,000 commands, or fixed: $10 (250 MB), $20, $100 (5 GB), $200, $400 a month | [Upstash](https://upstash.com/pricing/redis), [limits](https://upstash.com/docs/redis/overall/billing) |

Neon and Upstash can be [billed through Vercel](https://neon.com/docs/guides/vercel-overview). That their prices are the same
there wasn't checked.

### Assumptions

None of these is measured. They are here so that they can be replaced.

| Per user | Low | Expected | High |
| --- | --- | --- | --- |
| Pushes a day | 10 | 30 | 80 |
| Pulls because another device pushed | 5 | 15 | 80 |
| Starts and wake-ups a day | 5 | 10 | 20 |
| Pulls in the background a day (every 15 min) | 16 | 32 | 64 |
| **Hours a day with an open event stream, all devices together** | 0.5 | 1.5 | 3 |
| Stored, with overhead | 0.1 MB | 0.5 MB | 2 MB |
| **For the server** | | | |
| **Open streams per 2 GB instance, on average** | 500 | 100 | 20 |
| CPU per request | 2 ms | 5 ms | 15 ms |
| Neon size, always on, at 1,000 and 100,000 users | 0.25 and 1 CU | 0.25 and 2 CU | 0.5 and 8 CU |
| Redis plan at 1,000 and 100,000 users | $10 and $10 | $10 and $100 | $20 and $400 |

In all cases: a month has 30 days, 730 hours for what is always on. A stream reconnects every 780 seconds. A request moves 2 KB
with headers and takes 50 ms, five at a time per instance. A heartbeat every 30 seconds takes 0.05 ms of CPU. Snapshots move
1 MB per user and month. Neon's history for restoring is counted as large as the data. At least one instance is always awake. For the CDN the cheaper of the two prices is taken. The Pro plan
is counted in full, although the website may already pay for it.

### The sum

Expected case with 100,000 users, step by step:

| Item | Arithmetic | A month |
| --- | --- | --- |
| Requests | 100,000 × 30 × (30 + 15 + 10 + 32 + 6.9 reconnects) | 282 million |
| Open streams | 100,000 × 30 × 1.5 h | 4.5 million hours |
| **Memory** | (4.5 million ÷ 100 + 783 h for requests) × 2 GB × $0.0152 | **$1,392** |
| CPU | (282 million × 5 ms + 540 million heartbeats × 0.05 ms) × $0.184 per hour | $73 |
| Invocations | 282 × $0.60 | $169 |
| CDN | 282 × $2.60 + 664 GB × $0.15 | $832 |
| CDN to function | 664 GB × $0.06 | $40 |
| Neon | 2 CU × 730 h × $0.106 + 50 GB × $0.55 | $182 |
| Redis | 695 million commands, about 264 a second: fixed plan | $100 |
| Pro plan | $20, less $20 of usage included | $0 |
| **Together** | | **about $2,790** |

| Users | Low | Expected | High |
| --- | --- | --- | --- |
| 1,000 | $56 | **$63** | $229 |
| 100,000 | $595 | **$2,790** | $18,300 |
| Per user and month at 100,000 | 0.6 cents | 2.8 cents | 18 cents |

With 1,000 users nearly everything is a fixed cost: the plan, a small database, Redis and one instance that is awake.

### What drives it

**Idle event streams.** They pay for memory while nothing happens. The two assumptions that matter are how many hours devices are
connected and how many streams share an instance. Vercel publishes no number for the second. For 100,000 users, all else as
expected:

| | 500 per instance | 100 | 20 |
| --- | --- | --- | --- |
| Connected 1.5 h a day, as recommended | $1,690 | $2,790 | $8,260 |
| Connected 10 h a day, whenever Zonu runs | $3,340 | $10,630 | $47,100 |

An hour with an open stream costs as much as about 78 requests, at 100 streams per instance. So a stream is the right thing
while somebody is looking, and asking every 15 minutes is the right thing when nobody is.

Cheaper fallbacks, in this order:

1. Shorten the time connected after Zonu goes to the back, and pull less often there.
2. No stream at all, but a pull every minute while in front: about $2,320 instead of $2,790, and up to a minute's delay. At 20
   streams per instance that saves two thirds, at 500 it costs more than the stream.
3. A small server of its own, outside of functions, only for the events. It needs nothing but `B` and a number, holds many idle
   connections at a flat price and can fail without harm. Not priced here, because no offer was checked.

**Before opening to the public:** one load test on Vercel with idle streams, to replace the 20 to 500 by a number.

Vercel's limits fit the protocol: a request may have
[4.5 MB](https://vercel.com/docs/functions/limitations#request-body-size) and ours has at most 1 MiB. Answers have the same
4.5 MB limit unless streamed, which needs a rule of ours (O15).

## Later: AI

People will want an assistant that adds, changes and clears up to-dos. The server can't offer that, because it can't read.
Two ways remain.

| | A local MCP server in the app | An agent as a device of its own |
| --- | --- | --- |
| Where it runs | On the Mac, only while Zonu runs | Anywhere |
| Where data is readable | On this Mac, and in the agent it is given to. If its model runs in the cloud, it goes there | On the agent's machine |
| Key | None. The app does the work | Its own token and its own wrapped key, never the Sync ID |
| Taking access away | A switch | Drop its token and hand out a new content key to the others |
| Needs | An addition to the app | Several tokens per book, wrapped keys |

**Recommendation: the local server first.** No key leaves the app, and it needs nothing from sync.

**The room for the second is there already:**

- The *key id* in every envelope. An agent's changes and what it may read can use id 1, 2 and so on.
- The key id is part of the authenticated data, so a blob can't be moved to another key.
- New record kinds can carry wrapped keys and the list of devices, once unknown kinds are skipped and not refused (O11).
- The *node id* in every change says which installation wrote it.

What doesn't fit yet: today's one key opens the whole book, so an agent for a single list needs a key for that list. That is a
design of its own.

| Risk | Answer |
| --- | --- |
| **Prompt injection.** A pasted note or a mail turned into a to-do contains orders for the agent | Text from to-dos is data, never an instruction. Deleting and anything going outside needs a yes |
| **How far it can reach.** One mistake reaches all devices in a second | Reading, adding and changing allowed separately. No "delete all". A brake after a number of changes per minute |
| **Taking access away** | Stops the future, not what was already read |
| **Knowing what happened** | The node id tells who wrote a field last. A real log of who did what, with undo for one agent's changes, has to be added. A node id proves nothing against someone who has the key |

## What stage 2 needs

- **App:** settings, pairing, the warning, a small sign when something is wrong, a rule for a field that changes while somebody
  types in it.
- **iPhone:** the same engine. Background time is short there, so the pull on opening counts most.
- **Web:** the JavaScript codec, a place for the number in the browser, and an honest word about trusting the page.
- **Server:** the store for Postgres and Redis, limits, spending cap, the load test, monitoring without content.
- **Text:** the README's Privacy section, the website's privacy page, [data-format.md](data-format.md). IP addresses are personal
  data under the GDPR, so the page has to name the hosts.
- **A review of the cryptography** by someone who hasn't built it.

### Decisions for Leonard

| | Question | Recommendation |
| --- | --- | --- |
| 1 | 40 digits or 28 letters and digits? Final once people have numbers | 40 digits |
| 2 | Real time always, or only while Zonu is in front? | In front and five minutes after. Always-on costs about four times as much at 100,000 users |
| 3 | Free for everyone? | Yes to begin with, with a quota and a spending limit. Look again at 10,000 users |
| 4 | Vercel for the event streams too? | Yes, after a load test. Keep the small separate server as a way out |
| 5 | Where is the data? | Frankfurt, functions and database |
| 6 | Delete books nobody has used for 12 months? | Yes, and say so when sync is turned on |
| 7 | Keep both when two Macs with to-dos join, lists of the same name included? | Yes |
| 8 | Should a reminder that rang on the Mac stay quiet on the iPhone? | No. Each device rings (O6) |
| 9 | Sync only in builds with a Developer ID? | Yes |

## Open points

Found while writing. The tables above describe the design as it is being built, and these are proposals. *Bytes* says whether
the wire format or its vectors would change.

| | What goes wrong | Proposal | Bytes |
| --- | --- | --- | --- |
| **O1** | **Places grow without end at the top of a list, and new to-dos go on top by default.** With the reference codec, each step to the top or the end adds a bit: after 10,000 the last place has 1,250 bytes and all together 6.3 MB. That alone breaks the target for the first sync | At an open end, count instead of halving: a 4-byte number, one less or one more than the neighbour's first 4 bytes, then `80`. Always 5 bytes. Halving stays for the middle | `order.json` |
| **O2** | A damaged or missing `zonu.json` can open as an empty Inbox. Compared with the shadow, that deletes everything on all devices | After a damaged, missing or unreadable book, forget the shadow and join as new. Also stop and ask when a comparison would delete more than 20 to-dos and more than half | no |
| **O3** | The device that makes the snapshot decides by its own clock what is older than 90 days. If it is a year ahead, it drops fresh tombstones, and deleted to-dos come back | Use the earlier of its own clock and the `Date` of the server's answer | no |
| **O4** | "Drop what the snapshot hasn't" lets one bad snapshot delete to-dos | Only if this device was away for more than 90 days and `covers_seq` isn't below its cursor. Otherwise keep and send again. Make a backup first | no |
| **O5** | A sync file copied to another Mac, by Migration Assistant or Time Machine, gives two devices one node id. The same stamp can then stand for two values, and the reference codec stops with an error | Keep the node id in the Keychain for this device only too, and make a new one if they differ. If stamps are equal, the greater value by bytes wins | vector for the tie |
| **O6** | `reminded` is synced. If the Mac's clock is a few seconds ahead, it can silence the reminder on the iPhone in your pocket | Don't send field 11. A device that receives a reminder already past marks it itself | no, stays reserved |
| **O7** | A repeating to-do ticked off on two devices offline makes the next one twice | Derive the next one's id: the first 16 bytes of SHA-256 over `zonu-next` and the id of the one before. If that id is in use by a living to-do, take a random one | no |
| **O8** | When a to-do's tombstone goes, its subtasks, comments and files stay in every snapshot forever. When it comes back, they aren't sent again | Leave out children together with their to-do, and send them again with it | no |
| **O9** | Two siblings with the same place have nothing between them. The reference codec refuses | Give the later ones of the group new places first | no |
| **O10** | After "delete from the server", another device must not fill the book again unasked, nor mistake the deletion for a fault | Remember deleted books by `B` for 90 days and answer 410. Answer 409 if the cursor is ahead. On both, stop and ask | no, status codes |
| **O11** | A change with an unknown entity kind is refused as a whole, so the first new kind stops all older devices | Keep unknown entity kinds as they are, unseen. Skip unknown record kinds | decoder and vectors |
| **O12** | Folder `open` is synced. Opening one on the phone opens it on the Mac, and folders that open while something is dragged over them cause traffic | Treat it as part of the sidebar's state and don't send field 5 | no, stays reserved |
| **O13** | A restored book has an older `next_id` and gives out numbers the sync file already uses | Compare right after restoring, forget numbers that are gone, and raise `next_id` above all known ones | no |
| **O14** | Someone who copied `zonu.json` to a second Mac gets everything twice when both join | When joining, take over the id of an exact twin: same kind, same list name, same fields, created in the same minute | no |
| **O15** | 256 changes of up to 256 KiB are 64 MiB in one answer. Vercel stops at 4.5 MB | Limit an answer to 1 MiB, or one record, and set *more* | no |

O1, O2 and O4 should be settled before anyone turns the flag on: O1 because numbers already given can't be shortened easily,
O2 and O4 because they can lose to-dos.

## To be confirmed

- The storage quota, the request limits and the full list of status codes.
- When parts of an uncommitted snapshot are thrown away.
- What starts a new snapshot.
- The name of the engine's own file.
- All measured numbers.
