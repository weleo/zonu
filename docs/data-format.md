# How Zonu keeps your to-dos

Your to-dos are in one JSON file.

    ~/Library/Application Support/Zonu/zonu.json

Set `ZONU_HOME` to keep it in another folder. Zonu Nightly uses `Zonu Nightly` or the folder named by `ZONU_NIGHTLY_HOME`.
A file called `.zonu-nightly` marks that folder so neither app opens the other's to-dos.

Quit Zonu (⌘Q) before you put another `zonu.json` in its place. A button in Settings shows it in the Finder.
Copy the attachments separately. Zonu remembers only where they are.

The [link switch and authorization token](url-scheme.md) stay in a separate private file, `.zonu-links`, outside book backups.
So does the [switch and token for assistants](assistant.md), `.zonu-assistant`. While that is on and Zonu is open, `.zonu-assistant.sock` lies beside it.
None of these files is encrypted.

The newest version of Zonu run here stands in `version`, so that an update can be mentioned once. It can be deleted.

The shortcut set and individual changes live beside the book in `shortcuts.json`. Copy this file too if you want the same
keys on another Mac. Restoring a backup leaves the keys alone. A missing or unreadable file gives you the default set.
If a single saved key is no longer free, only that command goes back to its preset.

`window.json` holds what belongs to this Mac's screen: where the window stood and how large it was, the page it showed, the
width of the sidebar, whether the toolbar is hidden and whether the window keeps its width when the sidebar changes. It is in no
backup or export and can be deleted. A damaged file, or one with a page that is gone, only means the usual window and Today.
Whether the sidebar shows is in `zonu.json` (`side_hidden`).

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
    "note": "", "steps": [], "comments": [], "files": [], "next": 0, "made": ""
  }],
  "order": [2],
  "prefs": { "scene": 3, "sound": true }
}
```

| Field | Meaning |
| --- | --- |
| `version` | 1, and it stays 1: see [below](#going-back-to-an-older-version) |
| `next_id` | The next free number. New IDs come from one sequence. Repeating to-dos can share the IDs of their subtasks and files across occurrences |
| `lists` | The projects, which may never be finished. `folder` is the folder's `id`, or 0. List 1 is the Inbox and always exists. Its name is set at every start, in the language of the Mac |
| `folders` | The areas: `id`, `name`, and `open` in the sidebar |
| `todos` | In the order they are shown within each list |
| `order` | The sidebar from top to bottom: folders, and lists in none of them |
| `prefs` | The settings. Shortened above |
| `prefs.dock_icon` | 0 Night lake, 1 Alpenglow, 2 Sail, 3 Paper, 4 Graphite. Missing or unknown numbers show Night lake. Zonu Nightly ignores this setting |

`prefs.scene` stores a stable wallpaper ID. Dusk is 14. Moving a tile in the picker leaves this number unchanged.
Missing or unknown IDs and retired choices such as Fernsehturm (0) and Workbench (5) open on Night lake (3).

In a to-do:

| Field | Meaning |
| --- | --- |
| `due` | The deadline: days since 1 January 1970, or `null` |
| `created`, `done_at`, `remind`, and `at` of a comment | Minutes since 1970 in **local time**, not UTC |
| `repeat` | `every` is `Day`, `Week`, `Month` or `Year`, `n` how many of them, `anchor` the day of the month the series began on |
| `reminded` | The reminder is over: it has been shown, or it was already in the past when it was set in an open to-do, which stays quiet |
| `steps` | Subtasks: `id`, `title`, `done` |
| `comments` | `id`, `text`, `at` |
| `files` | `id`, `name`, `path`. Only where the file is, never what is in it |
| `next` | The next one of a repeating to-do, made when this one was done, or 0 |
| `made` | Set in a to-do that completing a repeating one made: a fingerprint of what a person can change about it. While it still fits, reopening the one before takes this one away again. Empty in all others and in older files, where the next one stays |

For a repeating to-do, `remind` keeps the usual time of the series. Snoozing changes just this occurrence.
The Mac remembers the snooze separately for each to-do folder. A backup carries the usual time only.

The saved dates determine whether a reminder belongs to the start. If `remind` falls on the day in `when`,
it moves with the start at its usual local time and goes when the start does. Otherwise it stands on its own
until a start on its day adopts it. A snooze affects which reminders are still due today when Zonu asks
before a move. It leaves the usual time and ownership unchanged.

### Added after 0.3.0

The file can hold these, but Zonu doesn't show most of them yet. In a to-do, list, folder, subtask, tag or heading, a field is
**left out while it is empty**. So a to-do that uses none of them is written exactly as 0.3.0 wrote it.

| Where | Field | Meaning |
| --- | --- | --- |
| To-do, list | `when` | When it is to be started: `{"Day":{"day":20800,"evening":false}}`, `"Anytime"` or `"Someday"`. Missing: not decided, which in a project is anytime. `evening` counts on that day only. |
| To-do, list | `canceled` | `"Yes"`: canceled, and not completed, at the minute in `done_at` |
| To-do, list | `pending` | `"Yes"` keeps a completed or canceled item waiting for the Logbook even at or before `logged`. Missing by default. Reopening or logging the item clears the mark |
| To-do, list | `changed` | The minute of the last change by a person |
| To-do, list, folder | `tags` | The `id`s of its tags |
| To-do | `heading` | The `id` of its heading, which is in the same list |
| To-do, list | `rule` | What a repeat says beyond `repeat`, see below |
| To-do, list | `template` | The `id` of the template it was made from |
| To-do, list | `made_for` | The day by the rule that a template made it for, also if it starts earlier or was moved. Counts only with `template` |
| To-do, list | `follows` | With a rule that counts after completion: the `id` of the copy that had to be finished for this one to come. Counts only with `template` |
| To-do | `fresh` | `"Yes"`: it came into Today by itself and nobody has looked at it yet |
| To-do | `starter` | Only in the examples of a fresh book: a fingerprint of the example as Zonu made it. While it still fits, nobody has touched it, and it is left out when this Mac joins a [sync number](sync.md) that already has a book. Files from before this field have none, and there nothing is taken for an example |
| To-do | `given` | The date it got by itself when somebody chose a repeat without one. While `due` is the same, nobody has chosen a date, and one from another device wins |
| Subtask | `canceled` | `"Yes"`, with `done` set as well |
| List | `note`, `due`, `remind`, `reminded`, `created`, `done_at`, `repeat` | As in a to-do. `reminded` is `"Yes"` or missing. `done_at` says when a project was finished |
| List | `loose` | `"Yes"`: it holds to-dos in no project. With a folder they belong directly to that area. The one loose list with `folder: 0` holds those that have left the Inbox and belong to no area. 0.3.0 shows it as an ordinary list |
| Book | `tags` | `id`, `name`, `parent` (the tag it is under), `key` and `first` (which of the five tags of a fresh book it is, from 1 on), in the order they are shown |
| Book | `headings` | `id`, `list`, `title` and `archived`, the minute it was put away. Their order here is their order in the list |
| Book | `trash` | `todos`: each with `at`, the minute it was deleted, `deletion`, and `todo`. `lists`: each with `at`, `deletion`, `list` and its `headings` and `todos`. `deletion` is a 64-bit number for the deletion that put it there, a new one each time. It is missing on what was deleted before Zonu kept it |
| Book | `templates` | What gives a copy each time a rule says so, and is never done itself. `todos`: each with `next`, the day of the next copy or `null`, `trashed`, the minute it was deleted, `deletion` as in the Trash, and `todo`, whose `repeat` and `rule` count. `lists`: the same with `list`, `headings` and `todos`. A to-do with a `repeat` in `todos` needs none: completing it makes the next one, as in 0.3.0 |
| Book | `today` | One sequence of to-do and list IDs. Each section of Today, including This Evening, takes its own items in this order |
| Book | `seen_day`, `logged` | The last day on which Today was looked at. The inclusive local minute through which finishes are logged, except those marked `pending`. `null` means no cutoff |
| Book | `calendars`, `reminders` | The calendars that are shown, and the list of Reminders that is offered in the Inbox |
| `prefs` | `log` | When to log finishes. `"AtOnce"` (default) means immediately, `"Daily"` through the end of yesterday, and `"ByHand"` on Log Completed |
| `prefs` | `someday_shut` | Whether the Someday section is folded. Defaults to `false` (open) |
| `prefs` | `quick_today` | Whether Quick Add starts in Today. Defaults to `false` (Inbox) |
| `prefs` | `group_today`, `theme`, `text_size`, `week_start`, `next_steps` | Today by project, light or dark, steps from the usual size, 0 for Monday to 6 for Sunday, how many to-dos of a project Anytime shows (0: all) |
| `prefs` | `badge` | What the number on the Dock icon counts: `"Today"`, `"Due"` for what is overdue, `"TodayAndInbox"` or `"Nothing"` |

Two finishes can share a minute. If Log Completed comes between them, only the second carries `pending`.
The same mark works if the clock goes back. It stays on the item in Trash and through ID repair. Neither
logging nor the mark changes `done_at`. With `"AtOnce"` the mark counts for nothing. With the other two, mark every
finish, not only one at or before `logged`: another device may log later without having seen it.

Finished to-dos under an archived heading are in the Logbook immediately, even with a pending mark.
Deleting the heading keeps them logged without logging other finishes. Opening a book detaches open
to-dos from archived headings and keeps them in the same project.

A `rule` never stands without a `repeat`, which holds the nearest plain rule for 0.3.0:

| Field | Meaning |
| --- | --- |
| `on` | The days it names: `{"Weekday":{"day":0}}` with 0 for Monday, `{"Day":{"day":31,"month":0}}` with 0 for the last day, `{"Nth":{"nth":3,"weekday":1,"month":0}}` with 0 for the last such weekday. `month` is 1 to 12 in a yearly rule. Empty: the day that `repeat` goes by |
| `from` | The next day is counted from the `"Schedule"` or from the `"Completion"` |
| `ends` | `"Never"`, `{"On":{"day":20800}}` or `{"After":{"left":5}}` |
| `sets` | What the day of the rule is: `{"Deadline":{"early":3}}`, with the start that many days before, or `"Start"` |
| `paused`, `moved` | No new ones for now. The day by the rule, if just this one was moved |

There is only one **loose list** (`loose: "Yes"`) for each place, that is one for each folder and one outside all of them.
`Book.loose_list` finds or makes it, and `Book.mend` puts what is in a second one into the first. Its number is one like any other.

New numbers only go up. Restoring a backup keeps `next_id` at least as high as in the book it replaces, so a number that was given
once doesn't come to mean something else.

The definition is `Book` in [core/model.blood](../core/model.blood).

## Older files must always open

Every Zonu opens the file of every earlier one. After reading, `Book.mend` restores a missing Inbox and fixes tags
that refer to themselves. A to-do whose list is gone keeps its start outside any project. Without a start it returns
to the Inbox. `core/keep_tests.blood` opens a file that 0.3.0 wrote and checks that it is written back byte for byte,
with only new fields added.

The rules for a change to the file:

1. **Only add fields, each with a default.** None is removed, renamed or given another type or meaning.
2. **No new choice where there is a fixed set** (`every`, `when`, `log`, `on`, …), and no new field inside `repeat`, `prefs.smart` or a
   choice. A Zonu that doesn't know it couldn't read the file or would drop it. Add a field beside it.
3. In what there can be thousands of, a field is left out while it is empty.
4. Whatever has an `id` of its own also has to be known to `Book.mend`, `mend_ids`, `checked` in `backups.blood`,
   `duplicate` in `core/share.blood`. A new collection in the book also belongs into `look` and `Change` in `core/undo.blood`,
   and its things get an `Item` there. New fields need nothing: undo compares whole things.
5. Put the new field into `full` in `core/keep_tests.blood`. The tests fail without it.

## Going back to an older version

**From this version on, what a later Zonu adds isn't lost.** Fields it doesn't know, in the book, `prefs`, a list, a to-do or anything else
but the closed ones of rule 2, stay with what they are on and are written back unchanged, at the end of their object
([core/keep.blood](../core/keep.blood)). They go along when it is moved, undone
or repeated. When a subtask becomes a to-do, its unknown fields travel together inside `?step` so that
a field called `due`, for instance, cannot overwrite the new to-do’s deadline.

**0.3.0 and older drop them.** They open the file, but leave out what they don't know when they save next: start days, tags, headings,
templates, the Trash and everything else [added since](#added-after-030). To-dos, lists, deadlines and settings from before stay. A canceled to-do looks
completed there. Backups made by the later version still have everything. `version` stays 1 because 0.3.0 would open a file with another
number, but stop making backups of it.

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
While Zonu is running it makes a copy after 24 hours even if nothing has changed. Changes are backed up
at most once an hour, and the first change after a quiet day at once. Zonu keeps up to sixteen copies of changed books with to-dos. Up to twelve more
hold unchanged days and books without live to-dos, including projects and the Trash. In each group it
protects the newest copy on each of the last ten days with backups and replaces the oldest of the rest.
It skips slots it can’t read. It keeps up to two more copies from just before restores. Empty lists of to-dos have two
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

If an optional field added after 0.3.0 has the wrong type, Zonu opens the file with that field’s default
and shows a note. At the next save it keeps the unreadable value on the same object with a `?` before the
name. For example, `"when":42` becomes `"?when":42`. To use it again, replace the default field with the corrected value and remove the prefixed entry.
Names like `+` and `+prefs` belong to the file like any other unknown names, even if repeated.
Backups wait for a readable save.

Broken JSON, unreadable old fields and damaged collections that could contain to-dos still need recovery.
If the file’s contents don’t make sense, Zonu puts it aside as `zonu-damaged-….json`, adding a number
if needed. It offers the newest automatic backup with to-dos first, then copies from before restores with to-dos,
then automatic copies without live to-dos.
Cancel leaves the original aside and opens an empty Inbox. The File menu still has the other copies.
If the Mac won’t let Zonu read the file or put it aside safely, Zonu leaves it alone and stops saving.
A missing file with backups also brings up recovery, so quitting in the
middle of it is safe. A new folder still starts with examples.

To try a repair by hand, quit Zonu and work on a **copy** of the damaged file. Try the repaired
one as `zonu.json` in a [scratch folder](testing.md#a-scratch-folder) before using it.

## Import and export

**File → Export…** writes a complete copy of `zonu.json` or a Markdown document for reading elsewhere.
Markdown covers the current lists. Open, completed and canceled to-dos and subtasks use `[ ]`, `[x]` and `[~]`.
Each to-do tag follows its own indented `<!-- zonu:tag -->` marker, so a comma can be part of the name.
Copying to the clipboard keeps the boxes and leaves out tag names. Quoted lines such as
“Canceled” or “Tags: Work” remain part of the note.
Comments before headings distinguish the Inbox,
an area’s own to-dos and those in no project from projects with the same names when Zonu reads them back.
If you write a note with `>` directly under a marked Inbox or No Project heading, Zonu keeps it on a separate
to-do in that place. Only JSON keeps the Trash, templates and repeat rules.
Attached files aren't in either format, only where they are. Zonu refuses to export into either app's data folder.

**File → Import…** takes one or more files, says what is in them and asks. Then it adds that to what is there. Undo takes it
out again. The kind of file goes by its ending:

| File | What becomes what |
| --- | --- |
| `.json` from Zonu | Projects, areas, tags, headings, to-dos, repeat rules, templates and Trash. Imported Today entries keep their order after yours. Settings, calendar and Reminders choices, Logbook and Today cutoffs and unknown fields stay out of the import |
| `.json` in the [format of Things](https://culturedcode.com/things/support/articles/2803573/) | Projects, areas, headings, to-dos with checklists, notes, tags, start, deadline, reminder, and when they were made and finished. Things writes no such file itself, but scripts can. Its database isn't read, because its layout isn't documented |
| `.csv` in the [format of Todoist](https://www.todoist.com/help/articles/format-a-csv-file-to-import-into-todoist) | A list named after the file, with sections as headings and labels as tags. A date becomes the start; a repeating one the deadline, since only that repeats. Priority 1 gets a star, the others are left out. A subtask with a date, note or label of its own becomes a to-do |
| Other `.csv` and `.tsv` | The names in the first line decide: title, notes, due date, start date, list, folder, section, tags, completed, created and starred, in any language of Zonu. The time of a due date becomes a reminder. Zonu names the columns it leaves out |
| `.txt` and `.md` | A to-do on each line. What follows a tab is the note, `# ` starts a list, `## ` a heading. Boxes, subtasks and `>` are as in pasted text, but words like "tomorrow" stay in the title |

- Importing the same file again adds another copy of its projects and to-dos. Undo removes just that import.
  Tags of the same name, the Inbox and the list for unfiled to-dos outside any area are shared.
- To-dos with an area and no project go directly into that area. A start takes a to-do out of the Inbox.
  A deadline on its own leaves it there.
- A date Zonu can't read for certain, such as 3/4/2027, goes into the note as it was written. So does a state it doesn't know.
- A time with a zone is turned into what the clock here showed, or will show, at that moment. Files may name days from 1900 to 2199.
- A reminder from the past doesn't ring.
- The entire selection must fit within 32 MiB, 50,000 to-dos and subtasks, 50,000 comments and file references, and 2,000
  each of lists, areas, headings and tags. These counts include the Trash and templates. A table can have up to 500 columns
  and a to-do up to 500 tags. If any file is damaged or exceeds a limit, nothing is imported.
- Export has no such size limits. To move a complete book, including settings, follow the instructions at the top of this page.
- The readers are in `core/import*.blood`. Each builds a book of its own, `finish` limits every value to what Zonu itself could
  have written, and only then does `merge` add it, all with new numbers.

## Out and in as text

⌘C outside a text field (also ⇧⌘C with Classic) copies the picked to-dos, or the whole
page if none are picked:

```text
New flat

- [ ] Paint the hallway (due 31 Dec)
  - [x] Tape the skirting boards
  > Two coats, matt white.
- [ ] Water the plants (due 30 Dec, every week)
```

The whole page of a project has its headings, too, each as a line after an empty one. One without to-dos has only that line:

```text
Holiday

- [ ] Book the train

## Sights
- [ ] Museum
```

A picked heading is copied like that, too, with everything open under it, also what waits for later. Those to-dos that are in no section of the project come first, archived headings last and only with their completed to-dos. A page or section
title that starts with `## ` itself gets a backslash in front. Zonu 0.3.0 pastes the to-dos and leaves out the headings, but takes each line
for a to-do if a heading has nothing under it.

⇧⌘V, or ⌘V outside of a text field, adds the lines of any text as to-dos to the page on screen. In Today they start today.
In Upcoming and Tomorrow they start tomorrow. In Anytime and Someday they get the corresponding start. A date in the text
sets a separate deadline. In Deadlines, lines without a date are due today. In Starred they get a star and stay in the Inbox.
On pages without an add bar, including search results, Logbook and Trash, Zonu opens the Inbox and pastes there.

- Bullets, numbers and Markdown boxes are understood. Lines set in by two spaces or more become subtasks, those with `>` the note.
- Pasted into an open project, headings in text copied from Zonu are made anew behind those the project has. Anywhere else their to-dos come without them.
- With one heading picked, to-dos that come without a heading of their own go right under it.
- In text copied from Zonu, a title stays a title. In any other text, dates are read as in the add bar: "Call Grandma tomorrow".
- A monthly or yearly repeat starts over from the date in the text. A series on the 31st that is due on 28 February when it is copied stays on the 28th.
- Pasting into a list or checklist takes up to 100 nonblank lines, each up to 10,000 bytes. Zonu says when it left something out.
- In a blank subtask or a paste of several lines, bullets, numbers and boxes work as above. Dates stay as text.
- Marked subtasks are copied and cut as lines with a box. A canceled one goes out as open, as there is no box for it.
- In a title, the first nonblank line goes into the title. The remaining lines go at the end of the note, with Markdown intact.

Text carries title, due date, repeat, subtasks, note and whether it is done. Start days, stars, reminders, comments, files, lists and folders are **not** in it,
and neither is when something was added or done: that becomes the moment of pasting. A pasted heading is never archived.

To-dos can also be printed, or saved as a PDF from the Mac's print dialog, and mailed. A mail is handed over as an address (`mailto:`) of at most
8,000 bytes, and what doesn't fit is left out, with a note. Spaces, umlauts and emoji take three bytes or more each in it, so a mail holds clearly less than
8,000 characters.
