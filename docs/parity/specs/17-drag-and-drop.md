# 17 · Drag and drop, selection and moving

Use the 26 IDs below to look up the Source column in
[the comparison](../things3.md#drag-and-drop-inside-the-app). Force-Touch hover fallback, file drops
as attachments, trackpad swipe arbitration and external payload bounds below are Zonu’s.

## Build order and split

Depends on 05 (undo), 06 (When/Deadline), 07 (Upcoming days & flat Today), 08 (Trash & Logbook),
09 (areas & projects), 10 (headings) and 13 (open-in-place card). Follow the
[shared-file order](../things3.md#shared-files-and-how-to-stay-out-of-each-others-way): take
`core/pick.blood` **after 10**, `view/page.blood` and `view/rows.blood` **after 10 and before 24**,
and `view/sidebar.blood` **after 09 and before 24**. Only 03 changes `Place`.

- **`core/` (portable).** Extend `core/pick.blood` (typed targets, multi-item `Act`, two-step `⌘A`,
  jump/extend/top/bottom selection & reorder, Upcoming day drop, sidebar multi-selection) and
  `core/arrange.blood` (multi-project/area drag, sidebar built-in drop targets, list hover-open).
  Add a new portable `core/clipboard.blood` (no `ui.` or screen points) for structured internal
  copy/paste/Move-Here snapshots and external drop parsing, reusing `core/share.blood`,
  `core/caught.blood` and `core/markdown.blood:goes`. Keep one nested message and short arm in
  `core/app.blood`, and English/German strings in 17’s block of `core/words.blood`.
- **`view/`.** Extend `view/page.blood`, `view/rows.blood`, `view/sidebar.blood` and
  `view/window.blood` for target highlights on all built-in places/areas/days, multi-row drag badge,
  sidebar multi-select and outgoing drag start. Append named light/dark values only in
  `view/look.blood`. Motion stays within 200 ms; navigation is instant. Leave final polish to 24/25.
- **`mac/` and host glue.** Implement `zonu_drag_*` in the reserved `mac/drag.m` (already in
  `package.blood`) and wrap it in new `drag.blood` (uncommenting `zonu.drag.Drag` in both service
  lists of `main.blood`) for outgoing `NSDraggingSession` text drags, Dock-icon drops
  (`kAEOpenDocuments` plus `CFBundleDocumentTypes` in `mac/Info.plist`). The one reader of horizontal
  trackpad swipes came with 26: `core/swipe.blood` and `view/swipe.blood`. Extend `mac/drop.m` and `drops.blood` beyond
  `NSPasteboardTypeFileURL` to accept plain text, URLs, webarchives and Mail messages (`message://`).
  `package.blood` names each `zonu_drop_*` symbol, so give new native functions a `zonu_drag_*` name.
- **Saved fields & sync.** None. All target fields (`when`, `due`, `tags`, `heading`, `loose`,
  `today`, `trash`) already exist from #73/#92. Internal clipboard/Move-Here state stays in memory
  and on the pasteboard, never in `zonu.json`. Nothing is parked for the Apple developer account.
- **Keys (`core/keys.blood`).** Activate `first` (`⌥↑`, K-18), `last` (`⌥↓`, K-19), `extend-first`
  (`⌥⇧↑`, K-22), `extend-last` (`⌥⇧↓`, K-23), `move-here` (`⌥⌘V`, K-26), `top` (`⌥⌘↑`, K-29) and
  `bottom` (`⌥⌘↓`, K-30). Keep `copy`/`copy-list` (K-13), `paste`/`paste-list` (K-14) and `select`
  (K-24). Honour Classic (`⌥↑`/`⌥↓` stay `up`/`down` in Classic; K-18/K-19 stay unbound there) and
  user overrides. Never steal `Space` from 13 or `⌘↑`/`⌘↓` from text fields. Escape cancels `a.drag`
  and `a.carry` before closing cards/popovers or clearing picks.

## Selection, batch actions and keyboard moving

See [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/),
[Moving items](https://culturedcode.com/things/support/articles/9651894/),
[Tags](https://culturedcode.com/things/support/articles/2803581/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for Q-14b, Q-15, K-18–K-24,
K-29 and K-30.

- **Jump, extend and two-step Select All (K-18, K-19, K-22, K-23, K-24).** Outside text fields:
  `⌥↑`/`⌥↓` select the first or last selectable row; `⌥⇧↑`/`⌥⇧↓` extend the range from the current
  anchor to top or bottom. `⌘A` first selects all selectable rows in the focused row’s current
  section (heading group, Today vs This Evening, Upcoming day, or Anytime group); pressing `⌘A`
  again selects every selectable row on the page. With no focus, `⌘A` selects all at once.
- **Move to top / bottom (K-29, K-30).** In reorderable lists (projects, Inbox, flat Today/This
  Evening, sidebar), `⌥⌘↑`/`⌥⌘↓` move the selected to-dos (or headings with their children per 10)
  to the top or bottom of their current section (or list when already at section edge, [unverified]),
  preserving relative order in one 05 undo step.
- **Act on the whole selection (Q-15).** Extend `core/pick.blood:App.act` so When, Deadline, Move,
  Tags (11), Complete, Cancel (08), Duplicate (09), Star, Copy and Delete apply atomically to all
  selected to-dos as one 05 undo step. On mixed to-do/heading/project selections, enable only shared
  actions (Move, Copy, Delete) and disable incompatible ones. Never materialize inherited tags (11).
- **Multi-select in the sidebar (Q-14b).** Support `⌘`-click and `⇧`-click across areas and projects
  in `view/sidebar.blood` (excluding built-in places). Dragging or invoking context-menu actions
  (When, Deadline, Tags, Complete, Cancel, Delete, Move into/out of area) applies to all selected
  projects/areas together; if an area and its own projects are both selected, act on the area once.

## Dragging within Zonu

See [Moving items](https://culturedcode.com/things/support/articles/9651894/),
[default lists](https://culturedcode.com/things/support/articles/4001304/),
[gestures](https://culturedcode.com/things/support/articles/2803582/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for L-34b, P-58a–P-58d and
Q-16b.

| Dragged item | Drop target | Result (one 05 undo step) |
| --- | --- | --- |
| To-do(s) | Upcoming day section (L-34b) | Sets `when = .Some(.Day { day, evening: false })` on that exact day, preserving reminder time-of-day (06). Rejects week/month buckets without a day. |
| To-do(s) | Sidebar built-in list (P-58a) | **Today**: start today (clears `fresh`); **Upcoming**: opens 06’s When popover, as Things does; **Anytime**: `.Anytime`; **Someday**: `.Someday` (confirms reminder loss per 06); **Trash**: trashes (08); **Inbox**: clears `when` and reminder after 06 confirmation, preserving `due`; **Logbook**: completes via 08; **Starred** (Zonu accent): sets `starred = true`. |
| To-do(s) | Sidebar area (P-58b) | Moves to that area’s single loose list (`Book.loose_list(area_id)`), clearing `heading`. |
| To-do(s) | Today ↔ This Evening | Toggles `evening` and inserts at drop index in `Book.today` (07). |
| Project(s) | Sidebar built-in list (P-58c) | **Today** / **Someday** / **Anytime**: sets `List.when` (never rewrites child dates); **Upcoming**: opens When popover; **Trash**: trashes whole project (08/09). Rejects Inbox and Logbook unless completing via 09. |
| Heading | Sidebar project (10) | Accepts other open projects only; moves heading + all its children. Rejects built-in lists/areas. |
| Trash item(s) | Any valid sidebar list | Restores via 08’s Put Back with explicit destination. |

- **Spring-loaded open while dragging (P-58d, Q-16b).** Things 3 opens a sidebar project or area on
  a Force Touch press. Zonu supports Force Touch where available and also opens any hovered sidebar
  area, project or built-in list after a 500 ms dwell (extending `core/arrange.blood:hold_over`), so
  every pointer and mouse can drop directly into an exact gap or heading. Canceling the drag
  restores the previously open place if the user did not drop.

## External drops, Dock drops, dragging out and copy/move

See [From other apps](https://culturedcode.com/things/support/articles/2803569/),
[Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/),
[3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for T-120, Q-01c, Q-17–Q-18,
K-13, K-14 and K-26.

- **Drop into a list (Q-17, Q-17b, T-120).** Dropping text, web URLs, Mail messages or Finder files onto
  a list gap, empty list space or sidebar destination creates new to-dos at that spot (with the target’s
  list/area/heading/When). Multi-line text obeys `MOST_LINES = 100` and `LONGEST_LINE = 10_000`. Multiple
  emails or files create one to-do each (capped at 100). Web/Mail drops put the title/subject in `title`
  and a validated Markdown link (`[Title](url)` or `message://`) in `note`. **Zonu accent for files:**
  dropping Finder file(s) onto a row or open card attaches them by path (`core/files.blood`) as today;
  dropping onto a list gap creates a new to-do named after the file with it attached by path, as the
  comparison asks (`Q-17b`). Never write a `file://` link into a note. ⌥-click and ⌥Return keep revealing
  an attached file in Finder. Per the taken decision, dates in plain dropped external text keep Zonu’s
  Deadline (`due`) behaviour; URL/Mail/file titles stay literal.
- **Drop into an open to-do (Q-17a).** Dropping text or links onto an open card’s note appends to
  `note` (as Markdown links for URLs/Mail); dropping onto the checklist appends steps using 13’s
  multiline paste rules; dropping files attaches them. Validate every external URL with
  `core/markdown.blood:goes` and `core/caught.blood` (safe schemes only, reject bidi/control chars
  and userinfo credentials, never repair malformed URLs).
- **Drop on the Dock icon (Q-01c).** Accept dropped files, URLs, Mail messages and text via
  `CFBundleDocumentTypes` + `kAEOpenDocuments` (or Services fallback), creating Inbox to-dos with
  the same sanitizer and caps, without stealing focus unless Zonu was not running.
- **Drag out as text (Q-18).** Dragging selected to-dos, headings or projects outside the window
  starts an `NSDraggingSession` carrying `NSPasteboardTypeString` from `core/share.blood:lines`.
- **Rich copy, paste and Move Here (K-13, K-14, K-26).** `⌘C` outside text fields writes both plain
  text (for other apps) and an internal structured snapshot (preserving `when`, `due`, `starred`,
  `remind`, `tags`, `steps`, `note`, `comments`, `files`, headings, projects and source IDs).
  `⌘V` inside Zonu pastes a full duplicate with fresh IDs (remapped headings/steps, repeat links
  cleared per 09/10/12) into the current place/heading, falling back to `core/share.blood:read`
  when the system clipboard changed externally. `⌥⌘V` (Move Here) moves the surviving original
  items to the current place/heading in one undo step instead of duplicating, and clears the move
  source once moved (re-enabling normal paste); if originals were deleted or the clipboard changed
  externally, `⌥⌘V` does nothing with a brief notice.

## Trackpad swipes (M-01, M-02)

See [gestures](https://culturedcode.com/things/support/articles/2803582/) and
[3.12.2 iPad post](https://culturedcode.com/things/blog/2020/04/the-ipad-the-keyboard-and-the-mouse/).
Things 3 uses horizontal two-finger swipes on the Mac for the sidebar (`Q-20b`) and swipes rows on
iPhone and iPad. Zonu splits them by where the swipe starts (decided). A dominant horizontal
two-finger swipe (`|dx| > 2|dy|`, threshold ≥ 32 pt) starting directly over a closed selectable row
triggers **swipe right → open 06’s When popover** (`M-01`) and **swipe left → toggle row selection**
(`M-02`), disabled while a card, text field or popover is open. Swipes that start on the sidebar, page
header or empty list background belong to 26 (`Q-20b`, sidebar show/hide) and 16 (`M-04`, left-edge
Back). The start point decides for the whole swipe. 26 added the reader; one that starts on a
to-do arrives in `App.swiped` as `SwipeFrom.Row` with its id, where nothing happens yet.

## Acceptance checks

Every drag, drop, batch action, paste and Move-Here is one 05 undo/redo step. Test all sidebar/day
drop matrix cells (including Inbox/Someday reminder confirmations, Trash Put Back, area loose lists
and repeating-project date-strip guards), two-step `⌘A`, `⌥↑`/`⌥↓`/`⌥⌘↑`/`⌥⌘↓` in Default vs
Classic, rich `⌘C`/`⌘V`/`⌥⌘V` (preserving all fields without leaking repeat links, stale-ID and
external-clipboard guards), hostile external/Dock URL & line-count sanitization, and 60 fps drag
hit-testing on a 5,000-item book. Check swipes, highlights and the hover delay by hand.
