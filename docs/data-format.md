# How Ding keeps your to-dos

Everything is in one JSON file:

    ~/Library/Application Support/Ding/ding.json

or in the folder named by `DING_HOME`. A copy of that file is a complete backup. Quit Ding (⌘Q) before you put another one in its place.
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
| `lists` | `folder` is the folder's `id`, or 0. List 1 is the Inbox and always exists |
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
| `reminded` | The reminder has been shown |
| `steps` | Subtasks: `id`, `title`, `done` |
| `comments` | `id`, `text`, `at` |
| `files` | `id`, `name`, `path`. Only where the file is, never what is in it |
| `next` | The next one of a repeating to-do, made when this one was done, or 0 |

The definition is `Book` in [core/model.blood](../core/model.blood).

## Older files must always open

Every Ding opens the file of every earlier one. So a new field needs a default in `core/model.blood`, a field never changes its meaning, and
`store_tests.blood` keeps a file from before to prove it. After reading, `Book.mend` repairs what doesn't fit: a missing Inbox, or a to-do whose list is gone, which moves to the Inbox.

The other direction isn't promised. An older Ding ignores fields it doesn't know and leaves them out when it saves next.

## Saving

Ding saves after every change. Each time a new file is written and then put in the place of the old one in a single step, so a crash leaves the old
state or the new one and never half of one. Within about a minute, and when it quits, Ding also waits until the file has
reached the disk itself. If saving fails, it says so and keeps trying.

Only one Ding can use a folder. A second one ends at once.

## When the file is damaged

| What is wrong | What Ding does |
| --- | --- |
| There is no file | Starts with a few example to-dos |
| It can be read but makes no sense | Renames it to `ding-damaged-….json`, starts afresh and says so. Nothing is deleted |
| It is there but can't be read, or can't be renamed | Opens empty, says so, and **saves nothing**, so that the file stays as it is |

To rescue a damaged file, quit Ding, repair the JSON, and put it back as `ding.json`.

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

⇧⌘V, or ⌘V outside of a text field, adds the lines of any text as to-dos to the page on screen.

- Bullets, numbers and Markdown boxes are understood. Lines set in by two spaces or more become subtasks, those with `>` the note.
- Text copied from Ding comes back the same. In any other text, dates are read as in the add bar: "Call Grandma tomorrow".
- One paste takes up to 500 lines, each up to 10,000 bytes. Ding says when it left something out.

Text carries title, due date, repeat, subtasks, note and whether it is done. Stars, reminders, comments, files, lists and folders are **not** in it. Only `ding.json`
has everything.

To-dos can also be printed, or saved as a PDF from the Mac's print dialog, and mailed. A mail is cut at about 8,000 characters, and says so.
