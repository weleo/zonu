# 08 · Logbook, Trash and canceled items

These 21 IDs refer to the Source column in [the comparison](../things3.md#logging-and-trash).
The storage, undo and focus rules below are Zonu decisions.

## Build order

After 01–05, put new logic in `core/logbook.blood` and `core/trash.blood`. Use `core/many.blood`
and 05 for undo, `view/settings.blood` for logging, 08's block in `core/words.blood` for English and
German, and one nested message and short arm in `core/app.blood`. See the
[shared-file rules](../things3.md#shared-files-and-how-to-stay-out-of-each-others-way).

- 03 owns `Place`. Extend its membership rules so pending finishes stay visible at home and enter
  Logbook only once logged. Apply the same test to reveal, search, folded rows and sharing.
  Use 04's row/header slots for history, disclosures and actions.
  Supply counts to 03/09 and checkbox states to 06/13. No edits to page, rows, sidebar or `core/pick.blood`.
  Use 24's light/dark values, append only in `view/look.blood`. Navigation is instant, motion at most 200 ms.
- In `core/pop.blood` write the to-do menu first. Include Complete or Reopen, Cancel, Log Completed
  and Delete. Take date/tag actions from 06/11. After 08 merges, 09 adds its commands and project/area
  menus. Expose the same operations to scripting via its owner and to 17 for drag and drop.

## Finish or reopen

See [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) and
[Mac release notes](https://culturedcode.com/things/support/articles/1100684/) for T-35, T-106, T-107,
T-109 and K-16. Activate `cancel` in `core/keys.blood` and reuse `complete`. Honour Classic and overrides.

| Action | Result |
| --- | --- |
| Click the box or ⌘K | Complete open items. If all selected items are finished, reopen them. Show a tick for done. |
| ⌥-click, ⌥⌘K or Cancel | Cancel the open items. For an already done item keep its finish minute when changing to canceled. If all are canceled, reopen them. Show × and strike the title. |
| Untick or Reopen | Return to open, remove the finish time and cancellation mark, recompute membership and alarms. |

Use `Todo.set_state` and `List.set_state` with `Open`, `Done { at }` or `Canceled { at }`.
`done_at` is the actual local minute and `canceled` is `.Some(.Yes)` only for cancellation.
Clear `Todo.fresh` on finish. Reconcile #76's notices and snoozes on every transition. Ring once for
completion only. Restore focus to the nearest surviving row and announce the outcome.

A focused Markdown task keeps its own shortcuts. In a checklist apply them to the focused or selected
steps, skipping the blank draft. `Step.done` is true for both finishes, `Step.canceled` is an optional
`Mark`. Reopening clears both. `Book.step_out` already keeps canceled state. Steps stay with the parent.

For a plain series, finishing an open occurrence either way produces one successor through the
`Book.set_done` path. Changing finish kind, logging and deleting produce none. Reopen through the existing
`next` / `made` checks. Take back only an untouched open successor. Keep edited successors and one
continuing series. Check links into Trash before rejoining. 09 handles whole-project finishes separately,
12 owns template generation.

## When an item leaves its list

L-48, L-49 and K-17 use the [logging commands](https://culturedcode.com/things/support/articles/2785159/)
and [release history](https://culturedcode.com/things/support/articles/1100684/). See the
[#73 format](../../data-format.md#added-after-030). Logging changes visibility, never the finish time.

- Settings → General uses `Prefs.log`. `.AtOnce` (default) logs each finish immediately.
  `.Daily` logs through yesterday's last local minute on day change, launch and wake.
  `.ByHand` waits for Log Completed. Finished items waiting to be logged stay in their lists,
  visibly finished, without contributing to open counts or firing reminders.
- Activate `log` (⇧⌘Y). The menu, context command and Log Now button log **all** pending finishes,
  including canceled items and projects, even outside the current selection. Disable when none remain.
  Undo and redo the batch together. The automatic daily pass is idempotent and creates no undo entry.
- **Since sync, `pending` alone decides** and the cutoff below only matters to 0.4.0, see [the Logbook](../../sync.md#the-logbook).
- `Book.logged` is an optional inclusive local-minute cutoff. `.None` means no cutoff. Neither absence
  nor zero proves a legacy file. Never advance the cutoff on opening a manual book. Older files already
  default to At Once. On leaving At Once cover all existing finishes with the cutoff. Switching to
  At Once flushes pending items. On entering Daily apply its boundary. Never move the cutoff backwards
  on a clock change.

**Model prerequisite for exact manual logging.** Finish A at 23:59, log it, then finish B at 23:59.
A stays logged and B stays pending, including after relaunch. #73's cutoff alone cannot express this.
Never advance B's `done_at` to tomorrow. Before building this path, land a separate model PR per the
[plan](../things3.md#additions-to-the-saved-file). One option is a default-empty set of pending IDs
for finishes at or before the cutoff, including after clock rollback. On a new finish in a delayed mode
record the exception if needed. Clear it on logging or reopening. Daily clears only eligible exceptions.
Preserve it through Trash and restore, remove on permanent erasure, and undo it with the cutoff.
Cover ID repair, copies, backups, older books and sync mapping in that PR. Route every finish and log
command through the same rule, including notifications and scripting. Coordinate with 19 on its
log and restore commands and with sync on new fields. #82 already maps the cutoff and mode.
No new fields in this UI chunk.

## Reading the Logbook

See [default lists](https://culturedcode.com/things/support/articles/4001304/),
[Quick Find](https://culturedcode.com/things/support/articles/2803584/) and
[headings](https://culturedcode.com/things/support/articles/2803577/).

- **L-08, L-36, T-110.** Keep history indefinitely. Sort newest finish first with stable ties.
  Show Today and then months with years, omitting empty groups. Include even clock-skewed entries
  in their actual month. Show the full date on each row and the time in 09's Get Info.
- **L-36c, L-19.** A logged project appears once with its children inside. Hide a zero child count.
  Logged Projects (`logged-projects`) shows just these projects. 16 supplies search navigation.
- **L-31a.** In a project, fold logged to-dos and archived headings at the foot. Use the heading's
  `archived` minute and 10's grouping. Return or click toggles the disclosure. Reopening the project
  exposes its children in the project again, preserving individual finish states.

## Delete, inspect and restore

[FAQ](https://culturedcode.com/things/support/articles/2967034/),
[AppleScript](https://culturedcode.com/things/support/articles/4562654/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) cover the Trash behaviour.

1. **L-09, L-51, P-31.** Delete from the selection or context menu, including ⌘A then Delete in
   Logbook. Move each record once, excluding children already included in a selected project.
   A `TrashedTodo` holds `at` and `todo`. A `TrashedList` holds `at` and `it`, a `Whole` with
   `list`, `headings` and **all** its `todos`. Append to `Book.trash.todos` or `Book.trash.lists`.
   Remove live rows, order references and alarms together. Never delete Inbox or a loose list this way.
   09 handles area deletion. Guard linked templates until 12 can preserve them.
2. **L-37, L-43b.** Merge both collections newest deletion minute first, with stable ties. Count
   top-level entries, one per project, suppress zero. The Things 3 Trash count is [unverified].
   Use the same count convention for 09's Later Projects entry. Return or double-click opens a
   read-only preview with Put Back. Keep an empty page visible with Empty Trash disabled.
3. **L-52.** ⌘Z reverses deletion, including position. Put Back restores the original live destination
   when valid. For a missing or finished parent use the global loose list for scheduled, Anytime,
   Someday or reminder-bearing to-dos. An undecided unscheduled one can return to Inbox. Drop an
   invalid heading with `heading = .None`. Restore a whole project at top level if its area vanished.
   A drag out to a valid destination uses the same operation with an explicit target. Apply 09's
   Inbox confirmation if it would discard a start or reminder. Recheck IDs, links and targets before
   mutation. Preserve dates, finish state, file paths and unknown fields. If a wrapper has extra data
   that cannot survive unwrapping, leave it intact and explain. Never silently overwrite an existing ID.
4. **L-52a.** Always confirm Empty Trash with the item count and “Empty Trash” / “Papierkorb leeren”.
   Focus Cancel initially. Escape changes nothing. On confirmation erase the entries and invalidate
   undo **and redo** paths that could resurrect them. Preserve unrelated history, `Trash.more`,
   backups and external files. No expiry, modifier bypass or undo for permanent erasure.

Make each reversible batch one 05 operation. Test same-minute and midnight finishes, manual restart
and undo, repeat successors, project deletion and restore across save, missing parents with reminders,
unknown data, and emptying followed by undo/redo.
