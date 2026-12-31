# 10 · Headings

Use the 19 IDs below to look up the Source column in [the comparison](../things3.md#headings).
The delete confirmation, clipboard syntax and Zonu typography choices below are Zonu’s.

## Build order and split

After 01–05, 04 (multi-kind rows) and 09 (projects, Move picker, finish dialog), put portable
heading operations in new `core/headings.blood` (no `ui.` or screen points). Extend `core/pick.blood`
for mixed to-do/heading selection and drag landing, `core/share.blood` for heading copy/paste and
duplication, and `core/pop.blood` for the heading context menu. Keep one nested message and short arm
in `core/app.blood`, English/German strings in 10’s block of `core/words.blood`, and named light/dark
values appended only in `view/look.blood`. No `mac/` code is needed; 10 is pure `core/` + `view/`.

- Follow the [shared-file order](../things3.md#shared-files-and-how-to-stay-out-of-each-others-way).
  Take `view/page.blood` and `view/rows.blood` **after 07 and before 17**, and `core/pick.blood`
  **after 04 and before 17**. Land `core/pop.blood` after 08 and 09. Only 03 changes `Place`.
- Activate `heading` (⇧⌘N, K-06) and `group` (⌥⇧⌘N, K-07) in `core/keys.blood`. Reuse `move` (⇧⌘M),
  `duplicate` (⌘D), `up`/`down` (⌘↑/⌘↓), `copy`, `paste` and `delete`. Honour Classic and overrides.
- **Saved fields.** None to add. `#73` already provides `Book.headings: Vec<Heading>` (`id`, `list`,
  `title`, `archived: Option<i64>`, `more`) and `Todo.heading: Option<u64>` in
  [core/model.blood](../../../core/model.blood), repaired by [core/mend.blood](../../../core/mend.blood)
  and remapped in [core/share.blood](../../../core/share.blood) (`copy_project`). Order in
  `Book.headings` defines display order within each project.

## Creating and editing headings

See [headings](https://culturedcode.com/things/support/articles/2803577/),
[Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/),
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) and
[3.1 blog](https://culturedcode.com/things/blog/2017/07/things-3-1-repeating-to-dos-date-parsing/)
for P-32, P-33, T-101, K-06 and K-07.

- **Scope (P-32).** Headings live only inside open projects (and repeating project templates via 12),
  never in Inbox, areas, loose lists or smart lists. A heading carries only `title` and `archived`:
  no notes, dates, tags or checkbox. On a project page, draw unheaded active to-dos (`heading == .None`)
  first, then each unarchived heading (`archived is .None`) in `Book.headings` order followed by its
  active to-dos in `Book.todos` order. Keep typographic heading rows on Zonu’s calm page with purple
  selection/focus accents instead of dark pills.
- **New Heading (P-32, K-06).** ⇧⌘N, File → New Heading, the project toolbar button, or dragging
  13’s Add button to the project’s left edge inserts a heading below the selected row (or at the end
  of active sections when nothing is selected) without silently claiming existing to-dos beneath it.
  Focus the inline title: Return commits a trimmed non-empty title; Escape or blur on an empty new
  heading discards it with no undo entry. Return or double-click on an existing heading renames it in
  place; Escape reverts.
- **New Heading with Selection (P-33, K-07).** ⌥⇧⌘N or holding ⌥ in File → New Heading with Selection
  is enabled when one or more active to-dos in the project are selected (disabled if a heading or
  logged row is in the selection). Inserts a heading at the first selected to-do’s position, sets
  `Todo.heading = .Some(id)` on the selected to-dos in their existing order, and focuses the title.
  Canceling or leaving the title blank reverts creation and assignments together.
- **Repeating to-dos under headings (T-101).** Ordinary repeating to-dos and 12’s templates preserve
  `Todo.heading` so each generated copy lands under the same heading; if the heading is later
  archived or removed, clear `heading` to `.None` on the template and on open copies. Logged copies stay
  under an archived heading.

## Selection and dragging

See [headings](https://culturedcode.com/things/support/articles/2803577/),
[moving](https://culturedcode.com/things/support/articles/9651894/),
[Stage Manager post](https://culturedcode.com/things/blog/2022/10/things-for-ipados-16-and-macos-13/)
and [Mac notes](https://culturedcode.com/things/support/articles/1100684/) for P-34, P-34a, P-34b,
Q-14a and Q-16a.

- **Mixed selection (P-34b, Q-14a).** Extend `core/pick.blood` and `App.visible` to carry typed row
  IDs (to-do or heading) in projects. Plain click, ⌘-click, ⇧-range and ↑/↓ walk both kinds.
  On a mixed heading + to-do selection, enable only shared actions (Move to another project, Copy,
  Delete) and disable to-do-only commands (When, Deadline, Complete, Tags).
- **Drag or nudge a heading (P-34).** Dragging a heading (or pressing ⌘↑/⌘↓ on one) moves the
  heading together with all of its to-dos—including folded later items—by reordering `Book.headings`
  within the project while keeping each child’s `Todo.heading` intact. Motion stays within 200 ms.
- **Heading above loose to-dos (P-34a, Q-16a).** Dragging a heading above unheaded to-dos at the top
  of a project moves it to the top of the project’s headings and assigns `Todo.heading = .Some(h.id)`
  to the loose to-dos now sitting under it, as one 05 undo step. Conversely, dragging a to-do above
  the first heading clears its `heading` to `.None`; dropping a to-do under another heading updates
  its `Todo.heading`.

## Menu, move, duplicate, convert and clipboard

See [headings](https://culturedcode.com/things/support/articles/2803577/),
[moving](https://culturedcode.com/things/support/articles/9651894/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for P-35, P-37, P-37a, P-37b,
P-38 and Q-25c.

- **Context menu (Q-25c).** Right-click on a heading or click its trailing `•••` button for: Rename,
  Move…, Duplicate, Convert to Project, Archive, and Delete.
- **Move (P-35).** Move… (⇧⌘M, reusing 09’s popover) or dragging a heading onto a project in the
  sidebar accepts **other open projects only** (rejecting Inbox, areas, smart lists, Trash and the
  current project). Moves the heading (`Heading.list = target`) and all of its to-dos (active, later
  and logged children) to the end of the target project, keeping `Todo.heading`, relative order and
  `more`. If the target is a repeating project template (12), route through 12’s date-strip rule.
- **Duplicate (P-37).** ⌘D or Duplicate creates a sibling heading right after the original and copies
  its open and later to-dos with fresh IDs (heading, to-dos, steps, files, comments), `created = now`,
  and `next`/`made`/`fresh`/`template`/`repeat`/`rule` cleared per 09’s to-do duplicate while
  preserving `more`. Logged children stay with the original only (exact Things 3 handling of logged
  children on heading duplicate is [unverified]).
- **Convert to Project (P-38).** Creates a new open project directly after the source project in the
  same area (`Book.place` with `Book.spot_of`, `name = heading.title`, `created = now`), moves all to-dos of
  the heading into it with `heading = .None`, removes the heading, and opens the new project. Guard
  unknown `Heading.more` that cannot move cleanly by explaining before mutating.
- **Copy and paste (P-37a, P-37b).** Copying a selected heading (`⌘C`) writes its title and children
  in Zonu’s text format (`core/share.blood`) as a `## Heading` line after a blank one, the spelling that
  #83’s `core/export.blood` and `core/import_text.blood` use. Teach `is_ours` and `read` that line, also
  for a heading with nothing under it, and escape a page or section title that starts with `## `. Older
  versions skip the line when to-dos follow it. Update
  [the format guide](../../data-format.md#out-and-in-as-text). Pasting into a project recreates
  the heading and its to-dos; pasting into a non-project flattens to-dos without headings. With a
  heading selected, ⌘V / ⇧⌘V of plain or checklist lines inserts the new to-dos directly under that
  heading (`heading = .Some(h.id)`), keeping Zonu’s taken decision that dates typed/pasted in plain
  external lines set Deadline (`due`) while Zonu-copied text preserves literal titles.

## Archive and delete

See [headings](https://culturedcode.com/things/support/articles/2803577/),
[Shortcuts](https://culturedcode.com/things/support/articles/9596775/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for P-39, P-39a and P-40.

- **Archive (P-39, P-39a).** Allowed only when no open (including later/Someday) to-dos remain under
  the heading. When none remain, set `Heading.archived = .Some(minute)` and move it with its logged
  to-dos into the project’s folded logged section (08, L-31a). If open to-dos remain, prompt with
  09’s project-finish dialog (Mark Open To-Dos as Completed, Mark as Canceled, or Cancel; guard
  unresolved repeating work until 12 handles it). Reopening a logged to-do under an archived heading
  detaches it (`heading = .None`) into the active project so an archived heading never holds open work.
- **Delete (P-40).** In Things 3, Shortcuts deletes open to-dos with a heading while archived headings keep
  logged to-dos; the Mac confirmation dialog is [unverified]. In Zonu: deleting a heading with no open
  to-dos removes it at once (undoable) and keeps logged ones with `heading = .None`. Deleting a heading with
  open to-dos asks once: **Delete Heading & To-Dos** (moves open to-dos to 08’s Trash, keeps logged to-dos
  in Logbook with `heading = .None`, removes the heading), **Remove Heading Only** (clears `heading = .None`
  on all its to-dos), or **Cancel**. Deleting an archived heading removes only the heading label, keeping
  logged to-dos.

## Acceptance checks

Every mutation above is one 05 undo/redo step. Test `Book.mend` heading-list consistency, dragging a
heading above loose to-dos and undoing, moving a heading across projects with open + later + logged
children, duplicating fresh IDs without leaking repeat links, Convert to Project + undo, Archive with
open/later/done to-dos, Delete preserving logged history + Trash + undo, clipboard round-trip and
pasting under a selected heading, unknown `Heading.more` preservation, and VoiceOver heading roles.
