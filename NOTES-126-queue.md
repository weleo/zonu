# Rehearsal: #126 after #124, #105 and #125

Scratch only. This branch is never merged. `parity/13-card-3` stays at `1da1b035`.

## Heads

| | Head rehearsed | State on 2027-01-01 |
| --- | --- | --- |
| #126 | `1da1b035` | Waits. Merges into main at `80a9e058` without a conflict |
| #124 (was #90) | `69fa0f66` | In main (`80a9e058`), same tree as rehearsed |
| #105 | `b223c766` | Open. Conflicts with main in `core/card.blood` now, because of #124 |
| #125 | `0ff3f305` | Open |

`scratch/126-with-105` stays at `ec2e636e` as the base for others. This branch, `scratch/126-queue-2`, has the same files but is built like the real
merge: `1da1b035` merged once with a main that already holds the three.

## The real merge, step by step

`git rerere` is on and has both conflicts recorded. I replayed them from `1da1b035` and got the same files, byte for byte.

1. On `parity/13-card-3`: `git merge origin/main`.
2. `python3 ~/zonu-shots/13-card/scripts/real126.py`. It does all of the table below and stops if something isn't as expected.
3. `git checkout origin/scratch/126-queue-2 -- view/card_undo_tests.blood`. Leave these notes out.
4. Compare with this branch: apart from these notes and what else came into main, `git diff` should show nothing.
5. `blood check`, `blood lint`, `blood test`.

| File | Why | What |
| --- | --- | --- |
| `core/bar.blood` | Conflict, mechanical | `App.bar_save`, both sides: `a.take_half()`, then `if a.entry_save() { a.bar_close(false) }` `else if !a.book.accepts_todo(a.bar.list) { a.unfold(.Lists) }` |
| `core/card.blood` | Conflict, mechanical | `App.draft_out`: 05's side, with our line right after `was_kept`: `if keep && !was_kept { a.let_in(f.was.id) }` |
| `core/deeds.blood` | No conflict, `blood check` asks for it | `.New` and `.Land { .. }` are `.Leave`, like `.Below`. `.Hold`, `.LetGo` and `.GiveUp` are `.Look`. `.SwapAll { .. }` stays `.Do { what: .Replace }` |
| `core/find.blood` | For the test below | `zonu.find.one_line` is no longer `priv` |
| `core/random_tests.blood` | `.SwapAll` has a field now | `shown: .Some(zonu.find.Snapshot { .. })` |
| `view/card_undo_tests.blood` | New | Two tests: the three ways to make a to-do; the title with its tag and date, Replace All and Delete |

These six files are all that Astra needs to look at. None of the resolutions needs a decision.

## Between the others, not ours

- **#105 after #124**, for 05's builder:
  - `core/card.blood`: `App.is_wanted` (05) and `App.keeps` (#124, in main) are the same expression. Take 05's side with `a.keeps(f, i)`, delete `is_wanted`, and let
    `App.keep_fresh` call `keeps`.
  - `App.deed`: `.Sync { .. } => .Look`. The page only gives orders.
  - Both are in `~/zonu-shots/13-card/scripts/queue124.py`.
- **#125 and #105**, for whoever is second: `core/script_tags_tests.blood`, `core/trash_tests.blood` and `script_tests.blood` conflict. `mut a` or
  `mut a.deletions` is missing in `core/undo_stress_tests.blood`, `core/undo_trash_tests.blood` and `view/card_tests.blood`. All of these are tests, and this branch has them
  resolved. Rule 3 of #125 (a redone deletion gets a new number, in `History.walk`) is not in here.

## How 05 records a step

- `App.update` is the gate. `App.deed` sorts each message: `Look`, `Leave` (ends typing), `Own` (settings, clock), `Do` (one step), `Type`
  (a run of typing is one step), `Past`, `Final` (ends the history, only Empty Trash).
- After a step the book is compared with a copy. Nobody writes an undo record. `zonu.Removed` only says what happened, for the toast, and
  the toast has `undo: bool`. `Book.restore`, `Parted`, `Was` and `core/undo_lists.blood` are gone: undo gives back a whole book as it was, so
  no to-do can come back without its list.
- What must not be undoable is `Own` or `Final`. A change that passes behind the gate ends the history.
- Drafts: the history looks before `draft_in` and after `draft_out`, so it never sees an empty new to-do. For `Past` the draft stays out.
  `App.deed_now` turns the first typing in a draft into `Type { what: .Add }`.

## Chunk 13's actions and their steps

This follows "Adding an action after this" in 05's `docs/architecture.md`: each message is sorted in `App.deed`, no undo is written by hand, the names
(`Add`, `Title`, `Replace` and so on) are 05's, so no new ones in `What` or `Lang.deed`. ⌘N, Space and the drop make no step by themselves, so they don't
belong in `edits` in `core/random_tests.blood`. Nothing in the card is `Final`. "tested" means a test in this branch covers it; the others follow from reading `App.deed`.

| Action | Undo |
| --- | --- |
| ⌘N, Space, Add drop: opened and closed, deleted or left untouched | No step. Redo stays, book the same to the byte, nothing in the Trash (tested) |
| The same with something written | One step `Add`, with its tags, date and hidden list (tested) |
| Holding, moving or giving up the Add drag | Nothing |
| Title | One step per visit, with the `#tags` and the date taken from it (tested) |
| Note | One step per visit. ⌘Z in the field works on the text until it is left |
| Several lines pasted into the title, the rest to the note | One step `Paste` (tested by 05) |
| Subtask text | One step per visit; a new one is `AddStep` from its first letter (tested by 05) |
| Subtasks: tick, cancel, move, cut, delete, paste several lines | One step each (tested by 05). Cut is a step once the clipboard has it |
| ⌘C on marked subtasks | Nothing |
| Tags, start, deadline, reminder | One step per choice; the reminder one per visit to its row |
| Files: add, remove | One step each |
| Comment: send, delete | One step each. An unsent one is no step, except in a new to-do, where it makes the row |
| Replace, Replace All | One step each, note and subtasks together (Replace All tested) |
| Delete with the card open | Two steps if something was typed just before: the typing, then Delete. The first ⌘Z gives the to-do back with those words (tested) |
| A search, a filter or another page closes the card | Ends the typing, so one step if there was any. The filter itself is no step |

05's rule expresses everything the card needs, including the draft without a trace. Nothing was missing.

## #125: who needs `mut a.deletions`

No app code of chunk 13. Every deletion from the card goes through a function that #125 already changed:

- Delete button on the card, Delete key, menu, ⌘⌫ with nothing marked: `.Delete` / `.Act { .Delete }` -> `App.act` -> `trash_all`.
- ⌘⌫ with subtasks marked: `.StepDelete`. Subtasks don't go to the Trash, so no number.
- Delete on an untouched draft: `is_deleting` leaves it out of the book, `trash_all` finds nothing and returns before it takes a number.
- A search, filter or page that closes the card, and the Add drag's cancel: nothing is deleted. `draft_out` takes the draft out with `zonu.pull`.

## #124: one rule for keeping a card

- `App.keeps` (#124) and `App.is_wanted` (#105) are the same expression: an unsent comment, or `zonu.card.is_touched`. There must be one.
  `keeps` stays, `is_wanted` goes. Three callers: `draft_out`, `keep_fresh`, `saved_count`.
- It covers our cases: `is_touched` looks at title, note, subtasks, files, comments, done, star, start, deadline, reminder, repeat and tags, and
  doesn't count what came with the place. The hidden list and `next_id` are not part of the rule; `draft_out` and `finish_card` restore them.
- An untouched draft leaves nothing for sync: it is out of the book after every message, never in the Trash and takes no deletion number.

## Open

Nothing for #105 that its rule can't express, and no open question to the builders. For the record:

- **Sync, answered by reading `origin/sync/stage2-engine` (`sync/observe.blood`), not tried:** a new to-do that was saved and then emptied, or whose `Add` is undone,
  leaves the book without the Trash. The engine marks what is missing as deleted. Its number can be given again; the engine tells the two apart by the minute
  they were made. In the same minute the new one counts as an edit of the one that was given up, so nothing is lost.
- **For whoever connects sync:** what it brings into the book comes without a message, so it has to end or cut the history. 05's notes say so too.
- Undo of a new to-do doesn't bring back a tag filter that was cleared to show it. The filter isn't part of the book.
- Not run: `sync/test.sh`, `mac/menu_test.sh`, `mac/script_test.sh`, a real window.

## State

Against main `80a9e058`, #105 `b223c766` and #125 `0ff3f305`: `blood check` ok, `blood lint` 0. `blood test` gave 1444 of 1446 on a Mac with a load of
150 to 190 right after a reboot. Both others timed out, no assertion failed:

- `zonu.markdown_tests.one line full of signs is read in no time` (limit 5 s) passed when run alone.
- `zonu.sync_view_tests.whatever comes between two clicks, the second one orders nothing` (limit 30 s) timed out again alone, and passed with a limit of 240 s in
  47 s. Plain main took 39 s for it under the same load, so it isn't ours. It came with #124 and needs about 17 s of CPU, so it will time out on a busy Mac.

The same code passed 1446 of 1446 before the reboot; only website files differ.
