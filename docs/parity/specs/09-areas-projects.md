# 09 · Areas and projects

The 47 IDs below point to the Source column in [the comparison](../things3.md#areas-projects-headings-and-tags).
The layout, fallback choices and data safeguards are Zonu’s.

## Build order

After 01–05, split this chunk into working increments. Start with `core/project.blood`, `core/arrange.blood`
and `core/counts.blood`. Add `view/header.blood`, `view/move.blood` and symbols in `view/symbols.blood`.
Use one nested message and short arm in `core/app.blood` and 09’s English/German block in `core/words.blood`.
Keep geometry in the view and use 24’s light/dark values. Append only in `view/look.blood`.
Navigation is instant and motion lasts at most 200 ms.

- Only 03 adds places. Use its area, project, All Projects and Later Projects destinations.
  Supply 04’s header and project rows by stable ID. Coordinate the header slot
  with 11. If the row is still a caption, get a selectable row from 04 or 06 before wiring controls.
  Leave `view/page.blood`, `view/rows.blood` and `core/pick.blood` to their [owners](../things3.md#shared-files-and-how-to-stay-out-of-each-others-way).
- Take `view/sidebar.blood` after 03 and before 17. Land `core/pop.blood` **after 08 merges**.
  Use 06 for dates, 08 for finishing, logging and Trash, 11 for tags and 13 for Find in Text.
  Connect these as they land. Later, 07 supplies date pages, 10 heading actions, 15 Quick Add,
  16 navigation, 17 general drags and 27 new windows. Leave command and sync files to their owners.

## Areas and sidebar

[Areas](https://culturedcode.com/things/support/articles/6037627/) and
[Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) describe the entry points.

- **P-01, P-02, P-02a, P-09.** A `Folder` is an area with a name, tags and disclosure state, never
  finished. Show active projects first, then its own to-dos. Fold future and Someday projects and
  to-dos under Later Items. Keep an empty area usable with New Project and New To-Do.
- **P-56.** Use the [saved model](../../data-format.md#added-after-030). A project is a `List` other
  than Inbox with `loose = .None`. A list marked `.Some(.Yes)` holds direct to-dos of its `folder`
  or, for `folder = 0`, those outside any area or project. Reuse 03’s loose-list lookup, creation
  and repair. Its draft (#84) provides `Book.loose_list`. Never create a second one for a destination.
  Hide these containers in sidebar and pickers only. Keep `Book.order` for top-level areas/projects,
  `Book.inside` order within areas and the full ordering used by `Book.settle`. Filtering never moves data.
- **P-60, P-10, P-07.** File and the sidebar footer offer New Project and New Area. The area toolbar
  and ⌥⌘N create inside the open area. Focus the title. Return commits a nonblank name, Escape cancels
  creation or restores the old name. Rename inline in header or sidebar. Keep IDs and contents.
- **K-88, K-89.** Below fixed lists show bold areas with indented active projects and standalone
  active projects. Clicking a title opens its page. A triangle toggles `Folder.open`, ⌘-click applies
  the same change to all, ⌥⌘-click opens only this area. Left and Right collapse and expand.
- **P-08.** Confirm deletion with counts. There is no area record in Trash. Remove the area, sending
  open projects and open direct to-dos to 08’s Trash. Preserve finished projects outside the area.
  Before trashing open containers, rehome finished children and finished direct items in the global
  loose list, clearing invalid headings and retaining history, including pending finishes. Keep logged
  records in Logbook. Detach stale folder references. Guard linked templates and unknown data that
  cannot be preserved. Undo restores the whole area and original positions in one step.
  Direct project deletion instead sends the whole project to Trash.

## Project page, dates and progress

**P-12, P-13.** Show the parent area link, progress control, editable title, menu, notes, tags and
dates, then headings and to-dos. Reuse #74’s [Markdown](https://culturedcode.com/things/support/articles/4438545/)
editor and 13’s note search. Return or double-click on a project row opens the page. A single click
selects it. Changing a project’s dates or tags never rewrites its children.

**P-15, P-15a, P-16, P-16a, P-59a.** From the header, selected row or sidebar context menu offer
When and Deadline, including the flag and ⇧⌘D. Share 06’s Today, This Evening, calendar, Someday,
Clear, reminder confirmation and [date logic](https://culturedcode.com/things/support/articles/2803579/).
`List.when` is `Option<When>`, `due` a separate optional day, `remind` an optional local minute and
`reminded` an optional `Mark`. Extend #76’s `core/remind.blood` and `remind.blood` for project identity,
delivery, snooze, withdrawal and click-to-open. A notification action must respect the finish dialog.
Show the deadline trailing in the sidebar, red from its due day. Truncate the title first.

| Rows | What appears where |
| --- | --- |
| P-21, P-22, L-10 | A future `Day` or `Someday` takes the project out of the active sidebar and its children out of Anytime. Show the count and a Later Projects entry, scheduled by date then Someday by area. Preserve explicit child dates. On start, wake or Clear, recompute from the saved order. |
| L-03a | The project itself appears once in Today when its start or deadline arrives, even if both match. Use 06’s evening rule and `Book.today` order. No saved project `fresh` flag. A deadline alone leaves a project active. Supply future dates to Upcoming and deadlines to Deadlines. |
| L-18, L-18a, L-18b | View → Go To → All Projects (`all-projects`) shows active and later projects in sidebar order, grouped by area. Offer New Project even when empty. Click or Return on Show Logged Projects toggles logged rows. Keep finished rows awaiting logging visible per 08. |

**P-17, P-59.** Use one original progress ring in the header, sidebar and project rows in place of a
count. The [reference formula](https://culturedcode.com/things/features/) is [unverified]. For Zonu
compute done divided by done plus open in one pass over `Book.todos`. Include later and logged children,
exclude canceled items and steps. Zero denominator means an empty ring. A full ring leaves the project
open. Use a dashed outline for later, a tick or × for finished, and announce the state and counts.

## Finishing a project

**P-19, P-19a, P-20, P-20a.** See the [Mac notes](https://culturedcode.com/things/support/articles/1100684/).
Use the circle, ⌘K or Complete. Use ⌥-click, ⌥⌘K or Cancel to cancel. A focused checklist or Markdown
task owns its keys first. Use `List.set_state` and 08’s logging, including delayed modes.

1. Count open children across the selection, including hidden and later ones. If none, finish immediately.
2. Otherwise ask once. The precise reference dialog is [unverified]. On completion preselect Mark as
   Completed and offer Mark as Canceled for the children. On cancellation preselect canceling the children.
   Escape backs out. Revalidate before applying. Leave already finished children alone. Never spawn an
   open successor into a finished project or silently end a series. Require moving unresolved repeating
   work out first until 12 handles it.
3. Undo restores the exact prior states and alarms. Reopen instead sets only the project to open.
   Restore its active or later position and expose its finished children under the project again,
   still finished. 08 suppresses independent Logbook rows only while their project is logged.

## Move, reveal and menus

Use [Move](https://culturedcode.com/things/support/articles/9651894/),
[headings](https://culturedcode.com/things/support/articles/2803577/) and
[Get Info](https://culturedcode.com/things/support/articles/8453951/). Activate `move`, `parent` and
`duplicate` in `core/keys.blood`. Classic retains ⌘L for New List and ⌘D for Complete.

- **Q-19, Q-19d, K-25.** ⇧⌘M, toolbar arrow or Move opens a searchable picker on an open to-do,
  selected to-dos or project rows in an area. Use contextual Move in the sidebar. Offer Inbox,
  areas and open projects to to-dos, areas to projects, and other open projects to headings via 10.
  Disable mixed types. Quick Add reuses this picker for its draft in 15.
- **Q-19a, P-36, Q-19b.** Focus search, preselect the first valid target. Use `zonu.search.fold` and
  match every token across names. Only show unarchived heading targets after typing, so `far prep`
  can match a project and its heading together. For an unmatched valid project name offer New Project
  where projects are valid. Arrows navigate, Return or click commits, Escape or outside click cancels.
  Create and move in one undo step. Revalidate the target, preserve selection order and skip no-ops.
- **P-57a, Q-19c.** Remove from Project/Area or No Project/Area puts to-dos in the global loose list.
  No Area sets a project’s `folder` to zero. Update `Todo.heading` only to a valid target in the
  destination list. Explicit moves to Inbox clear When and its reminder after confirmation, preserving
  Deadline. Cancel leaves all items untouched. Notify 06 for departures from Inbox.
- **K-65, T-125.** ⌘L reveals the selected to-do in its project or area, clearing hiding filters and
  unfolding its section. Get Info in the menu bar and context menu shows local creation and finish dates
  with times. Omit unavailable times, including `List.created` on older lists.
- **Q-25, Q-25a.** Right-click inside a selection preserves it, outside selects that row. Offer When,
  Move, Tags, Deadline, Repeat, Complete/Reopen, Cancel, Log Completed, Convert to Project, Remove,
  Duplicate, Delete, Share and Get Info as applicable. Project menus include No Area. Areas have
  rename, tags, creation, sharing and deletion where supported. Add Open in New Window with 27.

## Duplicate and convert

- **K-12, T-112, P-24.** ⌘D or Duplicate creates adjacent copies and selects them. For a to-do give
  it and its steps, files and comments fresh IDs, set creation to now, preserve note, tags, star, dates,
  checklist states, paths and unknowns. Start open and independent of any series. Clear `next`, `made`,
  `fresh`, `template`, `repeat` and `rule` on the copy. Avoid replaying old reminders. For a project
  reuse `zonu.share.copy_project` in `core/share.blood` with all headings, children, dates, unknowns
  and its template and link remapping. Exclude [repeating projects](https://culturedcode.com/things/support/articles/2693493/),
  Inbox, loose lists and Trash. 10 supplies heading duplication.
- **P-26.** [Convert to Project](https://culturedcode.com/things/support/articles/8491676/) takes one
  open, non-repeating to-do. Guard predecessor, successor and template links. Create a project in the
  same area with the title as name, note, direct tags, `when`, `due`, reminder and original creation
  minute in `List.created`. Set `List.changed` to the conversion minute. Translate the boolean
  `reminded` into an optional mark. Make each step a to-do in order with
  its own fresh ID, honoring done/canceled and preserving extra fields as `?step` like `Book.step_out`.
  A project cannot store a star, files or comments. If those or unknown fields would be lost, explain
  and leave the original intact. Replace the source only after validation. Open the resulting page.

Test deletion, move, finish, conversion and duplication across undo and save, including unknown fields,
reminders and repeat links. Check progress cost with many projects.
