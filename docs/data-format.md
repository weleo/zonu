# How Zonu keeps your to-dos

Everything is in one JSON file:

    ~/Library/Application Support/Zonu/zonu.json

or in the folder named by `ZONU_HOME`. Zonu Nightly has `Zonu Nightly` there, or the folder named by `ZONU_NIGHTLY_HOME`, with a file `.zonu-nightly`
that says whose it is: neither of the two opens the other's to-dos. A copy of `zonu.json` keeps all to-dos and settings, but **not the files attached to them**: Zonu remembers
only where those are. Back them up separately. Quit Zonu (⌘Q) before you put another `zonu.json` in its place.
The file isn't encrypted. Settings lead to it: the button there shows it in the Finder.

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
    "remind": null, "reminded": false,
    "note": "", "steps": [], "comments": [], "files": [], "next": 0
  }],
  "order": [2],
  "prefs": { "scene": 0, "sound": true }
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

In a to-do:

| Field | Meaning |
| --- | --- |
| `due` | Days since 1 January 1970, or `null` |
| `created`, `done_at`, `remind`, and `at` of a comment | Minutes since 1970 in **local time**, not UTC |
| `repeat` | `every` is `Day`, `Week`, `Month` or `Year`, `n` how many of them, `anchor` the day of the month the series began on |
| `reminded` | The reminder is over: it has been shown, or it was already in the past when it was set in an open to-do, which stays quiet |
| `steps` | Subtasks: `id`, `title`, `done` |
| `comments` | `id`, `text`, `at` |
| `files` | `id`, `name`, `path`. Only where the file is, never what is in it |
| `next` | The next one of a repeating to-do, made when this one was done, or 0 |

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

## When the file is damaged

| What is wrong | What Zonu does |
| --- | --- |
| There is no file | Starts with a few example to-dos |
| It can be read but makes no sense | Renames it to `zonu-damaged-….json`, with the current minute as a number, starts afresh and says so |
| It is there but can't be read, or can't be renamed | Opens empty, says so, and **saves nothing**, so that the file stays as it is |

**Don't rely on the renamed file as your only copy.** If a second damaged file is found within the same minute, it takes the same name and
replaces the first. To rescue your to-dos:

1. Quit Zonu, and don't start it again yet.
2. Copy `zonu-damaged-….json` to another folder. Leave that copy as it is.
3. Repair the JSON in a second copy.
4. Try the repaired one in a [scratch folder](testing.md#a-scratch-folder), as `zonu.json`. Only when everything is there, put it in Zonu's folder.

## Out and in as text

There is no import or export of files. Text does both. ⇧⌘C (or ⌘C while no text is selected) copies the picked to-dos, or the whole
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
