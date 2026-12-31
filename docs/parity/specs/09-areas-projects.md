# Chunk 09: Areas and Projects — Interaction Specification

**Status:** Implementation-ready specification  
**Scope:** 47 manifest rows (`L-03a, L-10, L-18, L-18a, L-18b, P-01, P-02, P-02a, P-07, P-08, P-09, P-10, P-60, P-12, P-13, P-15, P-15a, P-16, P-16a, P-17, P-19, P-19a, P-20, P-20a, P-21, P-22, P-24, P-26, P-36, P-56, P-59, P-59a, P-57a, T-112, T-125, Q-19, Q-19a, Q-19b, Q-19c, Q-19d, Q-25, Q-25a, K-12, K-25, K-65, K-88, K-89`) plus cross-referenced aliases (`P-03, P-18, P-29, L-24, L-50`).  
**Primary Zonu touchpoints:** New `core/projects.blood` (or `core/area.blood` + `core/move_pop.blood`), new `view/project_head.blood` / `view/move_pop.blood` / `view/info.blood`, plus short arms in `core/app.blood`, and targeted updates in `core/arrange.blood`, `core/counts.blood`, `core/pop.blood`, `core/menu.blood`, `core/share.blood`, `view/sidebar.blood`, `view/page.blood`, `view/sheets.blood`, `view/symbols.blood`, `view/look.blood`, `core/lang.blood`.

---

## 1. Scope, Dependencies & Complete Row Coverage Matrix

### 1.1 Architectural Boundaries with Adjacent Chunks

Chunk 09 turns Zonu's `Folder` and `List` into full **Areas** and **Projects**, adds the **Move** popover, **All Projects**, **Later Projects**, **Convert to Project**, **Duplicate**, **Show in Parent List**, **Get Info**, and canonical **context menus**. It plugs into adjacent chunks via explicit contracts so branches merge cleanly:

| Adjacent Chunk | Ownership Boundary | Contract with Chunk 09 |
| --- | --- | --- |
| **Chunk 01** (Shortcuts table) | Unified shortcut table & Classic preset (`⌥⌘N`, `⌘K`, `⌘D`, `⌘L`, `⌘1`–`⌘6`, `⌘↑`/`⌘↓`). | Chunk 09 binds `K-12` (`⌘D`), `K-25` (`⇧⌘M`), `K-65` (`⌘L`) into Chunk 01's key table. `⌘D` is activated by Chunk 09 (was dormant since Chunk 01 moved Complete to `⌘K`). |
| **Chunk 02** (Saved file & model) | Adds saved fields with defaults to `List` (`note`, `tags`, `when`, `evening`, `someday`, `due`, `remind`, `reminded`, `created`, `changed`, `done_at`, `canceled`, `loose`, `fresh`), `Folder` (`tags`), `Todo` (`when`, `evening`, `someday`, `canceled`, `changed`, `tags`, `heading`, `fresh`), plus unknown-field preservation, `Book.mend`, `mend_ids`, `backups.checked`. | Chunk 09 consumes these fields; it adds no schema breaks and preserves Zonu 0.3.0 read compatibility (`version: 1`). |
| **Chunk 03** (Inbox & built-in lists) | Sidebar top tier (`Inbox`, `Today`, `Upcoming`, `Anytime`, `Someday`, `Logbook`, `Trash`, optional `Starred`), Inbox membership rules. | Chunk 09 owns the lower sidebar tier (`P-56`), `"X later projects"` (`L-10`), and the footer `+ New List` popover (`P-60`). |
| **Chunk 06** (When, Deadline & Today) | `When` popover (`⌘S`), `Deadline` popover (`⇧⌘D`), `This Evening`, `fresh` ("new in Today") mark, Today page layout. | Chunk 09 invokes Chunk 06's `When` and `Deadline` popovers for **Projects** (`P-15`, `P-15a`, `P-16`, `P-16a`) and renders project rows inside Today (`L-03a`). |
| **Chunk 07** (Upcoming, Anytime, Someday) | Upcoming, Anytime, Someday pages; folded `"Later items"` disclosure pattern (`⇧⌘E`, `L-24`). | Chunk 09 uses the same folded `"Later items"` disclosure in Area pages (`P-09`) and feeds Someday/future projects (`P-21`, `P-22`) into Upcoming, Someday, and out of Anytime. |
| **Chunk 08** (Logbook, Cancel & Trash) | `canceled` state, `Logbook` (`L-08`), `Logged Projects` (`L-19`), `Trash` (`L-09`), deleting a project (`P-31`), `Log Completed` (`K-17`), `core/pop.blood` baseline. | Chunk 09 routes deleted areas' contents (`P-08`) into Chunk 08's Trash, completes/cancels projects (`P-19`, `P-19a`, `P-20`) into Chunk 08's Logbook, reopens logged projects (`P-20a`), and extends Chunk 08's `core/pop.blood` menus (`Q-25`, `Q-25a`). |
| **Chunk 10** (Headings) | Creating, editing, reordering, archiving, and deleting headings inside projects (`⇧⌘N`, `⌥⇧⌘N`). | Chunk 09 defines the Move popover target protocol (`P-36`, `Q-19a`, `Q-19d`) with a pluggable heading-source hook (`book.headings` filtered to active, non-archived headings) and heading-duplication hook in `P-24` so Chunk 10 plugs in with zero Move popover rewrite. |
| **Chunk 11** (Tags) | Tag data model, Tags popover (`⇧⌘T`), tag filter bar, area/project tag inheritance (`P-04`, `P-14`). | Chunk 09 reserves the inline tags row in Area and Project headers and exposes `Tags…` in context menus (`Q-25`, `Q-25a`). |
| **Chunk 12** (Repeating items & projects) | Repeating templates (`templates`), repeating projects (`P-28`). | Chunk 09 disables `Duplicate` (`P-24`) and `Convert to Project` (`P-26`) on repeating items/projects. |
| **Chunk 13** (In-place to-do editing) | Opening a to-do card in place inside a list (`Return` / `⌘Return`), `Space` insert below. | Chunk 09 uses `Return` / `⌘→` on **project rows** to navigate into the project page, distinct from opening a to-do card. |
| **Chunk 14** (Markdown & links) | Markdown rendering and Find in Text inside notes. | Chunk 09 provides the multi-line project notes inline editor (`P-13`); Chunk 14 upgrades the shared note component to Markdown for both to-dos and projects. |
| **Chunk 16** (Quick Find & navigation history) | Quick Find (`⌘F`), navigation history (`⌘←`, `K-67`), `Return`/`⌘→` enter project (`K-66`), `L-31b` reveal in folded sections. | Chunk 09's `All Projects` (`L-18`) is reachable via Quick Find (`all-projects`), `View → Go To`, and `Later Projects`. `⌘L` (`K-65`) pushes onto Chunk 16's navigation history and shares the reveal/unfold helper. The Move popover (`Q-19a`) shares Chunk 16's fuzzy token matcher. |
| **Chunk 17** (Drag-and-drop & clipboard) | Dragging to-dos/projects onto built-in lists (`P-58a`, `P-58c`) and areas (`P-58b`), rich copy/paste (`K-13`, `K-14`). | Chunk 09 keeps existing sidebar drag reorder (`P-06`, `P-57`, `P-58`) working with active-only sidebar lines and hidden `loose` lists. |
| **Chunk 21** (Reminders & notifications) | Reminder firing & macOS notification scheduling. | Chunk 09 extends `Book.take_reminders` to scan projects (`P-15a`) alongside to-dos. |
| **Chunk 24** (Visual polish & theme) | Warm neutral grounds, purple accent, typography scale, `view/look.blood` tokens. | Chunk 09 reads all colours, radii, and type steps from `view/look.blood` (light + dark pairs). |
| **Chunk 27** (Multiple windows) | `Open in New Window` (`K-49`, `K-50`). | Reserved slot at the top of `Q-25a` context menu (hidden or disabled until Chunk 27 lands). |

### 1.2 Complete 47-Row Coverage Matrix

Every row assigned to Chunk 09 is accounted for below:

| Row ID | Title | Priority | Spec Section(s) |
| --- | --- | --- | --- |
| `L-03a` | Projects in Today | P1 | §4.5, §7.1 |
| `L-10` | Later Projects | P1 | §4.4, §4.7 |
| `L-18` | All Projects *(also `P-29`)* | P1 | §4.7 |
| `L-18a` | Show Logged Projects toggle | P2 | §4.7 |
| `L-18b` | New project inside All Projects | P2 | §4.7 |
| `P-01` | Area *(also `P-03`)* | P0 | §2.1, §3.1 |
| `P-02` | Area page | P0 | §3.3 |
| `P-02a` | To-dos directly in an area | P0 | §2.1, §3.1, §3.3 |
| `P-07` | Renaming areas in place | P1 | §3.4 |
| `P-08` | Deleting an area | P1 | §3.5 |
| `P-09` | Later items in an area | P1 | §3.3 |
| `P-10` | New project inside an area | P1 | §3.2, §4.1 |
| `P-60` | New List: project or area | P1 | §3.2, §4.1 |
| `P-12` | Project | P0 | §2.1, §4.1, §4.2 |
| `P-13` | Project notes | P1 | §4.2 |
| `P-15` | When for a project | P0 | §4.2, §4.4 |
| `P-15a` | Reminder for a project | P2 | §4.2, §4.4 |
| `P-16` | Deadline for a project | P0 | §4.2, §4.4, §4.5 |
| `P-16a` | Deadline from the sidebar | P2 | §4.4, §6.3 |
| `P-17` | Progress pie *(also `P-18`)* | P1 | §2.4, §4.3 |
| `P-19` | Completing a project | P0 | §4.6 |
| `P-19a` | Canceling a project | P1 | §4.6 |
| `P-20` | Open to-dos when a project ends *(also `L-50`)* | P1 | §4.6 |
| `P-20a` | Reopening a logged project | P2 | §4.6 |
| `P-21` | Someday projects | P1 | §4.4 |
| `P-22` | Projects with a future start *(also `L-24` in part)* | P1 | §4.4, §7.1 |
| `P-24` | Duplicate Project | P1 | §4.9 |
| `P-26` | Convert to Project | P1 | §4.8 |
| `P-36` | Headings as a target | P1 | §5.2, §5.3 |
| `P-56` | Areas and projects in the sidebar | P0 | §3.6, §4.4 |
| `P-59` | Projects show progress, not numbers | P1 | §4.3, §4.4 |
| `P-59a` | Deadline beside the project | P1 | §4.4, §7.1 |
| `P-57a` | Remove from Project/Area | P1 | §2.1, §5.5, §6.3 |
| `T-112` | Duplicate a to-do | P1 | §4.9 |
| `T-125` | Get Info | P2 | §6.2 |
| `Q-19` | Move popover | P0 | §5.1, §5.2 |
| `Q-19a` | Type the target | P0 | §5.3 |
| `Q-19b` | New project while moving | P1 | §5.4 |
| `Q-19c` | `No Project/Area` in Move | P1 | §5.5 |
| `Q-19d` | Move projects and headings by popover | P1 | §5.2, §5.5 |
| `Q-25` | Context menu of a to-do | P0 | §6.3 |
| `Q-25a` | Context menu of a project or area | P1 | §6.3 |
| `K-12` | `⌘D` Duplicate selected item | P1 | §4.9 |
| `K-25` | `⇧⌘M` Move item to another list | P0 | §5.1 |
| `K-65` | `⌘L` Show in parent list | P1 | §6.1 |
| `K-88` | `⌘-click` a triangle Expand/collapse all areas | P2 | §3.6 |
| `K-89` | `⌥⌘-click` a triangle Expand one area only | P2 | §3.6 |

---

## 2. Zonu Decisions & Deliberate Divergences

### 2.1 Data Model Compatibility (Decision 4 & Saved File Rules)

Zonu's `Folder` becomes **Area** and `List` becomes **Project** in place, keeping `version: 1` so Zonu 0.3.0 always opens newer `zonu.json` files without migration:

1. **Area (`Folder`):** Keeps `id`, `name`, `open`, plus `tags: Vec<u64> = []` (Chunk 11). Never has `note`, `when`, `evening`, `someday`, `due`, `remind`, `done_at`, or `canceled`.
2. **Project (`List`):** Keeps `id`, `name`, `folder`, plus:
   - `note: str = ""`
   - `tags: Vec<u64> = []` (Chunk 11)
   - `when: Option<i64> = .None` (days since 1970)
   - `evening: bool = false`
   - `someday: bool = false`
   - `due: Option<i64> = .None` (Deadline, days since 1970 — Decision 1)
   - `remind: Option<i64> = .None` (local minutes since 1970)
   - `reminded: bool = false`
   - `created: i64 = 0` (local minutes since 1970; `0` means unknown/legacy)
   - `changed: i64 = 0` (local minutes since 1970; updated on any edit)
   - `done_at: Option<i64> = .None` (local minutes since 1970 when completed or canceled)
   - `canceled: bool = false` (only meaningful when `done_at is .Some(_)`)
   - `fresh: bool = false` ("new in Today" indicator when `when` arrives overnight)
   - `loose: bool = false` (hidden container list; **never** shown as a project)
   - Note: a classic list without `done_at` can remain open indefinitely, just like a Things 3 project that is never completed.
3. **Hidden `loose` lists (critical invariant):**
   - **Area direct to-dos (`P-02a`):** Stored in a lazily created `List` with `folder = area_id`, `loose = true`, `name = area.name`. At most **one** `loose` list per `folder` (`Book.mend` merges duplicates if a hand-edited file contains more than one). When the Area is renamed (`P-07`), its `loose` list's `name` is updated to match so Zonu 0.3.0 renders a sensible list name inside the folder.
   - **Global no-project/no-area active to-dos (`P-57a`, `Q-19c`):** Stored in a single lazily created `List` with `folder = 0`, `loose = true`, `name = "Anytime"` (or `"Jederzeit"` if created in German; **never** looked up by name—always by `l.loose && l.folder == 0`). To-dos that leave Inbox without entering a project or area move here; they appear in Anytime / Today / Upcoming / Someday, never back in Inbox.
   - **Universal `loose` filter:** Every project query—`Book.top()`, `Book.inside()`, `Book.lines()`, sidebar rendering, `All Projects`, `Later Projects`, `Logged Projects`, Move popover destinations, `Book.list_counts`, and `View` menus—**must exclude `l.loose == true` and `l.id == INBOX`**.
   - **Inbox protection:** `id == INBOX (1)` is never `loose`, never a project, cannot be completed/canceled/deleted/duplicated/renamed/moved into an area, and has no project header dates or progress indicator.

### 2.2 Keyboard Shortcuts (Decision 2)

| Shortcut | Default (Things 3 parity) | Classic Preset | Scope |
| --- | --- | --- | --- |
| `⌥⌘N` | New Project (`K-05`, `P-10`) | `⌘L` | Global in main window |
| `⌘D` | Duplicate selected item(s) (`K-12`, `T-112`, `P-24`) | *(none / `⌘D` completes)* | Outside text fields |
| `⇧⌘M` | Open Move popover (`K-25`, `Q-19`) | `⇧⌘M` | Main window & Quick Add |
| `⌘L` | Show in parent list (`K-65`) | *(unbound or custom)* | Main window when valid to-do selected |
| `⌘K` | Complete / reopen selected item (`K-15`, `P-19`, `P-20a`) | `⌘D` | Outside text fields |
| `⌥⌘K` | Cancel selected item (`K-16`, `P-19a`) | `⌥⌘K` | Outside text fields |
| `⌘-click` triangle | Expand/collapse all areas (`K-88`) | Same | Sidebar disclosure triangle |
| `⌥⌘-click` triangle | Expand clicked area only (`K-89`) | Same | Sidebar disclosure triangle |

### 2.3 Zonu-Owned Extras Preserved (Decisions 5, 7, 8, 10)

- **Star (`Decision 5`):** To-dos inside Projects and Area loose lists keep their `starred` flag and star action in `Q-25`. Areas and Projects themselves are **never** starred.
- **Files & Comments:** Zonu's `files` (path references) and `comments` on to-dos are preserved with explicit rules across **Duplicate To-Do (`T-112`)**, **Duplicate Project (`P-24`)**, and **Convert to Project (`P-26`)** (see §4.8 and §4.9).
- **Progress Indicator (`Decision 8 & 10`):** Zonu draws its own geometric progress ring/filling circle in `view/symbols.blood`—never copying Things 3's artwork or calling it "Pie" in UI copy (internal docs may refer to progress indicator; VoiceOver announces `"<N>% complete"` / `"<N> % erledigt"`).
- **Motion & Navigation:** All transitions ≤ 200 ms (`zonu.look.QUICK` / `zonu.look.glide()`); navigating between pages (sidebar click, `⌘L`, opening a project row) is **instant** (0 ms).
- **Bilingual UI (English & German):** Every new label, button, sheet, menu line, and VoiceOver announcement has both English (`En`) and German (`De`) entries in `core/lang.blood`.

---

## 3. Areas Specification (`P-01`, `P-02`, `P-02a`, `P-07`, `P-08`, `P-09`, `P-10`, `P-60`, `P-56`, `K-88`, `K-89`)

### 3.1 Area Model & Invariants (`P-01`, `P-02a`)

- An **Area** represents an ongoing domain of responsibility (e.g., *Work*, *Family*, *Health*) rather than a finite goal.
- **Allowed properties:** `name` (editable title), `tags` (Chunk 11), `open` (sidebar expansion state).
- **Disallowed properties:** Areas can **never** be completed or canceled, have no progress indicator, no notes field, no `When`, no `Reminder`, no `Deadline`, and no `Repeat`.
- **Children:**
  1. Zero or more **Projects** (`l.folder == area.id && !l.loose && l.id != INBOX`), ordered by `Book.inside(area.id)`.
  2. Zero or more **direct (loose) to-dos** (`P-02a`), stored in the area's hidden `loose` list (`l.folder == area.id && l.loose == true`).
- **Sidebar vs. Area page separation:** Direct loose to-dos are **never** shown as rows in the sidebar; only active Projects appear under an expanded Area in the sidebar. Direct loose to-dos appear on the **Area page** (`P-02`), in **Today**, **Upcoming**, **Anytime**, **Someday**, **Starred**, and **Logbook** (displaying the Area's name as their subtle subtitle/context).

### 3.2 Creating an Area or Project (`P-60`, `P-10`)

#### Sidebar Footer `+ New List` Button (`P-60`)
Replacing the current single-action `+` button (`view/sidebar.blood:35`):
- **Label & Icon:** `+ New List` (`+ Neue Liste`) in the sidebar footer bar (`FOOT_H = 38.0`).
- **Interaction:** Clicking `+ New List` opens a compact popover anchored above the button (macOS popover or native menu via `core/pop.blood`) with two items:
  1. **New Project** (`Neues Projekt`) — shortcut hint `⌥⌘N`, project icon, subtitle `"Define a goal, then work towards it one to-do at a time."` / `"Ein Ziel festlegen und Schritt für Schritt abarbeiten."`
  2. **New Area** (`Neuer Bereich`) — area icon, subtitle `"Group your projects and to-dos based on different responsibilities."` / `"Projekte und Aufgaben nach Lebensbereichen ordnen."`
- **Keyboard navigation inside popover:** `↑`/`↓` moves highlight, `Return`/`Space` activates, `Escape` or outside click closes popover and returns focus to `+ New List`.
- **File Menu (`core/menu.blood`):**
  - `File → New To-Do` (`⌘N`)
  - `File → New Project` (`⌥⌘N`)
  - `File → New Area` (no default shortcut; user-assignable in Chunk 01)
- **Creating an Area:**
  1. Inserts a new `Folder` at the end of `book.order` with empty `name: ""` (placeholder `"New Area"` / `"Neuer Bereich"`) and `open: true`.
  2. Immediately navigates `app.place` to `.Area { id }` (instant) and focuses the Area page's **title inline editor** with caret ready (or if triggered from sidebar context menu while sidebar has focus, focuses the sidebar inline editor—see §3.4).
  3. Committing an empty/whitespace-only title assigns the localized default `"New Area"` / `"Neuer Bereich"`.
  4. **Existing drag-to-pair (`core/arrange.blood:132` `Book.pair`):** Dragging one top-level project onto another in the sidebar may remain as a convenience gesture: it creates a new Area containing both projects and starts inline renaming in the sidebar (no modal sheet!).
- **Creating a Project (`P-10`, `P-60`):**
  - **Context-sensitive placement (`P-10`):**
    - While viewing `.Area { id }`: `⌥⌘N`, `File → New Project`, or the Area page's toolbar `+ New Project` button creates the project **inside that Area** (`folder = id`), placed at the bottom of that Area's active projects (and expands the Area in the sidebar if collapsed).
    - While viewing `.List { id }` (a project inside an Area `A`): `⌥⌘N` creates the new project **inside the same Area `A`** (matching Things 3), placed directly after the current project in `A`'s order; if the current project has `folder == 0`, creates a top-level project (`folder = 0`) after it.
    - While viewing `.AllProjects` (`L-18b`): creates a top-level project (`folder = 0`), placed at the bottom of top-level projects (see §4.7).
    - While viewing any other built-in list (`Inbox`, `Today`, `Upcoming`, `Anytime`, `Someday`, `Logbook`, `Trash`, `LaterProjects`):
      - From `Today`: creates a top-level project (`folder = 0`) with `when = .Some(today)`.
      - From `Someday` or `LaterProjects`: creates a top-level project (`folder = 0`) with `someday = true`.
      - From `Inbox`, `Upcoming`, `Anytime`, `Logbook`, `Trash`, `Starred`: creates a top-level active project (`folder = 0`, no dates).
  - **Immediate inline creation (no modal sheet!):** Unlike Zonu's legacy `EditList` modal sheet (`view/sheets.blood:167`), creating a project navigates immediately to `.List { id }` with the project header's **title inline editor** focused (placeholder `"New Project"` / `"Neues Projekt"`). Pressing `Return` commits the title and moves focus into the project's notes field (or creates/focuses the first to-do if pressed a second time—see §4.2). If the user navigates away leaving both title and contents empty, keep the project named `"New Project"` / `"Neues Projekt"` (undoable with `⌘Z`).

### 3.3 Area Page Layout (`P-02`, `P-02a`, `P-09`)

New `Place` variant in `core/app.blood`: `.Area { id: u64 }`.

From top to bottom inside the calm scrollable page:

1. **Area Header:**
   - **Area icon** (Zonu's own geometric cube/box symbol in `view/symbols.blood`, non-interactive decorative glyph).
   - **Editable Title (`P-07`):** Large bold heading (`page title` type step). Single click focuses the inline editor (caret at click point; no layout jump). `Return` or blur commits; `Escape` reverts to prior name. Empty commit reverts to prior name (areas cannot have blank names).
   - **Overflow `…` Menu Button:** Right-aligned beside the title (visible on hover or when header/button has keyboard focus, always accessible to VoiceOver). Opens the Area action menu (`Q-25a`: Tags…, Rename, Delete Area…).
   - **Area Tags Row (Chunk 11 hook):** Displays assigned area tag chips directly beneath the title when non-empty; hidden when empty.
2. **Active Projects Section (`P-02`):**
   - Lists all projects with `l.folder == area.id && !l.loose && !l.is_done() && !l.is_later(today)` in `Book.inside(area.id)` order.
   - Each **Project Row** displays:
     - Left: interactive **Progress Indicator** (`P-17`) — click triggers Complete (`P-19`/`P-20`), `⌥-click` triggers Cancel (`P-19a`/`P-20`).
     - Middle: project title (medium weight), plus subtle tag indicator if tagged (Chunk 11) and note indicator if `note` is non-empty.
     - Right: `When` chip if `when == today` (Today indicator) or evening moon if `evening`, and **Deadline** badge if `due is .Some(_)` (days left / date; red if `due <= today`).
   - **Interaction on a Project Row:**
     - Single click selects the project row (supports `⌘-click` / `⇧-click` multi-selection for batch Move, When, Deadline, Complete, Delete).
     - Double click, `Return`, or `⌘→` (`K-66`) navigates immediately into `.List { id }` (pushing `.Area { id }` onto navigation history).
     - Right-click / Control-click opens the Project context menu (`Q-25a`).
   - Visual spacing: a clean vertical gap (`16 pt`) separates the Active Projects list from Active Direct To-Dos (no heavy divider line unless Chunk 24 introduces one).
3. **Active Direct To-Dos Section (`P-02a`):**
   - Lists all to-dos in the area's hidden `loose` list that are **active**: `!t.is_done() && !t.someday && !(t.when is .Some(w) && w > today)` (plus `lingering` just-completed to-dos before logging per Chunk 08), in manual order.
   - Creating a new to-do (`⌘N`, add bar, toolbar `+ New To-Do`, `Space` below a to-do row, or paste `⌘V`) while viewing `.Area { id }` lazily ensures the area's `loose` list exists and inserts the to-do there!
   - When the user presses `Space` while a **Project Row** is selected in the Area page, insert a new direct to-do at the top of the Active Direct To-Dos section (not inside the project).
4. **Folded `"Later items"` Disclosure (`P-09`):**
   - Appears at the bottom of the Area page **only when** the area contains at least one later item:
     - **Later Projects:** `l.folder == area.id && !l.loose && !l.is_done() && (l.someday || (l.when is .Some(w) && w > today))`
     - **Later Direct To-Dos:** to-dos in the area's `loose` list with `!t.is_done() && (t.someday || (t.when is .Some(w) && w > today))`
   - **Collapsed by default** (per-session UI state keyed by area `id`, reset on relaunch; toggled by click or `⇧⌘E`).
   - **Disclosure row label:** `"Later"` with count or `"Show N later items"` / `"N spätere Einträge einblenden"` (matching Chunk 07's `L-24` disclosure control; when expanded: `"Hide later items"` / `"Spätere Einträge ausblenden"`).
   - **Expanded layout:**
     - Later projects first (with **dashed** progress indicator outline + future start date badge if scheduled, or no date badge if Someday), followed by later direct to-dos (with **dashed** checkbox for Someday, calendar start badge for future-scheduled).
     - Ordering inside Later: scheduled items sorted ascending by `when` (tie-break: manual order), followed by Someday items in manual order.
   - **Keyboard focus:** The disclosure button is focusable via `↑`/`↓` roving focus and `Tab`; `Return` or `Space` toggles it; VoiceOver announces `EXPANDED` state.
5. **Folded `"Logged items"` Disclosure (if direct logged to-dos exist):**
   - If the area's `loose` list has completed or canceled to-dos that are already logged (`Chunk 08`), show the shared `"N logged items"` / `"N protokollierte Einträge"` disclosure below Later items (collapsed by default). Logged projects of the area live in `Logbook` / `Logged Projects` / `All Projects → Show Logged Projects`, not in the Area's active body.
6. **Bottom Action Toolbar on Area Page:**
   - `+ New To-Do` (`⌘N`), `+ New Project` (`⌥⌘N`, `P-10`), `Move` (`⇧⌘M`, enabled when selection non-empty), `When` (`⌘S`, enabled when selection non-empty), `Search` / `More`.

### 3.4 Renaming Areas in Place (`P-07`)

An Area can be renamed inline in **two** places without opening a modal sheet:

1. **In the Area Page Header:** Single-click the title to enter inline edit mode. `Return` commits; `Escape` cancels and restores the original name; clicking outside commits.
2. **Directly in the Sidebar:**
   - **Triggers:**
     - Context menu `Rename` (`Umbenennen`) on the sidebar Area row (`Q-25a`).
     - Slow second click (Finder-style click-pause-click, > 350 ms after first click when the Area is already selected and not initiating a drag) OR double-click on the Area's title text (not on the disclosure triangle!).
     - In the sidebar, `Return` on a focused Area row always navigates to `.Area { id }` (never unexpectedly entering text edit during keyboard navigation); sidebar inline rename is triggered via context menu `Rename`, double-click on the Area label, or Finder-style click-pause on an already-selected Area label.
   - **While editing in sidebar:**
     - The Area's label becomes a single-line inline editor with macOS focus ring; text is initially all-selected.
     - Dragging and global single-key shortcuts are suspended while the inline editor is first responder.
     - `Return` or focus loss commits (trimmed). If empty/whitespace-only, reverts to the previous name (no silent deletion, no blank area).
     - `Escape` cancels immediately, restores prior name, and returns focus to the sidebar Area row.
   - **Side effect on commit:** Also updates `l.name` on the Area's hidden `loose` list (if one exists) and pushes a single undo step.
   - **Projects in sidebar:** Renaming a Project inline in the sidebar via context menu `Rename` (`Q-25a`) or double-click on its sidebar label works identically, in addition to editing the title in the Project page header. The legacy `EditFolder` and `EditList` modal sheets in `view/sheets.blood` are **retired** for renaming and creation (replaced by inline editors + Move popover).

### 3.5 Deleting an Area (`P-08`)

Triggered via Area sidebar context menu `Delete Area…` (`Bereich löschen…`), Area page header `…` menu, or `⌘⌫` while an Area row is focused in the sidebar.

1. **Empty Area fast path:** If the Area contains **0** non-logged projects (active or later) AND **0** open direct to-dos (active or later):
   - Delete immediately with no modal dialog.
   - If the Area has logged direct to-dos in its hidden `loose` list, re-home those logged to-dos to the global `loose` list (`folder: 0, loose: true`) before removing the Area's hidden `loose` list, so `Book.mend` never moves them to Inbox and their Logbook history stays intact. Any logged projects with `folder == area.id` have `folder` set to `0` (preserving them in Logbook / Logged Projects).
   - Remove the `Folder` from `book.folders` and `book.order`.
   - If `app.place == .Area { id }`, navigate to `Today` (or the next/previous sidebar item).
   - Show Undo toast; `⌘Z` restores the Area, its order, its hidden `loose` list, and all re-homed references.
2. **Non-Empty Area confirmation sheet (`view/sheets.blood`):**
   - **Title:** `"Delete “<Area Name>”?"` / `"„<Bereichsname>“ löschen?"`
   - **Message:** `"This area contains <P> project(s) and <T> open to-do(s). Deleting the area will move them to the Trash. Completed items remain in the Logbook."` / `"Dieser Bereich enthält <P> Projekt(e) und <T> offene Aufgabe(n). Beim Löschen werden sie in den Papierkorb verschoben. Erledigte Einträge bleiben im Logbuch."` *(Omit the zero clause when `P == 0` or `T == 0`.)*
   - **Buttons (left to right):**
     1. **Delete Area Only** (`Nur Bereich löschen`) — secondary non-destructive button (preserves Zonu's legacy safety option): deletes the Area, promotes all its open/later projects to top-level (`folder = 0`) at the Area's exact position in `book.order`, moves its open/later direct loose to-dos to the global `loose` list (`folder = 0, loose = true`), keeps all logged items in Logbook, removes area tags.
     2. *(spacer)*
     3. **Cancel** (`Abbrechen`) — **default button** (`Return` and `Escape` cancel safely so a stray `Return` never mass-trashes an area); `Tab` / `⇧Tab` cycles between buttons; pressing `Space` on or clicking `Delete Area & Contents` executes.
     4. **Delete Area & Contents** (`Bereich & Inhalt löschen`) — destructive red style (`harsh_button`).
   - **Effect of `Delete Area & Contents` (Things 3 parity `P-08`):**
     - Moves every open/later project in the Area (along with its headings and open/later to-dos) into Chunk 08's `book.trash` (`deleted_at = now`).
     - Moves every open/later direct loose to-do of the Area into `book.trash` (`deleted_at = now`).
     - **Preserves Logbook history (`P-08`):** Every already-logged (completed or canceled) project in the Area stays in `book.lists` with `folder = 0` (remains in Logbook & Logged Projects). Every already-logged direct to-do in the Area's `loose` list AND every already-logged to-do belonging to an open project being trashed is detached to the global `loose` list (`folder = 0, loose = true`, `heading = 0`) so all completed/canceled history stays intact in Logbook and is never orphaned.
     - Removes the Area's hidden `loose` list and deletes the `Folder` from `book.folders` and `book.order`.
     - Navigates away if `app.place` was the Area or any of its trashed projects (lands on `Today`).
     - **Atomic Undo (`⌘Z`):** Restores the Area, its `order`, its `loose` list, all trashed projects & to-dos back from Trash to their exact original positions, and re-attaches logged projects (`folder = area.id`) and detached logged to-dos back to their original projects/area loose list.

### 3.6 Sidebar Hierarchy & Disclosure Triangles (`P-56`, `K-88`, `K-89`)

Below the built-in top tier (`Inbox`, `Today`, `Upcoming`, `Anytime`, `Someday`, optional `Starred`, `Logbook`, `Trash`), separated by a subtle visual gap (`14 pt`, no hard rule unless `view/look.blood` specifies one):

1. **Ordering (`P-56`):**
   - `book.order` holds top-level **Areas** and **standalone active Projects** (`folder == 0 && !loose && !is_done() && !is_later(today) && id != INBOX`) in user-arranged order.
   - Under each expanded Area stand its **active Projects** (`folder == area.id && !loose && !is_done() && !is_later(today)`).
   - **Someday and future-scheduled Projects NEVER appear here**—they collapse into `"X later projects"` at the bottom (`L-10`, §4.4).
   - **Empty Areas (or Areas whose projects are all Later/Logged)** remain visible in the sidebar so the user can click them to view their Area page or loose to-dos; their disclosure triangle is hidden whenever active child project count is `0`.
2. **Area Row Hit Targets — Navigation vs. Disclosure (CRITICAL change from current Zonu):**
   - In Zonu today (`view/sidebar.blood:297`), clicking anywhere on a folder toggles `open`. That **must change** for `P-02`:
     - **Clicking the Area row body (icon + bold title):** Navigates immediately to `.Area { id }` (`Place.Area { id }`). Does **not** collapse an already-open area!
     - **Clicking the disclosure triangle** (positioned at the trailing edge of the Area row—or leading edge per sidebar geometry; keeping Zonu's trailing chevron in `view/sidebar.blood:374` with a generous `28 × 34 pt` hit box avoids shifting the Area icon alignment):
       - **Plain click:** Toggles `area.open` for **this Area only** (spring animation ≤ 200 ms, `zonu.look.QUICK`). Does **not** change `app.place`.
       - **`⌘-click` (`K-88`):** Expands or collapses **all Areas** that have active projects:
         - If the clicked Area is currently **collapsed** (`!open`), **expand all** Areas (`open = true`).
         - If the clicked Area is currently **expanded** (`open`), **collapse all** Areas (`open = false`).
         - *(Matches macOS Finder/OutlineView and Things 3 `⌘-click` triangle semantics unambiguously!)*
       - **`⌥⌘-click` (`K-89`):** **Expand clicked Area only**: sets `clicked.open = true` and `other.open = false` for every other Area. (If the clicked Area was already the only expanded Area, it stays expanded—idempotent "solo expand".)
   - **Keyboard in Sidebar (F6 / roving focus):**
     - `↑` / `↓`: moves sidebar focus across visible rows (built-in lists, top-level projects, areas, visible child projects, `"X later projects"`).
     - `Return`: opens the focused item (including `.Area { id }`).
     - `→` on a focused collapsed Area: expands it (`open = true`); on an already-expanded Area with active projects, moves focus to its first child project.
     - `←` on a focused expanded Area: collapses it (`open = false`); on a child project inside an Area, moves focus to its parent Area row.
   - **Visual distinction (`P-56`):** Area titles use **semibold/bold** weight (`ui.FACE_SEMIBOLD`) with Zonu's Area icon; Project titles use **regular** weight (`ui.FACE_REGULAR`), indented (`NEST = 14.0`) under their Area, with their **Progress Indicator** (`P-17`, `P-59`) on the left and optional **Deadline** (`P-59a`) on the right.

---

## 4. Projects Specification (`P-12`, `P-13`, `P-15`, `P-15a`, `P-16`, `P-16a`, `P-17`, `P-19`, `P-19a`, `P-20`, `P-20a`, `P-21`, `P-22`, `P-24`, `P-26`, `L-03a`, `L-10`, `L-18`, `L-18a`, `L-18b`, `P-59`, `P-59a`, `T-112`, `K-12`)

### 4.1 Project Lifecycle & States (`P-12`)

Every user project (`!l.loose && l.id != INBOX`) is in exactly one lifecycle state at any date `today`:

| State | Predicate | In Main Sidebar? | In `Later Projects`? | In `All Projects`? | In `Today`? | In `Upcoming`? | In `Someday`? | In `Logbook` / `Logged Projects`? |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **Active (Anytime)** | `done_at == None && !someday && (when == None \|\| when <= today)` | **Yes** | No | **Yes** | Only if `when <= today` or `due <= today` | Only if `due > today` (as deadline) | No | No |
| **Scheduled (Future)** | `done_at == None && !someday && when > today` | No | **Yes** | **Yes** (dashed) | Only if `due <= today` | **Yes** (on `when`, and on `due` if set) | No | No |
| **Someday** | `done_at == None && someday` | No | **Yes** | **Yes** (dashed) | Only if `due <= today` | Only if `due > today` | **Yes** | No |
| **Completed** | `done_at == Some(_) && !canceled` | No | No | Only when `Show Logged Projects` is ON | No | No | No | **Yes** |
| **Canceled** | `done_at == Some(_) && canceled` | No | No | Only when `Show Logged Projects` is ON | No | No | No | **Yes** |
| **Trashed** | In `book.trash` | No | No | No | No | No | No | No (`Trash` only) |

Helper predicates in `core/projects.blood`:
- `List.is_project(l) -> !l.loose && l.id != INBOX`
- `List.is_done(l) -> l.done_at is .Some(_)`
- `List.is_later(l, today) -> !l.is_done() && (l.someday || (l.when is .Some(w) && w > today))`
- `List.is_active(l, today) -> l.is_project() && !l.is_done() && !l.is_later(today)`

### 4.2 Project Page Header & Notes (`P-12`, `P-13`, `P-15`, `P-15a`, `P-16`)

When viewing `.List { id }` for any project (`id != INBOX && !loose`):

1. **Parent Area Breadcrumb (when `l.folder != 0`):**
   - Subtle clickable label above the title showing the parent Area's name (e.g. `Work`). Clicking navigates instantly to `.Area { id: l.folder }`.
2. **Title Row:**
   - **Large interactive Progress Indicator** (`22 × 22 pt`, `P-17`):
     - Left-click: Complete project (`P-19`, triggers `P-20` dialog if open to-dos remain). If already completed/canceled, left-click reopens it (`P-20a`).
     - `⌥-click`: Cancel project (`P-19a`, triggers `P-20` dialog if open to-dos remain).
     - Focusable via keyboard (`Tab`), `Space` completes, `⌥Space` cancels; VoiceOver role = checkbox/button, label `"Complete project <Name>"` / `"Projekt „<Name>“ abschließen"`, value `"<N>% complete"`.
   - **Inline-Editable Project Title:** Large bold heading (`page title` step). Single-click edits in place; `Return` commits and moves focus to the project notes field (or blurs if Shift/Cmd held); `Escape` reverts. Empty commit reverts to prior name (or `"New Project"` if newly created).
   - **Overflow `…` Action Button:** Opens the Project menu (`Q-25a`: When…, Tags…, Add Deadline…, Move…, Complete Project, Cancel Project, Duplicate Project, Share…, Get Info, Delete Project).
3. **Metadata Bar (directly beneath title; compact, calm, hides unset controls until hovered or set):**
   - **When / Reminder Chip (`P-15`, `P-15a`):**
     - When set: displays Today/Evening/date/Someday pill + clock icon & time if `remind is .Some(_)`. Clicking opens Chunk 06's **When** popover anchored to the chip.
     - Includes a clear `×` button on hover (or `Clear` inside When popover).
   - **Deadline Chip (`P-16`):**
     - When set: displays flag symbol + date + remaining/overdue days (`3 days left` / `Today` / `2 days ago`, red if `due <= today`). Clicking opens Chunk 06's **Deadline** popover anchored to the chip.
     - When unset: accessible via the project's `…` menu (`Add Deadline…`), `⇧⌘D` (when no to-do is selected inside the project), or subtle ghost flag button on header hover.
   - **Tags Row (Chunk 11 hook):** Displays project tag chips when non-empty.
   - **Logged Banner (only when `l.is_done()`):** When viewing a completed/canceled project (opened from Logbook, Logged Projects, or All Projects), displays a quiet banner `"Completed on <Date>"` / `"Canceled on <Date>"` with a `Reopen` button (`P-20a`). Editing title/notes stays allowed or read-only? **Rule:** Matches Things 3 — title and notes remain inspectable/copyable; completing/adding new to-dos is disabled until reopened (or reopening restores full editing).
4. **Project Notes Inline Editor (`P-13`):**
   - Directly below the metadata bar, above the first to-do/heading.
   - Multi-line auto-growing text field with quiet placeholder `"Notes"` / `"Notizen"` (shown subtly when empty and hovered/focused, or always faint so the user discovers it without chrome clutter).
   - **Zero-chrome paper feel:** No visible box border; subtle caret and light focus indication when active.
   - **Keyboard:** `Return` inserts a newline; `Escape` or `⌘Return` exits the notes field and returns focus to the project page. `⌘F` inside notes triggers Find in Text (Chunk 14 hook).
   - **Chunk 14 hook:** Uses the same shared note widget as to-do notes (`view/note.blood`) so Markdown rendering and clickable links apply automatically when Chunk 14 lands.
   - Updates `l.changed = now` on edit; coalesced undo step on blur/pause.
5. **Project Body:**
   - **Active to-dos** (and **Headings** in Chunk 10): `!t.is_done() && !t.someday && !(t.when is .Some(w) && w > today)`, plus `lingering` to-dos.
   - **Folded `"Later items"` disclosure** (Chunk 07 `L-24`): shown if any to-do in `P` has `someday` or `when > today`.
   - **Folded `"Logged items"` disclosure** (Chunk 08): shown if any to-do in `P` is completed or canceled and already logged.

### 4.3 Progress Indicator Formula & Rendering (`P-17`, `P-18`, `P-59`)

Because Things 3's internal formula is not officially published, Zonu pins down a **single, deterministic, bug-free formula** used identically in the sidebar, project header, Area page, Today, Upcoming, Someday, Later Projects, and All Projects:

```
For a project P (id = P.id):
  scope     = all to-dos t in book.todos where t.list == P.id
              (Trashed to-dos live in book.trash and are excluded automatically.)
  completed = count of t in scope where t.done_at is Some(_) && !t.canceled
  open      = count of t in scope where t.done_at is None
              (Includes active, future-scheduled, AND Someday to-dos inside P.)
  // Canceled to-dos (t.done_at is Some(_) && t.canceled) are excluded from BOTH numerator and denominator.
  // Subtasks / checklist items (t.steps) do NOT affect project progress; each to-do has weight 1.
  total     = completed + open
  fraction  = if total == 0 { 0.0 } else { completed as f32 / total as f32 }
```

**Edge-case verification of this formula:**
- **Empty project (`total == 0`):** `fraction = 0.0` → empty outline circle.
- **Project with only canceled to-dos (`completed == 0, open == 0`):** `total == 0`, `fraction = 0.0` → empty outline circle (does not divide by zero or falsely show 100%).
- **Tiny non-zero progress (e.g. `1 / 50 = 0.02`):** Clamp visual sweep angle to `max(fraction, 0.05)` whenever `completed > 0` so the user sees immediate visual feedback upon completing the first to-do.
- **All non-canceled to-dos completed (`completed > 0 && open == 0`):** `fraction = 1.0` → full solid ring/fill, **but the project itself remains open** until the user explicitly marks the project complete! (Matching Things 3: finishing the last task never auto-closes the project.)
- **Visual states (drawn in `view/symbols.blood`, Zonu's own design—Decision 8 & 10):**
  1. **Active project (`!is_later && !is_done`):** Solid circular outer track (`1.5 pt` stroke in accent/secondary ink); clockwise annular arc or inner radial fill proportional to `fraction` starting at 12 o'clock.
  2. **Later project (`someday || when > today`, `!is_done`):** **Dashed** circular outer track (evenly spaced dashes around the circumference) with muted inner progress fill proportional to `fraction`.
  3. **Completed project (`done_at is Some(_) && !canceled`):** Solid accent circle with crisp checkmark inside.
  4. **Canceled project (`done_at is Some(_) && canceled`):** Muted/neutral filled or stroked circle with `×` cross inside.
- **Sidebar replacement (`P-59`):** In the sidebar, projects display their **Progress Indicator** as their leading icon and do **not** display open-task count numbers on the right! Only built-in lists (`Inbox`, `Today`, etc.) show counts. On the trailing side of a sidebar project row, only the **Deadline** (`P-59a`) may appear.
- **Performance (`core/counts.blood`):** Compute progress for all visible projects in a **single O(N) pass** over `book.todos` (`App.project_progress(ids) -> Map<u64, (u64, u64)>` returning `(completed, total)`), never an O(P × N) nested loop!

### 4.4 Project Scheduling, Sidebar Presence & `Later Projects` (`P-15`, `P-15a`, `P-16`, `P-16a`, `P-21`, `P-22`, `L-10`, `P-59a`)

1. **Setting `When` on a Project (`P-15`):**
   - Entry points: Project header When button/chip, `⌘S` when a project row is selected (in sidebar, Area page, Today, All Projects, Later Projects, Upcoming, Someday), or `⌘S` inside a project page when **no to-do is selected**, or context menu `When…` (`Q-25a`).
   - Choices (via Chunk 06's shared When popover): **Today** (`when = Some(today), evening = false, someday = false`), **This Evening** (`when = Some(today), evening = true, someday = false`), **Specific Date** (`when = Some(d), evening = false, someday = false`), **Someday** (`when = None, evening = false, someday = true`), **Clear** (`when = None, evening = false, someday = false`).
   - **Effect of `Someday` (`P-21`):**
     - Project immediately disappears from the main sidebar tree (under its Area or top level) and increments `"X later projects"` (`L-10`).
     - All open to-dos inside the project **leave `Anytime`** (even if those to-dos themselves are not marked Someday!).
     - Putting a project in Someday **overrides Anytime** for its unscheduled to-dos, while to-dos inside it keep their own explicit `when`/`due` dates and still surface in `Today` (when `when <= today` or `due <= today`) and `Upcoming` (for future `when`/`due`) so explicit commitments are never silently swallowed.
     - Project appears in `Someday` (as a project row with dashed progress circle), `All Projects`, `Later Projects`, and its Area's folded `"Later items"` section (`P-09`).
   - **Effect of Future Start Date `when > today` (`P-22`):**
     - Project disappears from the main sidebar tree, increments `"X later projects"` (`L-10`), and its unscheduled to-dos leave `Anytime`.
     - Project appears in `Upcoming` on its `when` date, in `All Projects`, in `Later Projects`, and in its Area's folded `"Later items"` section (`P-09`).
     - **On arrival at midnight (`when <= today`):** See §7.1 — automatically re-enters the main sidebar at its remembered `folder` and `order` position, enters `Today` (`L-03a`) with `fresh = true` ("new in Today"), and its unscheduled open to-dos re-enter `Anytime`.
   - **Removing from Someday / Clearing Future Start:** Setting `When` to `Today` or `Clear` immediately restores the project to the main sidebar tree in its saved `folder` and `order`.
2. **Project Reminder (`P-15a`):**
   - Inside Chunk 06's When popover for a project, `+ Add Reminder` sets `l.remind = Some(minute)` and `l.reminded = false` on the project's start date (if no `when` is set yet, defaults `when = Some(today)`).
   - Clearing `when` or setting `someday = true` clears `remind = None` (matching to-dos).
   - `Book.take_reminders(minute)` scans both `b.todos` and `b.lists` (where `l.is_project() && !l.is_done() && !l.reminded && l.remind <= minute`), firing a reminder notification with the project's title; clicking the notification navigates to `.List { id: l.id }`.
3. **Project Deadline (`P-16`, `P-16a`, `P-59a`):**
   - Entry points: Project header Deadline flag/chip, `⇧⌘D` when a project row is selected (or inside a project page with no to-do selected), **Control-click on a project in the sidebar (`P-16a`)** → `Deadline…` (`Frist…`), or context menu `Deadline…` (`Q-25a`).
   - Opens Chunk 06's shared Deadline popover (date picker + natural-language date field + `Clear`).
   - Setting a deadline does **not** make a project inactive (it stays in the main sidebar if active).
   - **Sidebar Deadline Display (`P-59a`):**
     - When an active sidebar project has `due is .Some(d)`:
       - Trailing side of the sidebar row shows a compact date/countdown label (e.g., `3d`, `14 May`, or `Today` / `Heute`, `-2d` when overdue) with a tiny flag icon when space permits.
       - **Warning style:** When `d <= today` (due today or overdue), rendered in `colors.late()` (red warning tint; white on high-contrast/selected pill so contrast stays ≥ 4.5:1). When `d > today`, rendered in `colors.count()` (quiet secondary ink).
       - Truncation priority: the deadline label is never clipped; the project title truncates with ellipsis (`…`) before colliding with the deadline.
   - A project with a deadline also appears in **Upcoming** (on `due`), **Deadlines** (`L-16`, Chunk 07), and **Today** (`L-03a`) once `due <= today`.
4. **`Later Projects` Sidebar Entry (`L-10`):**
   - New `Place` variant: `.LaterProjects`.
   - **Visibility:** Shown at the very bottom of the sidebar's scrollable list (below all top-level Areas and active Projects, separated by a small `8 pt` gap) **only when** `later_project_count > 0` (OR while `app.place == .LaterProjects`, so emptying the last later project doesn't yank the page out from under the user until they navigate away).
   - **Label:** `"1 later project"` / `"<N> later projects"` (`"1 späteres Projekt"` / `"<N> spätere Projekte"`), styled in quieter secondary ink (`colors.soft()`) with a small dashed-circle glyph.
   - **Clicking it:** Opens the **Later Projects** page (`.LaterProjects`), which displays all open projects with `l.is_later(today)`:
     - Grouped into **Scheduled** (projects with `when > today`, sorted ascending by `when`, showing their start date badge) and **Someday** (projects with `someday == true`, grouped by Area / loose in sidebar order), each with dashed progress circle, title, area subtitle (if any), and deadline badge.
     - Selecting and pressing `Return`/`⌘→` (or double-clicking) opens the project page; clicking its progress circle completes it; `⌘S` reschedules it; `⇧⌘M` moves it to another Area.

### 4.5 Projects in `Today` (`L-03a`)

- **Inclusion rule:** An open project `P` (`P.is_project() && !P.is_done()`) appears in **Today** when:
  - `P.when is .Some(w) && w <= today` (even if `P.evening` — then it sits in Today's **This Evening** section!), **OR**
  - `P.due is .Some(d) && d <= today` (even if `P.someday` or `P.when > today` — a deadline today or overdue is never hidden!).
- **Row appearance in Today:**
  - Drawn as a **Project Row** alongside to-do rows: Progress Indicator (`P-17`, dashed if `P` is Someday/future-start with a deadline today), project title (slightly stronger weight than to-do titles or distinguished by the circular progress indicator + subtle Area subtitle if `P.folder != 0`), `fresh` ("new in Today") mark if `P.fresh`, and Deadline flag/countdown if `due is .Some(_)`.
  - **Today grouping interaction (Chunk 07 `group_today`):**
    - When Today is **ungrouped**: projects appear alongside to-dos in Today's manual order (`book.today` / `book.tonight` stores both to-do IDs and project IDs — IDs share the single monotonic `book.next_id` namespace so there is zero collision!). New projects arriving today default to the top of Today (or under newly arrived items) until reordered.
    - When Today is **grouped by Project/Area**: a project scheduled/deadlined today appears as a project row under its parent Area's group (or in the top ungrouped section if `P.folder == 0`), distinct from section headers for projects that only have individual to-dos due today.
- **Interaction in Today:**
  - Single click selects the project row (supports multi-select with to-dos!).
  - Double click, `Return`, or `⌘→` (`K-66`) navigates into `.List { id: P.id }` (pushing `.Today` onto history).
  - Click progress circle → Complete (`P-19`/`P-20`); `⌥-click` → Cancel (`P-19a`/`P-20`).
  - `⌘S` opens When popover for `P`; `⇧⌘D` opens Deadline popover for `P`; `⇧⌘M` opens Move popover (targeting Areas / No Area); `⌘D` duplicates `P`.
  - Note: Clicking a project row in Today does **not** expand an inline to-do card—projects always open as their own page.

### 4.6 Completing, Canceling, Open To-Dos Dialog & Reopening (`P-19`, `P-19a`, `P-20`, `P-20a`)

#### Triggers
- **Complete (`P-19`):** Left-click on project's Progress Indicator (in project header, Area page, Today, Upcoming, Someday, Later Projects, All Projects), `⌘K` with project selected (or inside project page with no to-do selected), context menu `Complete Project` (`Projekt abschließen`), header `…` menu `Complete Project`, or `Items → Complete`.
- **Cancel (`P-19a`):** `⌥-click` on project's Progress Indicator, `⌥⌘K` with project selected (or inside project page with no to-do selected), context menu `Cancel Project` (`Projekt abbrechen`), header `…` menu `Cancel Project`, or `Items → Cancel`.

#### Open To-Dos Resolution Dialog (`P-20`, `L-50`)
Count `N = count of to-dos t in book.todos where t.list == P.id && t.done_at is .None` (includes active, future-scheduled, AND Someday open to-dos inside `P`!).

- **Case 1: `N == 0` (no open to-dos remain):**
  - Execute immediately with no dialog.
  - Set `P.done_at = .Some(now)`, `P.canceled = is_cancel`, `P.changed = now`, `P.fresh = false`.
  - Project logs immediately to `Logbook` / `Logged Projects` (respecting Chunk 08's Logbook rules) and leaves the sidebar. Play Zonu's completion bell (`a.hear(.Done)`) when completing, and soft/quiet feedback (never the completion bell) when canceling. When completed from inside its own project header, stay on `.List { id: P.id }` showing the completed/canceled progress circle and `"Completed on …"` banner to avoid disorienting sudden page jumps; when completed from an Area, Today, or All Projects row, fade the row out smoothly (≤ 180 ms) just like completing a to-do.
  - Push single atomic Undo entry.

- **Case 2: `N > 0` and action is Complete (`P-19` + `P-20`):**
  - Present a modal sheet (`view/sheets.blood`, width `SLIM = 392.0`):
    - **Title:** `"Complete “<Project Name>”?"` / `"„<Projektname>“ abschließen?"`
    - **Body:** `"There is 1 remaining open to-do in this project. What would you like to do with it?"` / `"There are <N> remaining open to-dos in this project. What would you like to do with them?"`  
      *(DE: `"In diesem Projekt gibt es noch 1 offene Aufgabe. Was soll damit geschehen?"` / `"In diesem Projekt gibt es noch <N> offene Aufgaben. Was soll damit geschehen?"`)*
    - **Buttons:**
      1. `Cancel` (`Abbrechen`) — `Escape` dismisses with no changes.
      2. `Mark as Canceled` (`Als abgebrochen markieren`) — marks `P` as **completed** (`P.done_at = Some(now), P.canceled = false`) and marks all `N` open to-dos as **canceled** (`t.done_at = Some(now), t.canceled = true`).
      3. `Mark as Completed` (`Als erledigt markieren`) — **default button** (preselected; `Return` confirms immediately!). Marks `P` as **completed** (`P.done_at = Some(now), P.canceled = false`) and marks all `N` open to-dos as **completed** (`t.done_at = Some(now), t.canceled = false`).
    - **Note on repeating to-dos inside `P`:** Completing/canceling `P` via this dialog does **not** spawn new future repeat occurrences inside a finished project (repeating rules on those closed occurrences stop generating while `P` is logged; Chunk 12 pauses/stops project-scoped repeat templates).
    - **Undo (`⌘Z`):** One atomic undo step reverts `P.done_at = None, P.canceled = false` AND reverts **only the `N` to-dos that were open** back to `done_at = None, canceled = false` (leaving to-dos that were already completed/canceled before the dialog untouched!).

- **Case 3: `N > 0` and action is Cancel (`P-19a` + `P-20`):**
  - Present a modal sheet:
    - **Title:** `"Cancel “<Project Name>”?"` / `"„<Projektname>“ abbrechen?"`
    - **Body:** `"There is 1 remaining open to-do in this project. It will also be marked as canceled."` / `"There are <N> remaining open to-dos in this project. They will also be marked as canceled."`  
      *(DE: `"In diesem Projekt gibt es noch 1 offene Aufgabe. Sie wird ebenfalls als abgebrochen markiert."` / `"In diesem Projekt gibt es noch <N> offene Aufgaben. Sie werden ebenfalls als abgebrochen markiert."`)*
    - **Buttons:**
      1. `Cancel` (`Zurück` / `Abbrechen`) — `Escape` dismisses with no changes.
      2. `Mark as Canceled` (`Als abgebrochen markieren`) — **default button** (`Return` confirms). Marks `P` as **canceled** (`P.done_at = Some(now), P.canceled = true`) and marks all `N` open to-dos as **canceled** (`t.done_at = Some(now), t.canceled = true`).
    - **Undo (`⌘Z`):** Single atomic undo step reverts `P` and those `N` to-dos back to open.

- **Batch completing/canceling multiple selected projects:** If multiple projects are selected and `⌘K` / `⌥⌘K` is pressed, sum `N` across all selected open projects; if `N > 0`, show one combined dialog (`"<M> projects have <N> remaining open to-dos…"`) and apply the chosen resolution atomically as one undo step.

#### Reopening a Logged Project (`P-20a`)
- **Triggers:** Click the checked/crossed circle on a logged project (in `Logbook`, `Logged Projects`, `All Projects` with `Show Logged Projects` enabled, or inside the project's own header), press `⌘K` on a selected logged project, click the header `Reopen` button, or choose `Mark as Incomplete` (`Als unerledigt markieren`) from `Q-25a`.
- **Behaviour (Things 3.15 parity):**
  1. Sets `P.done_at = .None`, `P.canceled = false`, `P.changed = now`.
  2. **Sidebar & Area restoration:** If `P.folder != 0` and that Area still exists, `P` returns to its Area; if that Area was deleted, `P.folder = 0` (top-level). If `P.is_later(today)` (`someday` or `when > today`), `P` re-enters `Later Projects`; otherwise `P` re-enters the main sidebar immediately.
  3. **Logged to-dos brought back with `P`:** Every completed or canceled to-do with `t.list == P.id` remains linked to `P` and is **brought back from the global Logbook into `P`'s own folded `"N logged items"` section** (still marked completed/canceled, NOT silently unchecked!). The user can then open `P`, expand `"Logged items"`, and individually uncheck whichever to-dos they want active again.
  4. *(Contrast with Undo `⌘Z`:)* Reopening is a deliberate forward action (undoable itself with `⌘Z`), distinct from immediately undoing a `P-20` dialog which restores the `N` formerly-open to-dos back to open.

### 4.7 `All Projects` Special List (`L-18`, `L-18a`, `L-18b`, `P-29`)

New `Place` variant: `.AllProjects` (canonical id `"all-projects"` for Quick Find / URL scheme).

- **How to reach it:**
  - Quick Find (`⌘F` → typing `"All Projects"` / `"Proj…"` / `"Alle Projekte"`, Chunk 16 `K-77`).
  - Menu bar `View → Go To → All Projects` (`Ansicht → Gehe zu → Alle Projekte`).
  - Does **not** occupy a permanent slot in the sidebar (matching Things 3).
- **Page Header:**
  - Title: `"All Projects"` / `"Alle Projekte"` with Zonu's projects symbol.
- **Content Layout (`L-18`):**
  - Shows **every open project** (`l.is_project() && !l.is_done()`), both **active** and **later** (Someday & future-scheduled).
  - **Grouping & Order:**
    1. **Loose Projects (no Area, `folder == 0`)** first, in `book.order` order — no section header above them.
    2. **Each Area** (in `book.order` order) that has at least one open project (or at least one logged project when `Show Logged Projects` is ON) as a bold Area section header, listing its projects in `Book.inside(area.id)` order. Clicking an Area section header navigates to `.Area { id }`.
  - **Active vs. Later distinction:** Active projects show a solid progress indicator; Someday and future-scheduled projects show a **dashed** progress indicator (plus start date badge if `when > today`, or subtle `"Someday"` / `"Irgendwann"` tag if `someday == true`).
  - **Row interactions:** Identical to Area page project rows (click selects, multi-select supported, double-click/`Return`/`⌘→` opens project, click circle completes, `⌥-click` cancels, `⌘S` When, `⇧⌘D` Deadline, `⇧⌘M` Move to Area, `⌘D` Duplicate, right-click `Q-25a`).
- **`Show Logged Projects` Toggle (`L-18a`):**
  - Placed at the bottom of `All Projects` whenever `logged_project_count > 0` (even if there are 0 open projects!).
  - Uses Zonu's pill/disclosure row pattern (`view/page.blood:275`): `"Show Logged Projects"` / `"Protokollierte Projekte einblenden"` (when ON: `"Hide Logged Projects"` / `"Protokollierte Projekte ausblenden"`).
  - **Keyboard focusable (3.11.1 parity):** Participates in `↑`/`↓` roving focus AND `Tab` order; `Return` or `Space` toggles it; VoiceOver announces toggle state (`EXPANDED`).
  - When toggled ON, completed and canceled projects appear in a `"Logged Projects"` section below the open projects (or inline in each Area's group? **Decision:** Dedicated `"Logged Projects"` section at the bottom sorted newest `done_at` first, matching Things 3's `"Show Logged Projects"` footer expansion so active overview stays clean and chronological log order is preserved!).
  - Session-only toggle state (resets to OFF on relaunch).
- **Toolbar `+ New Project` Button (`L-18b`):**
  - The bottom toolbar in `All Projects` replaces `+ New To-Do` with **`+ New Project`** (`+ Neues Projekt`, `⌥⌘N`).
  - Clicking `+ New Project` (or pressing `⌥⌘N` or `⌘N` inside `All Projects`) creates a new project (`folder = 0`, or inside the Area of the currently selected project row if one is selected!) and opens it with the title inline editor focused.

### 4.8 `Convert to Project` (`P-26`)

Turns a to-do that has grown multi-step into a full Project.

- **Entry Points:**
  - To-do context menu (`Q-25`) → `Convert to Project` (`In Projekt umwandeln`).
  - Menu bar `Items → Convert to Project` (`Einträge → In Projekt umwandeln`).
  - Opened to-do's `…` menu (Chunk 13).
- **Availability & Guards:**
  - Enabled **only** when **exactly 1** to-do is selected (or open), AND:
    - The to-do is **not** in Trash (`L-09`).
    - The to-do is **not** completed or canceled (`!t.is_done()`).
    - The to-do is **not** repeating (`t.repeat is .None` and not a Chunk 12 repeating template). When repeating, the menu item is shown **disabled** (greyed out) so users understand why it's unavailable.
  - Disabled for multi-selection (`picked.len() > 1`).
- **Exact Field Mapping (To-Do `T` → New Project `P`):**

| Source Field on To-Do `T` | Target on New Project `P` (or child to-dos) |
| --- | --- |
| `T.title` | `P.name` (if empty, `"New Project"` / `"Neues Projekt"`) |
| `T.note` | `P.note` (exact copy) |
| `T.tags` | `P.tags` (exact copy; Chunk 11 inheritance propagates them to `P`'s to-dos automatically) |
| `T.when`, `T.evening`, `T.someday`, `T.fresh` | `P.when`, `P.evening`, `P.someday`, `P.fresh` (exact copy) |
| `T.remind`, `T.reminded` | `P.remind`, `P.reminded` (exact copy) |
| `T.due` | `P.due` (exact copy) |
| `T.created` | `P.created` (preserves original creation timestamp!) |
| `now` | `P.changed = now` |
| **Parent Area (`P.folder`)** | • If `T` was in an Area's `loose` list (`folder = A`): `P.folder = A`.<br>• If `T` was inside another Project `Q` that belongs to Area `A` (`Q.folder = A`): `P.folder = A` (placed directly after `Q` in `A`).<br>• If `T` was in Inbox, global `loose` list, or a top-level Project (`Q.folder == 0`): `P.folder = 0` (top-level). |
| **Checklist (`T.steps`)** | Each `Step` `s` becomes a new `Todo` inside `P` (`list = P.id`) in exact order:<br>• `title = s.title`<br>• `created = now`, `changed = now`<br>• If `s.done && s.canceled` → `done_at = Some(now), canceled = true`<br>• Else if `s.done` → `done_at = Some(now), canceled = false`<br>• Else → `done_at = None, canceled = false`<br>• Dates (`when`, `due`, `remind`) are **not** copied to child to-dos; they stay on `P`. |
| **Zonu `T.starred`** | Cleared (Projects cannot be starred — Decision 5). Not lost silently if undo is invoked. |
| **Zonu `T.files` & `T.comments`** | Since `List` (Project) has no `files` or `comments` vectors (preserving 0.3.0 schema simplicity), preserve them **losslessly** in `P.note` only? **Better rule:** If `T.files` or `T.comments` is non-empty, append a clean markdown reference block at the end of `P.note` (`"Files:\n- <name> (<path>)"`, `"Comments:\n- <date>: <text>"`) so zero user data is ever destroyed! (And `⌘Z` restores the exact original `Todo` with its structured `files` and `comments`!) |
| **Original To-Do `T`** | Removed from `book.todos` (not sent to Trash; replaced by `P`). |

- **Post-conversion navigation:** Navigates immediately to `.List { id: P.id }` (pushing the previous place onto history so `⌘←` returns) and shows an Undo toast (`"Converted to project"` / `"In Projekt umgewandelt"`).
- **Undo (`⌘Z`):** Single atomic step removes `P` and all its generated child to-dos, and restores the exact original `T` (including its `id`, `list`, `steps`, `starred`, `files`, `comments`, and position).

### 4.9 `Duplicate` — To-Dos and Projects (`T-112`, `P-24`, `K-12`)

#### Entry Points & Shortcut (`K-12`)
- **`⌘D`** (active in default Things 3 key set once Chunk 09 lands; ignored when any text field/inline editor has first responder—inside text fields `⌘D` does nothing or follows AppKit).
- Context menu `Duplicate` (`Duplizieren`) in `Q-25` (to-dos) and `Q-25a` (projects).
- Menu bar `Edit → Duplicate` (`Bearbeiten → Duplizieren`, `⌘D`).
- **Disabled for:** Areas (cannot duplicate an Area), built-in lists (`Inbox`, `Today`, etc.), repeating templates/projects (`P-24`), and items inside `Trash`.

#### Duplicating To-Do(s) (`T-112`)
Applies to all selected to-dos (`picked`, or the open to-do if none picked) in display order:
- **New fields:** Fresh `id` for the to-do and every copied `step`, `file`, `comment`; `created = now`; `changed = now`; `next = 0`; `made = ""`; `reminded = false`.
- **Copied fields:** `list`, `heading` (Chunk 10), `title` (exact same title — Things 3 does **not** append `"Copy"` to duplicated to-dos!), `note`, `tags`, `when`, `evening`, `someday`, `due`, `remind`, `starred`, `steps` (preserving `title`, `done`, `canceled`), `files` (path references), `comments`.
- **Completed / Canceled to-do duplicated:** Always create a fresh **open** copy (`done_at = .None`, `canceled = false`, `created = now`, `changed = now`) so past tasks can be reused directly. If duplicated while inside `Logbook`, place the fresh open copy in its original `list` (if still open, else global `loose` list) and leave the user in place with a toast; if duplicated in any active list, insert each copy **immediately below its original** in `book.todos` (and in Today's manual order if in Today).
- **Repeating to-do:** If duplicating a regular occurrence that has `repeat`, clear `repeat` / `rule` on the duplicate (or disable for repeating templates in Chunk 12).
- **Selection after duplicate:** Select the newly created duplicate(s) so the user can immediately press `Return` to edit or `⇧⌘M` to move them.
- **Undo (`⌘Z`):** Single atomic step removes all newly added duplicate to-dos and restores prior selection.

#### Duplicating a Project (`P-24`)
Upgrades `core/share.blood:138` (`share.duplicate`) for full Project + template workflows:
- **Guard:** Disabled for repeating projects (Chunk 12) and for `INBOX` or `loose` lists.
- **Naming:** Reuse Zonu's existing collision-free `copy_name` helper (`core/share.blood:138`, producing `"<Name> Copy"`, `"<Name> Copy 2"`, … / `"<Name> Kopie"`, …) so duplicated projects stay unambiguously distinguishable in the sidebar and `All Projects`, and immediately select/focus the copy (navigating to it with its title ready to rename if triggered from inside the project page, or selecting the new project row directly below the original if triggered from Area / All Projects / Later Projects / Sidebar).
- **Copied Project fields:**
  - `folder` (same Area, placed immediately after the original project in `Book.inside` / `book.order`).
  - `note`, `tags`.
  - **Dates preserved (`P-24`):** `when`, `evening`, `someday`, `due`, `remind` (with `reminded = false`) stay as they were on the original project (essential for template workflows!).
  - **Reset lifecycle fields:** `id = fresh_id()`, `created = now`, `changed = now`, `done_at = .None`, `canceled = false`, `fresh = false`, `repeat = .None`, `rule = .None`.
- **Copied Children:**
  - **Headings (Chunk 10 hook):** Copy all non-archived headings of the original project in order with fresh IDs, building an `old_heading_id -> new_heading_id` map.
  - **To-dos:** Copy all **open** to-dos of the original project (`!t.is_done()`) in exact order with fresh IDs, remapping `t.list = new_project_id` and `t.heading` via the heading map. **Do NOT copy already-completed or canceled (logged) to-dos** from the original project into the new copy (a duplicated template project must start clean, not pre-polluted with last year's Logbook entries!). Preserve each copied to-do's `title`, `note`, `tags`, `when`, `evening`, `someday`, `due`, `remind` (`reminded = false`), `starred`, `steps` (preserving checklist items and their states verbatim for template fidelity), `files`, and `comments`; reset `created = now`, `changed = now`, `next = 0`, `made = ""`.
- **Undo (`⌘Z`):** Single atomic step removes the new project, its copied headings, and its copied to-dos, and returns to the prior view/selection.

---

## 5. Move Popover (`Q-19`, `Q-19a`, `Q-19b`, `Q-19c`, `Q-19d`, `P-36`, `P-57a`, `K-25`)

Replaces Zonu's flat unsearchable `"Move to"` submenu (`core/pop.blood:109`) with a keyboard-first, type-to-filter **Move Popover**.

### 5.1 Entry Points & Anchoring (`Q-19`, `K-25`)

- **Keyboard:** `⇧⌘M` (`K-25`) — works for:
  - One or more selected closed to-dos (in any list except Trash).
  - The currently open to-do card (Chunk 13).
  - One or more selected projects (in sidebar, Area page, Today, All Projects, Later Projects, Someday, Upcoming).
  - The current project page when **no to-do is selected** (moves the project itself to another Area!).
  - A selected heading (Chunk 10 hook, `Q-19d`).
  - Inside **Quick Add** (Chunk 15 hook, sets the draft to-do's destination).
- **Pointer / Menu:**
  - Toolbar **Move** button (arrow-right icon, enabled when selection is movable).
  - Context menu `Move…` (`Verschieben…`) on to-dos (`Q-25`), projects (`Q-25a`), and headings (Chunk 10).
  - Menu bar `Items → Move…` (`Einträge → Verschieben…`, `⇧⌘M`).
- **Anchoring:**
  - Anchored to the toolbar Move button when invoked from toolbar; anchored adjacent to the primary selected row (or project header) when invoked via `⇧⌘M` or context menu; centered horizontally in the page if the anchor is off-screen.
  - Dismissing: `Escape` or clicking outside closes the popover without moving anything and restores focus to the prior selection.

### 5.2 Target Filtering by Selection Type (`Q-19`, `Q-19c`, `Q-19d`, `P-36`)

The popover adapts its candidate list to **what is being moved**:

| Selection Being Moved | Default List (empty search query) | Additional Targets When Typing (`query != ""`) |
| --- | --- | --- |
| **One or more To-Dos** | 1. **`No Project`** / **`No Area`** (`Q-19c`, §5.5) — shown **only** if at least one selected to-do currently belongs to a project or an area!<br>2. **`Inbox`** — shown unless all selected to-dos are already in Inbox.<br>3. *(separator)*<br>4. **Areas & Projects in sidebar order:**<br>&nbsp;&nbsp;• Top-level active Projects (`folder == 0`)<br>&nbsp;&nbsp;• Each Area (bold, selectable to move as loose Area to-dos!), followed indented by its active Projects.<br>5. *(separator, if any later projects exist)*<br>6. **Later Projects** (Someday & future-scheduled projects, with dashed circle icon and Area subtitle if any).<br>*(Logged projects, Trash, and `loose` lists NEVER appear as targets!)* | **Headings (`P-36`):** Active (non-archived) headings from all open projects (Chunk 10 hook) become searchable and appear in results showing `<Heading Title>` with `<Project Name>` subtitle (and Area if applicable). **Headings are strictly hidden while the search query is empty.**<br>Plus **`+ New Project "<query>"`** (`Q-19b`, §5.4). |
| **One or more Projects** (`Q-19d`) | 1. **`No Area`** (`Q-19c`, §5.5) — shown **only** if at least one selected project currently has `folder != 0`.<br>2. *(separator)*<br>3. **All Areas** in `book.order` order (excluding the current Area if all selected projects are already in that single Area, or showing it ticked/disabled). | Filters Areas by name. Does **not** show Inbox, Projects, Headings, or `+ New Project`. |
| **One or more Headings** (`Q-19d`, Chunk 10 hook) | All open **Projects** (active first in sidebar order, then Later projects with dashed icon), excluding the heading's current project. | Filters Projects by name + **`+ New Project "<query>"`** (`Q-19b`). |
| **Mixed Selection (To-Dos + Projects)** | Disabled (`⇧⌘M` is a no-op; toolbar Move button & menu item disabled — moving heterogeneous types in one target picker is ambiguous). | — |

### 5.3 Type-to-Filter & Multi-Token Matching (`Q-19a`, `P-36`)

- **Initial Focus:** Opening the Move popover immediately focuses its top search field (`placeholder: "Move"` / `"Verschieben"`), with the first valid target pre-highlighted so typing + `Return` is a zero-mouse flow.
- **Matching Algorithm (shared with Chunk 16 Quick Find):**
  1. Normalize query and candidate strings: **case-insensitive** and **diacritic/accent-insensitive** (e.g., `"uber"` matches `"Überblick"`, `"cafe"` matches `"Café"`).
  2. Split trimmed query on whitespace into tokens `t_1, t_2, …, t_k`.
  3. **Project / Area / Inbox match:** Every token `t_i` must match a word prefix or substring of the target's name (or for a project inside an Area, tokens may span `<Area Name> <Project Name>`).
  4. **Project + Heading multi-token match (`P-36`, `Q-19a`):** For every active Heading `H` inside open Project `P`, build composite searchable string `"<P.name> <H.title>"` (and `"<H.title>"`). Every query token must match either `P.name` or `H.title`, AND at least one token must match `H.title`!
     - **Canonical example (`far prep`):** Project `"Faroe Islands"` + Heading `"Preparation"` → token `"far"` matches `"Faroe Islands"`, token `"prep"` matches `"Preparation"` → matches and ranks at the top!
     - Single-token example (`prep`): matches heading `"Preparation"` across projects, each showing its parent project name as subtitle so the user can disambiguate.
  5. **Ranking:**
     - Tier 1: Exact prefix match on target name (or exact multi-token prefix on `project + heading`, e.g., `far prep`).
     - Tier 2: Word-boundary prefix match (`"isl"` matching `"Faroe Islands"`).
     - Tier 3: Substring / subsequence match.
     - Tie-breaker: Active targets before Later targets; sidebar order.
- **Keyboard inside Move Popover:**
  - Typing any character updates the filter live (0 ms debounce) and resets highlight to the top result.
  - `↑` / `↓`: moves highlight (wrapping or clamping cleanly; never loses focus from the search input—uses roving `aria-activedescendant` pattern for VoiceOver!).
  - `Return`: commits the highlighted target, moves the item(s), closes the popover, plays `.Placed` soft sound, and pushes one atomic Undo step.
  - `Escape`: if query is non-empty, first `Escape` clears query (or closes popover immediately — **Decision:** In Things 3, `Escape` closes the Move popover immediately so dismissing is always one keypress!).

### 5.4 `+ New Project "<typed name>"` Row (`Q-19b`)

When moving **to-dos** (or **headings** in Chunk 10) and `query.trim()` is non-empty:
- Show a creation row at the bottom of the results list: **`+ New Project "<trimmed query>"`** (`+ Neues Projekt „<trimmed query>“`) whenever no existing open project has an exact case-insensitive name equal to `trimmed query`.
- If there are **0** matching existing targets, `+ New Project "<trimmed query>"` is the sole row and is **automatically highlighted**, so pressing `Return` immediately creates the project and moves the items into it!
- **Action on select / `Return`:**
  1. Creates a new open Project with `name = trimmed_query`, `folder = 0` (or if all moved to-dos came from the same Area `A`, place the new project inside Area `A`? **Decision:** Place at top-level `folder = 0` by default—consistent with Things 3—so it is immediately predictable in the sidebar).
  2. Moves all selected to-dos into the new project (`t.list = new_id`, `t.heading = 0`, preserving dates/tags/notes).
  3. Closes the popover. Does **not** navigate away from the user's current list (keeps Inbox triage fast!).
  4. **Atomic Undo (`⌘Z`):** Removes the newly created project AND moves all to-dos back to their exact prior lists, headings, and positions.

### 5.5 `Remove from Project` / `Remove from Area` / `No Project` / `No Area` (`P-57a`, `Q-19c`, `Q-19d`)

1. **Removing a To-Do from its Project or Area:**
   - **Via Move popover (`Q-19c`):** Top row labeled **`No Project`** (`Kein Projekt`) when the selected to-do(s) are in a project, **`No Area`** (`Kein Bereich`) when in an area's loose list, or **`No Project / Area`** (`Kein Projekt / Bereich`) for a mixed selection of project + area to-dos. Icon: crossed/clear box (`⌧` / Zonu's remove-container symbol).
   - **Via Context Menu (`Q-25`) / Items Menu (`P-57a`):** Directly offers **`Remove from Project`** (`Aus Projekt entfernen`) or **`Remove from Area`** (`Aus Bereich entfernen`) — shown only when applicable (hidden for Inbox and already-loose to-dos).
   - **Exact State Mutation:**
     - Lazily ensures the global hidden loose list exists (`folder = 0, loose = true`).
     - Moves each selected to-do to `t.list = global_loose_id`, clears `t.heading = 0`, updates `t.changed = now`.
     - **CRITICAL:** Does **NOT** move the to-do back into Inbox! The to-do remains active (visible in `Anytime`, and in `Today`/`Upcoming`/`Someday` according to its own dates).
     - Note: Inherited project/area tags (Chunk 11) are naturally no longer inherited; tags assigned directly to the to-do stay intact.
2. **Removing a Project from its Area:**
   - **Via Move popover (`Q-19c`, `Q-19d`):** Top row **`No Area`** (`Kein Bereich`).
   - **Via Context Menu (`Q-25a`) / Items Menu (`P-57a`):** **`Remove from Area`** (`Aus Bereich entfernen`), shown when `P.folder != 0`.
   - **Exact State Mutation:** Sets `P.folder = 0`, places `P` in `book.order` (right below its former Area, or at the end of top-level items), calls `book.settle()`, updates `P.changed = now`. Atomic undo restores `P.folder` and `book.order`.
3. **Moving a To-Do INTO `Inbox` via Move popover:**
   - Sets `t.list = INBOX`, clears `t.heading = 0`, clears `t.when = None`, `t.evening = false`, `t.someday = false`, `t.remind = None` (matching Chunk 03 Inbox semantics: Inbox holds unscheduled/unsorted items; `due` deadline is preserved if set).
4. **Moving a To-Do INTO an Area or Project via Move popover:**
   - **Into Area `A`:** Lazily ensures `A`'s hidden `loose` list exists; sets `t.list = area_loose_id`, `t.heading = 0`.
   - **Into Project `P`:** Sets `t.list = P.id`, `t.heading = 0` (appended at bottom or top per `prefs.add_on_top`—wait: Things 3 appends moved items to the bottom of the target project/heading; respect `book.prefs.add_on_top` for consistency with Zonu's existing `move_all_to_list`!).
   - **Into Heading `H` of Project `P` (`P-36`):** Sets `t.list = P.id`, `t.heading = H.id` (inserted at the end of heading `H`'s to-dos).

---

## 6. Show in Parent List, Get Info & Context Menus (`K-65`, `T-125`, `Q-25`, `Q-25a`)

### 6.1 Show in Parent List (`K-65` — `⌘L`)

- **Command Name:** Dynamically titled in menus based on target:
  - `Show in Project` (`Im Projekt zeigen`) when the selected to-do belongs to a Project.
  - `Show in Area` (`Im Bereich zeigen`) when the selected to-do belongs to an Area's loose list.
  - `Show in Inbox` (`Im Eingang zeigen`) when viewing a dated/starred Inbox to-do from Today/Upcoming/Starred (if possible).
  - Generic fallback in menu bar when disabled: `Show in Project` (`Im Projekt zeigen`).
- **Entry Points:** `⌘L` (`K-65`), menu bar `View → Show in Project` (`Ansicht → Im Projekt zeigen`), and context menu `Q-25` (when viewing from an aggregate list).
- **When Enabled:**
  - Exactly **1** to-do is selected (or open), AND
  - The to-do has a parent Project (`!list.loose && list.id != INBOX`) or Area (`list.loose && list.folder != 0`), AND
  - The user is **not already** on that exact parent page (`app.place != target_place`).
  - **Disabled** when: multiple items are selected, no item is selected, the to-do is in the global loose list (`folder == 0 && loose == true`, has no project or area), the user is already viewing the parent project/area, or a text field has first responder.
- **Exact Behaviour on Trigger:**
  1. Push current `app.place` (and scroll/selection) onto Chunk 16's navigation history so `⌘←` (`K-67`) returns seamlessly.
  2. Navigate **instantly** to `.List { id: t.list }` (for a Project) or `.Area { id: list.folder }` (for an Area).
  3. **Unfold if needed (coordinates with Chunk 16 `L-31b`):**
     - If `t` is a Later item (`t.someday` or `t.when > today`), automatically expand the page's `"Later items"` disclosure!
     - If `t` is logged (`t.is_done()`), automatically expand the page's `"Logged items"` disclosure!
  4. Select `t.id` (clearing prior selection), scroll `t` smoothly into the center of the viewport (instant on page switch), and briefly pulse/focus the row so the user's eye lands directly on it.
  5. If the parent project is inside a collapsed Area in the sidebar, keep the sidebar as-is (or expand only if needed—matching Things 3: do **not** disturb the user's collapsed sidebar areas).

### 6.2 `Get Info` (`T-125`)

Shows exact creation and completion/cancellation timestamps (with date **and** time!) for any to-do or project.

- **Entry Points:**
  - To-do context menu (`Q-25`) → `Get Info` (`Informationen`).
  - Project context menu (`Q-25a`) and Project header `…` menu → `Get Info` (`Informationen`).
  - Menu bar `Items → Get Info` (`Einträge → Informationen`).
  - Disabled for Areas, built-in lists, and multi-selections (`picked.len() > 1`).
- **Presentation:** Lightweight macOS popover anchored to the selected row / project header (or compact non-blocking sheet if triggered via menu bar with anchor off-screen). Dismissed by `Escape`, `Return`, or clicking outside.
- **Content:**
  - **Item Title** (single-line truncated header, bold `13 pt`).
  - **Created** (`Erstellt`): localized full date + time, e.g., `12 Dec 2026 at 14:32` / `12. Dez. 2026 um 14:32` (from `created`, local minutes since 1970). If `created == 0` (legacy imported item), display `"—"` / `"Unbekannt"`.
  - **Modified** (`Geändert`): shown **only if** `changed != 0 && changed != created`? **Note:** `docs/parity/things3.md` `T-126` notes Things 3 tracks modification date internally and does *not* show it in Get Info—so **show only `Created` and (when finished) `Completed` or `Canceled`** to keep the popover calm and uncluttered!
  - **Completed** (`Erledigt`) — shown when `done_at is .Some(m) && !canceled`: full localized date + time (and **both** Created and Completed are shown simultaneously—fixing Zonu's current detail footer gap where Completed overwrote Created!).
  - **Canceled** (`Abgebrochen`) — shown when `done_at is .Some(m) && canceled`: full localized date + time.
  - **VoiceOver:** Reads `"<Title>. Created <date and time>. Completed <date and time>."`

### 6.3 Exact Context Menus (`Q-25`, `Q-25a`)

All context menus are rendered as native macOS menus via `core/pop.blood` + `mac/menu.m`. Each coordinates with Chunk 08's `core/pop.blood` baseline.

#### A. To-Do Context Menu (`Q-25`)
Applies to `App.targets()` (the clicked to-do, or all `picked` to-dos if the clicked to-do is part of the selection; single vs. plural wording adapts automatically):

| # | Item (EN / DE) | Shortcut Hint | Visibility & Enablement Rules |
| --- | --- | --- | --- |
| 1 | `When…` / `Wann …` | `⌘S` | Hidden in Trash & Logbook. Opens When popover. |
| 2 | `Move…` / `Verschieben …` | `⇧⌘M` | Hidden in Trash. Opens Move popover (`Q-19`). |
| 3 | `Tags…` / `Tags …` | `⇧⌘T` | Hidden in Trash. Hook for Chunk 11. |
| 4 | `Deadline…` / `Frist …` | `⇧⌘D` | Hidden in Trash & Logbook. Opens Deadline popover. |
| 5 | `Repeat…` / `Wiederholen …` | `⇧⌘R` | Hidden in Trash & Logbook. Hook for Chunk 12. |
| — | *Separator* | | |
| 6 | `Complete` / `Erledigen` *(or `Mark as Incomplete` / `Als unerledigt markieren`)* | `⌘K` | Hidden in Trash. Toggles based on `a.will_complete(ids)`. |
| 7 | `Cancel` / `Abbrechen` | `⌥⌘K` | Shown for open to-dos (not Trash/Logbook). |
| 8 | `Log Completed` / `Erledigte protokollieren` | `⇧⌘Y` | Shown only when there are unlogged completed/canceled items on the page (Chunk 08). |
| 9 | `Star` / `Markieren` *(or `Remove Star` / `Markierung entfernen`)* | | Zonu extra (Decision 5). Hidden in Trash. |
| — | *Separator* | | |
| 10 | `Show in Project` / `Show in Area` *(dynamic)* | `⌘L` | Shown & enabled only when `K-65` guard holds (§6.1). |
| 11 | `Convert to Project` / `In Projekt umwandeln` | | Shown for single non-trashed open to-do; disabled if repeating (`P-26`). |
| 12 | `Remove from Project` / `Remove from Area` | | Shown only when all targets are in a project or area (`P-57a`). |
| 13 | `Duplicate` / `Duplizieren` | `⌘D` | Hidden in Trash; disabled for repeating templates (`T-112`). |
| 14 | `Delete To-Do` / `Delete <N> To-Dos` | `⌘⌫` | In Trash: replaced by `Put Back` + `Delete Permanently` (Chunk 08). |
| — | *Separator* | | |
| 15 | `Share…` / `Teilen …` | | Submenu/macOS share sheet + `Copy Link` (Chunk 20 hook). |
| 16 | `Get Info` / `Informationen` | | Enabled for single selection (`T-125`). |

*(Note: Zonu's legacy `Move Up`/`Move Down` rows in `core/pop.blood:113` are superseded by `⌘↑`/`⌘↓` from Chunk 01 and drag-and-drop, keeping the menu crisp and matched to Things 3.)*

#### B. Project Context Menu (`Q-25a` — Sidebar, Area Page, Today, All Projects, Later Projects, Someday, Upcoming, Logbook)

| # | Item (EN / DE) | Shortcut Hint | Visibility & Enablement Rules |
| --- | --- | --- | --- |
| 1 | `Open in New Window` / `In neuem Fenster öffnen` | | Hook for Chunk 27 (hidden until Chunk 27 ships). |
| — | *Separator (when #1 shown)* | | |
| 2 | `When…` / `Wann …` | `⌘S` | Hidden when project is logged or trashed (`P-15`). |
| 3 | `Tags…` / `Tags …` | `⇧⌘T` | Hidden in Trash. Hook for Chunk 11 (`P-14`). |
| 4 | `Deadline…` / `Frist …` | `⇧⌘D` | Hidden when logged or trashed (`P-16a`). |
| 5 | `Move…` / `Verschieben …` | `⇧⌘M` | Hidden in Trash. Opens Move popover targeting Areas (`Q-19d`). |
| 6 | `Remove from Area` / `Aus Bereich entfernen` | | Shown only when `P.folder != 0` and not trashed (`P-57a`). |
| — | *Separator* | | |
| 7 | `Complete Project` / `Projekt abschließen` *(or `Mark as Incomplete` / `Als unerledigt markieren`)* | `⌘K` | Hidden in Trash (`P-19`, `P-20a`). |
| 8 | `Cancel Project` / `Projekt abbrechen` | `⌥⌘K` | Shown only when project is open (`P-19a`). |
| — | *Separator* | | |
| 9 | `Rename` / `Umbenennen` | | Sidebar & header `…` menu: activates inline editor (§3.4). Hidden for multi-select. |
| 10 | `Duplicate Project` / `Projekt duplizieren` | `⌘D` | Hidden in Trash; disabled for repeating projects (`P-24`). |
| 11 | `Delete Project` / `Projekt löschen` | `⌘⌫` | Moves to Trash (Chunk 08 `P-31`). In Trash: `Put Back` / `Delete Permanently`. |
| — | *Separator* | | |
| 12 | `Share…` / `Teilen …` | | Plain-text share / Copy Link (Chunk 20 `P-25`). |
| 13 | `Get Info` / `Informationen` | | Enabled for single project (`T-125`). |

#### C. Area Context Menu (`Q-25a` — Sidebar & Area Page Header `…` Menu)

| # | Item (EN / DE) | Shortcut Hint | Visibility & Enablement Rules |
| --- | --- | --- | --- |
| 1 | `Open in New Window` / `In neuem Fenster öffnen` | | Hook for Chunk 27 (hidden until Chunk 27 ships). |
| — | *Separator (when #1 shown)* | | |
| 2 | `New Project` / `Neues Projekt` | `⌥⌘N` | Creates a project inside this Area (`P-10`). |
| 3 | `Tags…` / `Tags …` | `⇧⌘T` | Hook for Chunk 11 (`P-04`). |
| 4 | `Rename` / `Umbenennen` | | Activates inline editor in sidebar (if triggered in sidebar) or Area page header (`P-07`). |
| — | *Separator* | | |
| 5 | `Delete Area…` / `Bereich löschen …` | `⌘⌫` | Triggers §3.5 (`P-08`). (Omit ellipsis if area is empty.) |

---

## 7. Midnight Transitions, Edge Cases, Empty States, Undo & Visual Direction

### 7.1 Midnight / Day-Change Behaviour

When local date `today` advances (on launch or midnight timer tick, comparing against `book.prefs.seen_day`):

1. **Future-Start Projects Arriving (`P-22`, `L-03a`):**
   - Any open project with `!P.someday && P.when is .Some(w) && w > seen_day && w <= today`:
     - Sets `P.fresh = true` ("new in Today" mark).
     - Automatically re-enters the main sidebar under its `folder` and `book.order` position.
     - Automatically appears in **Today** (`L-03a`).
     - Leaves `Later Projects` (`L-10`, hiding `"X later projects"` if count reaches 0).
     - Its open unscheduled to-dos automatically re-enter `Anytime`.
2. **Project `This Evening` Reset:**
   - Any open project with `P.evening == true && P.when is .Some(w) && w < today`:
     - Resets `P.evening = false` and rolls `P.when = .Some(today)` (stays in Today's daytime list without turning red — Decision "Plans are not alarms").
3. **Project Deadlines (`P-16`, `P-59a`, `L-03a`):**
   - Any open project with `P.due is .Some(d) && d <= today`:
     - Appears in **Today** (`L-03a`) and renders its sidebar deadline label (`P-59a`) in red warning ink (`colors.late()`).
     - If `d > seen_day && d <= today`, marks `P.fresh = true`.
4. **Past-Start Projects Remaining Open:**
   - Any open project with `P.when is .Some(w) && w < today` stays in `Today` and in the active sidebar with no red overdue styling (only Deadlines turn red).

### 7.2 Edge Cases

| Edge Case | Deterministic Behaviour |
| --- | --- |
| **Empty project (`0` to-dos)** | Progress indicator draws empty circle (`0.0`). Completing it (`⌘K` / click) completes immediately without `P-20` dialog. |
| **Project with only Someday to-dos** | `open > 0`, `completed == 0` → `fraction = 0.0`. Completing the project **does** trigger the `P-20` open to-dos dialog (Someday to-dos are still open!). |
| **Project with only Canceled to-dos** | `completed == 0`, `open == 0` → `fraction = 0.0` (no NaN / no false 100%). Completing skips `P-20` dialog. |
| **Moving the last active project out of an Area (or to Someday)** | The Area remains in the sidebar (areas are never auto-deleted); its disclosure triangle disappears until it has an active project again. |
| **Deleting the currently viewed Project or Area** | Navigate immediately to `Today` (or parent Area if a project inside an Area was deleted and the Area still exists!). |
| **Reopening a logged project whose parent Area was deleted** | `P.folder` is reset to `0`; project reappears at the top level of the sidebar (or `Later Projects` if `someday`/`when > today`). |
| **Converting a to-do inside a Project `Q` (`P-26`)** | New project inherits `Q.folder` (placed right after `Q`), NOT nested inside `Q` (projects never nest inside projects). |
| **Pressing `⌘D` / `⇧⌘M` / `⌘L` / `⌘K` while editing text** | When any text field or inline editor (title, project notes, search bar, sidebar rename) is first responder: `⌘K`, `⌘D`, `⌘L` do **not** hijack text editing (`⌘L` / `⌘D` ignored inside text fields; `⇧⌘M` is allowed inside Quick Add to pick destination, ignored inside inline title/note editors). |
| **Long project/area names with sidebar deadline (`P-59a`)** | Sidebar row reserves exact width for the deadline pill first; title truncates cleanly with trailing ellipsis (`…`). |
| **Duplicating a project (`P-24`) inside `Later Projects`** | Because `when`/`someday` are copied, the duplicate also stays in `Later Projects` (directly below the original) rather than jumping unexpectedly into the active sidebar. |
| **Two hidden `loose` lists with `folder == A` in corrupt `zonu.json`** | `Book.mend` merges all to-dos from duplicate `loose` lists for the same `folder` into the lowest-ID `loose` list and removes the extras. |
| **Zonu 0.3.0 opening a Chunk 09 `zonu.json`** | `version` stays `1`; Projects appear as normal Lists, Areas as Folders, Area direct to-dos as a List named after the Area inside that Folder, global loose to-dos as a top-level List named `"Anytime"`. Zero to-dos are sent to Inbox. |

### 7.3 Empty States

Every empty view uses calm, centered secondary copy (no jarring borders, bilingual EN/DE):

| View | Empty State Copy (EN / DE) |
| --- | --- |
| **Empty Area page** (0 projects, 0 to-dos, 0 later) | `"No projects or to-dos in this area"` / `"Keine Projekte oder Aufgaben in diesem Bereich"` (plus hint to press `⌘N` for a to-do or `⌥⌘N` for a project). |
| **Empty Project page** (0 active to-dos, 0 later, 0 logged) | `"No to-dos yet"` / `"Noch keine Aufgaben"` (notes field remains directly clickable under the header!). |
| **Empty `All Projects`** (0 open projects, 0 logged projects) | `"No projects yet"` / `"Noch keine Projekte"` (toolbar `+ New Project` remains active). |
| **Empty `All Projects` with logged projects** | `"No active projects"` / `"Keine aktiven Projekte"`, with the `Show Logged Projects` toggle visible right below (`L-18a`). |
| **Empty `Later Projects`** (after moving/activating the last one while viewing) | `"No later projects"` / `"Keine späteren Projekte"` (entry disappears from sidebar once user navigates away). |
| **Move Popover — no matching targets** | When moving to-dos/headings: displays the highlighted **`+ New Project "<query>"`** row (`Q-19b`). When moving projects (Areas only): displays quiet `"No matching areas"` / `"Keine passenden Bereiche"`. |

### 7.4 Undo & Redo Contract

Every mutation in Chunk 09 registers a **single atomic undoable entry** (`⌘Z` / `⇧⌘Z`) restoring both data and navigation/selection cleanly:

- Create Area / Create Project (`P-60`, `P-10`, `L-18b`)
- Rename Area / Rename Project (`P-07`) — coalesced per edit session, not per keystroke
- Edit Project Notes (`P-13`) — coalesced per edit session / pause
- Delete Area — both `Delete Area & Contents` and `Delete Area Only` (`P-08`)
- Set/Clear Project `When`, `Reminder`, `Deadline` (`P-15`, `P-15a`, `P-16`, `P-16a`)
- Complete / Cancel Project — including batch open-to-do resolution (`P-19`, `P-19a`, `P-20`)
- Reopen Logged Project (`P-20a`)
- Convert to Project (`P-26`)
- Duplicate To-Do(s) (`T-112`) and Duplicate Project (`P-24`)
- Move via Move Popover — including `+ New Project "<name>"` creation + move (`Q-19`–`Q-19d`, `P-36`, `P-57a`)

*(Non-data UI toggles—sidebar disclosure clicks `K-88`/`K-89`, `"Later items"` disclosure `P-09`, `"Show Logged Projects"` `L-18a`, navigation `⌘L`, `Get Info`—are **not** pushed onto the undo stack.)*

### 7.5 Visual & Spatial Direction (Words & Measurements Only)

All visual tokens live in `view/look.blood` with paired light and dark values (no copied Things 3 artwork, icons, or trademarks):

- **Sidebar (`P-56`, `P-59`, `P-59a`, `L-10`):**
  - Row height `34 pt`, `NEST = 14 pt` indent for projects under an Area.
  - Area rows: `13 pt` semibold, subtle geometric Area symbol (`16 × 16 pt`), trailing disclosure chevron (`28 × 34 pt` hit area, rotates smoothly within `160 ms`).
  - Project rows: `13 pt` regular, leading Progress Indicator (`15 × 15 pt` circle with `1.5 pt` stroke; dashed `2.5 pt` dash / `2 pt` gap when Later), trailing Deadline label (`11.5 pt` tabular figures, `colors.count()` normally, `colors.late()` when `due <= today`).
  - `"X later projects"` footer-of-list row: `12.5 pt` regular in `colors.soft()`, `8 pt` top margin from last area/project.
  - Sidebar bottom bar (`P-60`): `38 pt` height, subtle top hairline, centered/leading `+ New List` button.
- **Area & Project Page Headers (`P-02`, `P-12`, `P-13`):**
  - Page horizontal padding `32 pt` (scales in narrow windows in Chunk 26).
  - Title: `24 pt` bold (`page title` step), leading icon/progress indicator (`22 × 22 pt`) vertically aligned to cap-height, `10 pt` gap to title.
  - Metadata chips row (When, Deadline, Tags): `8 pt` below title, `6 pt` horizontal gap between chips, `22 pt` chip height, `6 pt` corner radius.
  - Project notes (`P-13`): `13.5 pt` regular, `1.45×` line height, `10 pt` below metadata, `18 pt` bottom margin before first to-do/heading.
- **Project Rows Inside Pages (`P-02`, `L-03a`, `L-18`, `L-10`):**
  - Row height `36 pt`, `16 × 16 pt` Progress Indicator on left (generous `32 × 36 pt` click hit target), `13.5 pt` medium title, subtle `11.5 pt` secondary Area subtitle when shown outside the Area page, trailing Deadline/When chips aligned right.
- **Move Popover (`Q-19`):**
  - Width `260 pt`, max height `340 pt` (scrollable target list), corner radius `10 pt`, macOS popover shadow and subtle `1 pt` hairline border.
  - Top search field height `34 pt` with bottom hairline; target rows height `28 pt` with `10 pt` horizontal padding; active highlight uses `colors.picked()` / accent tint; subtitle (`Project Name` for headings, `Area Name` for later projects) rendered in `11.5 pt` muted ink on the right or second line.
- **Motion Ceiling:** Every transition (disclosure chevron, folder slide, project completion fade, popover open/close) completes within **≤ 200 ms** (`zonu.look.QUICK` / `zonu.look.glide()`); all page navigation is **instant** (`0 ms`).
- **Accessibility (VoiceOver):** Every interactive element—disclosure triangles, progress indicators, project rows, `"Later items"`, `"Show Logged Projects"`, Move popover search + active descendant, Get Info popover—exposes explicit localized labels, roles, and `EXPANDED`/`SELECTED` states.

### 7.6 Parked & Deferred Items (Explicitly Out of Chunk 09)

- **Repeating Projects (`P-28`, `L-17`, `L-38`):** Owned by Chunk 12. Chunk 09 only guards `Duplicate` (`P-24`) and `Convert to Project` (`P-26`) against repeating items.
- **Headings creation, reordering & archiving (`P-32`–`P-35`, `K-06`, `K-07`):** Owned by Chunk 10. Chunk 09 ships the Move popover heading-target protocol (`P-36`, `Q-19d`) and duplication hook (`P-24`).
- **Area & Project Tags popover and inheritance (`P-04`, `P-04a`, `P-14`):** Owned by Chunk 11. Chunk 09 reserves the header tags row and context-menu slot.
- **Markdown & Find in Text in Project Notes:** Owned by Chunk 14.
- **Open in New Window (`K-49`, `K-50`):** Owned by Chunk 27.
- **Drag to-dos/projects onto built-in lists & Areas (`P-58a`–`P-58d`) and rich item copy/paste (`K-13`, `K-14`):** Owned by Chunk 17.
- **Apple Developer Account (`parked`):** Chunk 09 itself needs no Apple Developer Account and ships fully locally under ad hoc signing. Widgets showing projects, App Intents / Shortcuts (`Create Project`, `Find Projects`), Siri, Handoff, and Developer ID notarization remain parked for an Apple Developer Account.
- **iOS/iPadOS/watchOS/visionOS parity & cross-device sync:** Parked (outside Mac Chunk 09; `List` and `Folder` new fields require permanent sync field numbers in `docs/sync.md` before sync activates).

---

## 8. Verified Sources

- Cultured Code — *Things Guide* (Areas & Projects concepts): `https://culturedcode.com/things/guide/`
- Cultured Code Support — *Organizing with Areas* (`6037627`): `https://culturedcode.com/things/support/articles/6037627/`
- Cultured Code Support — *Moving Items in Things* (`9651894` — Move popover, `⇧⌘M`, `No Project/Area`, headings & `far prep` fuzzy matching, `+ New Project`): `https://culturedcode.com/things/support/articles/9651894/`
- Cultured Code Support — *Breaking Down Stuck To-Dos / Convert to Project & All Projects* (`8491676`): `https://culturedcode.com/things/support/articles/8491676/`
- Cultured Code Support — *Working with Templates / Duplicate Project & To-Do* (`2693493`): `https://culturedcode.com/things/support/articles/2693493/`
- Cultured Code Support — *Looking Up the Creation Date (Get Info)* (`8453951`): `https://culturedcode.com/things/support/articles/8453951/`
- Cultured Code Support — *Keyboard Shortcuts for Mac* (`2785159` — `⌥⌘N`, `⌘D`, `⇧⌘M`, `⌘L`, `⌘K`, `⌥⌘K`, `⌘-click` / `⌥⌘-click` triangles): `https://culturedcode.com/things/support/articles/2785159/`
- Cultured Code Support — *Things for Mac Release Notes* (`1100684` — Later Projects, Show Logged Projects 3.11.1, Reopening Logged Projects 3.15, Control-click Deadline 3.20.7, sidebar deadlines, area renaming/deletion, open to-dos on project completion): `https://culturedcode.com/things/support/articles/1100684/`
- Cultured Code Blog — *The Quick Find Update (Things 3.11)* (All Projects, Logged Projects, New Project inside All Projects): `https://culturedcode.com/things/blog/2019/12/the-quick-find-update/`
- Zonu Parity Audit & Codebase: `docs/parity/things3.md`, `core/model.blood`, `core/arrange.blood`, `core/counts.blood`, `core/pop.blood`, `core/share.blood`, `core/many.blood`, `core/menu.blood`, `view/sidebar.blood`, `view/sheets.blood`, `view/page.blood`.
