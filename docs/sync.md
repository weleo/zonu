# How Zonu syncs

This is the design of sync between devices, stage 1. **No released Zonu syncs.** The engine is built behind a flag that is
off, nothing runs on a server, and what the README says about privacy stays true until stage 2.

The exact bytes are in `sync/vectors/README.md`, with test vectors beside it. Where this page and that one differ, that one is
right. This page follows its revision 5 (commit `15700a5`), the last one for stage 1. Things that aren't settled are marked **To
be confirmed** and collected [at the end](#to-be-confirmed). What the design doesn't solve yet is in [Open
points](#open-points).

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
sync file, in Zonu's own backups or in a log. What that is worth:

- **On the Mac the app has to ask for the right keychain.** Only the *data protection* keychain knows "this device only". An app
  has to [select it explicitly and be signed with an access
  group](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains). Otherwise the item lands in the old
  file-based keychain, where an update can look like a different app and make macOS ask. **Sync should therefore ship only in
  builds with a Developer ID**, as automatic updates do.
- **Separate folders don't separate Keychain items.** Zonu and Zonu Nightly need items with different names. With the same
  number they are two devices.
- **"This device only" isn't "never copied".** Such an item [can be part of a device
  backup](https://support.apple.com/en-sg/guide/security/secb0694df1a/web), protected so that it is useless on another device.
- **The to-dos themselves are readable on the device.** `zonu.json`, Zonu's backups, the sync file, and a number that somebody
  saves or prints are not encrypted by Zonu.

### Room for more keys

Every blob names its key by a **key id**. In stage 1 that is always 0, meaning `K0`, and a device refuses others. Later ids
stand for random content keys that are handed out in wrapped form. The plan, none of it built:

1. Each device makes a key pair. P-256 is in CryptoKit, WebCrypto and Node alike. A device that already belongs confirms the
   new one's public key. Otherwise the server could slip in one of its own.
2. A new content key gets the next key id and is wrapped once for every device that may read.
3. **It is always wrapped under a key derived from the Sync ID as well.** Without that, the saved number alone could no longer
   open the book once all devices are lost, and that is the promise made to people.
4. Wrapped keys stay for as long as any blob needs them, also after clearing up.
5. Revoking means: the server drops that device's token, and a new content key goes to the others. A device that comes back with
   unsent edits first fetches the new key and seals them again. What arrives under the old key after the change is reported and
   not merged.

An AI agent or a lent device would never get the Sync ID, only a wrapped key and a token of its own. The server has to accept
several tokens per book for that, which is an addition and not a change to the blobs.

Rotation protects what is written afterwards. What a device has already read it may have kept. And whoever knows the Sync ID
can always unwrap the new key: that takes a new number and a fresh upload.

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

Random 96-bit nonces are good for up to 2^32 encryptions with one key
([NIST SP 800-38D, 8.3](https://nvlpubs.nist.gov/nistpubs/Legacy/SP/nistspecialpublication800-38d.pdf)). That counts **all devices
together**, changes and parts of snapshots alike. At 1,000 envelopes a day in one book it takes more than 11,000 years.

### Padding

Inside is the schema version, the length of the body, the body and then zeros, until the whole envelope has one of these sizes:
256, 512, 1024 and so on, doubling up to 65,536, then steps of 65,536 up to 262,144 bytes. That hides the exact length and not
the size class: a long note looks larger than a tick, and one that grows past a step can be seen doing so. A body may have 223
bytes in the smallest envelope and 262,110 in the largest. A decoder checks that the size is the smallest that fits and that
every padding byte is zero.

Ticking off a to-do takes 41 bytes before sealing, and a new title fits the smallest envelope up to 184 bytes
(183 once the clock's number is at its longest).

One text or byte string may have up to **262,069 bytes** to be sent, which is what fits one envelope with everything around it. In
a field with a number above 15 it is a few bytes less, because the number itself takes more room. An edit of several long texts is
split over several records.

A longer note is possible in Zonu, by pasting. It is *held back*: it stays on this device in full, also across restarts,
everything else syncs, and the app is told which to-do it is. Nothing is cut. It keeps the time of its edit and competes like
any other: a newer note from another device replaces it, an older one doesn't. Snapshots and repairs carry the note as last
synced, never the one held back. The limit is for sending only: a longer value that arrives in a snapshot is taken as it is.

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

Everything is an *entity*: a kind, a 16-byte id and numbered fields. Three fields are the same in all: 1 `alive`,
2 `parent`, 3 `pos` (its place among its siblings).

| Kind | Fields besides those | `parent` |
| --- | --- | --- |
| 1 folder | 4 name | none |
| 2 list | 4 name | folder, or none |
| 3 to-do | 4 title, 5 starred, 6 created, 7 done at, 8 due, 9 repeat, 10 remind, 12 note, 13 next | list |
| 4 subtask | 4 title, 5 done | to-do |
| 5 comment | 4 text, 5 at | to-do |
| 6 file | 4 name, 5 path | to-do |

The meaning is that of [data-format.md](data-format.md). Times stay local minutes and `due` stays days. So a reminder for 17:00
rings at 17:00 wherever the device is. The Inbox has the same fixed id everywhere (fifteen zero bytes and a one), always exists
and is named by each device in its own language. All other ids are random, with [one exception](#repeating-to-dos).

Three numbers are reserved, because what they stand for belongs to one device: folder 5 (open in the sidebar), to-do 11
(`reminded`) and to-do 14 (`made`). No device writes them. One that receives them keeps them and passes them on, like a field it
doesn't know, and never shows them.

### The three things that are encrypted

- A **change** is one device's edits since its last push: the device's node id, then a row of operations. Each has an entity,
  one time stamp and only the fields that changed. An entity can appear several times with different stamps, so that no edit is
  made to look later than it was. Several edits of one field before the push go out as one.
- A **state** is the whole book: every entity including deleted ones, every field with its own stamp, in a fixed order. Two
  devices with the same data therefore have the same SHA-256 over it, which the tests use.
- A **snapshot** is a state cut into up to 4,096 parts. Each part names the snapshot, its place, the count and `covers_seq`, the
  last change it contains.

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
- Entities of an unknown kind are kept in the same way, unseen, and go into snapshots.
- A *record* of an unknown kind is stepped over. The device remembers each one it skipped, and after an update pulls again from
  just before the earliest. Until then it writes no snapshot, unless it has inspected and verified one that covers them.
- A record of a known kind that is **damaged** is never skipped by itself. See [below](#a-damaged-record). A part of a snapshot
  among the changes counts as damaged too.

## Merging

Every field of every entity carries the stamp of its last change. **For each field, the greater stamp wins.** The order of
arrival and duplicates make no difference, so all devices that have seen the same changes show the same book. That is the
only rule: a snapshot is merged by it too, and nothing is ever deleted because it is *missing* somewhere.

A stamp is a *hybrid logical clock*: milliseconds since 1970 and a counter in one number, then the 8-byte node id of the
installation to break ties. A device takes its own clock, or one more than the greatest stamp it has seen, whichever is
greater. So an edit made after seeing another is always later, whatever the clocks say.

Should two values ever carry the same stamp, as after copying a sync file to another Mac, all devices still have to pick the same
one: "nothing" loses against everything, then the greater type number wins, then the greater encoded value, byte by byte.

A device remembers the greatest stamp it has *given out* itself. When it receives its own node id with a greater one, somebody
else is using that id, and it takes a new one. Its own id with an older stamp is normal: another device
[repaired](#the-devices-are-the-truth) something.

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
undoes it. Undo writes `alive` again with a new stamp. All other fields were kept and merged meanwhile, so the to-do comes back
as it would be if it had never been deleted.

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
there. A clock that is behind does no harm once the device has synced. No other decision looks at a clock: nothing is cleared
away because of its age.

There is a **ceiling**, `bfffffffffffffff` or about the year 8659, so that "one more" always exists. A record with a stamp above
it counts as damaged. If a device's own next stamp would be above it, that is reported as a clock error, not a crash. A clock set
before 1970 counts as 0.

A book that has once reached the ceiling **can't be written any more**, by any device that has seen that stamp. Correcting the
clock doesn't help, because the stamp is in the book. The way out is [a new book](#a-new-book).

### A device that was away for months

| Mac | iPad (offline since January) | Everyone ends up with |
| --- | --- | --- |
| January: deletes "Paint hallway" | | |
| April: writes a snapshot, the server drops the old changes | | |
| | May: comes back with a changed note that was never sent | Deleted. The note is merged unseen, and ⌘Z would show it |

It ends as if the iPad had been away for a minute, because the delete is still known.

**There is no rule for resurrection in v1, because nothing is ever forgotten.** An earlier draft cleared deletes away after 90
days. A device that came back later then had to guess whether something missing was deleted or new. In tests, deleted to-dos
came back and an edit was overwritten, even with correct clocks. No fixed number of days makes that safe without knowing which
devices exist.

So a deleted entity keeps all its fields and stays, with its subtasks, comments and files:

| | |
| --- | --- |
| **What it costs** | A deleted to-do stays in the encrypted book and in the sync file of every device until the book is deleted. In the measured sample that is about 288 bytes for a short one ([how it grows](#how-a-book-grows)) |
| **What it means** | "Deleted" is not "erased". **Anyone with the number can also read what was deleted** |
| **What brings it back** | Undo, or [ticking off](#repeating-to-dos) the repeating to-do before it once more |
| **Later** | Devices leave an encrypted sign of life that says how far they have read. When all have seen an old delete, its fields are emptied and a bare tombstone stays. That only ever goes one way, so it merges safely. It is a new schema version |

### Order

`pos` is a string of bytes, and siblings are sorted by it, then by id. Moving one to-do writes one field, not the whole list.
A new place is halfway between its neighbours. Bread is at `40`, Milk at `80`:

| Mac | iPhone (at the same time) | Everyone ends up with |
| --- | --- | --- |
| Puts Eggs between them: `60` | | |
| | Puts Tea between them: `60` | Bread, Eggs, Tea, Milk, or Tea before Eggs: the ids decide, the same everywhere |

If both devices add several in the same place, theirs can end up mixed. Between two that share a place there is no room, so the
later ones get new places first. Sorting a list by name changes the places of many to-dos, so the engine should move as few
as it can.

At the top and at the end nothing is halved. The first four bytes of the neighbour are counted down or up by one, then comes
`80`. If those four are already at their limit (`00000000` or `ffffffff`), they are copied and the next four are counted. New
to-dos go on top by default, and halving would have made each place longer than the last. This way 10,000 in a row, starting with
an empty list, take at most five bytes each.

**Moving against sorting.** `parent` and `pos` are two fields, so they can come from two devices:

| Mac | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| 10:00 moves "Eggs" from Inbox to Groceries | | |
| | 10:05 drags "Eggs" to the top of the Inbox | "Eggs" in Groceries, at the place chosen in the Inbox |

That is accepted. It is in the right list and at the same place everywhere, though perhaps not where anyone would have put it.

**From places to arrays:**

| In `zonu.json` | Comes from |
| --- | --- |
| `order` | Folders and lists without a folder, sorted together by place. The Inbox isn't in it |
| `lists` | The Inbox, then all lists as the sidebar has them from top to bottom, those of a folder sorted within it |
| `todos` | Within each list by place. How different lists are mixed in the array means nothing |
| `steps`, `comments`, `files` | Within their to-do, by place |

### Repeating to-dos

Ticking off a repeating to-do makes the next one. If two devices do that offline, there must not be two. So the next one's id is
not random: it is the id of the one before **plus one**, read as one big number, with zero after the highest. Its copied subtasks,
comments and files get theirs plus one in the same way, each within its kind.

| Mac (offline) | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| Ticks off "Water plants" | | |
| | Ticks off "Water plants" | One next "Water plants", with its subtasks once |

If a living to-do that isn't this one's next already has that id, the new one gets a random id. The same goes for a copied
subtask if its id belongs to a living one of another to-do.

The id can also come up a second time: tick off, delete the next one, reopen, take out a subtask, tick off again. The deleted
next one then comes back to life. The device writes its fields anew, as for any new one, and marks every subtask, comment and
file it knows of and that isn't in the new copy as deleted. Otherwise the subtask would be back too.

**Two fields are never written for such a next one: `done at` and `next`**, neither the first time nor when the id comes up again.
Missing already means "open" and "none". Another device may be further along, and this one can't know:

| Mac (offline) | iPhone | Everyone ends up with |
| --- | --- | --- |
| | Ticks off Monday's "Water plants", which makes Tuesday's. Ticks that off too, which makes Wednesday's | |
| Ticks off Monday's, later than the iPhone did, and makes Tuesday's | | Tuesday's done, Wednesday's open. One open to-do, not two |

Two things follow from this and are accepted:

- A subtask that the iPhone had added to Tuesday's stays.
- **A series can end.** Tick off Monday's and Tuesday's, delete Tuesday's and Wednesday's, then reopen Monday's and tick it off
  again: Tuesday's comes back as it was, done, and nothing is open. Reopening it goes on with the series.

**Reopening keeps the next one.** Without sync, reopening a repeating to-do takes its next one away again if nobody has touched
that. Zonu knows this by `made`, a fingerprint that stays on the device that made it. With sync, one device would then take the
next one away and another would keep it, and the series would be lost or run twice. So **while sync is on, the engine keeps
`made` empty**, and every device does the same: the next one stays and carries the series on, and the reopened one becomes a
to-do that doesn't repeat.

Both devices reopen it. "Water plants" was ticked off on Monday, which made next Monday's, and both have that:

| Mac (offline) | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| Reopens this Monday's | | |
| | Reopens this Monday's | This Monday's open, once only. Next Monday's open and repeating. One series |

One reopens while the other goes on:

| Mac (offline) | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| Reopens this Monday's | | |
| | Ticks off next Monday's, which makes the one after | This Monday's open, once only. Next Monday's done. The one after open and repeating. One series |

**The price:** whoever ticks off a repeating to-do by mistake and unticks it has the next one in the list as well, and the first no
longer repeats. One of the two has to be deleted by hand, and if that is the next one, the first needs its repeat set again. Without
sync nothing changes. A later version can take the next one back on all devices, with a rule of its own.

### Tidying up isn't an edit

After merging, a book can have something the app doesn't allow: a to-do in a deleted list, or a repeat without a due date. Each
device tidies what it *shows*, by fixed rules: orphans show in the Inbox, subtasks of a deleted to-do are hidden. The original
stays in the sync file. This must never be sent as a change, or two devices could correct each other forever.

## Snapshots and clearing up

The server gives every change of a book a number, its *seq*: 1, 2, 3, without gaps. A device remembers the last one it has: its
*cursor*. When many changes have piled up, a device that has read all of them uploads a snapshot and says which seq it covers.

| The server may drop | When |
| --- | --- |
| Changes up to `covers_seq`, and the older snapshot | Once every part is there and the snapshot is committed, in one step |
| Uploaded parts that were never committed | 24 hours after the first one (trial default) |
| The receipt "record X has seq N" | 30 days after its change was dropped (trial default) |
| Anything newer than the snapshot | Never |

A snapshot has *everything*, deleted entities too, so nothing gets lost by dropping what it covers. `covers_seq` becomes the
*floor*. A device whose cursor is below it:

1. gets no changes, and its push is **not** accepted,
2. fetches all parts and checks that they belong together: each has the index it was asked for, the same snapshot, the same count,
   and `covers_seq` equal to the floor,
3. only then merges, by the usual rule, and moves its cursor to the floor,
4. pulls the rest, sends its own changes with the record ids they always had, and then *repairs*.

### Every device looks at every snapshot

Every answer of the server names the current snapshot. A device that hasn't *inspected* that one yet fetches it, merges it,
reads the changes after it once more and repairs, **even if its cursor is already past it**. That includes the device that wrote
it: only reading it back shows whether something got left out. Snapshots are rare, so this costs little:

| Mac | iPad (in step, knows the delete) | Everyone ends up with |
| --- | --- | --- |
| Deletes "Buy bread" | Receives it | |
| A faulty version writes a snapshot in which "Buy bread" is missing altogether | | |
| | Inspects it and sends the delete again, with its old stamp | Deleted, also on a device that had only ever seen "Buy bread" alive |

### Who may write one

A device writes a snapshot only if

- it has everything up to the head,
- it has inspected the current snapshot, or found it [damaged](#a-damaged-record),
- and it has skipped no record of an unknown kind that no inspected snapshot covers.

The server takes it **only if nothing has changed underneath**. The commit names the [epoch](#the-devices-are-the-truth) and the
snapshot it replaces, both as they were before the upload began. If either isn't the server's any more, the answer is 412 and the
uploaded parts are dropped. So of two devices that write one at the same time the first wins, however much the other covers, and
the other begins again by inspecting the winner. A snapshot prepared before the server was restored can never throw away what came
after:

| Mac | Server | iPhone | Everyone ends up with |
| --- | --- | --- | --- |
| Prepares a snapshot, then sleeps | | | |
| | Is restored from a backup, new epochs | | |
| | | Rejoins, deletes "Buy bread" | |
| Wakes up and commits | Refuses: another epoch | | Deleted. The Mac rejoins |

A snapshot may cover the same seq as the one it replaces, so that a broken one can be renewed without waiting for an edit.

### The devices are the truth

The server can be rebuilt from any device. Two rules make that work:

**Repair.** Whenever a device has merged a snapshot and the changes after it, it compares the result with what it has itself.
Every field that the server lacks, or where this device's value wins by the [merge rule](#merging), is sent again **with its
original stamp**, grouped by the installation that wrote it. Normally there is nothing to send.

The original stamp is what matters. With a new one, an old title from this device would beat a newer one from another. With the
old one, a repair can only fill gaps.

| Mac | iPad | Everyone ends up with |
| --- | --- | --- |
| A faulty version writes a snapshot without "Pay rent" | | |
| | Below the floor: merges it, and still has "Pay rent" | |
| | Sends "Pay rent" again, stamped as in March | "Pay rent" is on the server again, and on new devices too |

**The limit of this:** repair brings back only what some device that comes back still has. If the only one that knew of a delete
is gone, that to-do is alive again. If the only one that had an edit is gone, so is the edit.

**Epoch.** Every book has 16 random bytes, made when it is first written. Every answer of `POST /v1/sync` begins with them, and
they are all zero for a book that was never written. A device keeps them with its cursor. Whoever restores the server from a
backup gives all books new ones before it answers anyone. When the epoch is another one, or the device's cursor is ahead of the
server, the device *rejoins*:

1. It keeps everything it has and sets its cursor to 0.
2. It fetches the snapshot and all changes, and merges them.
3. It repairs.

| Server | Mac and iPhone | Ends up with |
| --- | --- | --- |
| Is restored to last night's state, with new epochs | | |
| | Next sync: another epoch, so they rejoin and send what was added since last night | The state from before the fault |

Without the epoch this would go wrong unnoticed. Once enough new changes have come in, the cursors fit again, and what the
restored server had lost would never be sent.

**A repair that is owed survives a restart.** With every rejoin and every merge of a snapshot, "repair owed" is saved together
with the cursor. It goes away only once the repair is saved among the changes to send. A start that finds it begins again at
cursor 0. Otherwise a Mac that is quit in between would never compare again, and what only it has would never reach the server.

### A damaged record

A record that can't be opened or read stops the pull, because skipping it could lose an edit for good:

1. What came before it on the same page is merged, and the cursor moves up to just before it.
2. The app is told "damaged record at seq N". The device's own edits still go out.
3. **A device that has merged this record repairs it for all others** by writing a snapshot that covers it. The one that wrote
   the record always has.
4. If no such device is left, a person can choose to go past it. That is never automatic. Afterwards this device may write
   snapshots again, or a book with a record that nobody has could never be cleared up. Should a device that does have it come
   back later, it inspects the snapshot and sends what is missing.

If two records are damaged and each is known to another device, neither gets to the head by itself. A person has to go past one of
them on one device. By the rules above, the other device then repairs the rest. This case hasn't been tried out.

**A damaged snapshot** is reported too. What happens then depends on who finds it:

| Device | |
| --- | --- |
| Its cursor is at the floor or past it, in the same epoch | Doesn't need the snapshot. It carries on, and may replace it with one of its own that names the damaged one |
| Its cursor is below the floor: new, long away, or after a restore of the server | Stops. A replacement from another device helps. If there is none, a person can choose to go past it. It then treats the snapshot as empty, pulls what comes after the floor, and repairs from what it has |

**Not knowing isn't damage.** A record or snapshot with an unknown envelope version or key id comes from a newer Zonu. The
device stops and asks for an update, and never replaces it.

### When a snapshot is made

When to make a snapshot is up to the engine. The one in Blood does it after 1,000 changes since the last. Whether 1 MiB of changes
should do it too, and a short random wait so that two devices don't start together, is **to be confirmed**.

### How a book grows

Because nothing is forgotten, a book only ever grows. In the [measured sample](#measured) a to-do with a short title takes 288
bytes in a snapshot: every field has its own stamp there. In a change it is about 93. These are made-up examples, with every
to-do as short as that one:

| | At the start | After 1 year | After 5 years | After 10 years | 64 MiB is full after |
| --- | --- | --- | --- | --- | --- |
| 200 to-dos, 1 new a day | 0.1 MB | 0.2 MB | 0.6 MB | 1.1 MB | 637.9 years |
| 1,000 to-dos, 5 new a day | 0.3 MB | 0.8 MB | 2.9 MB | 5.5 MB | 127.1 years |
| 10,000 to-dos, 20 new a day | 2.9 MB | 5.0 MB | 13.4 MB | 23.9 MB | 30.6 years |
| The same, each with a note of 2,000 bytes | 22.9 MB | 39.6 MB | 106 MB | 190 MB | 2.65 years |

64 MiB is what the test server allows. The years are before overhead such as padding, waiting changes and receipts. With the
[32 MiB proposed for the start](#a-free-service-without-accounts) it is about half the time, and the last row is full within the
first year. So short to-dos fit for decades, but long notes, or a program that writes to-dos, can fill a book. That is why there
has to be a way out.

### When the book is full

The server answers 507 to a push. The device then:

1. stops sending, and says that syncing isn't complete. Its changes wait and aren't lost,
2. pulls up to the head without sending anything,
3. writes a snapshot if it [may](#who-may-write-one). Uncommitted parts have room of their own, and the changes it covers are
   freed. Its own waiting changes may be in it, so another device can have them already. Texts held back never are,
4. tries again, once. If that fails as well, the app is told.

If the snapshot alone is larger than the quota, this doesn't help. **Deleting to-dos frees nothing in v1.** Only
more room or [a new book](#a-new-book) does.

### A new book

One step answers three troubles: a clock at its ceiling, a full book and a leaked number. Built in stage 2:

1. Bring all devices up to date, as far as that still works. For a clock at its ceiling, set the clock right first.
2. One device makes a new Sync ID and uploads what it shows, with fresh ids and stamps. Deleted to-dos stay behind.
3. The other devices turn sync off and [join](#two-macs-that-both-have-to-dos) the new number.
4. The old book is deleted. Its number can't be used again.

An edit that another device made and couldn't send is still on that device. When it joins, that to-do is there twice: the old
version and the edited one.

## From today's `zonu.json`

`zonu.json` stays exactly as it is. The app keeps its small numbers as ids, and the array order as order. An older Zonu, or
one without sync, opens the file as before.

The engine keeps a **file of its own** beside it, `zonu-sync.bin`. It holds:

- which local number is which sync id,
- the stamp of every field, and all deleted entities,
- a *shadow*: what the book looked like when it was last in step,
- fields and kinds this version doesn't know, and texts held back because they are too long,
- the *seal*: a hash of `zonu.json` as the engine last saw it,
- which snapshot was inspected, what was skipped, and whether a repair is owed,
- the cursor, the epoch, the clock, the node id, and changes that haven't been sent, already sealed.

The engine compares the book with the shadow and turns the differences into changes. That also finds edits made by hand in the
JSON or by an older Zonu, but those are [sent only after a question](#not-deleting-everything-by-mistake).

Two details of the numbers in `zonu.json`:

- Subtasks, comments and files can have the same number in two to-dos, because the next one of a repeating to-do copies them. So
  the engine knows them by their to-do, their kind *and* their number.
- A number means the same to-do only while `created` is the same. Otherwise the engine sees one deleted and one new. That
  is a second line and no proof: two unrelated to-dos can share a number and a minute. What protects against another `zonu.json`
  put in place is the [seal and the person's choice](#not-deleting-everything-by-mistake).

### Two files and a crash

Changes from other devices have to get into two files, and the Mac can stop between any two steps. The engine writes down first
what it is going to do:

| Step | If it stops right after |
| --- | --- |
| 1. A *journal* goes into the sync file and is flushed to the disk: the hash of `zonu.json` as it is, the hash of the exact bytes about to be written, the values it intends to write, the local numbers given out, and what is needed to finish | `zonu.json` is still the old one |
| 2. `zonu.json` is saved **and flushed to the disk** | `zonu.json` is the new one |
| 3. Shadow, cursor and seal go into the sync file, and the journal is cleared, in one step | Done |

**The order on the disk counts, not the order of the calls.** Zonu normally lets a save rest in memory for up to a minute. If
step 3 survived a power cut and step 2 didn't, a to-do that had arrived would look deleted and would be deleted everywhere. So
the journal is never cleared while the book may still be only in memory.

A start that finds a journal comes to it before any comparison. It looks at the file as a whole, not at single fields:

| `zonu.json` is | Then |
| --- | --- |
| The file **after** | Step 3 is done now |
| The file **before** | Nothing was written. The journal is dropped, and the changes are pulled again from the old cursor |
| **A third one** | Somebody changed it outside Zonu in between. Nothing is applied and nothing is sent. The [question](#not-deleting-everything-by-mistake) comes, as for any change from outside |

With a third file the journal's effects are dropped completely. **Send these changes** compares the file with the *old* shadow, the
one from before the journal. The pull from the old cursor then brings the changes from other devices again, and they merge by the
usual rules. The journal's local numbers are kept as hints: what stands under one of them, with the same kind and the same
`created`, is what had arrived.

**What had just arrived isn't an edit.** Before anything gets a stamp, every field whose value in the file is the one the journal
intended to write is left out of the differences. Otherwise an arrived title would get a new stamp here and beat a newer one that
another device has written since.

**The limit:** the engine can't tell "never written" from "written, then undone outside". What somebody set back in exactly that
window isn't seen as an edit, and the value from the other device wins at the next pull:

- a star that had just arrived and was taken away again is back,
- a to-do that had just arrived and was deleted again comes back once,
- the same goes for a whole file restored to its exact old bytes.

The person has to make that change again. The question after a third file therefore adds one line ([wording](#wording)).

The user's own edits need no journal: a difference that is found twice is the same difference. Clock and unsent changes are saved
before anything is sent.

### What stays on the device

| Not synced | Why |
| --- | --- |
| `prefs`: wallpaper, sounds, Dock icon, which smart lists show, hidden sidebar | A matter of the device |
| Whether a folder is open | Opening one on the phone shouldn't open it on the Mac |
| `reminded` | Each device rings by itself. One that receives a reminder already past stays quiet, as today |
| `made` | It contains local numbers, and is [kept empty](#repeating-to-dos) while sync is on |
| `version`, `next_id`, all local numbers | Bookkeeping |
| The Inbox's name | Follows the device's language |
| What is in attached files | Zonu never had it |

A file's `path` is synced as it is. On another device it normally leads nowhere: the row shows the name and says the file isn't
there. The other device must keep the path, because on the first one it still works.

### Two Macs that both have to-dos

Both turn sync on with the same number. The first uploads its book. The second joins:

| | What happens |
| --- | --- |
| To-dos and lists | Both sets are kept. Nothing is thrown away |
| Inbox | One Inbox with the to-dos of both, thanks to the fixed id |
| Two lists called "Groceries" with nothing in common | Stay two lists. Merging them is quickly done by hand and hard to undo |
| The same file copied to both Macs earlier | Exact twins become one: created in the same minute, with the same title, the same list and everything else the same, subtasks included. One to one, so two equal to-dos stay two. Whatever isn't clear stays separate |
| Two lists of the same name that have such a twin in common | Become one |
| Examples of two fresh installs | Are there twice, unless both were made in the same minute ([open point 1](#open-points)) |
| Settings | Each Mac keeps its own |

Before joining, Zonu makes a backup of the book as it is.

### A device that lost its sync file

This isn't the same as joining, although it goes the same way. The device *was* in the book, but without `zonu-sync.bin` it no
longer knows which of its to-dos is which on the server. It joins as a new device:

| To-dos on this device | What happens |
| --- | --- |
| The same as on the server | Found as twins, and become one |
| Edited here or elsewhere since | Are there twice, the old version and the new one |
| **Deleted elsewhere while this device was away** | **Come back once, as new to-dos.** The device can't tell them from ones it made itself |

That is accepted: one too many is better than one too few. The app should say what happened and not present it as a normal first
join.

### Backups

Backups stay local, aren't encrypted and contain neither the Sync ID nor the sync file. With sync on, **Restore from Backup**
isn't a local matter any more. The engine compares the restored book with what this device knew, and sends the difference:

| Mac | iPhone | Everyone ends up with |
| --- | --- | --- |
| Has Tuesday's to-do from the iPhone. Restores Monday's copy | | The state of Monday. Tuesday's to-do is deleted everywhere |

But only what this device *knew* can be undone:

| Mac (offline) | iPhone | Everyone ends up with |
| --- | --- | --- |
| | Tuesday: adds "Call plumber" | |
| Restores Monday's copy, then goes online | | Monday's state **and** "Call plumber": the Mac had never heard of it |

So the app can't promise "everything as on Monday, everywhere". It says that the restore also changes the other devices, and that
what they add later still arrives. What the Mac had before is in the copy **Before restore**.

The comparison runs right after the restore, before the next edit. The restored book would hand out numbers again that the sync
file already knows, so `next_id` is raised above all of them.

### Not deleting everything by mistake

While Zonu runs, the engine sees every change. What a person does there is meant, also deleting a whole list or **Restore from
Backup**, and is sent without another question.

At the start it is different: the file may have been changed while nobody was looking. So the engine compares `zonu.json` with the
*seal*, the hash of the file as it last saw it. The hash is there to notice a change, not to keep anyone out. If it doesn't match:

| Why that can be | |
| --- | --- |
| Edited by a Zonu without sync, or by hand | Usually meant |
| Another file put in its place, or an old copy from Time Machine | Perhaps meant |
| Damaged, and opened as an empty Inbox or from a backup | Not meant |
| The Mac stopped just after an edit was saved | Meant, and small |

**Nothing of that difference is sent**, not in a repair or a snapshot either. The engine counts what was added, changed and
deleted, and waits for one of two answers:

- **Send these changes.** They go to all devices like any others. After a crash they are what differs from the
  [old shadow](#two-files-and-a-crash), without what had just arrived.
- **Join as a new device.** The engine forgets the shadow. What is in the file is kept, everything from the server comes back, and
  nothing is deleted anywhere.

This holds for one deleted to-do as well as for all of them. An earlier draft asked only above 20 to-dos and half of the book, and
would have let the loss of 20 out of 20 through. The check of `created` [above](#from-todays-zonujson) stays as a second line.

An interrupted restore needs nothing special. Either the restored `zonu.json` is there, and doesn't match the seal, or it isn't.

## The server

HTTPS, binary bodies, `Authorization: Bearer` on every request. A record is an id, a kind and an envelope.

| Request | What it does |
| --- | --- |
| `POST /v1/sync?since=C` | Push and pull in one. Sends up to 256 changes, or none. The answer has the newest seq (the *head*), the seq of each change sent, a page of changes after `C`, whether there are more, and the floor. It begins with the [epoch](#the-devices-are-the-truth) and ends with the id of the current snapshot, all zero if there is none, otherwise followed by its number of parts |
| `GET /v1/events?since=C` | Stays open and says `data: 43` when there is something newer than `C`. Never any content |
| `PUT /v1/snapshots/ID/index` | Uploads one part, starting with 0. Each upload has a new random id, never all zero |
| `POST /v1/snapshots/ID/commit` | Makes the snapshot valid and moves the floor, in one step, [if nothing has changed underneath](#who-may-write-one). Sends `covers_seq`, the number of parts, the epoch, and the id of the snapshot it replaces or zeros. The server also checks that `covers_seq` is neither below the floor nor above the head |
| `GET /v1/snapshots/ID/index` | Fetches one part |
| `DELETE /v1/book` | Removes everything under this number, for good |

### What follows what

- **The page leaves out what this very request sent**, and nothing else. Changes the same device sent earlier can be in it.
- **With *more*, the cursor moves to the last change in the page**, not to the head and not to an acknowledged seq. Otherwise
  the next page would be lost. Without *more* it moves to the head.
- **Before moving, the device checks for gaps.** There has to be one seq for each change sent. Every seq after the old cursor up
  to the new one has to be in the page or be one of those, and none may be both. Otherwise it is an error, and the cursor stays.
- **Sending twice is harmless, byte for byte.** A change is sealed once, and the sealed envelope is kept until the server has
  answered. As long as the server has the receipt, the same again returns the same seq, and the same id with other bytes is
  refused. That works after clearing up too, because the receipt has a hash of the bytes. Once the receipt is gone, a late retry
  gets a new seq. That does no harm, since merging it again changes nothing.
- **Below the floor** nothing is written and nothing acknowledged. The device has to fetch the snapshot first.
- **A snapshot replaced while it is being fetched** answers 404. The device pulls again and learns of the newer one.
- **A deleted book stays deleted.** The server keeps `B`, 32 bytes, forever and answers 410 to everything. Otherwise a device
  that had been away would fill the book again. `DELETE` leaves this mark **even if there is no book yet**: a first upload may
  still be on its way and would otherwise create it afterwards. Whoever wants to sync again makes a new number.

| Status | Meaning | What the device does |
| --- | --- | --- |
| 400, 401, 404 on an unknown address, 413 for a request | The request is wrong or too large | Doesn't repeat it. It is a bug |
| 404 for a part | There is a newer snapshot | Pulls again |
| 409 for `since` | The device is ahead of the server, which must have lost something | [Rejoins](#the-devices-are-the-truth) |
| 409 for a snapshot | The upload doesn't fit any more, for example because its parts have expired | Pulls, starts again if still needed |
| 412 for a snapshot | Another was faster, or the epoch is another. The uploaded parts are gone. Repeating the commit of the *current* snapshot in the same epoch succeeds again. Once another has replaced it, it gets 412 too | Pulls, inspects the current one, starts again if still needed |
| 410 | The book was deleted | Stops, keeps all to-dos, tells the app |
| 413 for a snapshot | This one alone is larger than a book may be | Keeps syncing without it, tells the app |
| 422 | This record id was used with other bytes. The whole push is refused | Doesn't repeat it, tells the app. It is a bug |
| 429 | Too many requests | Waits as long as `Retry-After` says |
| 507 | The book is full, or its room for uncommitted parts | Stops sending, [makes room if it can](#when-the-book-is-full), tells the app |
| Other 5xx, no network | A passing fault, or the [service is paused](#a-free-service-without-accounts) | Tries again, waiting twice as long each time, with some chance added |

### Limits

The first three are part of the format. The others are **trial defaults of the local test server**, not choices for a public one:

| Limit | Value |
| --- | --- |
| Envelope | 262,144 bytes |
| Request, and answer of `POST /v1/sync` | At most 256 records and at most 1,048,576 bytes, each of the two. An answer always has at least one record if there is one to send, meaning after `C` and not from this very push |
| Snapshot | 4,096 parts |
| Storage per book (trial) | 64 MiB, and as much again for parts not yet committed. A receipt counts 56 bytes: id, seq and hash |
| Requests per book (trial) | 200 at once, 100 more per second |
| Requests per IP address (trial) | 400 at once, 200 more per second |
| Heartbeat of the event stream (trial) | 15 seconds |
| Uncommitted parts, receipts (trial) | Kept for 24 hours, and for 30 days after clearing up |

The separate room for uncommitted parts matters: a book that is more than half full could otherwise never replace its snapshot.
The numbers for a public server are **to be confirmed**, with a [proposal](#a-free-service-without-accounts) for the quota.

### What the server sees

| It sees | It doesn't see |
| --- | --- |
| The book's name `B`, and `T` during a request | The Sync ID, the key |
| Record ids, kinds and seqs | Titles, notes, due dates, names of lists and files |
| Sizes, in steps, and when something grows past one | The exact length of a text, how many edits are in a change |
| When something arrives, and how often | Whether it was an edit, a tick or a delete |
| IP addresses, and so roughly the place, and which devices belong together | Names, email addresses, device names |
| The size of snapshots, and so roughly that of the book | How many to-dos there are |

This is little but not nothing. It shows when somebody is awake, and a pattern in time and size can hint at more, such as a long
note being written or a large list being pasted. The server should keep no request logs of its own beyond what limiting
needs. The host still sees IP addresses, and the privacy page has to say so.

## In real time

The channel says one thing only: "there is something new, up to 43". The data comes by a normal pull. So a lost message costs
time and never data, and any channel will do.

### When the other device hears about an edit

**On our own server keep Server-Sent Events (SSE) open whenever the app runs.** On Vercel keep them open while Zonu is
in front and for five minutes after. **A visible window counts**, even beside another app that has the keyboard.
Push an edit at once, even from Quick Add in the background. On opening, waking or getting the network back,
pull at once. If a stream opens too, one pull after opening it does both jobs. The Mac app can keep running
when its window is closed. An app that is suspended or quit
catches up when it runs again. No open connection can promise otherwise.

| Way | While looking | After leaving | What it takes |
| --- | --- | --- | --- |
| A. SSE whenever running | At once | At once while awake | Keep the stream open even for a Mac nobody is using |
| B. SSE in front plus five minutes | At once | At once for five minutes, then within 15 minutes while running | Follow window visibility. Pull every 15 minutes even without the stream |
| C. Long polling in the same window | At once during a wait. In a gap, up to 30 seconds later | Same for five minutes, then as B | A new authenticated HTTP request that waits for a newer head, up to 60 seconds. Cancel on leaving. Proxies can end it early |
| D. WebSocket whenever running | As A, plus any time to wake the server | As A | A second way to receive the same head. The object can sleep with the socket open |
| E. SSE on our own server | At once | At once while awake | Same client as A. No forced renewal after 13 minutes |
| Short stream and a wake-up | SSE only while looking | Pull on a silent notification, otherwise as B | Register and retire push tokens, send a content-free wake-up after a commit. The system [can delay or drop it](https://developer.apple.com/documentation/usernotifications/pushing-background-updates-to-your-app) |

For C, subscribe before checking the head. Reply with the head or an empty answer on timeout. Pull on a new head and
ask again with the latest cursor. After empty answers wait 1, 2, 4, 8, 16, then 30 seconds, with some randomness up to
that limit. Reset on activity. A change in a gap is there on the next check. Replacing a stream by a series of waits
still pays for memory during every wait, and adds requests. [The prices](#the-sum) include both.

SSE needs only HTTP. Use `fetch` in a browser, as `EventSource` can't send the bearer header. If the stream fails three
times in a row, pull every minute in front. Try the stream again after ten minutes or a network change.

### If we choose WebSockets

Proposal for D, still to build. Keep push, pull, snapshots and deletion on HTTP. Offer an upgrade on
`GET /v1/events?since=C` alongside SSE. A native client sends the bearer header. A browser first gets a short-lived,
single-use ticket by authenticated HTTP and offers it as a second subprotocol beside `zonu.v1`. Check the origin,
consume the ticket and select only `zonu.v1`. Keep credentials out of URLs and logs. Authenticate before subscribing.

- Send one text message per hint, the decimal head alone, for example `43`. Pull as for SSE. Never move the cursor
  on a hint.
- Before upgrade use the usual HTTP 409, 410 and 429 with `Retry-After` on 429. After upgrade close with private
  code 4409, 4410 or 4429 respectively. For 4429 put the decimal seconds to wait in the close reason. On 4409
  sync to check the epoch and rejoin. On 4410 stop and keep the local book. Once a deletion commits, close every
  socket for that book with 4410 and end its SSE streams. If the close is lost or the browser hides a failed
  handshake, use an ordinary sync request to learn the status before trying again.
- Native clients send a protocol ping every 15 seconds. [Browsers can't](https://websockets.spec.whatwg.org/#ping-and-pong-frames),
  so send the text `ping` and configure the object to answer `pong` automatically. Reconnect after 30 seconds without
  a pong. If upgrades are blocked, use the one-minute fallback. SSE on the object [keeps it awake](#what-drives-it).

### So that a healthy stream isn't a deaf one

A stream can be open and still miss something: a change that arrives while it is being opened, or a message lost between two
servers. Four rules together prevent that:

| Rule | What it catches |
| --- | --- |
| The server first subscribes and only then reads the head | A change between the two |
| The device pulls once after every connect and reconnect | Everything missed while it was away |
| Pull every 15 minutes while awake, even when the stream is deliberately closed | A lost hint, or a change in the background |
| SSE heartbeat every 15 seconds. Reconnect after 30 seconds of silence. For WebSockets watch for the pong | A dead connection |

The wire rules in `sync/vectors/README.md` require the periodic pull while connected. The timer in
`sync/js/watch.mjs` stops with the stream. Stage 2 needs a separate timer for the time without it, handing back
to the connected timer on return. Respect backoff and `Retry-After` on both.

### Between instances

| | Redis pub/sub | Postgres `LISTEN`/`NOTIFY` |
| --- | --- | --- |
| Needs | One more service | Nothing more |
| Connections | One per instance | One *direct* connection per instance: it doesn't work [through Neon's pool](https://neon.com/docs/connect/connection-pooling) |
| When the database sleeps | Not affected | [Listeners are forgotten](https://neon.com/docs/reference/compatibility) |
| Also useful for | Counting requests for the limits | |

For A, B and C use Redis, one channel per book, subscribed only while a device of that book is connected to the instance. Redis
delivers a message [at most once](https://redis.io/docs/latest/develop/pubsub/), so the rules above have to catch a lost one.
For the first test with few people, `LISTEN`/`NOTIFY` would do.

## Threats

| Who | Gets | Doesn't get |
| --- | --- | --- |
| Someone with a copy of the database | Sealed blobs, sizes, times, `B` | Content, `T`, write access |
| A curious server or host | The above, `T`, IP addresses and habits | Content |
| A malicious server | Can also delete, hold back or repeat | Content. It can't forge or alter an edit either |
| Someone on the network | That a device talks to Zonu, when and how much | Everything inside TLS |
| Someone with `T` alone | Can fetch sealed blobs, add junk, delete the book | Content |
| Someone with an unlocked device | Everything. `zonu.json` isn't encrypted; FileVault protects a Mac that is off | |
| **Someone with the Sync ID** | **Everything, from anywhere, unnoticed:** read, also what was deleted, change, delete | |
| Someone who mistypes a number | An empty book, if the check digit fits by chance | Another person's book: the chance is about that of guessing a key |

A leaked number can't be blocked. The way out is [a new book](#a-new-book). It protects what is written from then on. What was
in the old one, deleted to-dos included, may have been read.

### What a bad server can do

It can't read, forge or alter an edit: that needs the key. And because a snapshot is merged and never replaces a book, it can't
make a device delete something that nobody deleted. An honest server that has lost data is refilled
with [what the devices still have](#the-devices-are-the-truth).

| It tries to | Result |
| --- | --- |
| Change a blob, or pass one off as another | Noticed: the tag doesn't fit |
| Repeat old changes, send them again under new numbers, or in another order | No harm. Merging twice changes nothing, and the later stamp of a delete still counts |
| Leave a number out of a page | Noticed as a gap |
| Hand out a snapshot with a part missing or from another one | Noticed before anything is merged |
| Go back in time so that a device's cursor is ahead | Noticed. The device rejoins and sends what is missing |
| Send another epoch | The device rejoins. That costs time and traffic, no to-dos |

**What stays unnoticed in v1.** All numbers, acknowledgements and heads are the server's word. It can:

- **withhold** a change and number the others so that no gap shows,
- **roll back:** show a new device, or one that was away, an older state of the book with the old epoch,
- **fork:** show each device a different history, so that they drift apart without knowing,
- **falsely acknowledge:** say "stored" and throw the change away.

An edit can then be missing on other devices, a deleted to-do can show on a new one, and an undone delete can stay deleted. The
device that made the edit still has it. Noticing this takes devices that compare notes, such as a digest of the state and a
count of each device's changes inside the encrypted records. That fits a new record kind and is planned for later.

### A free service without accounts

Anyone can invent numbers and store sealed bytes. The answers:

- **A quota per book. Proposal for the start: 32 MiB**, half of what the test server allows. That is about 116,000 short to-dos,
  deleted ones included. Raising it later is easy, lowering it isn't.
- Limits per book and per address, checked before the body is read where possible. Receipts count towards the quota.
- A separate, tighter limit for *new* books per address, and for deleting. Pulling never creates a book, only a push does.
- What Vercel's firewall refuses isn't billed as a [CDN request or
  traffic](https://vercel.com/docs/vercel-firewall/vercel-waf/usage-and-pricing).
- Books that no device has asked for in 12 months are deleted, like any other deletion: the number is used up. The to-dos are
  still on the devices.
- **A limit for the monthly loss. Proposal for the start: $300 for everything.** Of that, $200 is a [spending
  budget](https://vercel.com/docs/spend-management) for this project alone, with pausing switched on, so that the website stays
  up. The rest is a small database with a fixed largest size and the smallest fixed Redis plan, because Vercel's budget doesn't
  cover Neon and Upstash. By the [estimate](#the-sum) that carries 1,000 users even in the high case, and about 7,000 in the
  expected one. The pause can come several minutes late.
- **New numbers close first.** At half of the budget the server takes no new books, and everyone who already syncs goes on. How
  it says so isn't in the format yet.

**What people see when the service is paused.** Vercel answers 503 for a paused project. For the devices that is like having no
network: everything keeps working, changes are kept, and they try again with longer waits. The app shows "Sync is taking a break"
after an hour without an answer ([wording](#wording)). Nobody loses a to-do. The project has to be switched on again by hand, and
then all devices catch up by themselves.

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

The code holds only the digits and no web address, so that a camera app can't send the number to a website or into its history.
40 digits fit the smallest kind of QR code at its lowest level of error correction. The number is hidden in Settings until asked
for, and a copied number is cleared from the clipboard after a minute if it is still there.

**Save** writes a text file with the number, the date and one sentence on what it is for. **Print** puts the number and the code
on one page.

**Leaving** has two buttons. *Turn off on this device* forgets the number and the sync file and keeps the to-dos. *Delete from
the server* also removes the book there, for good: the number can't be used again. The other devices then stop syncing and keep
their to-dos.

### Wording

A proposal, in the style of `core/words.blood`:

| Where | English | German |
| --- | --- | --- |
| Name | Sync number | Sync-Nummer |
| Warning, title | This number is your only key | Diese Nummer ist dein einziger Schlüssel |
| Warning, text | Your to-dos are encrypted with it before they leave this Mac. We don't know the number and can't reset it. If you lose it and have no device left that syncs, what is on the server is gone. | Damit werden deine To-dos verschlüsselt, bevor sie diesen Mac verlassen. Wir kennen die Nummer nicht und können sie nicht zurücksetzen. Verlierst du sie und hast kein Gerät mehr, das synchronisiert, sind die Daten auf dem Server verloren. |
| Warning, what stays | What you delete disappears from your devices, but stays encrypted on the server until you delete everything there. If no device syncs for 12 months, we delete it all, and the number can't be used again. | Was du löschst, verschwindet von deinen Geräten, bleibt aber verschlüsselt auf dem Server, bis du dort alles löschst. Synchronisiert 12 Monate lang kein Gerät, löschen wir alles, und die Nummer lässt sich nicht mehr verwenden. |
| Warning, second text | Anyone who has it can read and change all your to-dos, and read the ones you deleted. Keep it like a house key. | Wer sie hat, kann alle deine To-dos lesen und ändern, und auch die gelöschten lesen. Pass auf sie auf wie auf einen Hausschlüssel. |
| Tick box | I've put the number in a safe place | Ich habe die Nummer sicher aufbewahrt |
| Buttons | Save… · Print… · Copy | Sichern … · Drucken … · Kopieren |
| Nothing found | There is nothing under this number yet. Check it, or start on your first device. | Unter dieser Nummer ist noch nichts. Prüf sie, oder fang auf deinem ersten Gerät an. |
| Typing mistake | That number isn't right. Check the digits. | Diese Nummer stimmt nicht. Schau die Ziffern nochmals durch. |
| Joining | This Mac has 42 to-dos, the other devices have 120. Zonu keeps them all. | Auf diesem Mac sind 42 To-dos, auf den anderen Geräten 120. Zonu behält alle. |
| Restore | This changes your other devices too. What they add later still arrives. | Das ändert auch deine anderen Geräte. Was dort noch dazukommt, trifft trotzdem ein. |
| Changed while Zonu wasn't looking | Your to-dos were changed outside of Zonu: 3 new, 1 changed, 42 deleted. Should your other devices get that too? | Deine To-dos wurden ausserhalb von Zonu geändert: 3 neu, 1 geändert, 42 gelöscht. Sollen deine anderen Geräte das übernehmen? |
| The two buttons | Send These Changes · Get Everything Back | Änderungen übernehmen · Alles zurückholen |
| The same, after a crash | Changes from your other devices were just arriving. Please check afterwards whether everything is as you left it. | Gerade kamen Änderungen von deinen anderen Geräten an. Schau danach bitte nach, ob alles so ist, wie du es gelassen hast. |
| Lost sync file | Zonu has to compare this Mac with your other devices again. Some to-dos may be there twice, and deleted ones may come back. | Zonu muss diesen Mac neu mit deinen anderen Geräten abgleichen. Einzelne To-dos können doppelt da sein, gelöschte können zurückkommen. |
| Book full | Syncing isn't complete: there is no room left, and changes are still waiting. Deleting to-dos doesn't help, starting over with a new number does. | Die Synchronisierung ist nicht vollständig: Der Platz ist voll, und Änderungen warten noch. To-dos zu löschen hilft nicht, ein Neuanfang mit neuer Nummer schon. |
| Service paused | Sync is taking a break. Your to-dos are safe on this Mac, and changes are sent later. | Die Synchronisierung macht Pause. Deine To-dos sind sicher auf diesem Mac, Änderungen werden später gesendet. |
| A note that is too long | This note is too long to sync. It stays on this Mac. | Diese Notiz ist zu lang zum Synchronisieren. Sie bleibt auf diesem Mac. |
| Turn off | Turn off on this device. Your to-dos stay here. | Auf diesem Gerät ausschalten. Deine To-dos bleiben hier. |
| Delete | Delete from the server. Your devices keep their to-dos and stop syncing. This number can't be used again. | Vom Server löschen. Deine Geräte behalten ihre To-dos und synchronisieren nicht mehr. Diese Nummer lässt sich danach nicht mehr verwenden. |

## Speed

There is no timer on the fast path. The first edit goes out at once. What piles up during that round trip goes out together
as the next change. The answer to a push already carries what others have done.

These are **targets, not results**:

| What | Target | How it is measured |
| --- | --- | --- |
| Edit on one device until the other has it, same Mac | p50 10 ms, p95 30 ms | Two engines and the test server over loopback, 1,000 edits, from the edit to the merged book |
| The same over the internet | p50 150 ms, p95 400 ms | In stage 2, from a home connection to the chosen region |
| Bytes for one small edit, bodies only | At most 300 up, 350 down | Counted by the server |
| Time for one incremental sync, same Mac | p95 10 ms | As above, one request |
| First sync of a book with 10,000 to-dos | 1 s and 5 MB | An empty device with a made-up, repeatable book |
| Server CPU per push | 1 ms | CPU time of the process over 10,000 pushes, without the store |
| Encryption | 500 MB/s | Envelopes of 262,144 bytes, one thread, CryptoKit and WebCrypto separately |
| Comparing a book of 10,000 with its shadow | 8 ms | Engine alone, one edit in it. This may run on the main thread, so it has to fit into a frame at 120 Hz |
| Merging a state of 10,000 to-dos | 50 ms | Engine alone, off the main thread |

By the layout, one small edit is a 276-byte body up. The answer has 38 to 67 bytes if nothing else is new, 32 of them the epoch
and the snapshot's id. The device that receives the edit gets about 313. HTTP headers come on top.

Every number names the Mac, the system, the versions and the method, as in [benchmarks.md](benchmarks.md). Benchmarks take
seconds and don't run on GitHub.

### Measured

**JavaScript reference client to JavaScript reference client**, on 31 December 2026, revision 4 of the format. Revision 5 adds
16 bytes to each answer and wasn't measured. Both clients share one Node process and its connections. The server is a second
process and keeps everything in memory. HTTP/1.1 over loopback. MacBook Pro (Mac17,7) with Apple M5 Max and 128 GB, macOS 27.3,
Node 26.15.1. `node sync/bench/run.mjs` on `sync/server` repeats it. The last column is an independent run by the reviewer on
the same model.

| What | Result | How | Second run |
| --- | --- | --- | --- |
| Edit until the other device has it | p50 0.56 ms, p95 0.76 ms | 100 edits, over a warm event stream, through pull and merge | 0.53 ms, 0.71 ms |
| One small edit, there and across | 0.70 ms, 1,663 bytes | Both directions with HTTP headers. The envelope is 256 of them | 0.68 ms, same bytes |
| First upload of 10,000 to-dos | 109 ms, 983,673 bytes | 12 fields each, places of five bytes | 115 ms, same bytes |
| First download of 10,000 to-dos | 28.8 ms, 983,671 bytes | With decryption and merge | 29.8 ms, same bytes |
| Encoding 10,000 to-dos | 21.2 ms | One batch in memory | 22.7 ms |
| Merging 10,000 to-dos | 7.4 ms | One batch in memory | 8.0 ms |
| Server CPU per push | 0.33 ms | Whole process, over 100 pushes, **with a nearly new book**. It grows with the receipts, see [below](#before-a-public-server) | 0.35 ms |
| Server memory at its peak | 95,120 KiB | With Node itself | 95,072 KiB |
| Encryption | 1,782 MB/s | Large bodies one after the other, with padding and nonces | 1,588 MB/s |

![Times for a book of 10,000 to-dos: upload 109 ms, download 29 ms, encoding 21 ms, merging 7 ms](sync-measured.svg)

This shows that the format and the protocol are light. It says nothing about the app, a disk, a database or a real network. The
upload sends changes. As a *snapshot* the same 10,000 to-dos are 2,878,892 bytes before padding, about 288 each, because every
field carries its stamp.

**Still to come, from the engine in Blood:**

| What | Result |
| --- | --- |
| Edit until the other device has it, engine to engine | **To be confirmed** |
| First sync of 10,000 to-dos | **To be confirmed** |
| Comparing 10,000 to-dos with the shadow | **To be confirmed** |
| Merging 10,000 to-dos | **To be confirmed** |
| Encryption with CryptoKit | **To be confirmed** |

## Hosting and cost

**The first decision is who takes care of a failed server at night.** If we can do it, use one machine in Germany
from the start. Otherwise use Vercel in Frankfurt with a shorter connection. [Compare the three choices](#decisions-for-leonard).
The expensive part on Vercel is how long each instance waits for the next edit. On Cloudflare an idle socket can cost
nothing, but writing and clearing up the book costs money. On our own machines we pay for spare room and do the work.

Nothing is running. These are monthly estimates on **31 December 2026**, before tax. Dollars and euros stay separate.
The sums leave out our time, external monitoring, separate archives and a flood of bad requests.

### The sum

| Where | 1,000 low | Expected | High | 100,000 low | Expected | High |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| A. Vercel, SSE whenever running | $61 | **$145** | $992 | $1,633 | **$11,948** | $95,873 |
| B. Vercel, SSE in front plus five minutes | $57 | **$66** | $242 | $794 | **$3,138** | $20,663 |
| C. Vercel, long polling with gaps | $61 | **$78** | $261 | $1,198 | **$4,327** | $23,183 |
| D. Cloudflare, hibernating WebSockets | $5.15 | **$5.45** | $6.40 | $110 | **$587** | $2,209 |
| E. Hetzner Germany, SSE whenever running | €7.79 | **€14.39** | €23.99 | €47.98 | **€167.98** | €313.18 |
| E. Same in Finland | €6.59 | **€11.99** | €20.39 | €40.78 | **€142.78** | €266.38 |

Each column changes several assumptions together. These are examples, not bounds. In E the figures buy the machines.
Whether one process can keep up, especially in the high case, still needs a test.

![At 100,000 users, waiting costs most with always-on SSE. Long polling saves $168 in memory over B but adds $1,357 elsewhere](sync-hosting.svg)

**What if both devices stay awake all day?** Change only the ten hours between them to 48 in the expected case
at 100,000. A rises to $53,359, of which $43,953 is memory. D rises to $801 because of the 15-minute pulls.
B closes after five minutes away. E can keep the stream open, but [all 200,000 sockets](#our-own-machines)
would leave too little room on the expected machine.

**Short stream and a wake-up.** Take B, drop the five minutes and allow five extra pulls a day per user on receipt
of a wake-up. That gives **$66 and $2,344** in the expected case, before sending the notifications. Assume one attempt
per push, 900,000 or 90 million a month. The price of delivery and keeping tokens hasn't been checked. This also tells
another service when a book changes. Try it only if people need faster background updates.

### Time from an edit to the other device

[Measured on loopback](#measured) with the JavaScript clients and the memory server, p50 was 0.56 ms and p95 0.76 ms.
A push used about 326 µs of CPU on a nearly empty book. One edit took 1,663 bytes with HTTP headers. None of that
measures a public host.

**Estimate for two awake devices near the server.** Assume 30–60 ms for a round trip from either device to where
the book lives. Half a trip for the edit to arrive, half for the hint to reach the other device and one for its pull.
The acknowledgement travels back to the sender in parallel. Add the following allowances for both requests together,
including storage, notification and merge. No provider has been timed.

| Where | Allowance | Edit to merge on an open connection |
| --- | ---: | --- |
| A and B | 10–30 ms for functions, Postgres and Redis | 70–150 ms |
| C | Same | 70–150 ms while waiting. In a gap add the rest of the gap and about one round trip to ask again |
| D | 5–20 ms for routing and SQLite | 65–140 ms awake. Allow another 10–50 ms to recreate a sleeping object |
| E | 5–20 ms for local Postgres and the process holding the stream | 65–140 ms |

Farther from Frankfurt, at 150 ms per round trip, A and B take about 310–330 ms even when warm.
For a cold function, try an extra 50–300 ms per start in the budget. For a new TCP and TLS connection allow two more
round trips before the request, plus name lookup and any retry delay. After sleep it is time **until wake** plus a pull.
A missing hint can cost 15 minutes. Measure those cases separately from the [speed targets](#speed).

### Assumptions

One active user has one book. A month has 30 days or 720 hours. MB and GB are decimal. All times and counts below are
assumptions per day across the devices of one user unless marked otherwise.

| | Low | Expected | High |
| --- | ---: | ---: | ---: |
| Devices `M` | 2 | 2 | 4 |
| Pushes `P`, one new record each | 10 | 30 | 80 |
| Extra pulls on hints `E` | 5 | 15 | 80 |
| Hours awake with Zonu running `T` | 4.5 | 10 | 19 |
| Minutes in front | 5 | 40 | 80 |
| Visits `S`, each with five minutes after it | 5 | 10 | 20 |
| Hours in front including that time `H` | 0.5 | 1.5 | 3 |
| Starts and reconnects per device before host timeouts, `S / M` | 2.5 | 5 | 5 |
| Short to-dos at the start, then new ones a day | 200 + 1/day | 1,000 + 5/day | 10,000 + 20/day |
| Snapshot `Z` in MB after a year | 0.16 | 0.81 | 5 |
| Stored per book in MB | 0.471 | 1.214 | 5.638 |

Assume separate visits, the same number of natural connections in A, D and E as visits in B, and the same overlap of
edits with someone looking. An idle device can collect several edits on one pull. Ignore hints for one's own
acknowledged pushes. Allow four safety pulls per hour awake across connected and background time, even for short
visits. A newly opened stream adds a pull. Forced renewals below are a continuous-rate allowance, generous for short
visits. A suspended phone uses less.

The measured 10,000 to-dos take 984 kB as changes and **2.88 MB as a snapshot**. Use 288 bytes per to-do ever made,
including deleted ones, rounded as in `Z`. Add 500 changes waiting on average, each 256 bytes plus a 16-byte id,
and `500 + 30P` receipts of 56 bytes. Allow 100 bytes per row for the database and index. Total GB for `U` users
is `G = U × (Z + 0.186 + 0.000156 × (500 + 30P)) / 1,000`. This leaves out padding differences, abandoned uploads,
inactive books and permanent deletion marks. Leave room for all four. At 100,000 users the proposed 32 MiB each
would take **3.36 TB** if filled, before staging as much again.

### Counting requests

Use **millions per month** for requests `Q`, pushes `Y = 30UP / 10⁶` and snapshots `X = Y / 1,000`. For each snapshot
allow `n = ceil(Z / 0.25)` parts, one upload, a commit and all devices inspecting it. Count tail reads in ordinary pulls.

| Way | Hours held per day `h` | Streams or waits opened per day `L` | Additional pulls on opening `J` |
| --- | --- | --- | --- |
| A | T | S + 3,600T / 780 | L |
| B | H | S + 3,600H / 780 | L |
| C | 6H / 7 | S + 60h + P + E | S |
| D | T | S | L |
| E | T | S | L |

For C assume a 60-second wait and an average 10-second gap over the day. Budget another wait for each early end on
a push or hint, including the sender's, without deducting the part of the minute saved. For the wake-up example use
B with `H = 40 / 60` and add five to `E` for the pulls only.

- `Q = 30U × (P + E + 4T + L + J) / 10⁶ + X × ((M + 1)n + 1)`. Count an upgrade once. Assume native clients.
- For SSE allow `B = 240 × 30Uh / 10⁶` million heartbeats of 8 bytes. For C set `B = 0`.
- For Vercel and Hetzner allow 2 kB per HTTP exchange, 20 bytes per hint and the snapshots. Use
  `W = 2Q + 0.008B + 0.020 × 30U(P + E) / 10⁶ + 1,000XZ(M + 1)` GB. This is a rough allowance in each billed
  direction. It counts the whole exchange even on the way out. It leaves out TCP and TLS overhead.

### What drives it

**A, B and C. Vercel in Frankfurt.** A separate project at `sync.zo.nu` keeps a pause away from the website. Use Neon
Postgres in the same region for transactions and Upstash Redis for limits and hints between instances. Frankfurt says
where the functions and database run. Check where requests, logs and backups go before promising anything else.

[Pro](https://vercel.com/pricing) costs $20 with $20 of usage. Set the [maximum duration](https://vercel.com/docs/functions/limitations)
to 800 seconds instead of 300 and close SSE at 780. Ignore the 1,800-second beta. The default 4.5 MB request limit
fits our 1 MiB. [Functions](https://vercel.com/docs/functions/usage-and-pricing) bill memory until the **last** request
ends, including I/O. The same goes for a long poll.

All requests on a [2 GB instance](https://vercel.com/docs/functions/configuring-functions/memory) share
[1,024 file descriptors](https://vercel.com/docs/functions/limitations#file-descriptors).
Budget one per open stream or wait and reserve 124 for the runtime, database, Redis and other requests. That caps
our estimate at 900. It doesn't tell us how Vercel places requests. Assume **900 / 100 / 20** concurrent streams
per instance `k` and **2 / 5 / 15** ms of CPU per request `c`, low through high. Holding everything else at expected
for 100,000 users, B costs **$1,922 / $3,138 / $8,610** at those three densities.

| Monthly item | Arithmetic in dollars |
| --- | --- |
| Memory | `2 × 0.0152 × max(720, 30Uh / k + 10⁶Q × 0.01 / 3,600)`. Allow 50 ms per request shared five ways on top of waits, with a floor of one instance |
| CPU | `0.184 × (Qc + 0.05B) / 3.6`, allowing 0.05 ms per heartbeat |
| Invocations, CDN requests, transfer to clients and between CDN and functions | `0.60Q + 2.60Q + 0.15W + 0.06W` at [Frankfurt rates](https://vercel.com/docs/pricing/regional-pricing/fra1) everywhere |
| Vercel total | Greater of $20 and the sum above, using the [Pro credit](https://vercel.com/docs/plans/pro-plan). Assume on-demand CDN, without [flat rates](https://vercel.com/docs/pricing/flat-rate-cdn) shared with the website |
| [Neon Launch](https://neon.com/pricing) | `0.106 × 720 × CU + 0.35G`. Always on at 0.25 / 0.25 / 0.5 CU for 1,000, 1 / 2 / 8 for 100,000 |
| [History and traffic out](https://neon.com/docs/introduction/plans) | `0.20 × 7/30 × (Y + 1,000XZ) + 0.09 × max(0, 0.5Q + 0.4Y(M − 1) + 1,000XZM − 500)` |
| [Upstash](https://upstash.com/pricing/redis) | `R = Y + 2 × 30UL / 10⁶ + 4Q` million commands. Publish once, subscribe and unsubscribe per opening, four per request for limits |

[Pro includes Flat Rate CDN](https://vercel.com/docs/manage-cdn-usage). Check whether we can choose on-demand
pricing for sync alone before relying on these rates. The website shares the team.

Allow seven days of history at 1 kB per push plus snapshots, 500 bytes out per request and 400 per change per peer.
Launch goes to 16 CU. Cap the store ourselves. Redis holds no books. Assume counters fit the smallest plan and
allow 200 bytes per command. Take the first [fixed plan](https://upstash.com/docs/redis/overall/billing) that carries
`0.2R` GB and ten times the average rate, `10R / 2.592` commands per second. In order of monthly dollars, GB and
thousands of commands per second these are 10/50/10, 20/100/15, 100/500/20, 200/1,000/25, 400/5,000/30 and
800/10,000/40. Check subscriber limits and bursts separately.

For example, **B at 100,000** opens 16.92 streams per user per day. That gives 357.71 million requests, 4.5 million
stream hours and 945 GB. Memory $1,398, CPU $94, invocations $215, CDN $1,072, origin $57, Neon $203 and Redis $100
(324 GB). Round only at the end. A, B and C can all move to Node and ordinary Postgres. Drop the renewal timer and,
with a single process, Redis. C also needs the wait handler.

The first **$3,040** estimate was B. Its always-running example was **$11,860** at ten hours. With larger snapshots
and every device reading them the previous figures became **$3,110 and $11,930**. Here B counts 34 background pulls
instead of 32, snapshot requests and stream bytes, and uses on-demand CDN throughout. The low case used to assume
500 streams per instance.

**D. One Cloudflare Durable Object per book.** Route each HTTP request and upgrade through a Worker to the book.
Use SQLite transactions and the [WebSocket Hibernation API](https://developers.cloudflare.com/durable-objects/reference/websockets/).
Rebuild subscriptions from socket attachments after wake. No timer in the object. A native client sends a protocol
ping every 15 seconds. Protocol pings and outgoing heads are free. An automatic reply with `setWebSocketAutoResponse`
adds no duration. For ordinary incoming messages add one request per 20 messages. Assume none.

| Monthly item | Arithmetic in dollars, with negative overages set to zero separately |
| --- | --- |
| [Workers Paid](https://developers.cloudflare.com/workers/platform/pricing/) | $5 plus `0.30 × (Q − 10)` and `0.02 × (aQ − 30)`. Assume `a = 0.5 / 1 / 2` ms Worker CPU per request. No egress charge |
| [Object requests and duration](https://developers.cloudflare.com/durable-objects/platform/pricing/) | `0.15 × ceil(Q − 1)` and `12.50 × ceil(0.128Qd / 1,000 − 0.4)`. Allow 128 MB per object and `d = 5 / 10 / 30` ms active per request |
| SQLite | `0.001 × ceil(10Q − 25,000)` for ten rows read per request, `ceil(wY + (2n + 2)X − 50)` for writes and `0.20 × ceil(G − 5)` for storage |

Round each overage for Durable Objects up to its billing unit across the account. Assume **3 / 5 / 7** billed rows
`w` per push over its life. Three assumes a combined change and receipt row, later stripped and finally deleted,
with the head read from the records.
In the middle case insert a change and a receipt, update the head, then delete the change on compaction and the receipt
on expiry. Budget two more in the high case for [index writes](https://developers.cloudflare.com/d1/platform/pricing/).
Per snapshot write and remove the parts and allow two metadata writes. Assume no persistent counter writes for limits.
Measure actual rows including cleanup. Counting only the insert misses the cost of keeping receipts for safe retries.
[Paid storage](https://developers.cloudflare.com/durable-objects/platform/limits/) allows 10 GB per object and 8 MB per
row. Keep each part separate.

At 100,000 expected, 316.17 million requests cost $5 base, $97.57 for Worker requests and CPU, $47.40 for object requests,
$12.50 for duration, $401 for writes, nothing extra for reads and $23.40 for storage. Just one book kept active all
month uses `0.128 × 720 × 3,600 = 331,776` GB-seconds. Verify that idle books really sleep. Moving off Cloudflare
means replacing object routing, socket attachments and SQLite access, and exporting every book including deletion
marks. Keep a way to enumerate them. The wire format alone doesn't do that work.

**A browser left on SSE in D** holds its object awake for `0.128 × 1.5 × 30 × 3,600 = 20,736` GB-seconds a month.
With a separate book each, the twentieth browser exceeds 400,000. For duration alone, starting with the whole
allowance, 1,000 cost $262.50 and 100,000 cost $25,925. Use hibernating WebSockets or poll.

### Our own machines

**E. Hetzner in Germany or Finland.** One Node process holds SSE and notifies after local Postgres commits.
At 100,000 users a second machine keeps a replica and can take over. Each has to carry the full load alone.

| Machine | RAM / disk in GB | Germany | Finland | Use in the estimate |
| --- | ---: | ---: | ---: | --- |
| CPX02 | 1 / 20 | €6.49 | €5.49 | 1,000 low |
| CPX12 | 2 / 40 | €11.99 | €9.99 | 1,000 expected |
| CPX22 | 4 / 80 | €19.99 | €16.99 | 1,000 high or 100,000 low |
| CPX42 | 16 / 320 | €69.99 | €59.49 | 100,000 expected |
| CPX52 | 24 / 480 | €100.99 | €85.49 | More room for sockets |
| CPX62 | 32 / 640 | €130.49 | €110.99 | 100,000 high |

The first price list gave one EU price. It was the **from** price for Helsinki (HEL1). The
[Regular Performance details](https://www.hetzner.com/cloud/regular-performance/) show separate German prices
(NBG1, also FSN1 where offered). Check stock. The [cost-optimised machines](https://www.hetzner.com/cloud/cost-optimized/)
showed as unavailable.

Multiply by the number of machines and **1.20** for [backups](https://docs.hetzner.com/cloud/billing/faq/).
The page includes IPv4 in the price. The invoice lists [€0.50 per address](https://docs.hetzner.com/cloud/servers/primary-ips/overview/)
separately. Count it once. Applying the backup percentage to the whole quote allows €0.10 extra per machine if
only the server itself counts. Traffic includes 20 TB per machine, then €1/TB. Even the high case has 7.82 TB
of application traffic. Check replication and network overhead too.

**What fits on one machine?** At ten hours a day between two devices, expect `10U / 24` open sockets on average.
Allow 64 KiB each and one heartbeat per socket every 15 seconds. The last three columns put every device online.

| Users | Average sockets | Heartbeats/s on average | All sockets | Memory for all | Heartbeats/s for all |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1,000 | 417 | 28 | 2,000 | 131 MB | 133 |
| 100,000 | 41,667 | 2,778 | 200,000 | 13.1 GB | 13,333 |

At 1,000 even that leaves about 1.87 GB on the €14.39 machine. At 100,000 assume a peak of twice the average
socket count, 5.46 GB, and reserve 6 GB for Postgres, Node and the system. **All 200,000 won't fit in that
budget on 16 GB.** Try two CPX52s (€242.38 in Germany, €205.18 in Finland) or split by book. A standby adds no
capacity until it takes over. Raise the descriptor limit and test reconnects, TLS and the event loop. At ten times
the average request rate the process also has to serve about 1,220 requests a second.

At 100,000 expect 47, 121 or 564 GB of live data. The high case leaves only 76 GB for everything else. Test disk
space during compaction and restore. More disk or a split would change the bill.

### If an assumption is wrong by a factor of three

Change one input at a time from the expected case. Read each cell as **one third / expected / three times**.
For the hours in B and C vary the total time including grace, keeping the number of openings before renewals fixed.
The shorter case needs shorter visits and less grace, say 20 visible minutes and one minute after each visit.
For E vary bytes per socket at twice the average socket count, capped at the number of devices.

| Input | 1,000 users | 100,000 users |
| --- | ---: | ---: |
| A. Streams per instance, 33 / 100 / 300 | $330 / $145 / $84 | $30,465 / $11,948 / $5,868 |
| B. Same | $86 / $66 / $66 | $5,916 / $3,138 / $2,226 |
| C. Same | $93 / $78 / $78 | $6,708 / $4,327 / $3,545 |
| A. Hours running `T` | $74 / $145 / $359 | $4,700 / $11,948 / $33,627 |
| B. Hours visible plus grace `H` | $65 / $66 / $89 | $2,114 / $3,138 / $6,212 |
| C. Same | $72 / $78 / $111 | $2,932 / $4,327 / $8,726 |
| D. Rows per push, 1⅔ / 5 / 15 | $5.45 throughout | $287 / $587 / $1,487 |
| D. Pushes and hint pulls together | $5.30 / $5.45 / $5.75 | $230 / $587 / $1,622 |
| E. Socket memory in Germany | €14.39 throughout | 1.82 / 5.46 / 16.38 GB, so €167.98 / €167.98 / €242.38 |

At 100,000 the order **E, D, B, C, A** survives each change applied to all affected hosts, counting €1 as $1
just for this comparison. With three times the hours running, E needs the larger pair too. This assumes the
machines keep up and excludes our time. The closest case is fewer pushes, €167.98 against $230.

### Checking the rough estimate

With two devices, 50 pushes a day, 20 connections each and 0.5 MB stored, 100,000 users make **150 million pushes**.
One or three rows each really do cost **$100 or $400** after the allowance. For this check use a 0.1 MB snapshot,
25 hint pulls, ten hours awake and otherwise the middle column. D then costs **$5.75** at 1,000 and **$399 or $699**
at 100,000, against about $5 and $190–490. There are 585.6 million requests including opening pulls and safety checks.
Worker and object requests with Worker CPU alone add $272. Duration, snapshot writes, storage and the plan add the
rest. Five rows give $999.

The rough **€7 and €40–80** buy one CPX02 or two CPX22 to CPX32 in Finland (€6.59, €40.78 or €73.18
with backups, CPX32 at €30.49 each). In Germany the same machines cost €7.79, €47.98 or €86.38 with backups
(CPX32 at €35.99 each). They fit 0.5 or 50 GB of data. The choices above allow for growth and open sockets.

### What has to change on the server

**First move the book logic into a plain module.** This hasn't been done. In `sync/server/handler.mjs`,
`sync`, `expire`, `stage` and `publish` share a file with HTTP. The code throws `Response` objects, uses
`node:crypto` and relies on no `await` between reading the head and saving the book. The test store loads and
saves whole books synchronously. Listeners are in a map in the process.

Keep HTTP at the edge. Pass in a digest function and make each decision about a book inside one transaction.
Return the result to the HTTP code and notify only after commit.

| Where | Work beyond the common limits and tests |
| --- | --- |
| E | Asynchronous Postgres transactions and indexed receipts. Keep the local listeners. One process needs no Redis or messages between servers |
| A, B, C | The same transactions on Neon, Redis for hints and shared limits, renewal for A and B, a timed wait for C |
| D | Route by book. SQLite fits the synchronous transactions. Add socket attachments, tickets, hibernation, export and the second client transport. [Node HTTP](https://nodejs.org/api/http.html#event-upgrade_1) hands us a raw stream on upgrade. The reference server would need our own WebSocket framing to stay free of packages |

### Abuse and recovery

Apply the [book and address limits](#a-free-service-without-accounts) everywhere. The $200 project pause described
there is specific to Vercel. Refuse new books before existing ones lose space. Budget separately for deletion marks.

For scale, 100 junk requests a second reaching the code for 30 days make 259.2 million requests. Assume no writes,
no discounts, no early pause and no additional instances. These are examples of extra charges.

| Where | What can go wrong | What the server can recover |
| --- | --- | --- |
| E | Flat compute bill. Those requests cost no extra within the traffic allowance but can fill the machine. Limit sockets and requests before reading bodies. Alert on disk and traffic, and stop taking new books before either runs out | With one machine and [daily backups](https://docs.hetzner.com/cloud/servers/backups-snapshots/overview/), up to a day of server writes can be missing. With a healthy standby the gap is replication lag |
| A, B, C | About $1,005 for Vercel alone, `259.2 × (3.20 + 2 × 0.21 + 5 × 0.184 / 3.6)`. One attacker can trip the pause for everyone. Limit Neon and Redis separately | Seven days of Neon history priced above. Restore to just before the fault and replay later edits from devices. Redis holds no to-dos |
| D | About $122 for requests and Worker CPU alone, `259.2 × (0.30 + 0.02 + 0.15)`. Set separate Worker and [object spending limits](https://developers.cloudflare.com/durable-objects/platform/spend-management/). The latter cover requests, duration and rows. Storage continues and enforcement can lag | [SQLite point-in-time recovery](https://developers.cloudflare.com/durable-objects/api/sqlite-storage-api/) per book for 30 days. Later changes still need devices |

No spending control guarantees the final invoice. Before promoting a replica, stop the old writer. After a rollback,
restore deletion marks separately, discard staged uploads and issue fresh epochs before serving. The server stores
sealed copies. Devices [refill it](#the-devices-are-the-truth) when they return. An edit missing from the restore
and every surviving device is gone.

### Before a public server

The local server is for tests. Known work, found in review:

| What | Why |
| --- | --- |
| Index the receipts | The test server copies them all on each push. In review one push took 0.03 ms with none, 3.4 ms with 100,000 and 19.3 ms with 400,000, and all other books waited |
| One transaction, or compare-and-swap, across processes | Loading and saving is only safe within one process. Two at once could lose a change |
| A limit on new and deleted books per address | Any random token opens a book and gets the full quota, and each `DELETE` leaves 32 bytes forever |
| A limit on open streams per book and address | One token could hold 3,000 of them |
| The right IP address behind a proxy | Otherwise all people share one limit |
| A written procedure for restoring | New epochs for all books, and uploads in progress dropped. The marks of deleted books have to be kept apart from the backup, or books deleted since then come back |
| Clear up an abandoned upload | One of more than half the room for uncommitted parts can block the next for up to 24 hours |
| Spread out repairs | After a restore all devices repair at once and may send the same. That is harmless but multiplies the traffic. A random wait, and a look at what has arrived meanwhile, would avoid it |
| [The load test](#what-drives-it) | Nobody knows yet how many streams share an instance |

### Recommendation

**If Leonard will run it, choose E from day one.** Keep SSE open while Zonu runs. One Linux machine with Node and
Postgres uses the existing protocol, has the least lock-in and avoids building for three services only to move at
3,000 users. One process needs no Redis. Devices can refill a restored server. The bill stays flat within the
traffic allowance. The price is being on call for updates, certificates,
monitoring and restores. A failed machine stops sync until someone acts. Add a tested standby before 100,000 users,
earlier if waiting for a restore is unacceptable.

**Otherwise choose B.** Managed Postgres and the existing SSE client cost more, but leaving is straightforward.
Review spend around 3,000 users or sooner. At 0.5 CU expect $135 at 3,000 and $164 at 4,000. New books close at
$150 under the Vercel proposal. At high use even 1,000 users cost $191 on Vercel alone. Move to E if someone can
then take it on. **D is the cheapest managed choice** and keeps devices connected, but ties both storage and sockets
to Cloudflare. Choose it if that saving is worth the most work to leave.

Keep the address and HTTP protocol. For a move, stop writes, copy and check books, receipts, epochs, snapshot parts
and deletion marks, then switch one writer on. Reconnect and pull. A hint never advances a cursor.

Before launch, measure edit to merge at p50 and p95 on real networks, warm, cold and after sleep. Count hours connected,
renewals, streams per instance and actual bills. Test a full book, competing commits, lost hints and a reconnect rush.
On D count rows billed and time awake. On E measure peak sockets, disk, failover and restore time. Repeat before
moving to another host.

## Later: AI

People will want an assistant that adds, changes and clears up to-dos. The server can't offer that, because it can't read.
Two ways remain.

| | A local MCP server in the app | An agent as a device of its own |
| --- | --- | --- |
| Where it runs | On the Mac, only while Zonu runs | Anywhere |
| Where data is readable | On this Mac, and in the agent it is given to. If its model runs in the cloud, it goes there | On the agent's machine |
| Key | None. The app does the work | Its own token and its own wrapped key, never the Sync ID |
| Who checks what it may do | The app, before anything happens | **Nobody can**, see below |
| Taking access away | A switch | Drop its token and hand out a new content key to the others |
| Needs | An addition to the app | Several tokens per book, wrapped keys |

**Recommendation: the local server first.** No key leaves the app, the app can enforce limits, and it needs nothing from sync.

**What a shared key can't do.** Whoever has the key that opens the book can also write anything in it: delete everything, or put
another device's node id on a change. The server can't tell, because it can't read. So "may only add", "may not delete" and "this
was the agent" can't be enforced or proven on an agent that is a device of its own. That would need a signature by each device on
every change and devices that check it, and a separate key for each list an agent may see. Both are designs of their own.

**What the format has ready for it:**

- The *key id* in every envelope. Later content keys are 1, 2 and so on.
- The key id is part of the authenticated data, so a blob can't be moved to another key.
- New record kinds for wrapped keys, a list of devices or signatures. Older devices step over them.
- The *node id* in every change says which installation claims to have written it. That helps with finding a mistake and is no
  proof.

| Risk | Answer |
| --- | --- |
| **Prompt injection.** A pasted note or a mail turned into a to-do contains orders for the agent | Text from to-dos is data, never an instruction. Deleting and anything going outside needs a yes |
| **How far it can reach.** One mistake reaches all devices in a second | In the app: reading, adding and changing allowed separately, no "delete all", a brake after a number of changes per minute |
| **Taking access away** | Stops the future, not what was already read |
| **Knowing what happened** | In the app: a log of what the agent did, and undo for all of it. For an agent outside: only with signatures |

## What stage 2 needs

- **App:** settings, pairing, the warning, [a new book](#a-new-book), the question after a change from outside, a small sign
  when something is wrong (damaged record, book full, note too long, service paused), a rule for a field that changes while
  somebody types in it.
- **iPhone:** the same engine. Background time is short there, so the pull on opening counts most.
- **Web:** the JavaScript codec, a place for the number in the browser, and an honest word about trusting the page.
- **Server:** [separate the book logic](#what-has-to-change-on-the-server), build the chosen store, test limits and
  recovery, monitor without content and name the person who handles outages.
- **Clients:** watch window visibility, pull on return and keep the 15-minute timer running without a stream.
- **Text:** the README's Privacy section, the website's privacy page, [data-format.md](data-format.md). IP addresses are
  personal data under the GDPR, so the page has to name the hosts.
- **A review of the cryptography** by someone who hasn't built it.

### Decisions for Leonard

**Who will fix sync if it stops at night?** These are the expected monthly bills at 1,000 users. We fix app and
server code in all three cases.

| Host | Cost | When the other device hears | Who fixes the infrastructure | What leaving takes |
| --- | ---: | --- | --- | --- |
| Our machine in Germany | €14.39 | At once while awake | We run it and restore it | Copy Postgres and point the address at the new host |
| Vercel, Neon and Upstash | $66 | At once while visible and for five minutes after, otherwise within 15 minutes while awake | Mostly the providers | Move Postgres and replace the hints and limits |
| Cloudflare | $5.45 | At once while awake | Mostly Cloudflare | Export the books and rewrite storage and sockets |

| | Question | Recommendation |
| --- | --- | --- |
| 1 | 40 digits or 28 letters and digits? Final once people have numbers | 40 digits |
| 2 | When should a device stay connected? | Whenever running on our own machine or Cloudflare. On Vercel while visible and five minutes after. Always pull on return |
| 3 | Free for everyone? | Yes to begin with, 32 MiB per book. Close new books first. On Vercel aim for $300 a month at most, review before the $150 cutoff |
| 4 | Will Leonard be on call for updates, monitoring and restores? | If yes, our own machine from day one. If no, Vercel with Neon and Upstash. Cloudflare costs least among managed hosts and takes most work to leave |
| 5 | Where do the server and database run? | Germany for our own machine, Frankfurt on Vercel. Check placement, logs and backups before promising a location |
| 6 | Delete books nobody has used for 12 months? The number is then used up | Yes. It is in the proposed warning |
| 7 | Keep both when two Macs with to-dos join, lists of the same name included? | Yes. A device that lost its sync file is another case: there, a few to-dos can be double and deleted ones can come back once. Accept that too |
| 8 | Should a reminder that rang on the Mac stay quiet on the iPhone? | No. Each device rings. It is being built that way |
| 9 | Sync only in builds with a Developer ID? | Yes |
| 10 | Deleted to-dos stay in the encrypted book until the book is deleted. Is that acceptable for now? | Yes for v1. It is what keeps deleted things deleted. With 5 new to-dos a day a book has about 3 MB after five years. Anyone with the number can read the deleted ones, and a full book needs a new number. The warning says so |
| 11 | With sync on, unticking a repeating to-do leaves the next one in the list, and the unticked one no longer repeats. [Is that acceptable for now?](#repeating-to-dos) | Yes for v1. Otherwise two devices can lose the series or have it twice. Without sync nothing changes |

## Open points

What the design doesn't solve yet:

| | What is open | Proposal |
| --- | --- | --- |
| 1 | **The examples of two fresh installs** are made in different minutes, so they aren't exact twins and show up twice after joining | If the joining book is nothing but untouched examples, leave it out |
| 2 | **A server that withholds, rolls back or forks** isn't noticed | A digest and a count per device in a new record kind, together with the sign of life |
| 3 | **Deleted to-dos stay**, and so a book only grows | Empty them once all known devices have seen the delete, as [described above](#a-device-that-was-away-for-months) |
| 4 | **How many idle streams share an instance on Vercel** isn't published, and it decides the cost | A load test before opening to the public |

## To be confirmed

- The limits of a public server, and how it says that it takes no new books.
- Whether the size of the changes also starts a snapshot, and a random wait before one.
- The numbers of the engine in Blood.
