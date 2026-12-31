# How Zonu keeps your to-dos

Your to-dos are in one JSON file.

    ~/Library/Application Support/Zonu/zonu.json

Set `ZONU_HOME` to keep it in another folder. Zonu Nightly uses `Zonu Nightly` or the folder named by `ZONU_NIGHTLY_HOME`.
A file called `.zonu-nightly` marks that folder so neither app opens the other's to-dos.

Quit Zonu (⌘Q) before you put another `zonu.json` in its place. A button in Settings shows it in the Finder.
Copy the attachments separately. Zonu remembers only where they are.

The [link switch and authorization token](url-scheme.md) stay in a separate private file, `.zonu-links`, outside book backups.
None of these files is encrypted.

The shortcut set and individual changes live beside the book in `shortcuts.json`. Copy this file too if you want the same
keys on another Mac. Restoring a backup leaves the keys alone. A missing or unreadable file gives you the default set.
If a single saved key is no longer free, only that command goes back to its preset.

## Version 1

Written without line breaks; shown here with some, and with one to-do:

```json
{
  "version": 1,
  "next_id": 6,
  "lists": [
    { "id": 1, "name": "Inbox", "folder": 0 },
    { "id": 2, "name": "New flat", "folder": 0 }
  ],
  "folders": [],
  "todos": [{
    "id": 3, "list": 2, "title": "Water the plants", "starred": false,
    "created": 29700000, "done_at": null,
    "due": 20800, "repeat": { "every": "Week", "n": 1, "anchor": 13 },
    "remind": null, "reminded": false, "put_off": null,
    "note": "", "steps": [], "comments": [], "files": [], "next": 0, "made": ""
  }],
  "order": [2],
  "prefs": { "scene": 3, "sound": true }
}
```

| Field | Meaning |
| --- | --- |
| `version` | 1. Written, not yet looked at when reading |
| `next_id` | The next free number. Lists, folders, to-dos, subtasks, comments and files share one row of numbers |
| `lists` | `folder` is the folder's `id`, or 0. List 1 is the Inbox and always exists. Its name is set at every start, in the language of the Mac |
| `folders` | `id`, `name`, and `open` in the sidebar |
| `todos` | In the order they are shown within each list |
| `order` | The sidebar from top to bottom: folders, and lists in none of them |
| `prefs` | The settings. Shortened above |
| `prefs.badge` | What the number on the Dock icon counts: 0 Today, 1 overdue, 2 Today and Inbox, 3 nothing. Missing or unknown numbers mean Today |
| `prefs.dock_icon` | 0 Night lake, 1 Alpenglow, 2 Sail, 3 Paper, 4 Graphite. Missing or unknown numbers show Night lake. Zonu Nightly ignores this setting |

`prefs.scene` stores a stable wallpaper ID. Dusk is 14. Moving a tile in the picker leaves this number unchanged.
Missing or unknown IDs and retired choices such as Fernsehturm (0) and Workbench (5) open on Night lake (3).

In a to-do:

| Field | Meaning |
| --- | --- |
| `due` | Days since 1 January 1970, or `null` |
| `created`, `done_at`, `remind`, and `at` of a comment | Minutes since 1970 in **local time**, not UTC |
| `repeat` | `every` is `Day`, `Week`, `Month` or `Year`, `n` how many of them, `anchor` the day of the month the series began on |
| `reminded` | The reminder is over: it has been shown, or it was already in the past when it was set in an open to-do, which stays quiet |
| `put_off` | When the reminder was set for, in the same minutes, if it was put off in its notification since. Otherwise `null`. The next one of a repeating to-do goes by it |
| `steps` | Subtasks: `id`, `title`, `done` |
| `comments` | `id`, `text`, `at` |
| `files` | `id`, `name`, `path`. Only where the file is, never what is in it |
| `next` | The next one of a repeating to-do, made when this one was done, or 0 |
| `made` | Set in a to-do that completing a repeating one made: a fingerprint of what a person can change about it. While it still fits, reopening the one before takes this one away again. Empty in all others and in older files, where the next one stays |

The definition is `Book` in [core/model.blood](../core/model.blood).

## Older files must always open

Every Zonu opens the file of every earlier one. So a new field needs a default in `core/model.blood`, a field never changes its meaning, and
`store_tests.blood` keeps a file from before to prove it. After reading, `Book.mend` repairs what doesn't fit: a missing Inbox, or a to-do whose list is gone, which moves to the Inbox.

The other direction isn't promised. An older Zonu ignores fields it doesn't know and leaves them out when it saves next.

## Saving

Zonu saves after every change. Each time a new file is written and then put in the place of the old one in a single step, so a crash leaves the old
state or the new one and never half of one. Within about a minute, and when it quits, Zonu also waits until the file has
reached the disk itself. If saving fails, it says so and keeps trying.

Only one Zonu can use a folder. A second one ends at once.

## Backups on this Mac

Choose **File → Restore from Backup…**. Pick a date, check the number of to-dos and click Restore.
This brings back lists, to-dos and settings together. If your work isn’t already in a verified copy,
Zonu saves it as **Before restore** first. To go back, pick that copy or the date you started from.
You can try several copies without losing the work you started with. Receiving a reminder, opening a
folder or changing the sidebar, smart list visibility or background doesn’t use another restore slot.
Editing a to-do, including changing its reminder time, counts as new work.
The time shown is the local time when the copy was made.

Zonu looks for changes after the window opens and as you work. A separate thread reads the last saved file.
It makes at most one automatic copy an hour, skips unchanged or empty books and keeps up to twelve.
When space is needed it saves the newest copy on each of the last seven days with backups and replaces the
oldest of the rest. It skips slots it can’t read. It keeps up to two more copies from just before restores. Empty lists of to-dos have two
separate restore slots so they never push out a populated book.

The copies live beside `zonu.json`, in `Backups` for Zonu and `Nightly Backups` in the nightly’s own folder.
They are local, unencrypted and contain the paths to attachments, never the attachments themselves.
A lost Mac or a failed disk would take these copies with it. Keep a separate backup of the Mac as well.

Each `copy-*.zonu` holds a BLAKE3 checksum on the first line, then the folder name, slot, sequence number
and local minute on one line each, then the JSON. The checksum covers everything after the first line.
A copy has to pass the checksum and open as a book before it is offered. Zonu writes a temporary file,
flushes and reads it back, renames it in one step and flushes the directory. A restore waits until
the current state is backed up. A leftover `.copy.part` is never offered as a backup.

## When the file is damaged

If the file’s contents don’t make sense, Zonu puts it aside as `zonu-damaged-….json`, adding a number
if needed. It offers the newest automatic backup with to-dos first, then the copies from before restores.
Cancel leaves the original aside and opens an empty Inbox. The File menu still has the other copies.
If the Mac won’t let Zonu read the file or put it aside safely, Zonu leaves it alone and stops saving.
A missing file with backups also brings up recovery, so quitting in the
middle of it is safe. A new folder still starts with examples.

To try a repair by hand, quit Zonu and work on a **copy** of the damaged file. Try the repaired
one as `zonu.json` in a [scratch folder](testing.md#a-scratch-folder) before using it.

## Out and in as text

There is no import or export of files. Text does both. ⌘C outside a text field (also ⇧⌘C with Classic) copies the picked to-dos, or the whole
page if none are picked:

```text
New flat

- [ ] Paint the hallway (due 31 Dec)
  - [x] Tape the skirting boards
  > Two coats, matt white.
- [ ] Water the plants (due 30 Dec, every week)
```

⇧⌘V, or ⌘V outside of a text field, adds the lines of any text as to-dos to the page on screen. On Today and Week, those without a date are due today; on
Starred they get a star. Search results and Completed take no new to-dos, so there Zonu goes to the Inbox and pastes into that.

- Bullets, numbers and Markdown boxes are understood. Lines set in by two spaces or more become subtasks, those with `>` the note.
- In text copied from Zonu, a title stays a title. In any other text, dates are read as in the add bar: "Call Grandma tomorrow".
- A monthly or yearly repeat starts over from the date in the text. A series on the 31st that is due on 28 February when it is copied stays on the 28th.
- One paste takes up to 500 lines, each up to 10,000 bytes. Zonu says when it left something out.

Text carries title, due date, repeat, subtasks, note and whether it is done. Stars, reminders, comments, files, lists and folders are **not** in it,
and neither is when something was added or done: that becomes the moment of pasting.

To-dos can also be printed, or saved as a PDF from the Mac's print dialog, and mailed. A mail is handed over as an address (`mailto:`) of at most
8,000 bytes, and what doesn't fit is left out, with a note. Spaces, umlauts and emoji take three bytes or more each in it, so a mail holds clearly less than
8,000 characters.
