# Chunk 13: To-do Opened in Place

**Status:** Implementation-ready interaction specification  
**Target files:** New core/view modules (`core/card.blood`, `core/find_text.blood`, `core/insert.blood`, `view/card.blood`, `view/find_bar.blood`), replacing the right-hand side panel in `view/detail.blood`, with short routing arms in `core/app.blood`, `view/page.blood`, `view/rows.blood`, and `view/tools.blood`.  
**Scope:** Expanding a to-do as an in-place card inside its list, inline title/notes/checklist keyboard flow, multi-line paste into titles and checklists, checklist multi-selection/reordering/deletion/cutting, inserting in place via `Space` and the draggable `+` button (including Upcoming days, project headings, and sidebar targets), and Find & Replace inside an open card.

---

## 1. Scope, Dependencies & Complete Row Coverage Matrix

### 1.1 Assigned Rows (19 rows — 100% coverage)

| Row ID | Feature | Priority | Zonu Today | Delivered Section(s) |
| --- | --- | --- | --- | --- |
| **L-34c** | New to-do on a certain day (Upcoming) | P2 | Missing (`place_new` always sets today) | §6.1 (`Space` in Upcoming), §6.2 (Draggable `+` onto Upcoming day) |
| **T-01** | To-do card opened in place; unused fields as footer buttons | P0 | Partial (right-hand panel `view/detail.blood`) | §2.1, §3 (State machine, layout, progressive disclosure) |
| **T-02** | Title: one plain line without Markdown; arrow keys between title and notes | P1 | Partial (no arrow-key traversal to note) | §3.3 (Header & Title), §3.4 (Vertical & horizontal traversal) |
| **T-26** | Find in Text (`⇧⌘F`, `⌘G`, `⇧⌘G`) | P2 | Missing | §7 (Find & Replace inside open card) |
| **T-27** | Find and Replace (`⌥⇧⌘F`) | P2 | Missing | §7 (Find & Replace inside open card) |
| **T-36** | Reorder checklist items; `⌘-click` on grips to select several | P1 | Partial (single-item drag / `⌥↑` `⌥↓` only) | §5.3 (Grip selection & group reorder) |
| **T-37** | Delete & cut checklist items (`Delete`, `⌘Delete`, `⌘X`, undoable) | P1 | Partial (no `⌘⌫`, no multi-cut, no undo) | §5.4 (Delete, cut, copy & atomic undo) |
| **T-38** | Paste several lines into a checklist (strip bullets/`- [ ]`, skip blanks) | P1 | Missing | §4.2 (Multi-line paste into checklist) |
| **T-39** | Paste limit (100 lines per paste into checklist) | P2 | Partial (`MOST_LINES = 500` for lists) | §4.3 (Paste limit reconciliation & truncation notice) |
| **T-117** | Paste multi-line text into a title (line 1 → title, rest → notes) | P2 | Missing | §4.1 (Multi-line paste into title) |
| **Q-13** | Drag the `+` button into a list to insert in place | P2 | Missing | §6.2 (Draggable `+` Insert button) |
| **Q-13a** | Drag `+` to project left edge for heading, or sidebar area for project | P2 | Missing | §6.2.3 (Project left-edge heading), §6.2.4 (Sidebar Area → Project) |
| **K-02** | `Space` — New to-do below selection | P0 | Missing (`Space` currently opens focused row) | §2.4, §6.1 (`Space` in-place insertion) |
| **K-54** | `⇧⌘F` — Find in text | P2 | Missing | §7.1, §7.2 |
| **K-55** | `⌥⇧⌘F` — Find & Replace in text | P2 | Missing | §7.1, §7.3 |
| **K-56** | `⌘G` — Find next in text | P2 | Missing | §7.2 |
| **K-57** | `⇧⌘G` — Find previous in text | P2 | Missing | §7.2 |
| **K-213** | `⌘⌫` — Delete checklist item being edited (incl. Quick Add) | P2 | Partial (currently deletes to start of line) | §2.4, §5.4 |
| **M-06** | Draggable `+` button: drop in gap, lower-left for Inbox, left edge for heading, area for project | P2 | Missing | §2.3, §6.2 |

### 1.2 Cross-Referenced Context Rows

| Row ID | Relationship to Chunk 13 | Owner Chunk |
| --- | --- | --- |
| **K-01** (`⌘N`) | Creates a new to-do in the current list and opens it immediately in place (§3.1, §6.1.4). | Present / Chunk 13 |
| **K-04** (`⇧⌘C`) | Reveals/focuses the checklist inside the open card (replaces old Copy List key). | Chunk 01 / Chunk 13 |
| **K-10** (`Return`) | Opens the single selected closed row in place. | Present |
| **K-11** (`⌘Return`) | Saves and closes the open card (links in notes move to `⌥⌘Return`). | Chunk 01 / Chunk 13 |
| **K-15 / K-16** (`⌘K` / `⌥⌘K`) | Complete / cancel to-do or focused checklist item. | Chunks 01 & 08 |
| **K-212** (`⌘.`) | Dismisses open popovers/sheets inside the card identically to `Escape`. | Chunk 01 |
| **T-03, T-05** | Multi-line notes and checklist basics (`Return` makes next item; emptied checklist keeps one line while editing). | Present |
| **T-06, T-07, T-08** | When, Deadline, and Reminder popovers launched from the open card's footer buttons/badges. | Chunk 06 |
| **T-34, T-35** | Check off (`⌘K` / click) and cancel (`⌥-click` / `⌥⌘K`) individual checklist items. | Present / Chunk 08 |
| **T-40, T-41, T-118** | Clickable links in titles/notes/checklists (Chunk 14) and checklist indicator icon on closed rows (Chunk 04). | Chunks 04 & 14 |
| **T-120** | Dropping a file onto an open card attaches it; dropping onto list background creates a linked to-do. | Chunk 17 |
| **T-125** | Created/completed timestamps move out of the card footer into Get Info. | Chunk 09 |
| **Q-26** | Bottom toolbar layout hosting the draggable `+` button alongside contextual actions. | Chunk 26 |

### 1.3 Inter-Chunk Dependencies

- **Depends on Chunk 01 (Key table & collision resolution):** Rebinds `⌘Return`, `⇧⌘C`, `⌘K`, `⌘↑`/`⌘↓`, `⌘.`, and exposes shortcut bindings for tooltips/menus.
- **Depends on Chunk 04 (Variable-height rows & list layout):** `view/rows.blood` must support non-uniform row heights (`height_of(id)`) instead of fixed `zonu.ROW_STEP`, and keep the open card materialized in `Ruler` regardless of scroll position.
- **Integrates with Chunk 06 (When / Reminder / Deadline popovers):** Footer buttons and left-aligned metadata chips trigger Chunk 06's When and Deadline popovers anchored to the button/chip rect.
- **Integrates with Chunk 08 (Cancel state & Trash):** Checklist boxes accept `⌥-click` / `⌥⌘K` to cancel; deleting an open to-do sends it to Trash.
- **Integrates with Chunk 09 (Projects):** Find & Replace (`T-26`, `T-27`) and multi-line title paste (`T-117`) apply identically to an open Project header's title and notes; `T-125` Get Info takes over created/completed timestamps.
- **Integrates with Chunk 10 (Headings):** Draggable `+` left-edge drop (`Q-13a`) creates an inline Heading; `Space` on a selected Heading inserts a to-do directly beneath it.
- **Integrates with Chunk 11 (Tags):** Footer Tags button and `#word` title parsing attach structured `todo.tags` IDs and render compact removable tag pills in the card footer.
- **Integrates with Chunk 14 (Markdown in notes):** Notes inline editor renders Markdown formatting; Find & Replace highlights matches cleanly across rendered runs.
- **Integrates with Chunk 15 (Quick Add):** `K-213` (`⌘⌫` deletes focused checklist item), `T-38` (checklist multi-line paste), and `T-117` (title multi-line paste) share the exact same `core/` handlers in Quick Add.
- **Integrates with Chunk 24 (Visual design & purple accent) & Chunk 25 (Motion):** Card surface colors, purple focus/match/insertion accents, and ≤ 200 ms expansion/insertion springs live in `view/look.blood`.

---

## 2. Zonu Decisions & Divergences from Things 3

### 2.1 Decision 3 — In-Place Card Replaces Right-Hand Detail Panel; Files & Comments Move In

- The right-hand detail panel (`view/detail.blood`, fixed `DETAIL_W = 340 pt`) and the separate pop-out large-note overlay (`view/note.blood:206` `large`) are **removed**. The list occupies the full content width of the window (capped to a comfortable reading measure on wide screens), and opening a to-do expands it directly in place as an elevated card within the list scroll view.
- **Zonu's unique fields — Files (`core/files.blood`) and Comments (`core/model.blood:30`) — move inside the open card** and obey the same **progressive disclosure** rule as Things 3's optional fields (`T-01`):
  - **When empty:** Neither Files nor Comments occupies vertical space in the card body. Two compact icon buttons — **Attach** (paperclip) and **Comment** (speech bubble) — sit in the card's bottom-right footer action bar beside When, Tags, Checklist, and Deadline.
  - **When populated or activated:** The section appears inline inside the card body below the Checklist, and its corresponding footer action button hides (with an inline `+` affordance inside the Files section and an inline composer inside the Comments section for adding more).
- **Created / completed timestamps and Delete button** from the old panel footer (`view/detail.blood:583`) are removed from the card footer. Timestamps live in **Get Info** (Chunk 09, `T-125`), and deletion uses context menu / Edit menu / `⌘⌫` (when focus is outside text/checklist fields).

### 2.2 Decisions 5, 6, 7 & 8 — Star, `#word` Tags, Typed Dates, Purple Accent

- **Star (Decision 5):** A subtle star toggle button lives at the trailing edge of the open card's header row (inline with the Title). Unlike the closed-row red ribbon, the open card uses a clean outline/filled star button so the top edge of the elevated card stays crisp.
- **`#word` tags in Title (Decision 6):** Typing `#word` in the open card's Title inline editor highlights the token in Zonu's purple accent (Decision 8) and offers tag autocomplete. On space, `Tab`, `Return`, `⌘Return`, or closing the card, `#word` is stripped from `todo.title` and the tag is attached to `todo.tags` (Chunk 11).
- **Typed dates/times/repeats in Title (Decision 7):** While editing the Title in the open card, Zonu continues parsing natural-language dates, times, and repeats in English and German (`core/quick.blood`). Recognized phrases highlight in Zonu's purple accent and show a live preview chip (with a dismiss `×` to keep the phrase as literal text). Committing strips the recognized phrase from `todo.title` and populates `when` / `remind` / `repeat`. Paste-and-Replace operations (`T-27`) never re-parse literal words into dates.
- **Title formatting (`T-02`):** The Title field remains plain text without Markdown syntax rendering (hashtags and parsed date spans are live editor highlights only, not Markdown).

### 2.3 Decision 10 — Own Name for Draggable `+`

- **Never use the trademarked name "Magic Plus"** anywhere in Zonu UI copy, tooltips, VoiceOver labels, menus, or user-facing docs.
- Call the toolbar control the **New To-Do (`+`) button** (tooltip: `"New To-Do (⌘N) — drag to place"`), and refer to the gesture internally/in documentation as the **draggable `+` insert button**.
- Note: Things 3 only offers draggable `+` on iPhone, iPad, and Vision (`Q-13`, `M-06`). Zonu brings pointer-draggable `+` to the Mac bottom toolbar (`view/tools.blood`) as an explicit Mac enhancement.

### 2.4 Decision 2 — Key Collisions Resolved in Chunk 13

| Key | Behavior in Chunk 13 | Previous Zonu Behavior (Replaced) | Guard / Scope |
| --- | --- | --- | --- |
| **`Space`** (`K-02`) | Inserts a new to-do directly below the selected closed row and opens it in place. | Pressed whatever had focus (opened row via `view/page.blood:359`). | **ONLY** when a closed row has list focus. Never fires inside text inputs, checkboxes, buttons, or when VoiceOver / Full Keyboard Access targets an interactive child control. |
| **`⌘Return`** (`K-11`) | Commits and closes the open to-do card (returning focus to the closed row). | Toggled row selection (`view/page.blood:382`) or opened link in note (`view/note.blood:413`). | Opening links in notes moves to `⌥⌘Return` (K-85). |
| **`⌘⌫`** (`K-213`) | Inside a checklist item's text field (card or Quick Add): deletes that checklist item immediately. | Cleared text to start of line inside all fields. | **ONLY** inside checklist item text fields. In Title, Notes, Comment, and Find fields, `⌘⌫` keeps standard macOS delete-to-start-of-line. Outside text fields on closed rows, `⌘⌫` deletes selected to-do(s). |
| **`⇧⌘C`** (`K-04`) | Creates/reveals checklist in the open card (or adds/focuses a new item if checklist exists). | Copy List (`core/menu.blood:64`). | Active whenever a to-do card is open (or in Quick Add). |
| **`⌘↑` / `⌘↓`** | Reorders selected checklist items up/down when in checklist grip-selection mode. | `⌥↑` / `⌥↓` moved subtasks (`view/detail.blood:434`). | Inside text fields (Title, Notes, checklist text editing), `⌘↑`/`⌘↓` keeps standard macOS start/end-of-field movement (`Keys that collide`). |

---

## 3. In-Place Card State Machine & Layout (`T-01`, `T-02`)

### 3.1 State Machine

At most **one** to-do card may be open in a given window at any time. Opening a second to-do commits and closes the first atomically in the same update frame (zero intermediate flicker).

```
                     Return / double-click / ⌘N / Space / drag-+ drop
   ┌────────────────┐ ───────────────────────────────────────────────► ┌──────────────────────────┐
   │   Closed Row   │                                                  │   Open Card (Editing)    │
   │  (list focus)  │ ◄─────────────────────────────────────────────── │ (inline first responder) │
   └────────────────┘  ⌘Return / Esc (top of stack) / click outside /  └──────────────────────────┘
                       open another row / navigate list / delete card
```

#### Opening Triggers & Initial First Responder
| Trigger | Target Row | Initial First Responder |
| --- | --- | --- |
| `Return` on single selected closed row | Selected row | **Title** inline editor, caret at end of title (no text selected) |
| Double-click on closed row | Clicked row | **Title** inline editor, caret at end of title (if double-clicked on checkbox or star, toggle that control instead of opening!) |
| `⌘N` or clicking toolbar `+` | Newly created row (at list default position) | **Title** inline editor, empty, caret at 0 |
| `Space` (`K-02`) on closed row(s) | Newly created row directly below anchor row | **Title** inline editor, empty, caret at 0 |
| Draggable `+` dropped in list gap (`Q-13`) | Newly created row at dropped gap index | **Title** inline editor, empty, caret at 0 |
| Double-click on closed row when multi-selected | Clicked row (collapses selection to that row) | **Title** inline editor, caret at end |
| `Return` when **multiple** rows are selected | No-op (does not open multiple cards) | Selection unchanged |

#### Closing Triggers & Commit Behavior
- **`⌘Return`** (`K-11`): Commits active IME composition, applies any pending `#tag` / typed-date extractions from Title, closes the card, and restores list focus + selection onto that closed row.
- **`Escape`**: Follows the **Escape Precedence Stack** (§3.2). When no higher layer is active, behaves identically to `⌘Return` (closes in a single press, keeping all edits).
- **Click outside the card** (list background, another row, sidebar, toolbar): Commits and closes the card.
  - Single-clicking another closed row closes the open card and selects that clicked row.
  - Double-clicking another closed row closes the open card and immediately opens the clicked row in place.
- **Navigating to another list** (`⌘1`–`⌘6`, sidebar click, Quick Find jump): Commits and closes the card before switching `a.place`.

#### Empty-Title Lifecycle Rules (Brand-New vs Existing)
1. **Pristine brand-new to-do** (created via `⌘N`, `Space`, or draggable `+` where the user closes the card with `title.trim().is_empty()` AND zero edits to notes, checklist, tags, dates, reminder, repeat, star, files, or comments — ignoring automatic contextual properties like list/when/heading inherited from insertion position):
   - **Auto-discarded silently** on close. No ghost `"New To-Do"` row is left behind, no undo entry is pushed, and list focus returns to the previously selected anchor row (or nearest neighbor).
   - *Divergence note:* Things 3 leaves a blank `"New To-Do"` stub when `⌘N` is immediately dismissed; Zonu intentionally discards completely untouched stubs so accidental `Space` or `⌘N` presses never litter lists.
2. **Brand-new to-do with empty title BUT non-empty content** (e.g., user typed notes, pasted checklist items, attached a file, or explicitly picked a tag/deadline):
   - **Kept** on close with `title = ""`. Rendered on the closed row in muted soft ink as `"New To-Do"` (localized), so user content is never silently discarded.
3. **Existing to-do whose title is cleared while editing:**
   - While the Title field retains focus, the field may temporarily be empty (showing muted `"New To-Do"` placeholder) so the user can select-all and retype or undo (`⌘Z`).
   - On Title blur or card close, if `title.trim().is_empty()` and the to-do previously had a non-empty title, **restore the previous non-empty title** (preserving Zonu's existing safety invariant in `core/title.blood:139`).

### 3.2 Escape Precedence Stack

Pressing `Escape` inside a window with an open card resolves strictly from highest priority (1) to lowest (8), consuming the event at the first matching layer:

1. **Active pointer drag** (draggable `+` token, checklist grip drag, or list drag) → cancel drag cleanly, spring back (≤ 200 ms).
2. **Active IME composition** (`marked` text in Title, Notes, Checklist, Comment, or Find field) → let macOS text input system cancel composition; app does not close anything.
3. **Open popover, sheet, context menu, or `#tag` autocomplete popup** (When, Tags, Deadline, Repeat, right-click menu) → dismiss popover (`⌘.` does the same per `K-212`) and restore focus to the card control that opened it.
4. **Open Find / Find & Replace bar** (§7) → close Find bar and move first responder + text selection to the active match inside the card (or Title if 0 matches).
5. **Active checklist grip selection** (§5.3, ≥ 1 checklist items selected) → clear checklist selection; card stays open.
6. **Active empty inline Comment composer** (user clicked footer Comment button on a to-do with 0 comments and typed nothing) → collapse composer back to the footer Comment button; focus returns to card.
7. **Open to-do card** → commit edits, close card, return keyboard focus + selection to the closed row in the list.
8. *(Card already closed)* Clear multi-row list selection → clear active search query.

### 3.3 Exact Card Anatomy (Top to Bottom)

When opened, the row expands into a crisp elevated card separated visually from neighboring rows above and below (vertical breathing margin of `12 pt` above and `12 pt` below the card, pushing adjacent rows back gently within ≤ 200 ms).

```
┌──────────────────────────────────────────────────────────────────────┐
│ [Find / Replace Bar — docked inside top edge ONLY when active (§7)]  │
├──────────────────────────────────────────────────────────────────────┤
│ (1) [ ☐ ]  Title inline editor (plain text, soft-wrapped)      [ ☆ ] │
│                                                                      │
│ (2)        Notes multi-line inline editor (auto-growing,             │
│            placeholder "Notes", Markdown via Chunk 14)               │
│                                                                      │
│ (3)        [Checklist / Subtasks — ONLY if ≥1 item or ⇧⌘C active]    │
│            ○ First checklist step                               ≡    │
│            ◉ Completed checklist step                           ≡    │
│                                                                      │
│ (4)        [Files strip — ONLY if ≥1 file attached]          [ + ]   │
│            ┌────────┐ ┌────────┐  📄 spec.pdf  142 KB           ×    │
│            │ thumb  │ │ thumb  │                                     │
│            └────────┘ └────────┘                                     │
│                                                                      │
│ (5)        [Comments — ONLY if ≥1 comment or composer active]        │
│            "Spoke with Mia about delivery"  Today 14:10         ×    │
│            [ Add a comment…                                ] [Send]  │
│                                                                      │
│ (6)        [☀ Today 17:00] [🏷 Work ×] [⚑ 3 days left]               │
│                                              [📅] [🏷] [☑] [⚑] [📎] [💬] │
└──────────────────────────────────────────────────────────────────────┘
```

#### Zone-by-Zone Specification

1. **Header Row (always visible):**
   - **Leading Checkbox:** Same size (`16–18 pt`, `36 pt` hit target) aligned horizontally with closed-row checkboxes so the checkbox stays visually anchored during open/close. Click completes/reopens (`⌘K`); `⌥-click` cancels (`⌥⌘K`, Chunk 08). For Someday to-dos, renders with dashed border.
   - **Title Inline Editor (`T-02`):** Plain text, semibold/medium card title scale (1 step above body or matching row size + weight per Chunk 24), soft-wraps cleanly onto as many visual lines as needed while open (never truncated with `…` while open). Placeholder: `"New To-Do"`. Supports `#word` tag highlight and typed-date preview chip (§2.2).
   - **Trailing Star Button (Decision 5):** `28 × 28 pt` hit target at top-right. Unstarred: muted outline (`faint()`), full ink on hover/focus; Starred: filled star in Zonu's star color.

2. **Notes Inline Editor (always visible inside open card):**
   - Aligned cleanly with the Title's left text edge (`TEXT_X`).
   - Placeholder `"Notes"` in `soft()` ink when empty; hides placeholder on typing.
   - Auto-grows vertically to fit all wrapped lines with zero inner scrollbar (the parent list scroll view scrolls smoothly as the card grows; optional very-long-note virtual clipping only above ~200 lines if needed for frame budget).
   - Full multi-line Markdown editing and rendering handled by Chunk 14.

3. **Checklist / Subtasks Section (progressive disclosure):**
   - **Hidden** when `t.steps.is_empty()` and user has not invoked `⇧⌘C` or clicked the footer Checklist button.
   - **Visible** when ≥ 1 item exists OR activated via `⇧⌘C` / footer button.
   - Indented to align with Title/Notes text edge; each item row is `28–30 pt` tall (wrapping gracefully if an item exceeds one line):
     - Leading circular checklist checkbox (`14 pt` visual, `26 pt` hit target; click checks off, `⌥-click` cancels per Chunk 08).
     - Inline single-line (soft-wrapped) text field; completed items show a checked box and muted ink with **no strikethrough**, while canceled items show an `×` box and muted ink **with strikethrough** (matching Chunk 08 `T-35` / `T-107`).
     - Trailing **drag grip** (`≡`, `20 pt` wide, faint at rest and full visibility on row hover/focus/selection) used for drag-reordering and `⌘-click` / `⇧-click` multi-selection (§5.3).
   - No permanent heavy "Add a subtask" bordered box below the list: pressing `Return` on any item adds the next item directly below it, and clicking the quiet `"+ Add item"` affordance (or pressing `⇧⌘C`) adds an item at the bottom.

4. **Files Strip (Zonu-only — progressive disclosure):**
   - **Hidden** when `t.files.is_empty()`.
   - **Visible** when ≥ 1 file is attached (`core/files.blood`).
   - Compact headerless layout aligned with `TEXT_X`, separated by `8–10 pt` vertical spacing:
     - **Image previews:** Horizontal wrapping strip of compact rounded thumbnails (`96 pt` height, aspect-preserved up to `144 pt` width, `4 pt` corner radius) with subtle filename/size overlay on hover and top-right hover `×` remove button. Click opens via macOS default app; `⌥-click` / `⌥Return` reveals in Finder.
     - **Non-image files / folders / missing files:** Compact single-line rows (`30 pt` tall) showing file-type SF Symbol, middle-truncated filename (`zonu.files.shorten`), Finder-formatted size (or `"Missing"`), and hover-revealed `×` remove button.
     - **Trailing `+` Attach chip** at the end of the strip (so additional files can always be attached even after the footer Attach button hides).
   - Dropping any file from Finder onto an open card highlights the entire card with Zonu's purple drop border and `"Drop to attach"` badge, appending the file(s) immediately (`FileAct.Add`).

5. **Comments Section (Zonu-only — progressive disclosure):**
   - **Hidden** when `t.comments.is_empty()` and the comment composer is not open.
   - **Visible** when ≥ 1 comment exists OR the user clicked the footer Comment button.
   - Subtle hairline divider (`1 pt`, `hairline()`) above compact comment entries aligned to `TEXT_X`:
     - Each comment shows body text (with clickable links), muted timestamp (`Today 14:10` / localized `zonu.dates.moment`), and hover-revealed `×` delete button (undoable).
     - Below existing comments sits a compact single-line inline composer (`"Add a comment…"` field + subtle Send icon/button; `Return` posts immediately; `Escape` blurs or collapses if 0 comments exist).

6. **Metadata & Footer Action Bar (bottom of card):**
   - **Left side (populated metadata chips — shown ONLY when set):**
     - **When / Reminder chip** (e.g. `☀ Today`, `☾ This Evening`, `14 Jan`, `Someday`, with bell + time if reminder set; repeat icon if repeating — using Zonu's Today glyph, never Zonu's importance star per Decision 5). Click opens When popover (Chunk 06); hover reveals subtle `×` to clear.
     - **Tag pills** (one pill per tag in `todo.tags`, Chunk 11). Click opens Tags popover or selects pill; `×` removes tag.
     - **Deadline chip** (flag icon + date + countdown, e.g. `⚑ 18 Jan · 3 days left`, red when due today or overdue `due <= today`, Chunk 06 `T-49`). Click opens Deadline popover; hover `×` clears.
   - **Right side (unpopulated compact action buttons — `26 × 26 pt` hit targets, `4 pt` gap):**
     - **When** (calendar/star icon, `⌘S`) — hidden once `when` or `someday` is set (since the When chip on the left opens the same popover).
     - **Tags** (tag icon, `⇧⌘T`) — hidden once `todo.tags` is non-empty (or stays as subtle `+` beside tag pills).
     - **Checklist** (checklist icon, `⇧⌘C`) — hidden once the Checklist section is visible.
     - **Deadline** (flag icon, `⇧⌘D`) — hidden once `due` (Deadline) is set.
     - **Attach** (paperclip icon) — Zonu-only; hidden once `t.files` is non-empty (replaced by inline `+` on Files strip).
     - **Comment** (speech bubble icon) — Zonu-only; hidden once `t.comments` is non-empty or composer is open.
     - Every visible footer button displays its label and shortcut in a tooltip (`Q-26a`, e.g., `"When (⌘S)"`, `"Add Checklist (⇧⌘C)"`).

### 3.4 Keyboard Vertical & Horizontal Traversal (`T-02`)

Moving the caret across the open card's inline text fields must feel like one continuous document:

| Starting Field & Caret Condition | Key (no `⌘`, `⌥`, `⇧`) | Destination Field & Caret Position |
| --- | --- | --- |
| **Title** — caret on visual line `r < last` | `↓` | **Title** visual line `r + 1`, closest character to preserved horizontal `x` |
| **Title** — caret on **last** visual line | `↓` | **Notes** visual line `0`, closest character to preserved horizontal `x` (offset `0` if Notes empty) |
| **Title** — caret at end (`offset == len`, no selection) | `→` | **Notes** offset `0` |
| **Notes** — caret on visual line `0` | `↑` | **Title** last visual line, closest character to preserved horizontal `x` |
| **Notes** — caret at offset `0` (no selection) | `←` | **Title** end (`offset == title.len()`) |
| **Notes** — caret on **last** visual line & Checklist visible | `↓` | **Checklist item `0`** visual line `0`, closest character to preserved `x` |
| **Notes** — caret at end (`offset == len`, no selection) & Checklist visible | `→` | **Checklist item `0`** offset `0` |
| **Checklist item `0`** — visual line `0` | `↑` | **Notes** last visual line, closest character to preserved `x` |
| **Checklist item `0`** — offset `0` (no selection) | `←` | **Notes** end (`offset == note.len()`) |
| **Checklist item `i > 0`** — visual line `0` | `↑` | **Checklist item `i - 1`** last visual line, closest character to preserved `x` |
| **Checklist item `i < N - 1`** — last visual line | `↓` | **Checklist item `i + 1`** visual line `0`, closest character to preserved `x` |
| **Checklist item `i > 0`** — offset `0` (no selection) | `←` | **Checklist item `i - 1`** end |
| **Checklist item `i < N - 1`** — offset `len` (no selection) | `→` | **Checklist item `i + 1`** offset `0` |

- **Modifier guards:** Holding `⇧` (Shift) extends selection *within* the current field and **never** jumps across field boundaries (prevents confusing cross-field selection). Holding `⌘` or `⌥` performs standard macOS word/paragraph/start-of-field movement within the current field.
- **Preserved horizontal column (`x`):** Vertical traversal passes the current pixel `x` coordinate across the Title ↔ Notes ↔ Checklist boundary so pressing `↓` then `↑` returns to the same column.
- **`Tab` / `⇧Tab` order:**
  - *Default macOS text-field mode:* Title → Notes → Checklist items `0..N-1` (if visible) → Comment composer (if visible) → wraps to Title. (`Tab` inside Notes inserts a literal tab/indents list per Chunk 14; `⌃Tab` or `↓` exits Notes if `Tab` is captured by Markdown list indentation — specify clearly: `Tab` in Notes moves to next field when caret is on a plain line with no selection, or indents when inside a Markdown bullet/numbered list per Chunk 14.)
  - *macOS Full Keyboard Access / VoiceOver mode:* Checkbox → Title → Star → Notes → Checklist (checkbox, field, grip per item) → Files items → Comments & composer → Metadata chips → Footer action buttons.

### 3.5 Auto-Scroll & Viewport Behavior

- Opening a card calculates its expanded height and smoothly scrolls the list scroll view (≤ 200 ms, respecting Reduce Motion) by the minimum delta required so:
  1. If the entire card fits in the viewport (minus top margin and bottom toolbar clearance `LIST_END`), the full card is brought into view with `12 pt` breathing room above and below.
  2. If the card is taller than the viewport, the card's **top header** aligns cleanly at the top margin (with Title visible), and subsequent typing/arrow navigation or Find-match jumps scroll incrementally to keep the active caret line visible with at least `36 pt` clearance above the bottom toolbar.
- `view/rows.blood` (`Ruler`) **always materializes `a.open`** even if the user scrolls far away from the open card, so its inline editors, selection, IME mark, and Find bar state are never dropped mid-edit.

---

## 4. Multi-Line Paste into Title & Checklist (`T-38`, `T-39`, `T-117`)

### 4.1 Paste Lines into Title (`T-117`)

Applies inside the open to-do card's Title field, an open Project's Title field (Chunk 09), and Quick Add's Title field (Chunk 15).

1. Normalize clipboard line endings (`\r\n`, `\r`, `U+2028`, `U+2029` → `\n`) and strip invisible control characters (reusing `zonu.note.clean`).
2. **Single-line clipboard** (no `\n` present): standard inline paste at the Title field's current selection/caret.
3. **Multi-line clipboard** (contains at least one `\n`):
   - Split at the **first** `\n` into `first_line` and `remainder`.
   - Trim leading/trailing whitespace on `first_line`. (If `first_line` is empty because the clipboard started with leading blank lines, skip leading blank lines until the first non-empty line becomes `first_line` and everything after its `\n` becomes `remainder`.)
   - Strip a single leading blank line from `remainder` if present (so pasting `"Call dentist\n\nAsk about crown"` does not leave an awkward blank line at the top of Notes), while preserving all internal paragraph breaks and Markdown formatting in `remainder`.
   - **Title update:** Replace the Title's current selection (or insert at caret) with `first_line`.
   - **Notes update** (when `!remainder.trim().is_empty()`):
     - If `todo.note` is empty: set `todo.note = remainder`.
     - If `todo.note` already contains text: **append** `remainder` onto `todo.note`, separated by a single `\n` (unless `todo.note` already ends with `\n`). Existing notes stay untouched at the top.
   - **Focus & Caret:** First responder remains in the Title field with caret immediately after the inserted `first_line`.
   - **No date-parsing side effect on `remainder`:** Only `first_line` follows normal Title editing rules; `remainder` lands verbatim in Notes.
   - **Undo:** Both the Title edit and the Notes append are recorded as **one single atomic undo step** (`⌘Z` reverts both Title and Notes simultaneously).

### 4.2 Paste Lines into Checklist (`T-38`)

Applies when pasting inside any checklist item's inline editor (in an open card or Quick Add).

1. Normalize line endings (`\r\n`, `\r`, `U+2028`, `U+2029` → `\n`).
2. **Single-line clipboard** (no `\n`):
   - If the focused checklist item is **non-empty** (or caret is mid-sentence): paste verbatim at caret/selection (do not strip `-` inside ordinary text).
   - If the focused checklist item is **empty**: strip leading bullet / task checkbox marker if present (e.g., pasting `"- [ ] Buy milk"` into an empty checklist row sets `"Buy milk"` cleanly; `"- [x] Buy milk"` sets `"Buy milk"` with `done = true`).
3. **Multi-line clipboard** (contains `\n`):
   - Split by `\n` and filter out blank / whitespace-only lines.
   - Apply the **100-line cap** (§4.3).
   - For each non-empty line, trim leading horizontal whitespace, then strip **at most one** leading list marker (reusing `core/share.blood:395` `marked()`):
     - Unordered bullets: `- `, `* `, `+ `, `• `, `◦ `, `▪ `, `– `, `— `
     - Numbered prefixes: `1. `, `1) ` (1–3 ASCII digits followed by `.` or `)` and whitespace)
     - Markdown / plain task boxes (standalone or after a bullet): `[ ] `, `[] ` → `done = false`; `[x] `, `[X] ` → `done = true`
   - Collapse internal tabs/control chars on each line to single spaces (`zonu.share.one_line`), and skip any line whose remaining text is empty after stripping markers.
   - **Splicing into the checklist at focused item `k`:**
     - **Case A — Item `k` is empty (or all text of item `k` is selected):** Item `k` receives parsed item `0` (including its `done` state if parsed from `[x]`), and parsed items `1..M-1` are inserted at indices `k+1 .. k+M-1`.
     - **Case B — Item `k` is non-empty with partial/no selection at byte range `sel_from..sel_to`:**
       - `prefix = item[k].title[0..sel_from]`, `suffix = item[k].title[sel_to..]`
       - Item `k` becomes `prefix + parsed[0].text` (retaining item `k`'s `done` state).
       - Parsed items `1..M-2` are inserted as new checklist items below `k`.
       - Parsed item `M-1` is inserted at `k + M - 1` with text `parsed[M-1].text + suffix`.
   - **Focus & Caret:** Caret lands at the end of the last inserted item (`k + M - 1`, or right before `suffix` in Case B), and the scroll view reveals it.
   - **Undo:** The entire multi-line checklist paste is **one single atomic undo step**.

### 4.3 Paste Limit Reconciliation (`T-39`)

- **Checklist paste cap:** Strictly **100 non-empty lines** per paste (`MOST_CHECKLIST_PASTE = 100`), matching Things 3 (`T-39`) and preventing accidentally pasting an entire document into a single to-do card. Each checklist item line is also bounded to `LONGEST_LINE` (`10_000` bytes).
- **List-level paste (`T-116`):** `core/share.blood:18` currently defines `MOST_LINES = 500` for pasting lines into a list as to-dos. Lower `MOST_LINES` to **`100`** (or share one `MOST_PASTE_LINES = 100` constant across both list paste and checklist paste) so `T-39` ("at most 100 lines per paste, into lists and checklists alike") is uniform and accidental clipboard dumps never flood a list or card.
- **Truncation feedback:** Whenever a paste exceeds the cap, insert the first 100 items and display a non-blocking toast (`a.say(...)`): `"Pasted the first 100 items (limit per paste)."` with an `Undo` action.

---

## 5. Checklist Editing, Selection, Reordering & Deletion (`T-36`, `T-37`, `K-213`)

### 5.1 Adding & Editing Checklist Items (`K-04`, `T-05`)

- **`⇧⌘C` (`K-04`) or clicking the footer Checklist button:**
  - If checklist is currently hidden (0 items): reveals the Checklist section with one blank item focused (`caret = 0`).
  - If checklist is already visible: if a blank item already exists at the bottom, focuses it; otherwise appends a new blank item at the bottom and focuses it.
- **`Return` inside a non-empty checklist item `k`:** Inserts a new blank checklist item at `k + 1` and focuses it (does not split item `k`'s text).
- **`Return` inside an empty checklist item `k`:**
  - If other non-empty items exist in the checklist: removes the blank item `k` and exits checklist text editing (moves focus to the card container or next empty-item affordance so typing stops cleanly).
  - If item `k` is the sole item (emptied checklist, `T-05`): keeps the single blank line focused while editing; if the user blurs out of the checklist or closes the card with 0 non-empty items, the blank stub disappears and the Checklist section collapses back into the footer button (`T-01`).
- **Checking / Canceling:** Clicking the circular box toggles `done` (`T-34`). `⌥-click` toggles `canceled` (`T-35`, Chunk 08). While a checklist item is focused or selected, `⌘K` toggles `done` and `⌥⌘K` toggles `canceled`. Checked and canceled items stay visible in place inside the open card.

### 5.2 Checklist Focus vs. Checklist Item Selection Modes

Checklist rows have two mutually exclusive interaction states:

1. **Inline Text Editing Mode:** One checklist item's text field is first responder (blinking caret, text selection inside that single item).
2. **Checklist-Row Selection Mode:** One or more whole checklist items are highlighted (Zonu selection tint across the full item row; no text field has caret focus). Entered by clicking/command-clicking/shift-clicking a checklist **drag grip** (`≡`).

Clicking directly inside any checklist item's text clears row selection and enters Inline Text Editing Mode at the clicked character.

### 5.3 Multi-Selection & Reordering (`T-36`)

- **Drag grip (`≡`):** Located at the trailing edge of every checklist row (`20 × 28 pt` hit target; softly visible on hover/focus/row-selection, always accessible to VoiceOver).
- **Single-item drag:** Pressing and dragging a grip vertically (> 4 pt threshold) lifts that row (`shadow_blur: 10`, subtle scale `1.01`, ≤ 200 ms) while remaining rows glide smoothly to open the landing slot. Releasing commits the new order in one undo step.
- **Multi-item selection via grips:**
  - **Plain click on unselected grip:** Selects that single checklist row (enters Checklist-Row Selection Mode, sets selection anchor).
  - **`⌘-click` on any grip:** Toggles that checklist item in/out of the selected set (supports non-contiguous selection, e.g., items 1, 3, and 5).
  - **`⇧-click` on any grip:** Selects the contiguous range from the last selection anchor to the clicked item.
  - **`⌘A` while in Checklist-Row Selection Mode:** Selects all checklist items in the card.
- **Multi-item drag reorder:**
  - Pressing and dragging the grip of **any** item in the selected set drags **all selected items together as a single unit** (preserving their relative top-to-bottom order, even if non-contiguous!).
  - Visual feedback: selected rows coalesce into a compact lifted stack under the pointer with a small count badge when `N > 1` (matching Things 3's card-stack drag metaphor); a single horizontal purple insertion bar shows the exact landing index among the unselected items.
  - Dropping places the entire selected block contiguously at the target index in **one atomic undo step**, keeping those items selected.
- **Keyboard reorder (in Checklist-Row Selection Mode):**
  - `⌘↑` moves the selected item(s) up by one slot (coalescing non-contiguous selections toward the topmost selected item minus 1); `⌘↓` moves them down by one slot.
  - `↑` / `↓` (without `⌘`) steps single-row selection through checklist items; `⇧↑` / `⇧↓` extends row selection.
  - `Return` when a single checklist row is selected enters Inline Text Editing Mode on that item (caret at end).

### 5.4 Deleting, Cutting & Copying Checklist Items (`T-37`, `K-213`)

| Context | Trigger | Behavior | Post-Action Focus |
| --- | --- | --- | --- |
| **Editing checklist item text** (card or Quick Add) | **`⌘⌫`** (`K-213`) | Deletes the focused checklist item immediately (non-empty or empty). **Does NOT perform delete-to-start-of-line.** | Previous item (caret at end); if index 0, next item (caret at start); if last remaining item, keeps 1 blank item focused (`T-05`) |
| **Editing empty checklist item** | **`⌫`** (Backspace) | Deletes the empty item immediately. | Previous item (caret at end); if index 0, Notes end |
| **Checklist-Row Selection Mode** (1..N items) | **`⌫`** or **`Forward Delete`** | Deletes all selected checklist items. | Nearest remaining item selected, or Notes if none remain (or blank line if emptied via keyboard) |
| **Checklist-Row Selection Mode** (1..N items) | **`⌘X`** (Cut) | Writes selected items to clipboard (one item per line, in visual order; see format below) and deletes all selected items. | Same as Delete |
| **Checklist-Row Selection Mode** (1..N items) | **`⌘C`** (Copy) | Writes selected items to clipboard without deleting. | Selection unchanged |
| **Any checklist item** | Context menu → Delete / Hover `×` | Deletes that item (or all selected items if right-clicked item is inside a multi-selection). | Same as Delete |

- **Clipboard format for `⌘C` / `⌘X` on selected checklist items:**
  - Plain text lines separated by `\n`, preserving checked state cleanly: unchecked items export as plain text (or `- [ ] <title>` when mixed with checked items; checked items export as `- [x] <title>` so pasting into another checklist via `T-38` round-trips completion state, while pasting into another app reads cleanly as Markdown/plain text).
- **Atomic Undo:** Every checklist deletion (`⌘⌫`, `⌫`, context menu, multi-delete), cut (`⌘X`), and reorder pushes a snapshot onto the undo stack so `⌘Z` restores the exact items, their `done`/`canceled` states, and their original indices in a single step. (Fixes Zonu's current `core/steps.blood` lack of undo.)

---

## 6. Inserting In Place: `Space` (`K-02`), Upcoming Day (`L-34c`), & Draggable `+` (`Q-13`, `Q-13a`, `M-06`)

Inserting at an arbitrary index requires `Book.insert_after(anchor_id, todo)` (or `Book.insert_at(index, todo)`) in `core/model.blood`, replacing the top/bottom-only limitation of `Book.add` (`core/model.blood:210`).

### 6.1 `Space` — New To-Do Below Selection (`K-02`, `L-34c`)

#### Preconditions (All Must Hold)
1. No to-do card is currently open in the window.
2. No popover, sheet, search field, or inline text editor has first responder.
3. Focus is on a closed row in the list (not on a checkbox, star, tag pill, or toolbar button; under VoiceOver or Full Keyboard Access, when focus is on a button/checkbox/switch, `Space` activates that control as normal).
4. At least one row is selected in the active list.
5. The active view is **writable** (not Logbook, Trash, Completed section, a logged/completed project, or active search results).

#### Insertion Position & Inherited Context
- **Anchor row:** If 1 row is selected, that row is the anchor. If multiple rows are selected, the **lowest** selected row in visual display order is the anchor.
- **New row position:** Directly below the anchor row (immediately at `anchor_visual_index + 1`). If the anchor is a **Heading** (Chunk 10), the new to-do is inserted as the **first item under that heading**.
- **Contextual property inheritance:**

| Active View / Anchor Section | Inherited Properties on New To-Do |
| --- | --- |
| **Inbox** | `list = INBOX` |
| **Today** (main section) | `when = today`, `evening = false`; if grouped by project (Chunk 07) and anchor is in a project group, inherits that `list` (project) and `heading`; otherwise loose list |
| **Today — This Evening** | `when = today`, `evening = true` (plus project if grouped) |
| **Upcoming — Specific Day section (`L-34c`)** | `when = <that section's calendar day>`, loose (`list = loose`). Upcoming groups by day rather than project, so inserting under a day sets only `when = <that day>` without unexpectedly attaching the new to-do to a neighbor's project. |
| **Upcoming — Future Month bucket** | `when = <1st day of that month>` (matching Things 3's Upcoming month sections) |
| **Anytime** | Inherits anchor's `list` (project or area loose list) and `heading` if inside a project group; `when = none`, `someday = false` |
| **Someday** | `someday = true` (inherits anchor's `list` if grouped by project/area) |
| **Project** | `list = project_id`, `heading = anchor.heading` (or `anchor.id` if anchor is a Heading row) |
| **Area** | If anchor is a loose to-do of the area: `list = area_loose_list`. If anchor is a Project row inside the area: creates a loose to-do in the area directly below |
| **Starred** (Zonu-only) | `starred = true`, `list = INBOX` (or anchor's list if non-Inbox) |

- **Immediate post-insert state:** The newly inserted to-do **immediately opens in place** as an expanded card with its **Title** inline editor as first responder, scrolled cleanly into view.
- **Comparison with `⌘N` (`K-01`):** `⌘N` works even with no selection and inserts at the list's default position (top or bottom per `prefs.add_on_top` / list default, opening in place). `Space` always inserts directly beneath the current selection.
- **Read-only views** (Logbook, Trash, Completed, Search): `Space` is a silent no-op.

### 6.2 Draggable `+` Insert Button (`Q-13`, `Q-13a`, `M-06`, `L-34c`)

#### 6.2.1 Toolbar Control & Drag Initiation
- The bottom toolbar (`view/tools.blood`, expanded by Chunk 26 `Q-26`) includes a **New To-Do (`+`) button**.
- **Click** (pointer released with travel ≤ 5 pt): identical to `⌘N` (creates a new to-do at default position and opens it in place).
- **Drag** (pointer held and moved > 5 pt):
  - If a to-do card is currently open, it commits and closes immediately so the list is clean for targeting.
  - A circular `32 × 32 pt` **insert token** (Zonu purple accent circle, crisp white `+` glyph, soft elevation shadow) detaches and tracks the pointer smoothly (spring scale-up ≤ 150 ms).
  - If the sidebar is hidden (`prefs.side_hidden`), a subtle floating **"Inbox"** drop pill fades in at the **bottom-left corner** of the window (`M-06`) for the duration of the drag so Inbox capture always works in one gesture.

#### 6.2.2 Dropping into List Gaps (`Q-13`, `L-34c`)
- Dragging over any writable list continuously hit-tests the gap between consecutive rows (plus above row 0 and below the last row, and inside empty day sections in Upcoming!).
- **Live preview:** A `2 pt` horizontal insertion line in Zonu's purple accent with a `6 pt` leading hollow/filled circle appears at the target gap, and neighboring rows nudge apart smoothly (≤ 130 ms) to preview the landing space.
- **Drop:** Token morphs into the newly inserted, immediately **open to-do card** at that exact slot with Title focused, inheriting the exact section context from §6.1 (including the exact calendar day in **Upcoming** for `L-34c`, **This Evening** in Today, **Heading** inside a Project, or **Someday**!).
- **Auto-scroll near edges:** Holding the dragged `+` token within `44 pt` of the top or bottom edge of the list scroll view smoothly auto-scrolls the list so users can drop anywhere in long lists.

#### 6.2.3 Dropping at Project Left Edge for a Heading (`Q-13a`, `M-06`)
- **Active only when viewing a Project** (Chunk 09 + Chunk 10).
- **Trigger zone:** When the pointer's horizontal `x` coordinate moves into the **leading left edge zone** of the project list (specifically `x <= content_left + 44 pt`, i.e., left of the row text column / checkbox area) while positioned at any vertical gap:
  - Hysteresis of `8 pt` prevents jittering right on the boundary.
  - The insertion cue morphs smoothly (≤ 130 ms) from a to-do insertion line into a **Heading insertion indicator**: a crisp horizontal rule with a leading heading icon and a compact purple pill reading **`New Heading`**.
- **Drop:** Inserts a new **Heading** (Chunk 10) at that exact position in the project, opens its inline heading title editor immediately with first responder, and places all to-dos visually below it (up to the next existing heading) under the new heading.

#### 6.2.4 Dropping onto Sidebar Targets (`Q-13a`, `M-06`)
Dragging the `+` token over the sidebar (or the bottom-left floating Inbox pill when sidebar is hidden):

| Sidebar Target | Visual Highlight & Badge | Result on Drop |
| --- | --- | --- |
| **Inbox** (sidebar row or bottom-left quick-drop pill) | Row highlighted in purple tint; pill `"New To-Do in Inbox"` | Creates a new to-do in Inbox, switches to Inbox, and immediately opens the new card in place with Title focused so typing begins without ambiguity. |
| **Area header** (`Q-13a`) | Area row highlighted; pill `"New Project in <Area>"` | Creates a new **Project** inside that Area (Chunk 09), navigates to the new Project, and focuses its inline Project Title editor. |
| **Project row** | Project row highlighted; pill `"New To-Do in <Project>"` | Creates a new to-do in that Project (at default position), navigates to it, and opens the card in place. |
| **Today / Anytime / Someday / Starred** | Row highlighted; pill `"New To-Do in <List>"` | Creates a new to-do with that list's properties (`when = today`, loose Anytime, `someday = true`, or `starred = true`), navigates to it, and opens the card in place. |
| **Upcoming (sidebar row), Logbook, Trash** | No drop highlight; cursor shows not-allowed (`⊘`) | Dropping cancels cleanly without creating anything (in Upcoming, drop onto a specific day inside the Upcoming view). |

#### 6.2.5 Canceling a `+` Drag
- Releasing outside any valid target, releasing on a disallowed target, or pressing `Escape` during the drag cancels cleanly: the `+` token springs back toward the toolbar `+` button (≤ 150 ms) and fades out, with zero model mutation.

---

## 7. Find and Replace Inside Open Card (`T-26`, `T-27`, `K-54`, `K-55`, `K-56`, `K-57`)

### 7.1 Scope, Entry Points & Key Separation

- **Where it works:** Inside any open **to-do card** (and identically inside an open **Project's** header title & notes in Chunk 09).
- **Strict separation from global search:**
  - `⌘F` (`K-53`) **always** activates app-wide Search / Quick Find — never the in-card Find bar.
  - `⇧⌘F` (`K-54`) activates **Find in Text** inside the open card.
  - `⌥⇧⌘F` (`K-55`) activates **Find & Replace** inside the open card.
  - If **no** card (and no Project header) is open, `⇧⌘F` and `⌥⇧⌘F` are disabled in `Edit → Find` and no-op safely.
- **Menu & context-menu entry points:**
  - Menu bar: `Edit → Find → Find in Text…` (`⇧⌘F`), `Find and Replace…` (`⌥⇧⌘F`), `Find Next` (`⌘G`), `Find Previous` (`⇧⌘G`).
  - Open card `•••` / context menu: `Find in Text…` and `Find and Replace…`.
- **Searchable fields (ordered top to bottom):**
  1. **Title** (`todo.title`)
  2. **Notes** (`todo.note`) — searches character text across all paragraphs (in Chunk 14 Markdown, matches against visible text and raw syntax consistently; highlight spans map accurately to rendered visual runs).
  3. **Checklist items** (`todo.steps[0..N-1].title`, in visual display order, including checked and canceled items).
  - *Excluded from Find & Replace:* Attached filenames and immutable timestamped Comments (keeps Replace safe and predictable, matching Things 3 `T-26`).

### 7.2 Find Bar Layout, Matching & Navigation (`T-26`, `K-54`, `K-56`, `K-57`)

```
┌──────────────────────────────────────────────────────────────────────┐
│ [ 🔍 query text…          Aa ]   2 of 5   [ ‹ ] [ › ] [Replace] [ × ]│
│ [ Replace with…              ]            [ Replace ] [ Replace All ]│  ← Row 2 only in Replace mode
└──────────────────────────────────────────────────────────────────────┘
```

- **Placement:** Docked cleanly inside the top edge of the open card (above the Header row, separated by a `1 pt` hairline), sliding open smoothly (≤ 150 ms). Never floats over or obscures the Title or Notes text.
- **Initial query pre-fill:**
  - If text is currently selected in Title, Notes, or a Checklist item (and contains no `\n`, length ≤ 200 chars), pre-populate the Find field with that selection (and highlight all text in the Find field).
  - Otherwise, retain the last in-card Find query from this session (selected so typing overwrites immediately).
- **Matching rules:**
  - Incremental live search on every keystroke.
  - **Case-insensitive** by default; an optional compact `Aa` toggle inside the Find field's trailing edge enables **Match Case**.
  - Plain substring matching (literal characters, no unexpected regex surprises).
- **Match counter & zero-match state:**
  - Displays `"<current> of <total>"` (e.g., `"2 of 5"`) in muted tabular numerals.
  - When query is non-empty and 0 matches exist: displays `"No matches"` in soft/alarm tint; `‹`, `›`, `Replace`, and `Replace All` disable cleanly.
  - When query is empty: counter is hidden; highlights clear.
- **Highlighting & auto-scroll:**
  - All matches across Title, Notes, and Checklist items receive a soft highlight tint (`colors.find_match()`, distinct light & dark values in `view/look.blood`).
  - The **active match** receives a crisp high-contrast highlight in Zonu's purple accent (`colors.find_active()`) and auto-scrolls the list scroll view smoothly so the active match is clearly visible.
- **Navigation keys:**
  - `⌘G` (`K-56`) — or `Return` while Find field is focused — advances to the **next** match (wrapping from match `N` to match `1` with a subtle bounce/wrap cue).
  - `⇧⌘G` (`K-57`) — or `⇧Return` while Find field is focused — jumps to the **previous** match (wrapping from match `1` to match `N`).
  - `⌘G` and `⇧⌘G` also work even after the Find bar is closed (using the last query) if the same card remains open, or while focus is inside the card's Title/Notes/Checklist!
- **Closing the Find bar (`Escape` or `×`):**
  - Closes the Find bar (does **not** close the open card — §3.2 layer 4!).
  - Transfers first responder directly to the field containing the active match (Title, Notes, or Checklist item `k`) with that matched range selected so the user can edit immediately.

### 7.3 Replace & Replace All (`T-27`, `K-55`)

- Pressing `⌥⇧⌘F` (`K-55`) or clicking the `Replace` toggle reveals Row 2 (Replace input, `Replace` button, `Replace All` button).
  - If the Find field is already populated when pressing `⌥⇧⌘F`, focus moves straight to the **Replace** field; if Find is empty, focus goes to the **Find** field first.
- **`Replace` action** (clicking `Replace` or pressing `Return` inside the Replace field):
  - Replaces the currently active match in its owning field (Title, Notes, or Checklist item) with the exact contents of the Replace field (may be empty to delete matches).
  - Re-indexes matches and automatically advances the active highlight to the next match (wrapping if it was the last).
  - Does **not** re-run `#tag` or typed-date extraction on Title.
  - Each `Replace` is an undoable step (`⌘Z`).
- **`Replace All` action:**
  - Replaces every match across Title, Notes, and all Checklist items simultaneously in **one single atomic undo step**.
  - Displays a brief inline confirmation (`"Replaced N"` in the counter slot) until the query changes.
  - Note on empty Title via Replace All: if Replace All empties an existing to-do's entire Title, the replacement applies while the card is open (so the user sees it and can `⌘Z` or type a new title); closing the card still obeys the empty-title guard (§3.1).
- **Tab order inside Find & Replace bar:** Find field → `Aa` toggle → Replace field (if open) → `Replace` → `Replace All` → `‹` → `›` → `×` → wraps to Find field.

---

## 8. Midnight Rollover, Edge Cases, Empty States & Undo

### 8.1 Midnight / Day-Change While a Card Is Open

- If the local calendar day advances past midnight while a to-do card is open (e.g., in Today or Upcoming):
  - **Never close, unmount, or evict the open card mid-keystroke**, even if the to-do's `when` or `due` date would otherwise shift sections!
  - Refresh relative labels on metadata badges (`"Tomorrow"` → `"Today"`, deadline countdown `"2 days left"` → `"1 day left"`) cleanly in place.
  - Keep the user's unsaved IME composition, caret position, and Find bar state intact; once the user closes the card, the list refreshes normally to place the row in its updated day section.

### 8.2 Structural Edge Cases

| Edge Case | Required Behavior |
| --- | --- |
| **Completing or canceling the currently open card** (clicking its checkbox, `⌘K`, or `⌥⌘K`) | Toggles `done_at` / `canceled` immediately (with Zonu's bell sound when completing). **The open card remains open** while the user finishes reviewing or editing (does not yank focus away mid-edit); when the user closes the card, it follows normal Logbook timing (`prefs.log`, Chunk 08). |
| **Deleting the currently open card** (context menu / Edit → Delete) | Closes the card, moves the to-do to Trash (Chunk 08), shows Undo toast, and moves list focus to the next remaining closed row (or previous if last). |
| **Moving the currently open card to another list** (`⇧⌘M` Move popover) | Commits edits, moves the to-do, closes the card in the old list (if the to-do no longer belongs to the current view), and updates focus cleanly. |
| **Window resize while card is open** | Card width reflows dynamically (Title, Notes, Checklist items, Files strip, and Find highlights re-wrap cleanly); caret stays scrolled into view. |
| **Dropping files from Finder** | Onto an **open card** → attaches directly to that open to-do (`FileAct.Add`). Onto a **closed row** → attaches to that closed to-do (existing `drops.blood`). Onto **list background** → creates a new to-do with file link (Chunk 17 `T-120`). |
| **VoiceOver & Full Keyboard Access** | Closed row announces title, badges, and `"Press Return to open, Space to insert below"`. Opening a card posts an accessibility layout-changed notification and focuses Title. `Space` on checkboxes, star, footer buttons, or VoiceOver-focused controls ALWAYS activates the control instead of inserting a row (`K-02`). |
| **Very long notes or 100-item checklists** | Open card grows naturally inside the list scroll view; `Ruler` keeps `a.open` materialized; Find & Replace runs off-the-hot-path cleanly without blocking typing (< 4 ms for 50 KB notes + 100 checklist items). |

### 8.3 Empty States & Placeholders

- **Blank Title:** `"New To-Do"` (muted `faint()` ink, disappears as soon as first character or IME composition begins).
- **Empty Notes:** `"Notes"` (muted `soft()` ink).
- **Empty Checklist item:** `"Checklist item"` (very subtle `faint()` placeholder on the active blank line only).
- **Empty Comment composer:** `"Add a comment…"` (Send button dimmed/disabled while trimmed draft is empty).
- **Find bar with 0 matches:** `"No matches"` in counter slot; navigation and replace buttons disabled.

### 8.4 Undo / Redo Contract

Every text and structural mutation inside the open card integrates cleanly with `⌘Z` (Undo) and `⇧⌘Z` (Redo):

| Operation | Undo Granularity |
| --- | --- |
| Typing / deleting in Title, Notes, or a single Checklist item | Standard macOS word/pause coalescing within the active field (`core/note.blood` / `ui.TextField`) |
| Multi-line paste into Title (`T-117`) | **1 atomic step** reverting both Title and Notes |
| Multi-line paste into Checklist (`T-38`) | **1 atomic step** removing all pasted items and restoring original focused item |
| Checklist delete (`⌘⌫`, `⌫`, single or multi-select `T-37`, `K-213`) | **1 atomic step** restoring deleted item(s) at original indices and completion states |
| Checklist cut (`⌘X`) | **1 atomic step** restoring cut items (clipboard unaffected) |
| Checklist drag reorder (single or multi-select `T-36`) or `⌘↑`/`⌘↓` | **1 atomic step** restoring prior item order |
| Find & Replace (`Replace`) | **1 step per Replace** |
| Find & Replace (`Replace All`, `T-27`) | **1 atomic step** reverting every replacement across Title, Notes, and all Checklist items |
| Discarding a pristine untouched `⌘N`/`Space`/`+` stub (§3.1) | **0 undo entries** (does not pollute undo stack) |

---

## 9. Visual & Spatial Direction (Words & Measurements Only)

All colors live in `view/look.blood` with explicit light, dark, and high-contrast values. Zero artwork, icons, or trademarks are copied from Things 3; every symbol uses macOS SF Symbols or Zonu's own vector symbols (`view/symbols.blood`).

- **Elevated Card Surface:**
  - Sits on the warm neutral list page (Chunk 24) with crisp surface contrast: pure/warm white in light mode, lifted charcoal surface in dark mode, `1 pt` hairline border (`hairline()`), `8 pt` corner radius, and a soft ambient drop shadow (`shadow_blur: 14 pt`, `shadow_dy: 4 pt`, subtle low opacity).
  - **Vertical separation:** `12 pt` outer top and bottom margin between the open card and adjacent closed rows so the surrounding list steps back cleanly.
  - **Internal padding:** `14 pt` vertical top/bottom padding, `16 pt` trailing padding, with leading checkbox centered in the same `36 pt` column as closed rows so opening a row never shifts the checkbox horizontally.
- **Typography & Rhythm:**
  - Title: `14–15 pt` medium/semibold (`ink()`), `20–21 pt` line height.
  - Notes: `13 pt` regular (`ink()`), `20 pt` line height (comfortable reading rhythm; whether the optional warm paper tint stays for notes is finalized in Chunk 24).
  - Checklist items: `13 pt` regular, `28 pt` row height, subtle `1 pt` row hover tint so drag grips feel anchored.
- **Color Restraint & Purple Accent (Decision 8):**
  - Zonu's **purple accent** marks: active text carets, live `#tag` and typed-date highlights in Title, draggable `+` token and insertion bar / `"New Heading"` pill, active Find match highlight, and focus rings (where not overridden by macOS system focus color).
  - **Red/alarm** is reserved strictly for **Deadlines due today or overdue** (`due <= today`, never for uncompleted Today start dates).
- **Motion (≤ 200 ms Hard Cap):**
  - Expanding a row into the open card and collapsing back: `QUICK` spring (`duration: 0.14 s`, `bounce: 0.0`).
  - Surrounding rows nudging apart for card expansion or draggable `+` insertion gap: `QUICK` (`0.13 s`).
  - Draggable `+` token lift & spring-back on cancel: `POP` / `QUICK` (`≤ 0.15 s`).
  - Find bar slide-in / Replace row reveal: `0.13 s` ease/spring.
  - Under macOS **Reduce Motion**, all springs snap immediately (`0 ms` / subtle opacity crossfade only).

---

## 10. Parked & Apple Developer Account Flags

- **Apple Developer Account:** Chunk 13 itself needs no Apple Developer Account and ships fully locally under ad hoc signing. Developer ID notarization, Widgets, and App Intents remain parked for an Apple Developer Account.
- **Apple Pencil Scribble (`M-12`)**: Parked (iPad-only).
- **Touchscreen Mac direct touch gestures (`M-28`)**: Parked; trackpad/pointer gestures cover Mac.
- **iOS/iPadOS bottom-right floating FAB placement for draggable `+`**: Mac anchors the draggable `+` button in the bottom toolbar (`view/tools.blood`, `Q-26`), with the temporary bottom-left Inbox drop pill appearing only during a drag when the sidebar is hidden (`M-06`).

---

## 11. Verified Primary Sources

- **Cultured Code — Things Features** (to-do card opening in place, progressive-disclosure buttons, checklists): <https://culturedcode.com/things/features/>
- **Cultured Code — Keyboard Shortcuts for Mac (`2785159`)** (`Space`, `Return`, `⌘Return`, `⇧⌘C`, `⇧⌘F`, `⌥⇧⌘F`, `⌘G`, `⇧⌘G`): <https://culturedcode.com/things/support/articles/2785159/>
- **Cultured Code — Notes (`4438545`)** (plain title without Markdown, arrow keys between title and notes, Find in Text, Find & Replace): <https://culturedcode.com/things/support/articles/4438545/>
- **Cultured Code — Adding To-Dos From Other Apps (`2803569`)** (pasting multi-line text into title → title + notes, pasting into checklists, stripping bullets/`- [ ]`, 100-row paste cap): <https://culturedcode.com/things/support/articles/2803569/>
- **Cultured Code — Using Gestures (`2803582`)** (dragging `+` into list gap, Upcoming day, lower-left Inbox target, project left edge for heading, area for project; checklist reorder): <https://culturedcode.com/things/support/articles/2803582/>
- **Cultured Code — Mac Release Notes (`1100684`)** (`⌘⌫` delete checklist item, `⌘X` cut selected checklist items, `⌘-click` checklist grips, Find & Replace bar, arrow traversal, `⌘Return` / `Esc` closing): <https://culturedcode.com/things/support/articles/1100684/>
- **Cultured Code Blog — Things 3.5 ("Spit & Polish")** (pasting multiple lines into an existing to-do's title): <https://culturedcode.com/things/blog/2018/04/things-3-5/>
- **Cultured Code Blog — Things for OS 26 (3.22)** & **Repeating To-Dos, Refined (3.23)**: <https://culturedcode.com/things/blog/2025/09/things-for-os-26/> · <https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/>
- **Zonu Parity Reference & Decisions:** `docs/parity/things3.md` (Decisions 1–10, Keys that collide, Interface direction, Additions to the saved file).
