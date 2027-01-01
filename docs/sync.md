# How Zonu syncs

This is the design of sync between devices, stage 1. **No released Zonu syncs.** The engine is built behind a flag that is
off, nothing runs on a server, and what the README says about privacy stays true until stage 2.

The exact bytes are in `sync/vectors/README.md`, with test vectors beside it. Where this page and that one differ, that one is
right. This page follows revision 6. Things that aren't settled are marked **To be confirmed** and collected
[at the end](#to-be-confirmed). What the design doesn't solve yet is in [Open points](#open-points).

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

The sync number is 16 random bytes, 128 bits, from the system's generator. Zonu shows it as **28 characters in
seven groups of four**. This example is for tests only.

    CAM1 KVDC 8YQW 5VNM BB3W 94W7 KMJ4

The alphabet is `0123456789ABCDEFGHJKMNPQRSTVWXYZ`. When typing, upper and lower case are alike. I and L count as 1,
O as 0. ASCII spaces, hyphens, tabs and line breaks (CR and LF) can go anywhere. Zonu points out the first
character it can't read, including U. Then it checks the length and finally the number itself.

The 16 bytes make one unsigned number S, most significant byte first. Append 12 bits, the smallest value that makes
4096 × S plus that value leave remainder 1 on division by 4093. Write the result five bits at a time, highest first,
keeping leading zeros. When reading, check the remainder and refuse the number if the last 12 bits have a value
of 4093 or more. Otherwise the same secret could have two spellings. Only the original 16 bytes go into the keys.

After the letters are read as above, this catches every single wrong character and every swap of two different
characters, however far apart. Changing one place changes the number by 1 to 31 times a power of 32. None of
those differences is divisible by the prime 4093. A swap over k places adds a factor of 32^k − 1. The first
positive k for which 32^k leaves remainder 1 is 4092, far beyond the 28 places here. Of other mistakes roughly
one in 4093 gets through.

### Why this long, and why base32

The number is also the source of the key. Someone with a copy of the database can try guesses on their own machines.
No limit on the server can slow that down. So we keep all 128 random bits.

Crockford-style base32 makes the number 12 characters shorter than the decimal form. It leaves out letters easily
mistaken for digits, and case doesn't matter. The price is needing the full keyboard on a phone. A number pad won't do.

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

The Keychain keeps the 16 bytes. They never go into `zonu.json`, the sync file, Zonu's backups or a log.
The sync file knows the book by the hash of the token. It holds neither the token nor the encryption key.
The to-dos themselves are readable in these files. A number somebody saves or prints is readable too.

Zonu and Zonu Nightly are separate devices even on one Mac. Each uses a generic password with account `Sync ID`.
The service is `nu.zo.app.sync` for Zonu and `nu.zo.app.nightly.sync` for Nightly. If the Keychain is locked or
refuses access, Zonu must say so. Only a missing item means there is no number.

**With an ad-hoc signature.** On macOS 27.3 an ad-hoc signed test program without a provisioning profile tried
the [data protection keychain](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains)
with the attributes below, without an access group. Adding and deleting returned `errSecMissingEntitlement`
(−34018). Reading in another process found no item (−25300).

For now the library uses the file-based login keychain, with `kSecAttrSynchronizable` false. In the relaunch test
in `sync/test.sh`, separate runs of the same program wrote the number, read the same bytes and deleted it
(all three returned 0). The next read found no item (−25300). The test uses a fresh service name each time.

Other software running as the user can read the item only if its access control list allows it. After an update
an ad-hoc signed app can look like a different app and macOS may ask again. The item stays out of iCloud Keychain.
There is **no restriction to this device**. A copy of the login keychain file takes the item along.

**With Developer ID, still to do.** Sign each app with a provisioning profile authorising its own
[`keychain-access-groups` entitlement](https://developer.apple.com/documentation/security/sharing-access-to-keychain-items-among-a-collection-of-apps).
Use `$(AppIdentifierPrefix)nu.zo.app` or `$(AppIdentifierPrefix)nu.zo.app.nightly` as its group. Keep service and account.
Set `kSecUseDataProtectionKeychain` to true, `kSecAttrAccessGroup` to that group and `kSecAttrSynchronizable` to false.
On adding the item set `kSecAttrAccessible` to `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`.
A [device backup](https://support.apple.com/en-sg/guide/security/secb0694df1a/web) can include it, but another device can't use it.

On first launch look in both stores. If only the login item exists, add its 16 bytes to the new store.
Read back and compare before deleting the old item. After an interruption, two identical items need only that last
step. If they differ or either store refuses access, keep both, report the problem and never overwrite one with the other.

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
| 7 tag | name and shortcut | tag or none |
| 8 heading | title and archive time | list |
| 9 book | Last look at Today, Reminders list and the preferences added after 0.3.0 | none |
| 10 tag assignment | kind of owner, tag | folder, list or to-do |
| 11 place in Today | kind of owner | list or to-do |
| 12 calendar | identifier | none |
| 13 field from a newer saved file | original member, kind of owner and scope | object containing the field |

The [wire table](../sync/vectors/README.md#fields) gives the added fields on kinds 1–6 as well. A start choice, a
deadline and a repeat rule can change independently. Each tag assignment and each place in Today has
its own position and deletion stamp. A project in the Trash still has its own ID, as do its headings and to-dos.
An edit on another device reaches it there. Restoring clears the deletion time. Emptying the Trash writes tombstones.
Templates also keep their contents as separate entities. A template can itself be in the Trash.

New settings sync individually, including the selected calendar identifiers and Reminders list. Access to those
sources stays with each device.

The meaning is that of [data-format.md](data-format.md). Times stay local minutes and `due` stays days. So a reminder for 17:00
rings at 17:00 wherever the device is. The Inbox has the same fixed id everywhere (fifteen zero bytes and a one), always exists
and is named by each device in its own language. The book uses that ID in its own kind. Memberships have derived IDs, as do loose lists (from their folder), [repeat occurrences](#repeating-to-dos) and [copies of templates](#copies-of-templates). Other IDs are random.

Four numbers are reserved, because what they stand for belongs to one device: folder 5 (open in the sidebar), to-do 11 and
project 22 (`reminded`), and book 6 (`logged`, see [the Logbook](#the-logbook)). No device writes them. One that receives them keeps them and passes them on, like a field it doesn't know, and
never shows them. To-do 14 was reserved for `made` and is now *withdrawn by*, which only a next one that went or came back has.
To-do 37 is *stopped*, for one whose series goes on in the next one, and 40 *previous* names the one before. The [section on repeats](#repeating-to-dos) says what for.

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
- The version that learns a field raises `READS` in `sync/sidecar.blood`. What the sync file already holds of that field then
  counts as news that the book doesn't have yet. Otherwise the first comparison would take the book's empty field for an edit
  and erase what a newer device wrote.
- Values stored as JSON are compared by meaning. One in other words, or one this version can't read, isn't written over until
  someone changes that field here.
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
greater. A change to a repeat series reserves up to 8,000,002 ticks (about 122 ms) above the previous rule for
automatic advances. That keeps a manual edit ahead of another device catching up on the old schedule even after
a clock correction. So an edit made after seeing another is always later, whatever the clocks say.

Should two values ever carry the same stamp, as after copying a sync file to another Mac, all devices still have to pick the same
one: "nothing" loses against everything, then the greater type number wins, then the greater encoded value, byte by byte.

**What was only copied is earlier than every edit.** Ticking off a repeating to-do copies its title, note and so on into the next
one. Nobody wrote those there. So their stamps carry the node id 0, which no device has, and a stamp with that node loses against
every other one, whatever the clocks say. Between two copies the later one wins. See [Repeating to-dos](#repeating-to-dos).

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
as it would be if it had never been deleted. Its tags and its place in Today go and come back with it.

The Trash works through a field of its own, the time something was put there. Restoring clears it and also writes `alive` anew for
the project, its headings and its to-dos:

| Mac | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| 10:00 empties the Trash with "Garden" in it | | |
| | 10:05 restores "Garden" | "Garden" is back with all that was in it |

The other way round it is the same. With "Garden" restored at 10:00 and the Trash emptied at 10:05, on a Mac that hadn't heard of
that yet, "Garden" stays. So emptying writes `alive` not with the time it happens but with that of the deletion it saw, and the
highest node. That is later than everything written before "Garden" went into the Trash, and earlier than any restoring.

**Before switching sync on**, distinguish two deletions of the same item at the same local minute, also after a clock
change. If B puts it back and deletes it again between two looks, the saved book can be identical. Even if B edited a note,
that edit alone cannot tell us whether the item ever left the Trash. A device that saw only the first deletion can still
erase the second one.

Each deletion already has a number of its own, `deletion` on `TrashedTodo`, `TrashedList` and deleted templates: counted up from 64 random bits
drawn at each start, absent in older books and gone after a restore. Sync doesn't know it yet and drops it when it rebuilds
the Trash. Until it does, `renumber` leaves it out, so that `match_copy` recognises a copy of the same book.

Sync the number alongside `TRASHED` as one change with the actual deletion minute. Clear both on restore. A new number must
renew `alive` for the item and its contents even if the minute is unchanged. Empty Trash may erase only the deletion it saw.
An entry without a number counts as a deletion that can't be told apart. In JavaScript the number must be a decimal string or
a BigInt, because a plain number loses digits above 2^53. Update both codecs, the sidecar and the test vectors together.

Reproduce this with `two_binned` in `sync/purge_tests.blood` before enabling sync.

1. A and B both have the project Garden and the separate to-do “0” in the Trash. Record their deletion minute.
2. A empties the Trash and syncs. B is offline and has yet to see that.
3. B puts both back, edits the notes on Garden’s child “1” and on “0”, then deletes Garden and “0” again at the
   recorded minute. Do not let the engine look between putting back and deleting.
4. Sync B then A, twice. Both Trash folders are now empty. Both must instead contain Garden with its children and “0”,
   with both edited notes intact. Repeat without edits. As a control, if B only edits a note while the item stays in the
   Trash, both devices must end up with an empty Trash.

### Fields that are one answer

Done and canceled exclude each other, so whoever changes one writes both. The later answer then wins as a whole, also in a subtask.
A new finish time or reopening also writes the pending mark on a to-do or project. Logging can clear that mark
independently, without changing the finish time or undoing a cancellation from another device.

A repeat rule is one answer too, together with the next day of its template. Whoever changes a part writes all of it, so two
devices never make a rule together that nobody chose:

| Mac (offline) | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| 10:00 pauses "every Monday" | | |
| | 10:05 changes it to "every 2nd Tuesday" | Every 2nd Tuesday, not paused |

Some fields hide others: without a repeat there is no rule, and a heading counts only in its own list. Whoever changes the
list also writes whatever hidden value the book here no longer shows. Otherwise it would turn up again on the
other devices only.

**What isn't one answer stays apart.** The day of the month that a repeat goes by follows the due date, so it has a field of its own,
41. It also says for which due date it was written. Where the date is another one by now, somebody moved it without knowing of that,
and the day is the one of the new date. So moving the date writes the date and its day, and nobody's repeat. The day goes along with
every date, because another device can complete the one before and copy the same date with another day, the 31st in February. In a
template there is no such date. There the day belongs to the rule and is written with it.

**The start day and the time of its reminder are two choices.** A reminder on the start day is saved as a time of day, and any other
as a moment. So one device can move the start to Thursday while another changes the time to 11:00, and it rings on Thursday at
11:00. Without a start day that reminder is silent.

| Mac | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| Makes "Pay rent" repeat monthly | | |
| | Moves it from the 1st to the 3rd | Monthly, on the 3rd |
| | Chooses the same date again, which is no edit. It is 28 February, and the rent is due on the 31st | Still monthly, on the 31st |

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
not random: it is a SHA-256 over the id of the one before, cut to 16 bytes. That id came about in the same way, so all that led
there is in it, back to the first to-do with its random id. Two devices get the same id only for the same step of the same
series. Copied subtasks and files get theirs from the id of their new to-do and the one they were copied from.

| Mac (offline) | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| Ticks off "Water plants" | | |
| | Ticks off "Water plants" | One next "Water plants", with its subtasks once |

A second series can start from the same to-do: its next one was changed and stayed when it was reopened, and then somebody gives
it a repeat again. The book shows a living to-do under that id already, so the new one takes the next number from 0 to 15, which goes
into the hash as well. Only after those does it get a random id. A copied subtask or file gets a random id if its own belongs to a
living one of another to-do.

Nobody can tell from such an id where it came from. So the next one names the to-do before it in a field of its own, 40 *previous*.

**What completing copies never wins over an edit.** Title, note, date, repeat, subtasks, tags and the rest of the next one are
[copies](#merging), field by field. So it doesn't matter who ticks off last:

| Mac | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| Ticks off Monday's, changes the note of next Monday's from "old" to "new" and syncs | | |
| | Later ticks off Monday's, and copies "old" | Next Monday's once, with "new" |
| Takes a subtask or tag out of next Monday's, or ends its repeat | Later ticks off Monday's | It stays out, and the repeat stays ended |

That the next one is *there* (`alive`) is an edit, because somebody ticked something off. If somebody changed the next one before
sync looked at it for the first time, whatever differs from what completing gives is theirs, **and nothing else is**: a comment
doesn't make the title an edit, nor does a finished subtask make its name one. The one before may have been changed as well by then.
The fingerprint `made` tells what the next one was like at first, if there are up to ten differences. Beyond that, and if the
same thing was changed in both at once, all that differs counts as theirs.

**Before switching sync on**, let more than ten be told apart. Until then an old note can win: on the Mac somebody changes the note of
Monday's, ticks it off, changes more than ten things in next Monday's, all before sync has looked once, and then chooses **Send**.
The note in next Monday's counts as an edit then, and wins over what the iPhone wrote there. For that, `made` has to hold a fingerprint
for each part instead of one for all.

The first time, the device writes only what is set. The id can also come up a second time: tick off, delete the next one, reopen,
take out a subtask, tick off again. The deleted next one then comes back to life. The device writes what is different, over edits as
well if it knew them, and marks every subtask, comment and file it knows of and that isn't in the new copy as deleted. Otherwise the
subtask would be back too.

Making a successor leaves **`done_at`, `canceled`, `pending` and `next`** alone, both the first time and when the id comes up again.
Missing already means "open" and "none". Another device may be further along, and this one can't know:

| Mac (offline) | iPhone | Everyone ends up with |
| --- | --- | --- |
| | Ticks off Monday's "Water plants", which makes Tuesday's. Ticks that off too, which makes Wednesday's | |
| Ticks off Monday's, later than the iPhone did, and makes Tuesday's | | Tuesday's done, Wednesday's open. One open to-do, not two |

Two things follow from this and are accepted:

- A subtask that the iPhone had added to Tuesday's stays.
- **A series can end.** Tick off Monday's and Tuesday's, delete Tuesday's and Wednesday's, then reopen Monday's and tick it off
  again: Tuesday's comes back as it was, done, and nothing is open. Reopening it goes on with the series.

**Reopening takes the next one back, as without sync.** Whoever unticks a repeating to-do doesn't want the next one as well. It
goes again as long as nobody has changed or completed it. Otherwise it stays and carries the series on, and the reopened one no
longer repeats. Without sync Zonu knows this by `made`, a fingerprint of the next one. That stays on each device, and the engine
sets it on those that receive the pair. So it doesn't matter on which one somebody unticks.

A device that is offline can't know whether somebody has touched the next one elsewhere. So it says why that one went: it writes
`alive` = no and field 14, *withdrawn by*, which names the reopened to-do. Both have the same stamp. Behind the name are the stamps
of all edits in the next one that this device had shown. An edit that isn't in there is news to it, and so nobody took it away on
purpose. **What counts is what the window showed**, not what the engine knew already. When a device has everything
the server has, it looks at all that were withdrawn. If somebody had changed or completed one, or if the one before can't carry
the series on, then

- the next one is back, with what was done to it,
- and the reopened one doesn't repeat any more.

It does the same after an edit here, as the window may have been behind.

"Changed" means: there is something in it that isn't a copy and not among those stamps. Later or earlier doesn't matter, as one
of the clocks can be slow.

**That a series no longer goes on here has a field of its own**, 37 *stopped*. Whoever reopens a to-do whose next one stays writes
it, and so does the device that brings a next one back. The repeat alone can't say it: changing the repeat on a device that doesn't
know of the reopening would start the series a second time. Only somebody who sees the to-do without a repeat and gives it one
takes *stopped* back.

**Ticked off again, the next one goes on as it was.** Whoever unticks by mistake ticks off again a second later. The next one isn't
written anew then. It gets `alive` = yes and an empty field 14, and what others wrote in it in the meantime stays.

The return is written **with the stamp of the reopening**, as if whoever did it had known. So every device writes the same, and any later
edit wins. Moving the next one within its list isn't a change here. A subtask, comment or file added to it is.

| Mac (offline) | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| Reopens this Monday's | Reopens this Monday's | This Monday's open and repeating. No next one |
| Reopens this Monday's | Ticks off next Monday's, which makes the one after | This Monday's open, once only. Next Monday's done. The one after open and repeating |
| Reopens this Monday's | Writes a note in next Monday's | This Monday's open, once only. Next Monday's open and repeating, with the note |
| Reopens this Monday's and ticks it off again | Does nothing, or the same | This Monday's done, next Monday's open and repeating, there once |
| Reopens this Monday's and ticks it off again | Writes a note in next Monday's | This Monday's done, next Monday's open and repeating, with the note |
| Reopens this Monday's | Changes the date or repeat of this Monday's and ticks off next Monday's | This Monday's open, once only. Next Monday's done. The one after open and repeating |
| Reopens this Monday's, then deletes it | Writes a note in next Monday's | Next Monday's open and repeating |

One series is left each time, never two and never none, unless somebody ended it. Random runs with two devices check this, with
any number of ticks, with windows that are behind their engine and with clocks hours apart. They also check that of what each
device wrote last in a field, one is there in the end.

What stays open is rare and accepted:

- A next one with a random id, after 16 series from the same to-do, can't be found from the one before. If somebody touches it elsewhere
  while the one before is reopened here, it is deleted all the same.
- Whoever deletes this Monday's **and** next Monday's while another device unticks this one has ended the series.
- With three devices doing three different things to one series at once, a to-do can be left that doesn't repeat, or one too many.

### Copies of templates

A template gives a copy when its day has come, on every device by itself. That is nobody's edit, so two things make sure that it
is there once and never wins over a person:

- **Its id follows from the template and the day**, or from the copy before it if the rule counts
  [after completion](#after-completion), and so do the ids of what is in it.
- **What the template gave carries the oldest stamp there is**, and only fields that nobody has written are written. Whatever
  somebody did to the copy on another device counts, also if this one made its own only days later.

| Mac | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| Monday 8:00: "Water plants" comes. Ticked off at 9:00 | | |
| | Monday 20:00: "Water plants" comes there, too | One, ticked off at 9:00 |
| Tuesday 8:00: comes, and is deleted for good | | |
| | Tuesday 20:00: comes there, too | None for Tuesday |

A template that goes on to its next day by itself gets a stamp just after the one of its rule, not the time of day. So
of two devices the one that is further on wins, and a rule that somebody changed wins over both:

| Mac | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| Monday: changes "every day" to "every Friday" | | |
| | Tuesday to Thursday: three more copies come by the old rule | Every Friday. The three copies stay |

#### After completion

The next day depends on when somebody finished the last copy, and two devices can do that offline on different days. Then the next
one is still the same one: **its id follows from the template and the copy before it**, not from the day. **The earlier day
counts**, for when the copy was finished and for the dates of the next one:

| Mac | iPhone (offline) | Everyone ends up with |
| --- | --- | --- |
| Monday: finishes "Change the filter", every week after completion | | |
| | Wednesday: finishes the same one, and writes a note into the next one | Finished on Monday. One next one, for the Monday after, with the note |

No device has to compare days for that. The stamps settle it, as they do everything else. S is 65,536 minus the days since 1970, so
an earlier day has a greater one, and all of it is about a millisecond:

- Finishing such a copy, or putting it in the Trash, is stamped S ticks after what the fields for it had. So reopening it later
  counts as usual, and so does finishing it again.
- What the template gave the next copy is stamped 1 + S. Any edit still wins over it.
- The next day of the template is stamped S ticks after its rule.

`follows` names the copy before. If that was deleted for good, the book names the nearest one before it that is still there, and
sync keeps the real one. If somebody reopens a copy, or takes it back out of the Trash, the next one goes again. One that somebody
has worked on stays, as an ordinary to-do.

**There are two links to the one before, and they say different things.** 39 *follows* links a copy of a template to the copy that had
to be finished first, for to-dos and projects. 40 *previous* is for a to-do that repeats by itself, as in 0.3.0, and links it to the one whose
`next` it is. Each has its own way to make the next one and its id. **One completion never runs both:** a copy of a template makes no
`next`, and a to-do without a template gets no copy. A to-do that becomes the first copy of a template may keep the *previous* it has,
and the next copy then *follows* it and has no *previous*.

If one device changes the rule while another still goes by the old one, both can make a copy for the same day. Both stay.

### Tidying up isn't an edit

After merging, a book can have something the app doesn't allow: a to-do in a deleted list, or a repeat without a due date. Each
device tidies what it *shows*, by fixed rules: orphans show in the Inbox, subtasks of a deleted to-do are hidden. The original
stays in the sync file. This must never be sent as a change, or two devices could correct each other forever.

The list for to-dos without a project is one of these cases. Two devices can each make one offline, and there may be only one
outside all areas and one in each. All devices show the same one, with the to-dos of both. If there is one whose id follows from
its folder (`member_id` of the folder with the name `loose`), as newer devices make them, it is that one. Otherwise it is the
first by position and then by id. The others stay in the sync file, and nobody sends anything. Only the device that made one with a
random id gives it the right one when a newer Zonu opens it, and deletes the old one. The to-dos in it aren't written again, as that
would win over a move that is still on its way: everybody shows what is in the old one in the new one. One that has something
of its own, like a note, shows as a project.

In the same way, a to-do with a start that is in the Inbox shows without a project. So a start chosen in the Inbox only sends the
start, and not that it goes there. Whoever then clears the start also sends the place where they saw it, as it doesn't go back. That
is what the app does along with a choice.

### What the app does along with a choice

Some choices change more than what was chosen. What comes along is nobody's choice, so **it never wins over one**. If somebody's has
arrived that the window doesn't show yet, nothing is written. Otherwise it is stamped right behind the value that it takes the place
of: with the same time and the last possible node. So it wins over what this device knew, and loses to everything that somebody chose
elsewhere since, also if that arrives only later. Where there was nothing, it is a [copy](#merging). It comes out as if the window had
shown everything:

| Arrived, but not in the window yet | Chosen in the window | Everyone ends up with |
| --- | --- | --- |
| Moved from the Inbox to "Home", also if that arrives only later | Someday, Anytime, Today or a day, which also takes it out of the Inbox | In "Home", with that start |
| The same | The same, and undone at once | In "Home", without a start |
| The same | Moved to "Work" | In "Work": that is a choice of its own |
| The same | Deleted | In the Trash, and putting it back leads to "Home" |
| The same | Completed, tagged | In "Home", completed or tagged |
| Moved out of an area, a to-do or a project, also if that arrives only later | Deletes that area, which puts what is left outside | Where it was moved to |
| The same, a finished to-do out of a project | Deletes the area of that project, which takes the finished ones out | Where it was moved to |
| Put under another heading | Deletes the heading it was under | Under the other one |
| Given a date | Gives it a repeat, which starts one without a date today | Repeats from that date |
| The same | Types or picks a date as well as a repeat, "every Friday" or today | Repeats from the date typed or picked last |
| Given the start Someday | Moved out of its project, which gives one without a start Anytime | Someday |
| Reminder moved from 10:00 to 11:00 | Another start day, which takes the reminder along | That day at 11:00 |
| Another start day | Reminder moved from 10:00 to 11:00 | That day at 11:00 |
| Moved to "Work", and then to "Home" in a change that is still on its way | Moved to "Work" as well, after that | In "Work". The same goes for a title, note, star, heading, start, due date and reminder |

Two choices can't be told apart afterwards: Anytime in the Inbox and a move to No Project. Then it stays in the project.

The date that a repeat brought along becomes a choice when somebody picks that day, as long as sync hasn't looked since. After that,
picking the date that is there already changes nothing, as with any field.

Right after Zonu starts, a value in the book that is the same as one that had arrived counts as that one and not as a new choice. A
crash between the two files looks just like that. What completing and reopening change along in a series is never a choice either.

The next one of a repeating to-do is a copy of what the window showed. A title or list that has arrived but wasn't in the window yet
counts for the completed one only, just as if that device had been offline.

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
- it has skipped no record of an unknown kind that no inspected snapshot covers,
- and the server hasn't [refused](#what-follows-what) one of its records with 422. A snapshot would have those edits in it.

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

A loose list has a number like any other. Only its ID follows from its folder. If 0.3.0 drops `loose`, the list in the file becomes a
project with an ID of its own, and the loose list stays what it is on the other devices.

### Two files and a crash

The book and what the engine knows about it are two files, and the Mac can stop between any two steps. So every change to the
book, a person's own edit as well as one from another device, is planned as a whole first:

| Step | If it stops right after |
| --- | --- |
| 1. The *journal* is written beside the sync file, as `zonu-sync.next`. It is the whole sync file as it will be: shadow, cursor, stamps, local numbers and the sealed changes to send. Its seal is the hash of the exact bytes about to be written | `zonu.json` is still the old one |
| 2. `zonu.json` is saved | `zonu.json` is the new one |
| 3. The journal is renamed to `zonu-sync.bin`, in one step | Done |

**The order on the disk counts, not the order of the calls.** If step 3 survived a power cut and step 2 didn't, a to-do that had
arrived would look deleted and would be deleted everywhere. So there is a barrier between the steps: nothing written after it can
reach the drive before what was written ahead of it. The engine doesn't wait until the drive has it all, which would take several
times as long. A power cut can therefore cost the last moments, as in Zonu without sync, but never something from the middle.
What is left is always one of the three cases below.

**An edit that the server has comes back.** If the last moments are gone, the device may have sent an edit that it no longer knows.
The next pull brings it. If its stamp is greater than any the device remembers giving out, the device takes a new node id, by
[the rule for copies](#merging).

**An edit goes out before it is saved here.** Saving a book of 10,000 to-dos takes longer than everything else together, and the
other devices needn't wait for it. The worker sends first and saves right after, normally within a few milliseconds. If Zonu
crashes in between, there are two ways it can go. If the edit reached the server, the next pull brings it back. If it didn't, it is
gone, as without sync when the Mac stops before the file is written. This is only allowed where the file on the disk is the one
that sync wrote last. Then what is known about an edit can't be lost without the edit itself.

What came from other devices is on the server, so it is saved once nothing more has come for 250 ms, after two seconds at the latest.

**Sometimes the order isn't enough, and the engine waits for the drive.** That is where the book on the disk is older than what the
engine knows about it. After a power cut the book would still have the edits, but their ids and stamps would be gone. They would
count as new once more: a new to-do would be there twice, and an old title would beat a later one from another device. There are
five such cases:

- somebody chose [Send these changes](#not-deleting-everything-by-mistake),
- somebody chose Join as a new device,
- sync is switched on for a book that was there before,
- a device joins with a copy of a book that syncs already,
- the app saved the book by itself before the engine looked at it, while sync was on.

There the book, the sync file and their folder are flushed before the first request that carries anything, be it a change or a
snapshot. The engine knows such a book because it isn't the file it wrote last. It also does this once after every start, before the first such request.

**What a power cut can cost.** A crash of Zonu costs nothing that was saved. If the power fails, the drive may not have the last
saves yet, though never a part of one without what came before. The engine therefore also flushes everything to the drive within
60 seconds after a save, and when Zonu quits. Without sync Zonu doesn't do that. The choices, for Leonard:

| Way | A power cut costs at most | Price |
| --- | --- | --- |
| **Barrier at every save, a flush within 60 s and on quitting (built, recommended)** | The edits of the last minute that didn't reach the server. Online that is practically none | None that anybody notices |
| A flush at every save | The edit that is being saved | The drive has to finish each time. The window doesn't wait for it, but news from other devices can |
| Only the barrier, as in stage 1 | What the drive hadn't written yet, for however long it takes | None |

Recommended because an online edit is on the server within milliseconds, and offline a minute is little. If that is still too much,
the time can be shortened with one constant (`FLUSH` in `sync/worker.blood`).

A start that finds a journal comes to it before any comparison. It looks at the file as a whole, not at single fields:

| `zonu.json` is | Then |
| --- | --- |
| The file **after** | Step 3 is done now |
| The file **before** | Nothing was written. The journal is dropped, and the changes are pulled again from the old cursor |
| **A third one** | Somebody changed it outside Zonu in between. Nothing is applied and nothing is sent. The [question](#not-deleting-everything-by-mistake) comes, as for any change from outside |

With a third file, what had arrived with the journal is dropped. **Send these changes** compares the file with the *old* shadow, the
one from before the journal. The pull from the old cursor then brings the changes from other devices again, and they merge by the
usual rules. The journal's local numbers are kept as hints: what stands under one of them, with the same kind and the same
`created`, is what had arrived. What somebody had typed here before the crash and nobody else has yet is taken from the journal and
sent with its old stamp. So a later edit from another device still wins.

**What had just arrived isn't an edit.** Before anything gets a stamp, every field whose value in the file is the one the journal
intended to write is left out of the differences. Otherwise an arrived title would get a new stamp here and beat a newer one that
another device has written since.

**The limit:** the engine can't tell "never written" from "written, then undone outside". What somebody set back in exactly that
window isn't seen as an edit, and the value from the other device wins at the next pull:

- a star that had just arrived and was taken away again is back,
- a to-do that had just arrived and was deleted again comes back once,
- the same goes for a whole file restored to its exact old bytes.

The person has to make that change again. The question after a third file therefore adds one line ([wording](#wording)).

### What stays on the device

| Not synced | Why |
| --- | --- |
| `prefs`: wallpaper, sounds, Dock icon and its number, which smart lists show, hidden sidebar | A matter of the device |
| Whether a folder is open | Opening one on the phone shouldn't open it on the Mac |
| To-do, list `reminded` | Each device rings by itself. One that receives a reminder already past stays quiet, as today |
| `made` | It contains local numbers. Each device [sets it for itself](#repeating-to-dos) |
| `starter` | The mark of an example. It only matters before the first upload |
| `first` of a tag | The mark of a tag from a fresh Zonu. Its id comes from it |
| `deletion` in the Trash | For undo on this device |
| `logged` | The last finish that went to the Logbook. Each finish [says for itself](#the-logbook) whether it is there |
| `given` | Whether the app chose the date of a repeat. Sync only needs it to write that date |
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
| The examples of a fresh install | Go before anything is sent, if the number already has a book. Each has a mark that only Zonu gives (`starter`), never what it says. So a "Bread" that somebody typed stays, whatever its number or date. One that somebody ticked off, moved, renamed or added to is theirs and stays. So do all in a book from before there were marks. Whoever starts a new book keeps the examples, and they sync like any to-do |
| Settings, calendars and the marks Zonu sets by itself | [One rule for all](#what-is-no-content): what the others have counts. Whatever somebody chooses on this Mac from then on is an edit |

Before joining, Zonu makes a backup of the book as it is.

#### What is no content

Every saved field is in one of three classes. A test fails if a new one is in none of them
([sync/settings_tests.blood](../sync/settings_tests.blood)). Another changes each field of the last two classes in one of two
copies, before they join or meanwhile, and lets a device without anything join first or last: nothing may be there twice, ring
twice or be undone.

| Class | Fields |
| --- | --- |
| **Content.** Two books that differ in it aren't copies of each other | All others: areas, lists, headings, to-dos with their subtasks, comments, files and rules, tags, templates, the Trash, places in Today |
| **Synced, and no content.** A difference never makes a copy another book | See below |
| **Stays on the device**, never sent | The [table below](#what-stays-on-the-device) |

| Synced, and no content | When a device joins |
| --- | --- |
| `reminders` and the preferences `log`, `group_today`, `badge`, `theme`, `text_size`, `week_start`, `next_steps`, `someday_shut`, `quick_today` | What the others have counts. What they have never said anything about comes from this device, except `group_today`: a fresh Zonu has an answer there that nobody chose, so then Today stays by project |
| `seen_day` | The later one counts, here and at any other time, whichever was written last |
| `calendars` and the fields of a newer Zonu in the book, preferences, Trash and templates | What either has is there, unless the others have taken it away. If both have a field with different values, the others' counts |
| `fresh` of a to-do, its dot in Today | What either has is there, unless the others have taken it away |
| `pending` of a to-do or list | In the Logbook on either means [in the Logbook everywhere](#the-logbook) |

Joining begins when sync is turned on, and the first answer may take a while. So the book as it was then is the one that is
compared with what the others have. Everything after that is an edit, also if something is changed and changed back, and also if a
to-do is opened and finished again in the same minute. Until the window has what the others have, it still shows its own, and that
alone is no edit.

That book is in the sync file (`zonu-sync.bin`) before the first request goes out. So if Zonu quits before the first answer, or
between two pages of it, the next start goes on with the same joining, and what somebody chose or ticked off meanwhile is still
an edit. Only if something else changed `zonu.json` while Zonu didn't run does joining begin anew with the book as it is then. A to-do
that was changed that way is there twice, like any that differs in two copies, and nothing is lost.

#### The Logbook

Each finish says for itself whether it still waits in its list: with `pending` it does, and without it is in the Logbook. Nothing
else counts, so it means the same on every device, whatever arrives first and whoever was offline:

- *Log Completed* takes the mark from everything that waits. Taking that back gives it again.
- What is imported or restored with its finish but without a mark is in the Logbook everywhere at once.
- `logged`, the minute of the last finish that was logged, stays on the device and is only kept for 0.4.0. One minute for the
  whole book can't tell two finishes in the same minute apart, and a device that takes *Log Completed* back while another one
  logs needs two of them.

`seen_day` is one day for the whole book and has to be. It never goes back, or every device would show a dot at what was seen
long ago. So the later day wins on merging, also against a program that writes an earlier one with a later stamp.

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
file already knows, so restoring keeps `next_id` at least as high as in the book it replaces, and comparing raises it above all numbers
that sync knows.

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

**Before switching sync on**, keep an older file that somebody put back by hand from passing on edits to the wrong thing. The same goes for a
backup that is restored after a damaged file was set aside. Such a file counts on from a lower `next_id` than the sync file has. What is
made there before the engine looks gets numbers that already mean something else. A list, area, heading or tag is then taken for the one
that had the number, and so is a to-do of the same minute. **Join** is safe, **Send** isn't.

Reproduce this with two devices from `sync/world_tests.blood`:

1. A's book has “Kept”. Keep a copy of it. Then A gets the list “Work” and the to-do “Tuesday”, and both devices sync.
2. In the copy, add the list “Home” and the to-do “New”, created in the same minute as “Tuesday”. Save it as A's `zonu.json` and restart A.
3. B adds “For work” to “Work”, writes the note “for Tuesday” on “Tuesday”, and syncs.
4. A asks. Choose **Send**, and sync both twice. Now “New” has the note “for Tuesday”, and “For work” is in “Home”. Instead, “New” must have
   no note and “For work” must not be in “Home”. It may stay in “Work” or go to the Inbox, and something may be there twice.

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

The first three are part of the format. The others are **trial defaults shared by both servers**, not choices for a public one:

| Limit | Value |
| --- | --- |
| Envelope | 262,144 bytes |
| Request, and answer of `POST /v1/sync` | At most 256 records and at most 1,048,576 bytes, each of the two. An answer always has at least one record if there is one to send, meaning after `C` and not from this very push |
| Snapshot | 4,096 parts |
| Storage per book (trial) | 64 MiB, and as much again for parts not yet committed. A receipt counts 56 bytes: id, seq and hash |
| Requests per book (trial) | 200 at once, 100 more per second |
| Requests per IP address (trial) | 400 at once, 200 more per second |
| First writes per address, including a first snapshot part (Function trial) | 5 at once, 1 more per minute. The first write is checked again under lock after admission |
| Deletions per address (Function trial) | A separate 5 at once, 1 more per minute, even for books that never existed |
| Open event streams (Function trial) | 8 per book and 32 per address. Release on close, renew every 30 seconds and expire after 45 seconds without renewal |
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

### What Vercel offers

Read on 31 December 2026:

| Question | Answer | Page |
| --- | --- | --- |
| Streaming and Server-Sent Events | Yes. Vercel suggests SSE for updates in one direction | [WebSockets, table of use cases](https://vercel.com/docs/functions/websockets) |
| WebSockets | Yes, on all plans. Generally available since 20 October 2026 | [Changelog](https://vercel.com/changelog/websocket-support-is-now-generally-available) |
| How long a connection lasts | Hobby 300 s. Pro 300 s by default and up to 800 s; 1,800 s in beta. The same for both kinds | [Limits](https://vercel.com/docs/functions/limitations#max-duration) |
| What it costs while idle | Memory for as long as the instance has any open request. CPU only while code runs | [WebSockets, pricing](https://vercel.com/docs/functions/websockets#limits-and-pricing) |
| Many connections on one instance | Yes, they share its memory. No number is published. All share 1,024 file descriptors | [Fluid compute](https://vercel.com/docs/fluid-compute#optimized-concurrency), [limits](https://vercel.com/docs/functions/limitations#file-descriptors) |
| Reaching other instances | Not built in. Two devices can be on different instances, so [Redis has to tell them](#between-instances) | [WebSockets, state](https://vercel.com/docs/functions/websockets#manage-persistent-state) |

### Recommendation: Server-Sent Events

| | SSE | WebSocket | Asking regularly |
| --- | --- | --- | --- |
| Direction | Server to device, which is all we need | Both | |
| Cost and time limits on Vercel | The same | The same | Per request |
| Server code | Plain Node | Needs a package such as `ws`: Node has no WebSocket server built in | Plain Node |
| Token in a browser | `fetch` with a header and a stream | Can't set a header | `fetch` |
| Networks that get in the way | It is a normal answer | Some block the upgrade | Always works |

A WebSocket would pay off if edits themselves went through it. They don't need to: the push takes its own quick request.

- **The server ends the stream itself after about 780 seconds**, before Vercel cuts it off at 800. That needs Pro, Fluid compute
  and a maximum duration set to 800 seconds.
- **Stay connected while Zonu runs**, even with the window closed. Reconnect and pull as soon as the Mac wakes up
  or the network returns.
- **Fallback:** if opening the stream fails three times in a row, pull every 60 seconds. Try the stream again every
  10 minutes and whenever the network changes.
- `EventSource` in a browser can't send the token. The web client should read the stream with `fetch`.

### So that a healthy stream isn't a deaf one

A stream can be open and still miss something: a change that arrives while it is being opened, or a message lost between two
servers. Four rules together prevent that:

| Rule | What it catches |
| --- | --- |
| The server first subscribes and only then reads the head | A change between the two |
| The device pulls once after every connect and reconnect | Everything missed while it was away |
| The device pulls every 15 minutes while connected | A message that got lost. This is the longest delay if everything else looks fine |
| Heartbeat every 15 seconds. After 30 seconds of silence the device reconnects | A dead connection |

### Between instances

Two devices of one book can be on different instances. So once a push is committed, the function publishes a tiny wake-up on Redis:
the book and its new head. Each instance that holds streams listens and passes it on. Redis delivers a message [at most
once](https://redis.io/docs/latest/develop/pubsub/), so the rules above have to catch a lost one.

The Function shares one [REST subscription](https://upstash.com/docs/redis/features/restapi#subscribe-&-publish-commands)
to `zonu-v1` between all its listeners. It waits for the subscription acknowledgement before asking Postgres for the head.
Each message carries only `B` and the head, or a deletion hint. The Function forwards only matching heads, in increasing order.
Deletion or a broken subscription closes the affected device streams. Closing the last stream closes the subscription.
Node's `fetch` ends a response after 300 seconds without a byte, so every instance that listens publishes a `ping` every two minutes.

Before reserving a place, the Function registers a promise with [Vercel's
`waitUntil`](https://vercel.com/docs/functions/functions-api-reference#cancel-requests) through the
[request context](https://github.com/vercel/vercel/blob/main/packages/functions/src/get-context.ts). Even if the device
disconnects during setup, that promise waits for the release attempt. Redis checks both places together on its own clock.
A failed renewal closes the stream. A late renewal cannot bring a released or expired place back.

This worked across simulated instances. Confirm it with Upstash before launch as the [command
page](https://upstash.com/docs/redis/commands/pub-sub/subscribe) and the REST page disagree. A failed publish does not
change the result of a committed write. A failed limit check stops the request with 503.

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
| Someone who mistypes a number | An empty book, if the check fits by chance | Another person's book: the chance is about that of guessing a key |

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
- A separate, tighter limit for *new* books per address, and for deleting. Pulling never creates a book. A push or the first part of a snapshot can.
- What Vercel's firewall refuses isn't billed as a [CDN request or
  traffic](https://vercel.com/docs/vercel-firewall/vercel-waf/usage-and-pricing).
- Books that no device has asked for in 12 months are deleted, like any other deletion: the number is used up. The to-dos are
  still on the devices.
- **A limit for the monthly loss. Proposal for the start: $300 for everything.** Of that, $200 is a [spending
  budget](https://vercel.com/docs/spend-management) for this project alone, with pausing switched on, so that the website stays
  up. The rest is a [spending limit](https://neon.com/docs/introduction/spending-limits) at Neon and a [monthly
  budget](https://upstash.com/docs/redis/overall/billing) at Upstash, because Vercel's doesn't cover the Marketplace. Vercel's pause can come
  several minutes late, Neon's one to two hours.
- **New numbers close first.** At half of the budget the server takes no new books, and everyone who already syncs goes on. The Function can refuse first writes with 503. Automating that switch is still open.

**What people see when the service is paused.** Vercel answers 503 for a paused project. For the devices that is like having no
network: everything keeps working, changes are kept, and they try again with longer waits. The app shows "Sync is taking a break"
after an hour without an answer ([wording](#wording)). Nobody loses a to-do. The project has to be switched on again by hand, and
then all devices catch up by themselves.

### Out of scope

A device controlled by malware, someone forcing the number out of a person, hiding *that* somebody uses Zonu, and quantum
computers (the symmetric parts hold up; wrapped keys would need another look). In the web client the server also delivers the
code, so one has to trust it more than with the app. That has to be said there.

## Pairing and the warning

The page in the settings is built, but with [`ON`](../sync/flag.blood) off nobody sees it. `view/sync_steps.blood` has the
steps, `view/sync_pane.blood` draws them and `core/sync_words.blood` has the words.

1. **Settings → Sync → Turn on sync.** Two ways: *This is my first device* and *I already have a number*.
2. **First device:** the warning, then the number with a code to scan. **Continue** works once the number has been saved or
   printed, or the box is ticked. Copying isn't enough, as the clipboard is emptied. What was done to keep a number counts for
   that number only, and only until its page is left. Only after Continue does anything leave the Mac.
3. **Another device:** scan the code inside Zonu, choose a picture or PDF of it, or type or paste the 28 characters. They are
   put into groups of four, and Zonu names what is wrong: how many are missing, which character can't be, or that the check
   fails. If there is nothing under the number, Zonu says so and creates nothing.
4. Zonu shows how many to-dos there are on each side and joins only after **Join**. It asks even if one side is empty, and
   then says that all to-dos of this Mac are uploaded under the number, or that all of the others come here. If the counts
   change meanwhile, the click doesn't count. Untouched examples don't count either.

Closing the settings, going to another page of them or restoring a backup ends all of this: the number, the counts and the
question are gone, and a late answer is ignored. If a backup is restored, whatever somebody agreed to for the to-dos before it
no longer counts either, even if the order is already waiting.

**What can't be taken back is asked about first,** on a page of its own that says what will happen: joining, sending changes
from outside Zonu or getting everything back, leaving out something damaged, keeping only this Mac's copy, turning off,
deleting, and a new number. The question closes when it is no longer about what is the matter. The button that agrees is
right beside **Cancel** or **Back**, where no page before it has another button. And when news changes what can be clicked,
clicks and Return don't count until a double click would be over. So neither a double click nor a key that is held down
agrees to anything.

**Nobody waits for ever.** After five seconds the page says that this takes longer than usual, and somebody can stop waiting.
That takes nothing back, and the page names what may still finish. While the number may still change or go away, the page
sends no more orders, even to show the number. A question about "this number" also closes when this Mac has another one.

The code holds only the 28 characters, in capitals and without spaces, and no web address, so that a camera app can't send
the number to a website or into its history. They fit into 25 × 25 squares with error correction level Q, which stands a
quarter of them being unreadable. The camera goes on only after **Scan**, and off as soon as a number is read. It runs only
while its step is on the screen: not once the step, the tab or the settings are left, and not while Zonu is hidden. This is
found out anew in each turn, before any dialog opens. The library also stops it by itself when Zonu is hidden or quits, the
window closes, the Mac goes to sleep or another user takes over. If another app or the system takes the camera away, scanning
stops too. It only starts again when somebody wants it to. Its picture is never kept.

The number is hidden in the settings until asked for. A copied number stays on this Mac, asks clipboard managers not to keep
it, and is cleared after a minute if it is still there. Nothing is copied out of the field a number is typed into. That field
is an ordinary one and shows what is typed, also to VoiceOver and other apps with access to the screen: somebody has to see
or hear 28 characters to check them, and dots would make that harder.

**Save** writes a text file with the number, the date and what it is for, readable only for this user and on the drive before
it counts as saved. It is always a new file that takes the place of an older one. So it never has the permissions of that one
and never follows a link. A folder can also give others access to every file in it, whatever the mode of the file (an access
control list). macOS is told not to hand that on when the file is made, so there is no moment in which others could open it.
Zonu still looks before anything is written. If others could read it, nothing is saved, and the page says so. This includes
drives with “Ignore ownership” turned on, where macOS treats each user as the owner. **Print** puts the number and the code
on one page.

**Leaving** has two buttons, each with a question before it. *Turn off on this device* forgets the number and the sync file
and keeps the to-dos. *Delete from the server* also removes the book there, for good: the number can't be used again. The
other devices then stop syncing and keep their to-dos.

**After a change that was refused** (422) nothing is lost or given up by itself. There are four ways: try again, keep this
Mac's copy (a backup, then sync goes off here), a new number, or leave. Trying again promises nothing: the page says that the
server may refuse again, and if it does, the same ways are there as before.

### What the page needs from the runner

The page never waits and never calls the engine, the Keychain or the server. [`sync/seam.blood`](../sync/seam.blood) has
everything that goes between it and the thread that syncs. Nothing calls it yet. With sync on, the app has to:

1. Load the library (`is_loaded`), then set `App.sync = zonu.sync_pane.open()`. Without that there is no tab and no order.
2. After each turn of the window, call `Desk.turn(app, now)` of [`sync/desk.blood`](../sync/desk.blood), and `Desk.show(app,
   window, first)` for the settings window while it is open. If either gives true, draw that window anew. `Desk.due(app)`
   says when the next turn has to be at the latest, even if nothing happens: for clicks to count again, for waiting that gets
   long, and for the clipboard. While the page has a camera, the library wakes the window itself. Call `Desk.close()` before
   quitting. The desk needs `Pairing`, `Apple`, the disk and the dialogs, and never the Keychain.
3. After each turn, take all of `App.sync.orders` in their order, empty it, and hand them to **another thread**. Each call of
   `Keychain` can wait for a dialog of macOS, so it must never run on the thread that draws.
4. Give each `News` that comes back to `App.sync_hear(Word { turn, no, news })` on the thread of the window.

**Every order has a turn, and every order needs an answer with the same turn.** What is said without having been asked, as
most of `Step` is, gets the turn of the last order that was carried out before it, or 0. Only the news in the table end an
order, and the page takes nothing else for an answer. It also drops what was said of the syncing before the last `Create`,
`Join`, `Retry` or `Decide`. An answer that comes after somebody stopped waiting still counts.

**Everything that is said has a number, `no`,** one more than the one before. Older news never replace newer ones, so the
runner has to count where it says things, not where they arrive. A book that was deleted stays deleted on the page, whatever
a step from before still says, until there is another number.

**`Create`, `Join` and `Decide` say for which `book` they were given.** `Pane.book` goes up with each backup that is
restored. What still waits in `App.sync.orders` is dropped by itself then. For what is already taken, the runner compares the
two on the thread of the window, right before the first step.

| Order | What to do | News that end it |
| --- | --- | --- |
| (at the start) | Read the Keychain | `Off`, `Running`, `Step` or `Locked` |
| `Create` | If `book` is another one by now, don't. Put the number into the Keychain, only then begin with an empty book on the server. An old number stays until the new one is kept | `Running` or `Step`, or `Unkept` if it wasn't kept or not begun |
| `Look` | Ask what is under the number. Keep and write nothing. No book is one whose epoch is all zeros | `Nothing`, `Found` or `Unasked` |
| `Join` | Put the number into the Keychain, then join. If `book` is another one by now, don't, as somebody agreed for the one before | `Running`, `Step` or `Unkept` |
| `Recall` | Read the Keychain | `Recalled` |
| `Retry` | Whatever helps with what is the matter, see below | `Step`, `Running`, `Off` or `Locked` |
| `Decide` | Pass the `Choice` to the engine, but only if it is still about the `Problem` and the `book` in the order | `Step`, of the new problem if it is another |
| `Leave` | If `number` is another one by now, don't. Stop, delete the sync file, then the number | `Left` or `Unleft` |
| `Erase` | If `number` is another one by now, don't. Delete the book on the server, then as `Leave` | `Left` or `Unleft` |
| `Keep` | If `number` is another one by now, don't. Write a backup of the to-dos, then as `Leave` | `Left` or `Unleft` |

After every step of the engine, `Step` says how things stand, and when the answer came, in local seconds. From that the page
tells when it goes on after a 429. `status_of` turns each step into one status on the page. Where that says that Zonu tries
again by itself, `is_passing` is true, and the runner has to.

**`Leave`, `Erase` and `Keep` say for which `number` they were given.** `Pane.number` goes up when this Mac gets another
number or has none any more. The runner compares it in the same way, after the page has heard everything from before.

**`Create`, `Join`, `Leave`, `Erase` and `Keep` always have to end.** Nothing else can be done here until then, so the runner
has to give up at some point and say `Unkept` or `Unleft`. `Step.On` only says that the engine is still at it. It ends
neither a `Retry` nor a `Decide`, so another step has to follow.

What **Try again** means, and so `Retry`:

| What is the matter | What to do |
| --- | --- |
| The Keychain didn't answer | Read it again: `Off`, `Running` or `Locked` |
| No connection, no answer, an answer that isn't from our server, or another fault | Ask the server now instead of later (`Note.Woke`) |
| The clock is wrong, or the disk made trouble | The same: a step now |
| A change was refused (422) | Send the same changes again (`Choice.Retry`). Refused once more is an answer too, and the same ways are there again |
| An answer takes too long | Whatever of these it was |

**Still to be connected,** once the page and the engine's worker (PR #87) are both in. "The engine beside the window" there has
the other side:

- `Note.Woke` and `Choice.Retry` come with it. An order becomes a `Note`, and its `about` is compared by the worker, which
  says again what is the matter if it is something else (`News.Stands`).
- `zonu.sync.Problem` replaces the one in `seam.blood`, and `zonu.sync.examples` the stand-in there, which counts none.
- Two of its news have no words on the page yet: `News.TooLong` for notes that are too long, and `News.Saves` for whether
  saving works.
- While the worker runs, it saves the book. The app must not write `zonu.json` itself then.
- Not joining after a backup was restored, and saying `Unkept`, is up to what connects the two. So is deleting the book on
  the server for `Erase` (`Engine.farewell()`).

Before the first build with sync, the app also needs the library in its bundle and, with Apple's hardened runtime, the
entitlement `com.apple.security.device.camera`. `releases/archive.sh` and the release checks refuse an app with entitlements
so far.

### Wording

A proposal. What the page of sync says is in `core/sync_words.blood`, and the main texts are repeated here. The rest isn't built yet:

| Where | English | German |
| --- | --- | --- |
| Name | Sync number | Sync-Nummer |
| Warning, title | This number is your only key | Diese Nummer ist dein einziger Schlüssel |
| Warning, text | Nobody, not even us, can recover this number. If you lose it and all your devices, your synced to-dos are gone. | Niemand kann diese Nummer wiederherstellen, auch wir nicht. Verlierst du sie und alle deine Geräte, sind deine synchronisierten To-dos weg. |
| Warning, what stays | What you delete disappears from your devices, but stays encrypted on the server until you delete everything there. If no device syncs for 12 months, we delete it all, and the number can't be used again. | Was du löschst, verschwindet von deinen Geräten, bleibt aber verschlüsselt auf dem Server, bis du dort alles löschst. Synchronisiert 12 Monate lang kein Gerät, löschen wir alles, und die Nummer lässt sich nicht mehr verwenden. |
| Warning, second text | Anyone who has it can read and change all your to-dos, and read the ones you deleted. Keep it like a house key. | Wer sie hat, kann alle deine To-dos lesen und ändern, und auch die gelöschten lesen. Pass auf sie auf wie auf einen Hausschlüssel. |
| Tick box | I’ve written the number down | Ich habe die Nummer aufgeschrieben |
| Buttons | Save… · Print… · Copy | Sichern … · Drucken … · Kopieren |
| Nothing found | Nothing under this number yet. Check the number, or start on your first device. Nothing was made or changed. | Unter dieser Nummer ist noch nichts. Prüfe die Nummer, oder fang auf deinem ersten Gerät an. Es wurde nichts angelegt oder geändert. |
| Typing mistake | One character is wrong or two are swapped. Compare it with your number once more. | Ein Zeichen ist falsch oder zwei sind vertauscht. Vergleiche es nochmals mit deiner Nummer. |
| Joining | This Mac has 42 to-dos, the other devices have 120. Zonu keeps them all. | Auf diesem Mac sind 42 To-dos, auf den anderen Geräten 120. Zonu behält alle. |
| Joining, what is there twice | To-dos that are exactly the same on both sides become one. Others that only look alike stay separate. | To-dos, die auf beiden Seiten genau gleich sind, werden zu einem. Andere, die nur ähnlich sind, bleiben getrennt. |
| Joining, nothing there yet | There are no to-dos under this number yet. This Mac has 42 to-dos. If you join, they are encrypted and uploaded under this number, and every device that has it gets them. | Unter dieser Nummer sind noch keine To-dos. Auf diesem Mac: 42 To-dos. Wenn du verbindest, werden sie verschlüsselt unter dieser Nummer hochgeladen, und jedes Gerät mit ihr bekommt sie. |
| Change refused | Since then nothing is sent from this Mac. You can try again, but the server may refuse it again. Nothing is lost either way: your changes stay here, whatever you choose. | Seither wird von diesem Mac nichts mehr gesendet. Du kannst es nochmals versuchen, doch vielleicht lehnt der Server wieder ab. So oder so geht nichts verloren: Deine Änderungen bleiben hier, was immer du wählst. |
| Restore | This changes your other devices too. What they add later still arrives. | Das ändert auch deine anderen Geräte. Was dort noch dazukommt, trifft trotzdem ein. |
| Changed while Zonu wasn't looking | Your to-dos were changed outside of Zonu: 3 new, 1 changed, 42 deleted. Should your other devices get that too? | Deine To-dos wurden ausserhalb von Zonu geändert: 3 neu, 1 geändert, 42 gelöscht. Sollen deine anderen Geräte das übernehmen? |
| The two buttons | Send these changes… · Get everything back… | Änderungen senden … · Alles zurückholen … |
| The question before sending | 3 new, 1 changed and 42 deleted here: your other devices get all of that. What was deleted disappears there too, and sync can’t bring it back. | 3 neu, 1 geändert und 42 gelöscht: Deine anderen Geräte übernehmen das alles. Was hier gelöscht wurde, verschwindet auch dort, und Sync kann es nicht zurückholen. |
| The question before getting back | Nothing on this Mac is deleted. What your other devices still have comes back, also what was deleted here. Some to-dos may be there twice afterwards. | Auf diesem Mac wird nichts gelöscht. Was deine anderen Geräte noch haben, kommt zurück, auch was hier gelöscht wurde. Einzelne To-dos sind danach vielleicht doppelt da. |
| A long wait | This is taking longer than usual. Even if you don’t wait, it may still be completed. | Das dauert länger als sonst. Auch wenn du nicht wartest, kann es noch zu Ende gehen. |
| No longer waiting | Turning off on this Mac may still finish. You can go on here once Zonu knows. | Das Ausschalten auf diesem Mac läuft vielleicht noch. Hier geht es weiter, sobald Zonu mehr weiss. |
| The same, after a crash | Changes from your other devices were just arriving. Please check afterwards whether everything is as you left it. | Gerade kamen Änderungen von deinen anderen Geräten an. Schau danach bitte nach, ob alles so ist, wie du es gelassen hast. |
| Lost sync file | Zonu has to compare this Mac with your other devices again. Some to-dos may be there twice, and deleted ones may come back. | Zonu muss diesen Mac neu mit deinen anderen Geräten abgleichen. Einzelne To-dos können doppelt da sein, gelöschte können zurückkommen. |
| Book full | Syncing isn't complete: there is no room left, and changes are still waiting. Deleting to-dos doesn't help, starting over with a new number does. | Die Synchronisierung ist nicht vollständig: Der Platz ist voll, und Änderungen warten noch. To-dos zu löschen hilft nicht, ein Neuanfang mit neuer Nummer schon. |
| Service paused | Sync is taking a break. Your to-dos are safe on this Mac, and changes are sent later. | Die Synchronisierung macht Pause. Deine To-dos sind sicher auf diesem Mac, Änderungen werden später gesendet. |
| A note that is too long | This note is too long to sync. It stays on this Mac. | Diese Notiz ist zu lang zum Synchronisieren. Sie bleibt auf diesem Mac. |
| Turn off | Turn off on this device. Your to-dos stay here. Your other devices go on syncing. | Auf diesem Gerät ausschalten. Deine To-dos bleiben hier. Andere Geräte machen weiter. |
| Delete | Delete from the server. Ends sync on all your devices. They keep their to-dos. | Vom Server löschen. Beendet Sync auf all deinen Geräten. Die To-dos bleiben dort. |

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
| Comparing a book of 10,000 with its shadow | 8 ms | Engine alone, one edit in it, off the main thread |
| Merging a state of 10,000 to-dos | 50 ms | Engine alone, off the main thread |

By the layout, one small edit is a 276-byte body up. The answer has 38 to 67 bytes if nothing else is new, 32 of them the epoch
and the snapshot's id. The device that receives the edit gets about 313. HTTP headers come on top.

Every number names the Mac, the system, the versions and the method, as in [benchmarks.md](benchmarks.md). Benchmarks take
seconds and don't run on GitHub.

### Measured

All of this is from 31 December 2026, on a MacBook Pro (Mac17,7) with Apple M5 Max and 128 GB, macOS 27.3 and Node 26.15.1.
Both sides and the server run on that one Mac over loopback, and the server keeps everything in memory. So **there is no real
network in any of these numbers**, and no database. There are two sets, and they time different things.

**The engine in Blood**, Mac engine to Mac engine, with CryptoKit and URLSession and the server of `sync/server`. Blood 0.0.26,
release build. `sync/test.sh trial` runs the worker trial and prints more. The larger book has 10,000 to-dos in 20 lists, with notes, subtasks
and comments: 94,003 fields. *Before* is stage 1 (commit 24875b0), *now* is the engine with its worker at 64cb54f. Both ran in turns, three
times each. These are the middle ones of the three:

| Edit until the other device shows it | Before | Now |
| --- | ---: | ---: |
| 10,000 to-dos, a moment between edits, p50 | 24.39 ms | **9.63 ms** |
| The same, p95 | 26.73 ms | **14.08 ms** |
| 10,000 to-dos, one edit straight after the other, p50 | 17.43 ms | 10.47 ms |
| The same, p95 | 18.08 ms | 11.24 ms |
| 200 to-dos, a moment between edits, p50 | 7.95 ms | 3.59 ms |
| The same, p95 | 9.54 ms | 4.30 ms |
| 200 to-dos, one edit straight after the other, p50 | 2.59 ms | 2.15 ms |
| The same, p95 | 3.21 ms | 3.40 ms |

| Also now | p50 | p95 |
| --- | ---: | ---: |
| Edit until it is on the disk where it was made, 10,000 to-dos | 18.96 ms | 23.58 ms |
| The same, 200 to-dos | 4.37 ms | 5.21 ms |
| What the window needs to pass on an edit, 10,000 to-dos | 0.72 ms | 1.00 ms |
| What the window needs to take over a book, 10,000 to-dos | 0.56 ms | 0.69 ms |

| Once each | Run 1 | Run 2 | Run 3 |
| --- | ---: | ---: | ---: |
| First download of 10,000 to-dos, 2,031,895 bytes | 27.52 ms | 26.98 ms | 28.17 ms |
| First upload of 10,000 to-dos, 2,031,780 bytes | 66.91 ms | 66.91 ms | 66.99 ms |
| Merging 10,000 to-dos | 3.48 ms | 3.19 ms | 3.40 ms |
| Comparing 10,000 to-dos with the shadow, one title changed | 1.51 ms | 1.50 ms | 1.42 ms |
| Encryption with CryptoKit | 1,070 MB/s | 1,094 MB/s | 1,105 MB/s |

- **An edit** is timed 200 times over the event stream. The 100th and 190th times in sorted order give p50 and p95.
  Each edit waits for the other device to accept the previous one. With a pause it also waits for the sender's save, then
  another 25 to 74 ms. These gaps are shorter than the receiver's 250 ms delay before saving, so several edits share a save.
  Two simulated windows run in one process. Timing starts at the title change and ends when the receiving window takes over
  the book. The trial now verifies the title and creation minute outside that interval. The numbers above included the title
  lookup. Stage 1 stopped at the merged book in the engine, and the pauses were added locally for the comparison. Neither
  trial draws a window or waits for the screen.
- **Where the time went.** The first device sends before it saves. It compares the book once per edit instead of three times. The
  second one shows the news first and saves when no more come. A whole save writes the book and the sync file, 6 MB together.
- **With other programs busy** the p95 doubles or triples, before and now. On this Mac at a load of 10 to 20 it was 23 to 33 ms for
  the large book, against 39 to 92 ms before.
- **The first download** is an empty device, from its first request to the saved book. It gets the changes, not a snapshot. The
  bytes are the bodies of all answers, for the upload those of all requests, without HTTP headers.
- **Merging** takes a decoded state into a device with nothing, in memory. Putting it into the book took another 8 ms.
- **Encryption** includes encoding the state and padding, ten times over, 34 MB in all.

The target for an edit is p50 10 ms and p95 30 ms. With 10,000 to-dos the p50 is right at it: 8.30, 9.63 and 10.34 ms in the three
runs. The p95 is met, and 200 to-dos are well within both. The first sync is within its 1 s and 5 MB, and merging, comparing and
encryption are within theirs. What is left grows with the book: comparing it, copying it, putting news into it. A next step would be
for the window to say which to-do changed.

**The JavaScript reference client**, client to client, with revision 5 of the format at 04d02d3, one run. Both clients share one
Node process and its connections, the server is a second process, over HTTP/1.1. They keep everything in memory and write
nothing to a disk, so these times can't be compared with those of the engine. `node sync/bench/run.mjs` repeats it.

| What | Result | How |
| --- | --- | --- |
| Edit until the other device has it | p50 0.58 ms, p95 0.86 ms | 100 edits, over a warm event stream, through pull and merge |
| One small edit, there and across | 0.64 ms, 1,695 bytes | Both directions with HTTP headers. The envelope is 256 of them |
| First upload of 10,000 to-dos | 112 ms, 983,689 bytes | 12 fields each, places of five bytes |
| First download of 10,000 to-dos | 30.6 ms, 983,687 bytes | With decryption and merge |
| Encoding 10,000 to-dos | 21.2 ms | One batch in memory |
| Merging 10,000 to-dos | 8.7 ms | One batch in memory |
| Server CPU per push | 0.40 ms | Whole process, over 100 pushes, **with a nearly new book**. It grows with the receipts, see [below](#before-a-public-server) |
| Server memory at its peak | 95,200 KiB | With Node itself |
| Encryption | 1,620 MB/s | Large bodies one after the other, with padding and nonces |

![Times of the JavaScript reference client for a book of 10,000 to-dos: upload 112 ms, download 31 ms, encoding 21 ms, merging 9 ms](sync-measured.svg)

This shows that the format and the protocol are light. It says nothing about a disk, a database or a real network. The upload
sends changes. As a *snapshot* the same 10,000 to-dos are 2,878,892 bytes before padding, about 288 each, because every field
carries its stamp.

## Hosting: Vercel

Decided by Leonard on 31 December 2026: sync runs on Vercel, with Vercel's own products and its Marketplace only. **The code is ready for trials.
Nothing is deployed.** The plan is one Vercel project of its own at an address like `sync.zo.nu`, apart from the website, so that neither can
take the other down:

| Product | What it does for us |
| --- | --- |
| [Vercel Functions](https://vercel.com/docs/functions) with [Fluid compute](https://vercel.com/docs/fluid-compute), Pro plan, Frankfurt (`fra1`) | Answers every request and holds the [event streams](#in-real-time) |
| [Neon Postgres](https://vercel.com/marketplace/neon) from the Vercel Marketplace, Frankfurt (`aws-eu-central-1`) | Everything that must not be lost: changes, receipts, snapshots and their uploads, the values per book, marks of deleted books |
| [Upstash Redis](https://vercel.com/marketplace/upstash) from the Vercel Marketplace, Frankfurt (`eu-central-1`) | Only what may be lost: limits, and wake-ups between instances |

A push, a snapshot commit and a deletion are each one transaction in Neon, and count only once [several storage servers have
it](https://neon.com/docs/introduction/architecture-overview). If a wake-up gets lost, [the next pull](#so-that-a-healthy-stream-isnt-a-deaf-one)
finds the change. We talk to both by plain `fetch`, without a package: to Neon by its [HTTP SQL
endpoint](https://github.com/neondatabase/serverless/blob/main/src/http/index.ts), to Upstash by its [REST API](https://upstash.com/docs/redis/features/restapi).

- **Why not Redis alone?** It is up to $19 a month cheaper at small scale, but Upstash [copies writes to its second copy a moment
  later](https://upstash.com/docs/redis/features/consistency): if the first fails in between, a confirmed change can be lost.
- **Why not Turso?** It costs [$6](https://turso.tech/pricing), but adds [up to 50 ms to a commit](https://docs.turso.tech/cloud/durability)
  on that plan, and we found no way to run a whole push as one stored function.

**What "Frankfurt" means:** the region where the functions run and both databases are. It doesn't promise that all traffic, logs
and backups stay there. Vercel's network takes a request at the place nearest to the device, and Vercel, Neon and Upstash have
rules of their own for logs and backups. Those have to be read before the privacy page says anything about them.

### What it costs a month

**Estimates, never measured**, before tax, from list prices read on 31 December 2026:

| | 10 users | 100 users | 1,000 users |
| --- | ---: | ---: | ---: |
| Vercel, memory of the instances that hold streams | $22 | $22 to $36 | $46 to $365 |
| Vercel, CPU, calls, CDN and traffic | under $1 | $2 | $19 |
| Neon, awake all month | $19 | $19 | $20 to $39 |
| Upstash | $6 | $10 | $10 |
| **Together, about** | **$48** | **$53 to $67** | **$94 to $432** |

Assumed for each user: two devices, ten hours connected a day between them, 30 pushes a day, 1.2 MB after a year. A month has 30 days
and about 4,570 requests: 900 pushes, 900 pulls after a wake-up, 1,385 opened streams, as each ends after 780 seconds, and a pull
after each of those.

- **Memory:** 2 GB per instance at $0.0152 per GB and hour [in Frankfurt](https://vercel.com/docs/pricing/regional-pricing/fra1), [while any
  stream is open](https://vercel.com/docs/functions/usage-and-pricing). We count at least one instance for all 720 hours. The range comes
  from how many idle streams share one, which Vercel doesn't publish: 200 at the low end, 25 at the high end.
- **CPU, calls, CDN and traffic**, at 1,000 users: $3.07 for 10 ms of CPU per request and 0.2 ms per heartbeat, at $0.184 an hour. $2.74
  for calls at $0.60 a million. $11.88 for CDN requests at $2.60 a million. $1.26 for 6 GB, 6 MB per user, at $0.15 to the device and $0.06
  between CDN and function. This assumes the on-demand CDN. The [flat rate](https://vercel.com/docs/pricing/flat-rate-cdn) includes 1 million
  requests, enough for about 220 users, and then costs $20, about $7 more in all at 1,000 users.
- **[Pro](https://vercel.com/docs/plans/pro-plan)** costs $20 and includes $20 of usage, so it is in these sums already. If the website
  uses part of that, this much comes on top.
- **[Neon](https://neon.com/docs/introduction/plans)**, Launch plan: $0.106 for each hour of a compute unit, $0.35 per GB and month. The
  smallest size, a quarter unit, is $19.08 for 720 hours. For 1,000 users we allow up to half a unit. At 10 users, asleep for eight hours
  a night, it would be about $13. The history for restoring is left out, a matter of cents.
- **[Upstash](https://upstash.com/docs/redis/overall/billing)**, pay-as-you-go at $0.20 per 100,000 commands. Each ordinary
  request costs 5 commands including the calls inside the Lua script. Add 1 per push, 13 to acquire and release each stream
  and 8 per renewal (25 renewals in 780 seconds). That gives about 320,000 commands per user per month before retries,
  subscriptions, pings, extra deliveries and new books. At about 16 users the $10 fixed plan becomes cheaper. Check its
  bandwidth limit, the CPU cost of renewals and actual billing before launch.

Hosting is looked at again at 1,000 users.

### Portable in code

Devices only speak HTTP and Server-Sent Events to our address. `sync/server/handler.mjs` parses and bounds the requests.
The storage interface is one atomic `execute` per operation, keyed by `B = SHA-256(token)`. `local.mjs` wraps the memory
and file stores for one process. `neon.mjs` sends a parameterised SQL statement to the primary over HTTPS. Another Postgres
adapter can call the same function. Sequence numbers travel as decimal strings even past JavaScript's exact number range.

`server/001-sync.sql` takes a transaction lock for that book, even when it doesn't exist yet. Different books can proceed
independently. Indexes find a receipt by id and a page by sequence. A rejected push rolls back as a whole. Deletion
cascades to receipts, payloads and parts and leaves just the hash in `zonu.retired`. Expired staging and receipts are
reclaimed on next access. A partially uploaded snapshot can still occupy its allowance for a day.

Each PUT stores one part. Commit checks the epoch, prior snapshot and up to 4,096 part numbers, then promotes the upload
in place. A stale commit drops only its own staging. In the same transaction Postgres deletes the covered payloads
and marks just the last covered receipt with the expiry for that whole prefix. Replacing a snapshot at the same floor
leaves the deadline alone. At 64 MiB, even the smallest changes (256 bytes plus a 56-byte receipt) give at most 215,092
live payloads. The Function allows 20 seconds for this Neon request and 10 seconds for other requests. That leaves
5 seconds for the Redis limit check and 5 for transport before the Mac's 30-second timeout.

The calculations for other hosts are in the
[history of this page](https://github.com/weleo/zonu/blob/4156fdfede2195ea3f9a21db0949255997536f8d/docs/sync.md#hosting-and-cost).

### Function settings

Use `sync/` as the root of a separate project. Its `vercel.json` keeps Git deploys off, serves an empty static directory
and routes `/v1/*` to one [Node Function](https://vercel.com/docs/functions/runtimes/node-js) in Frankfurt. Use
[Node 26](https://vercel.com/docs/functions/runtimes/node-js/node-js-versions), Pro and Fluid compute. Allow 800 seconds
and request cancellation. The Function expects Vercel directly in front of it and one
[`x-vercel-forwarded-for`](https://vercel.com/docs/headers/request-headers#x-vercel-forwarded-for) address. It hashes
that address for the limits, an IPv6 one by its first 64 bits, ignores ordinary forwarded headers and refuses a missing or ambiguous address.

Run `sync/server/001-sync.sql` once as the migration owner. Give a separate runtime role only schema usage and execute on
`zonu.run(text,jsonb,jsonb,boolean)`. Keep the owner and the runtime credentials apart. Use a writable primary with the
default READ COMMITTED isolation. No read replica, Data API, JWT signing service or vendor package is needed.

| Environment variable | Function only |
| --- | --- |
| `DATABASE_URL` | Postgres connection string of the runtime role on the Neon primary, including its password. The adapter replaces the endpoint label with `api` and posts to `/sql` with `Neon-Connection-String` |
| `UPSTASH_REDIS_REST_URL` | HTTPS origin of a dedicated Upstash Redis instance |
| `UPSTASH_REDIS_REST_TOKEN` | REST token with rights for the limit scripts, publish and subscribe |
| `ZONU_CLOSE_SIGNUPS` | Optional. Set to `1` to refuse first writes with 503 while existing books keep working. Defaults to `0` |

Keep these values in the host's private environment. Never expose them to the clients, commit them or log requests.
Use separate stores for different environments.

### Local trials

Run `node --test` and `node sync/bench/hosted.mjs` at the repository root. No credentials are needed. The same server and
client suites run against the reference server and through the Function. The doubles check the HTTP requests, return
Neon's raw text rows and Upstash's REST results and split event frames. They use the local transactions in place of
Postgres and model the rate scripts in memory. **They don't execute SQL or Lua.**

The original schema and scripts also ran against local Postgres 18.4 and Redis 7.2 in review. Over 100,000 random operations
gave the same answers as the reference store. Racing first writes, publications and deletions over up to 64 connections
lost nothing and left no gaps. A push into a book with 400,000 receipts took about 1 ms.

With separate payloads and renewable leases, all 80 Blood sync tests passed locally through the Function using the same
database versions and a role that may only call `zonu.run`. Another 21,448 operations matched the reference store.
In 20 races over 48 database connections, one snapshot won each time and all concurrent edits arrived once.
Two local instances handled 32 rapid reconnects. Eight listeners kept their places past the first expiry, a ninth
was refused and all eight received the next change. Closing them released all places and subscriptions.

- In 100 edits of a star, both servers took **2 requests and 1,692 bytes per edit** on average over loopback HTTP/1.1.
  One writer pushed, one listening device received the event and pulled. Three warm sockets including the stream.
  Counts include client headers and framing both ways, exclude setup, TCP and TLS. Both clients ended with the same state.
- Per edit the Function made **2 SQL requests** (about 1,978 bytes of simulated JSON in both directions together) and
  **3 REST requests** (two limit checks and one publish, 11 commands). A first write takes an extra SQL call and
  an admission check. There is no open SQL connection per listener. A lease renewal makes one Redis request.
- 1,000 idle device streams held across four simulated instances used **4 subscriptions**, 1,000 head reads and
  3,004 Redis requests including closing before the first renewal, or 18,004 modelled commands. All leases were released. This measures
  fan-out in one Node process. It cannot tell us how Vercel packs instances.
- Trials also cover a lost response followed by 64 concurrent retries, a conflicting replay after compaction,
  a delete during admission, a wake-up during a head read, oversized and streaming bodies, a near-1 MiB push and
  paged pull, a 262,144-byte part, token rotation, spoofed addresses, full quotas and provider failures.

### Time a full snapshot

After deployment, use a **scratch sync host with its own stores** and the trial limits. From the repository root run

    node sync/bench/snapshot.mjs --scratch https://SCRATCH-SYNC-HOST

The script generates its own token and uses the public API. It makes about 5,000 requests and sends about 90 MiB.
It fills the book, checks that one more change gets 507 and uploads 4,096 parts of 8 KiB each. It times just the
commit and an identical retry over HTTP, then verifies the floor, the first receipt and the last part. It requests
deletion on exit, including on Ctrl-C. The permanent deletion mark remains. Hosted runs incur usage.

On local Postgres 18.4 the median commit of 215,092 changes fell from 1,436 ms to 100 ms over three runs of each
schema. Filling the book in batches of 256 took 3.57 seconds instead of 2.98. These are direct database timings.
The HTTP script took 100 ms for the commit and 1 ms for the retry over loopback with local Postgres and Redis.
Repeat it on the intended Neon size to measure the hosted path.

### Restore with the service stopped

1. Stop requests, drain writes and end all streams. Export all hashes in `zonu.retired` from the latest primary
   **before** restoring. Without the current deletion marks an older book could come back.
2. Restore offline. In one transaction union the saved marks into `zonu.retired` with `ON CONFLICT DO NOTHING`.
   Delete matching rows in `zonu.books` so their changes and parts go too. Delete every `zonu.uploads` row with
   non-null `expires`. Set `staged = 0` and `epoch = replace(gen_random_uuid()::text, '-', '')` on every remaining book.
3. Verify the marks, fresh epochs, snapshot parts and gapless tails before reopening. Start with fresh subscriptions.
   [Devices rejoin and repair](#the-devices-are-the-truth). Staggering those repairs is still open.

### Before a public server

- On a scratch Neon branch run the migration and `sync/server/testing/transactions.sql` with errors fatal. The trial rolls back.
  Try a restore with a newer deletion mark, check the largest SQL request and reply and [time a full snapshot](#time-a-full-snapshot).
- On Vercel, disconnect and reconnect more than eight times within 45 seconds. Check that places are returned promptly
  and an active stream still holds both places after several renewals.
- On the actual hosts check proxy headers, route rewrites, cancellation, the Redis scripts and subscription lifetime,
  cross-instance delivery, packing of idle streams, CPU and bytes charged. Measure the delay of waking Neon from
  [sleep](https://neon.com/docs/introduction/scale-to-zero) before deciding whether to keep it awake.
- Decide the public quota and inactivity policy. Install spending limits and monitoring without content, and connect
  the new-book switch to the budget. None of these trials provision or configure a service.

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

- **App:** the page in the settings is built, and [still has to be connected](#what-the-page-needs-from-the-runner). Missing are a small
  sign outside the settings when something is wrong, a word on a note that is too long, and a rule for a field that changes while
  somebody types in it.
- **Plugging in the engine**, which is built and tested but not called by the app yet: [below](#the-engine-beside-the-window).
- **A way out after a 422:** from then on the device sends nothing more, also after a restart, and only receives. The app has to say
  so. `Choice.Retry` packs what was refused into new records and sends it again, which does no harm if some of it had arrived.
  If it is refused once more, things are as before, and what is left is [a new book](#a-new-book). Edits wait on the device.
- **iPhone:** the same engine. Background time is short there, so the pull on opening counts most.
- **Web:** the JavaScript codec, a place for the number in the browser, and an honest word about trusting the page.
- **Before enabling sync**, fix [a second deletion in the same minute](#edit-against-delete) for projects and to-dos,
  [an older file put back by hand](#not-deleting-everything-by-mistake) and [more than ten changes before the first look](#repeating-to-dos).
- **Server:** [the plain module, the adapters for Neon and Redis, and the entry points](#portable-in-code), limits, spending caps, [what has to be
  tried first](#before-a-public-server), monitoring without content.
- **Text:** the README's Privacy section, the website's privacy page, [data-format.md](data-format.md). IP addresses are
  personal data under the GDPR, so the page has to name the hosts.
- **A review of the cryptography** by someone who hasn't built it.

### The engine beside the window

`run` in `sync/worker.blood` is all of sync: it compares, encrypts, merges and saves on a thread of its own, and waits for the server
on two more. The window never waits for any of them. The two talk over two channels:

| From the window (`Note`) | When |
| --- | --- |
| `Edited`, by `Ours.edited` | After every change to the book, also after undo and **Restore from Backup**. It copies the book, which takes about a millisecond with 10,000 to-dos |
| `Took`, by `Ours.took` | By itself, when the window takes over a book |
| `Chose` | Somebody answered a question (`Choice`). It names the problem it is for, with the id of the damaged record or snapshot. If there is another one by now, nothing happens but that it is said |
| `Woke` | The Mac woke up or has a network again, or somebody wants to try again now |
| `Leave` | Zonu quits or sync is switched off. The window waits for `Gone` and saves by itself again after that |

| To the window (`News`) | What to do |
| --- | --- |
| `Book` | `Ours.took`. It says whether the book is another one now |
| `Stands` | Show how things stand: a `Problem`, which is a `Step` and what it is about |
| `TooLong` | Mark the to-dos with a text that can't be sent |
| `Saves` | Say that saving fails, or works again |
| `Gone` | Both network threads have stopped. If `saved` is false, writing or flushing failed. Save the book in the window before quitting |

**No edit is ever written over.** The window counts its edits and names the count with each. The worker names, with each book it
sends, the last edit in it. If somebody has typed since, the numbers differ and the window drops that book. Its edit is on the way
then. When it arrives, the worker takes the news out of what it knows, finds the edit, and puts the news in anew. The window must
send its edits before it looks at what the worker sent, in the same turn of its loop.

What the app still has to do:

1. Start `run` on a thread, with the secret from the Keychain, the book as it was just read from the disk, and the layers `Apple`,
   `Folder`, `Remote` and `Stream`. Its `Bell` is one line that wakes the main loop, like the other
   threads of Zonu do. Each start needs new channels and a new `Ours`.
2. **Stop saving by itself** while `run` is running. Only the worker writes `zonu.json` then. If the app wrote it too, nothing would be
   lost, but the engine would have to wait for the drive before each edit.
3. Load the library, and fall back to life without sync if that fails.
4. Say what `Step` means. The worker tries again by itself, waits longer each time and does what the server asks. It never answers a
   question for somebody.

### Decisions for Leonard

Leonard made the decisions marked **DECIDED** on 31 December 2026. For every **OPEN** row no decision has been made.
The last column then gives only a recommendation.

| | State | Question | Decision or recommendation |
| --- | --- | --- | --- |
| 1 | **DECIDED** | Sync number | 28 characters in Crockford-style base32 (no I, L, O, U, input case-insensitive, I/L read as 1 and O as 0), shown in groups of four. Replaces the 40-digit Damm format. 128 random bits plus a check. |
| 2 | **OPEN** | When should a device stay connected? | While Zonu runs, even with the window closed, on our own event stream |
| 3 | **OPEN** | Free for everyone? | Yes to begin with: 32 MiB per book, at most $300 loss a month, new numbers closed at half of the budget. If it is used up, sync pauses and the app says so. |
| 4 | **DECIDED** | Where does sync run? | On Vercel, with its own products and its Marketplace only. The plan is [Functions, Neon Postgres and Upstash Redis](#hosting-vercel) |
| 5 | **OPEN** | In which region do Functions, Neon and Redis run? | Frankfurt, all three. That isn't a promise about all traffic, logs and backups |
| 6 | **OPEN** | Delete books nobody has used for 12 months? The number is then used up | Yes. It is in the proposed warning |
| 7 | **OPEN** | Keep both when two Macs with to-dos join, lists of the same name included? | Yes. A device that lost its sync file is another case: there, a few to-dos can be double and deleted ones can come back once. Accept that too |
| 8 | **OPEN** | Should a reminder that rang on the Mac stay quiet on the iPhone? | No. Each device rings. It is being built that way |
| 9 | **OPEN** | Sync only in builds with a Developer ID? | Yes |
| 10 | **OPEN** | Deleted to-dos stay in the encrypted book until the book is deleted. Is that acceptable for now? | Yes for v1. It is what keeps deleted things deleted. With 5 new to-dos a day a book has about 3 MB after five years. Anyone with the number can read the deleted ones, and a full book needs a new number. The warning says so |
| 11 | **DECIDED** | Unticking a repeating to-do | Unticking a repeating to-do behaves the same with sync on as off. No lingering successor if avoidable, matching the non-sync behaviour after the B01 fix. The [section on repeats](#repeating-to-dos) will follow with the engine change. |
| 12 | **DECIDED** | Where does the server keep the books? | Neon for durable data. Redis only for rate limits and wake-ups. [More](#hosting-vercel) |
| 13 | **OPEN** | Wait for the drive on every save? | Keep the [present barriers and exceptions](#two-files-and-a-crash). Normally the engine doesn't wait for the drive. A power cut can cost the last moments. |
| 14 | **OPEN** | What should Zonu say when the file was changed outside sync? | See “Changed while Zonu wasn't looking” and the two rows after it in [Wording](#wording). |

## Open points

| | State | What came up | Decision or proposal |
| --- | --- | --- | --- |
| 1 | **DECIDED** | Examples on two fresh installs can show up twice | On 31 December 2026 Leonard decided that on a fresh install, the example to-dos are removed when the device joins an existing sync number. |
| 2 | **OPEN** | **A server that withholds, rolls back or forks** isn't noticed | A digest and a count per device in a new record kind, together with the sign of life |
| 3 | **OPEN** | **Deleted to-dos stay**, and so a book only grows | Empty them once all known devices have seen the delete, as [described above](#a-device-that-was-away-for-months) |
| 4 | **OPEN** | **How many idle streams share an instance on Vercel** isn't published, and it decides the cost | A load test before opening to the public |

## To be confirmed

These points remain **OPEN**.

- How wake-ups cross instances, and what else [has to be tried](#before-a-public-server) with Neon and Upstash.
- The limits of a public server, and how it says that it takes no new books.
- Whether the size of the changes also starts a snapshot, and a random wait before one.
