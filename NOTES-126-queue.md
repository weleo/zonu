# Rehearsal: #126 after #105, #125 and #124 (was #90)

Scratch only. This branch is never merged. `parity/13-card-3` stays at `1da1b035`.

## What was merged, in this order

| Step | Merged into `1da1b035` | Conflicts | Result |
| --- | --- | --- | --- |
| 1 | 05's working tree while it merged #96 (snapshot on `26e9f2e9`) | `core/bar.blood`, `core/card.blood` | check ok, lint 0, 1387 of 1387 |
| 2 | #125 at `0ff3f305` | `core/script_tags_tests.blood`, `core/trash_tests.blood`, `script_tests.blood` | check ok |
| 3 | #90 at `69fa0f66` | `core/card.blood` | with step 2: check ok, lint 0, 1446 of 1446 |
| 4 | 05 at `b223c766` (local; has main at `59f38011`, #78 and #81) | `core/deeds.blood` | see "State" |

- The pushed 05 (`8c9eaee0`) conflicts in 18 files, but plain main conflicts with it in the same 18. That was 05's own catch-up with main,
  and 05 has done it locally up to `b223c766`. With that, chunk 13 conflicts in two files.
- #90 was closed when #81's branch was removed. It goes on as **#124** with the same head `69fa0f66`.

## Our resolutions, to repeat in the real merge

1. `core/bar.blood`, `App.bar_save` (mechanical): both sides. `a.take_half()`, then `if a.entry_save() { a.bar_close(false) }`
   `else if !a.book.accepts_todo(a.bar.list) { a.unfold(.Lists) }`.
2. `core/card.blood`, `App.draft_out` (mechanical, but mind the order): take 05's side and put our filter line after `was_kept`:
   `if keep && !was_kept { a.let_in(f.was.id) }`. 05 replaced `f.kept = keep` by `std.mem.replace`.
3. `core/card.blood` with #124: take 05's side, but call `a.keeps(f, i)`. Delete 05's `App.is_wanted`; `App.keep_fresh` calls `keeps` too.
4. `core/deeds.blood`, `App.deed`, without a conflict but it doesn't compile otherwise:
   - `.New` and `.Land { .. }` join `.Commit | .Below | .Insert | .Aside` as `.Leave`.
   - `.Hold`, `.LetGo`, `.GiveUp` are `.Look`.
   - `.SwapAll { .. }` has a field now, and stays `.Do { what: .Replace }`.
   - `.Sync { .. }` (#124) is `.Look`. Whoever of #105 and #124 lands second needs this line, not us.
5. `core/random_tests.blood`: `.SwapAll` needs `shown: .Some(zonu.find.Snapshot { .. })`. For that `zonu.find.one_line` lost its `priv`.
6. New `view/card_undo_tests.blood` (two tests, pass). Take it along.

Between #125 and #105, not ours: the three test files above (mechanical), and `mut a` / `mut a.deletions` in
`core/undo_stress_tests.blood`, `core/undo_trash_tests.blood`, `view/card_tests.blood`. Rule 3 of #125 (a redone deletion gets a new
number, in `History.walk`) is not in here.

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

"tested" means a test in this branch covers it; the others follow from reading `App.deed`.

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

- **For sync:** a new to-do that had something in it was saved, so it may have been uploaded. If it is emptied again or its `Add` is undone, it
  leaves the book without going through the Trash. The engine has to treat that as an erased to-do. Not checked against #87.
- **For sync:** what it brings into the book comes without a message, so it has to end or cut the history (`App.end_history`).
- Undo of a new to-do doesn't bring back a tag filter that was cleared to show it. The filter isn't part of the book.
- Not run: `sync/test.sh`, `mac/menu_test.sh`, `mac/script_test.sh`, a real window.

## State

Step 4 is committed without conflicts: check ok, lint 0, and `blood test` says `ok listed=0 picked=1446 executed=1151 passed=1446 failed=0 skipped=0 refused=0 cached=295`.
Next: wait for #105, #125 and #124 to be in main, merge main into `parity/13-card-3`, and repeat the resolutions above.
