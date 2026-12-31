# Chunk 08 Specification: Logbook, Trash, and Canceled

> **Target codebase:** Zonu (Blood + minimal AppKit in `mac/*.m`)  
> **Benchmark:** Things 3 for Mac (v3.26, December 2026)  
> **Status:** Implementation-ready interaction & state specification  
> **Dependencies:** Chunk 01 (Ground / key table), Chunk 02 (Model / saved fields & unknown-field preservation), Chunk 03 (Places / `Place.Logbook`, `Place.Trash`, `Place.LoggedProjects`), Chunk 05 (Unlimited Undo & Redo).  
> **Shared-file coordination:** Chunk 08 **owns the to-do context menu in `core/pop.blood` BEFORE Chunk 09** (Chunk 09 merges its project/area additions to `core/pop.blood` only after Chunk 08 lands).

---

## 1. Scope, Files & Complete Row Coverage Matrix

Chunk 08 delivers the complete **item completion, cancellation, logging, archival, and deletion lifecycle** for Zonu on macOS:

- **Canceled state** for to-dos (`T-106`, `K-16`) and checklist items / subtasks (`T-35`), with crisp visual separation from completed items (`T-107`) and unified reopening (`T-109`).
- **Logging timing** (`Immediately`, `Daily`, `Manually`; `L-48`, `S-05`) and manual **Log Completed** (`⇧⌘Y` / `Log Now`; `L-49`, `K-17`) with full undo support.
- **Logbook** (`L-08`) grouped by `Today` and calendar months newest-first (`L-36`), displaying exact completion dates (`L-36a`, `T-110`), collapsing logged projects so their individual to-dos do not clutter the top-level Logbook (`L-36c`), and exposing the **Logged Projects** special list (`L-19`, id `logged-projects`).
- **Project folded Logged items** disclosure (`L-31a` / `P-27`) covering completed to-dos, canceled to-dos, and providing the slot for Chunk 10's archived headings.
- **Trash** (`L-09`, `P-31`, `L-51`) as a top-level saved collection ordered most-recently-deleted first (`L-37`), with sidebar count (`L-43b`), read-only inspection, drag-out and **Put Back** restoration (`L-52`), and destructive **Empty Trash** (`L-52a`).

### Primary Implementation Files

| File | Role in Chunk 08 |
| --- | --- |
| `core/logbook.blood` *(new)* | Logging predicates (`is_logged`, `has_unlogged`), `log_completed` / `log_daily_rollover`, Logbook & Logged Projects grouping (`Today` + calendar months), logged-project suppression (`L-36c`). |
| `core/trash.blood` *(new)* | Moving to-dos and projects (with headings & to-dos) into `Book.trash`, Trash sorting (`deleted_at` desc), Put Back & drag-out restoration with fallback rules, permanent erase & Empty Trash. |
| `core/many.blood` | Extend `set_done` / add `set_canceled` (preserving 0.3.0 `done_at` + `canceled` invariant and repeating-item `made` imprint handling), route `remove_todos` / `remove_list` through `Book.trash` with undo records. |
| `core/pick.blood` | Add `.Cancel` and `.LogCompleted` arms to `Act` / `App.act`; integrate `prefs.log` timing with `lingering` animation; enforce read-only guards when `a.place is .Trash`. |
| `core/steps.blood` | Add `step_cancel` (`T-35`), preserve `canceled` in `step_out`, reset `canceled` on `Todo.occurrence`. |
| `core/pop.blood` | **Chunk 08 baseline for `todo(a)` context menu** (before Chunk 09): Complete/Reopen, Cancel, Log Completed (when unlogged), Delete, and Trash-specific context menu (`Put Back`, `Delete Permanently…`). |
| `core/menu.blood` | Add `Cancel` (`⌥⌘K`), `Log Completed` (`⇧⌘Y`), `Empty Trash…` (in `File` menu, with `⌥` alternate `Empty Trash` skipping confirmation), and `View → Go To → Logged Projects` / `Trash`. |
| `core/app.blood` | Add one nested `Msg.Logbook { act }` / `Msg.Trash { act }` arm, midnight rollover check on `.Tick` / wake / launch, `Place.Logbook` / `Place.LoggedProjects` / `Place.Trash` routing. |
| `view/look.blood` | Extend `checkbox` (or add `check_state`) for 3 visual states (`Open`, `Done`, `Canceled`) without changing existing constants. |
| `view/page.blood`, `view/detail.blood` | Remove strikethrough from `Done` titles (`T-107`), apply strikethrough + `×` to `Canceled` titles & subtasks (`T-35`, `T-107`), exact date column in Logbook (`T-110`), exact date + time in detail footer (`T-110`), `Log Now` control, `Empty Trash` header bar, project `"Show N logged items"` disclosure (`L-31a`). |
| `view/settings.blood` | Add `Move completed items to Logbook` selector (`Immediately`, `Daily`, `Manually`) + `Log Now` button in Settings → General (`S-05`, `L-48`, `L-49`). |
| `view/sheets.blood` | Add destructive confirmation sheets for **Empty Trash** (`L-52a`) and **Delete Permanently** from Trash. |
| `core/words.blood` | Append Chunk 08 English and Swiss-German strings inside Chunk 08's reserved block. |

### Complete Row Coverage Matrix (All 21 Assigned Rows)

| ID | Feature | Priority | Delivered by Chunk 08 | Spec Section |
| --- | --- | :---: | --- | --- |
| **L-08** | Logbook | P0 | Permanent archive of all logged completed and canceled to-dos and projects (`Place.Logbook`, `⌘6`). | §4 |
| **L-09** | Trash | P1 | Mac sidebar built-in list holding deleted to-dos and projects until restored or emptied (`Place.Trash`). | §6 |
| **L-19** | Logged Projects | P2 | Special list (`id: logged-projects`) containing only logged completed & canceled projects, reachable via Quick Find, `View → Go To`, and URL scheme. | §4.3 |
| **L-31a** | Logged items in a project *(also P-27)* | P1 | Folded disclosure at bottom of open projects showing logged completed & canceled to-dos (plus Chunk 10 archived headings). | §4.4 |
| **L-36** | Sections of the Logbook | P1 | Newest first (`done_at` desc): `Today` section first (when present), then calendar months (`December`, `November`, …, `December 2025`). | §4.1 |
| **L-36c** | A logged project holds its to-dos | P2 | Once a project is logged, its individual to-dos disappear from top-level Logbook and live inside the project row; logged-item count badge hides when `0`. | §4.2 |
| **L-37** | Order of the Trash | P2 | Flat list ordered by `deleted_at` descending (most recently deleted first). | §6.2 |
| **L-43b** | Counts for Later Projects and Trash | P2 | **Trash part:** sidebar count shows top-level trashed items (hidden at `0`). *(Later Projects count belongs to Chunk 09 `L-10`.)* | §6.1 |
| **L-48** | When completed items are logged *(also S-05)* | P1 | `Immediately`, `Daily`, or `Manually` setting; unlogged items remain visible in place, ticked/crossed out, excluded from sidebar counts. | §3.2, §5, §7 |
| **L-49** | Log Completed *(also S-05)* | P1 | Menu bar item, context menu item, and `Log Now` button moving all unlogged completed & canceled items to Logbook; fully undoable (3.15.10). | §5 |
| **L-51** | Clearing the Logbook | P2 | `⌘A` then `Delete` / `⌘⌫` in Logbook moves selected Logbook entries to Trash (recoverable until Trash is emptied). | §6.3 |
| **L-52** | Restore from the Trash | P1 | Drag trashed to-dos/projects out to sidebar targets, `⌘Z` undo, plus **Put Back** (context menu, read-only detail bar, keyboard/VoiceOver). | §6.5 |
| **L-52a** | Empty Trash | P1 | Page button + `File → Empty Trash…` + destructive confirmation sheet (`"Empty Trash"` / `"Cancel"`), `⌥` bypass, permanently erases Trash, non-undoable. | §6.6 |
| **P-31** | Deleting a project | P1 | Moves project together with all its headings and to-dos into `Book.trash` as a single atomic unit (undoable). | §6.3 |
| **T-35** | Cancel an item *(Checklists)* | P2 | `⌥`-click on subtask checkbox or `⌥⌘K` while editing/focused on a subtask marks it canceled (`done: true, canceled: true`). | §3.4 |
| **T-106** | Cancel *(To-dos)* | P1 | `⌥⌘K`, `⌥`-click on checkbox, or `Cancel` in context/menu bar marks to-do canceled and preserves it for Logbook. | §3.3 |
| **T-107** | Look of done and canceled | P1 | Done = filled checkbox with `✓`, muted title, **no strikethrough**. Canceled = checkbox with `×`, muted title **with strikethrough**. | §3.3, §9.1 |
| **T-109** | Reopen | P0 | Unticking any done or canceled to-do or checklist item makes it open again; handles repeating `made` imprint safely. | §3.3, §3.5 |
| **T-110** | Completion date *(reinforces L-36a)* | P2 | Exact full date on every Logbook row (never relative `"3 months ago"`), plus exact date **and local time** in the opened to-do / Get Info footer. | §4.1 |
| **K-16** | `⌥⌘K` Cancel selected item | P1 | Cancels selected to-do(s) or focused checklist item; mapped in Chunk 01 key table. | §8.1 |
| **K-17** | `⇧⌘Y` Move completed to Logbook | P2 | Triggers global `Log Completed` immediately; mapped in Chunk 01 key table. | §5, §8.1 |

### Cross-Chunk Boundaries & Non-Goals

| Reference | Owner | Exact Boundary with Chunk 08 |
| --- | --- | --- |
| **T-127** (Unlimited Undo & Redo) | Chunk 05 | Chunk 08 pushes undo/redo entries onto Chunk 05's stack for Complete, Cancel, Reopen, Log Completed, Delete to Trash, and Restore from Trash. Empty Trash and permanent deletion inside Trash are explicitly non-undoable (§8.5). |
| **P-19, P-19a, P-20, P-20a, L-10** | Chunk 09 | Chunk 09 implements completing/canceling/reopening projects and the `Later Projects` sidebar entry & count (`L-43b` other half). Chunk 08 defines the Logbook/Logged Projects rendering contract (`L-19`, `L-36c`) so any `List` with `done_at is .Some(_)` renders properly the moment Chunk 09 sets it. |
| **Archived Headings** | Chunk 10 | Chunk 08's project folded `"Logged items"` disclosure (`L-31a`) defines an extensible item list so Chunk 10 plugs archived headings and their archived to-dos straight into the expanded section. |
| **Repeating Templates** | Chunk 12 | Chunk 08 works on Zonu's current `Todo.repeat` + `made` imprint model (§3.5) and documents the exact hook point where Chunk 12's separated `templates` take over. |
| **L-52b** (Withdrawing delivered notifications) | Chunk 21 | Chunk 08 stops future reminders for trashed/completed/canceled items immediately because trashed items leave `Book.todos` and `take_reminders` skips `is_done()`. Withdrawing *already-delivered* macOS `UNNotification` banners requires notification identifiers delivered in Chunk 21. |
| **L-36b** (`Show More Items` button) | `skip?` | **Intentionally omitted.** Zonu virtualizes rows via `view/rows.blood` (Chunk 04), rendering only rows near the viewport, so arbitrarily large Logbooks load instantaneously without manual pagination buttons. |
| **L-53** (iOS/iPadOS/VisionOS deletion without Trash) | `parked` (iOS) | No mobile app yet. See §10 for sync propagation into Mac Trash when sync activates. |

---

## 2. Zonu Decisions & Divergences

Implementers must preserve these Zonu-specific decisions from `docs/parity/things3.md`:

1. **Shortcuts & Classic Keyset (Decision 2):**
   - **Default (Things keyset):** `⌘K` Complete/Reopen (`K-15`), `⌥⌘K` Cancel (`K-16`), `⇧⌘Y` Log Completed (`K-17`), `Delete` (`⌫`) or `⌘⌫` Delete to Trash (outside text fields).
   - **Classic keyset** (Settings → Shortcuts): `⌘D` remains Complete/Reopen; `⌥⌘K` Cancel and `⇧⌘Y` Log Completed stay available in both sets (neither collided with 0.3.0 keys).
   - All key bindings resolve through Chunk 01's `core/keys.blood` table — never hardcode `⌘K` or `⇧⌘Y` directly in `view/window.blood` or `core/menu.blood`.
2. **Project = List in `Book.trash` (Decision 4, `P-31`):**
   - Deleting a project (`List`) moves the `List` together with its `headings` and `todos` into a single `Trashed::Project` entry in `Book.trash`. Inbox (`id == 1`) and loose-area backing lists (`loose == true`) can never be deleted directly.
3. **Starred To-Dos & Starred List (Decision 5):**
   - Completing or canceling a starred to-do preserves `starred: true` on the item (so reopening restores its star), immediately excludes it from the Starred sidebar count, and removes it from Starred once logged.
   - While **unlogged** in `Daily` or `Manually` mode: a completed/canceled starred to-do remains visible in place (ticked or crossed out) if the user is viewing `Starred`, until logged. If all starred items are completed/canceled, `Starred` count is `0`; when `Smart.starred == .Auto`, `Starred` stays in the sidebar only while `a.place is .Starred` or at least one open starred to-do exists, then auto-hides once the user leaves `Starred` or logs the items.
   - Deleting a starred to-do moves it to Trash (preserving `starred: true`); it leaves `Starred` immediately.
4. **Backward Compatibility with Zonu 0.3.0 (Decisions 8 & 9, Additions Rules 1–8):**
   - `Todo.canceled: bool = false` (omitted from JSON when `false`). A canceled to-do **always** sets BOTH `done_at = .Some(minute)` AND `canceled = true`. Thus 0.3.0 sees it as completed rather than open, and `Todo.imprint()` hashes remain identical for non-canceled to-dos.
   - `Step.canceled: bool = false` (omitted from JSON when `false`). A canceled subtask **always** sets BOTH `done = true` AND `canceled = true`.
   - `Book.trash: Vec<Trashed> = []` is a **top-level array** in `zonu.json` (omitted when empty), never a boolean flag on `Book.todos` or `Book.lists`, so 0.3.0 never renders deleted items as live.
   - `Prefs.log: u8 = 0` (`0 = Immediately`, `1 = Daily`, `2 = Manually`) and `Prefs.logged: i64 = 0` both default cleanly when absent in 0.3.0 files.
5. **Sound Design (`core/sounds.blood`):**
   - **Complete to-do:** plays `.Done` (Zonu's signature bell, controlled by `prefs.sound`).
   - **Complete checklist item:** plays `.Step` (controlled by `prefs.soft_sound ?? prefs.sound`).
   - **Cancel to-do or checklist item:** **NEVER rings the `.Done` bell.** Plays a quiet soft sound (`.Removed` or a dedicated soft `.Canceled` ring governed by `prefs.soft_sound ?? prefs.sound`; silent when soft sounds are disabled).
   - **Reopen (from Done or Canceled):** plays `.Reopened` (soft sound).
   - **Log Completed (`⇧⌘Y` / `Log Now`):** plays `.Placed` (soft sound) once for the batch.
   - **Delete to Trash / Empty Trash:** plays `.Removed` (soft sound) once for the batch.
   - **Restore / Put Back from Trash:** plays `.Placed` (soft sound) once for the batch.
6. **Motion Ceiling & Instant Navigation:**
   - Every transition (checkbox pop, fade-out on linger/log, sheet dim) completes in **≤ 200 ms** (`QUICK` = 130 ms / 110 ms, `POP` = 150 ms / 100 ms, linger delay = **180 ms**). Switching to Logbook, Logged Projects, or Trash is **instant** (0 ms slide).
7. **Bilingual Copy (English & Swiss German):**
   - Every user-visible string ships in English and Swiss German (`ss` never `ß`, `«guillemets»`, non-breaking space `U+00A0` before `…`, informal `du`).

---

## 3. Exact Data & State Model + State Transitions

### 3.1 Item Lifecycle State Machine

Every to-do (and, once Chunk 09 lands, every project) occupies exactly one lifecycle state:

```text
                      ┌──────────────┐
          ┌──────────▶│     Open     │◀──────────┐
          │           │ done_at=None │           │
          │           │ canceled=F   │           │
          │           └──────┬───────┘           │
          │                  │                   │
    Reopen (untick /   Complete (⌘K /      Cancel (⌥⌘K /
    ⌘K on done or      click box)          ⌥-click box)
    canceled)                │                   │
          │                  ▼                   ▼
          │        ┌──────────────────┐ ┌──────────────────┐
          ├───────▶│  Done (unlogged) │ │Canceled(unlogged)│
          │        │ done_at=Some(m)  │ │ done_at=Some(m)  │
          │        │ canceled=F       │ │ canceled=T       │
          │        │ m > logged       │ │ m > logged       │
          │        └────────┬─────────┘ └────────┬─────────┘
          │                 │  ◄── ⌥⌘K / ⌘K ──►  │
          │      Log (auto /│midnight / ⇧⌘Y)     │ Log
          │                 ▼                    ▼
          │        ┌──────────────────┐ ┌──────────────────┐
          └───────▶│   Done (logged)  │ │ Canceled (logged)│
                   │ done_at=Some(m)  │ │ done_at=Some(m)  │
                   │ canceled=F       │ │ canceled=T       │
                   │ m <= logged      │ │ m <= logged      │
                   └────────┬─────────┘ └────────┬─────────┘
                            │                    │
       Delete (Delete / ⌘⌫  │   from ANY live    │
       / Drag to Trash)     ▼   state above      ▼
                   ┌───────────────────────────────┐
                   │   Trashed (in Book.trash)     │
                   │   deleted_at = m              │
                   │   preserves prior done_at,    │
                   │   canceled, list, heading     │
                   └────────┬──────────────┬───────┘
                            │              │
             Put Back / Drag│              │ Empty Trash /
             out / ⌘Z Undo  │              │ Delete Permanently
                            ▼              ▼
                  (Returns to live    ┌───────────────┐
                   state per §6.5)    │  Permanently  │
                                      │    Erased     │
                                      └───────────────┘
```

### 3.2 Exact `prefs.log` and `prefs.logged` Watermark Semantics (`L-48`, `L-49`, `S-05`)

Saved fields in `Prefs`:
- `log: u8 = 0` — `0` = Immediately, `1` = Daily, `2` = Manually. Invalid values read from disk clamp to `0` in `Book.mend`.
- `logged: i64 = 0` — Local minute watermark (minutes since 1970-01-01) up to and including which completed/canceled items are considered **logged**.

#### Canonical `is_logged` Predicate

For any live `Todo` (or `List` project) with `done_at`:

```text
is_finished(item) := item.done_at is .Some(_)

is_logged(item, prefs, lingering) :=
  match item.done_at {
    .None => false
    .Some(at) =>
      if prefs.log == 0 {
        !lingering.contains(item.id)
      } else {
        at <= prefs.logged
      }
  }

is_unlogged_finished(item, prefs, lingering) :=
  is_finished(item) && !is_logged(item, prefs, lingering)
```

#### Critical Invariants (Preventing Watermark Bugs)

1. **Legacy 0.3.0 Upgrade (`Book.mend`):**
   - If a loaded file has `prefs.logged == 0` AND any `Todo` (or `List`) has `done_at is .Some(at)`:
     - Set `prefs.logged = max(all existing done_at)`.
     - This ensures switching later from `Immediately` to `Daily` or `Manually` never resurrects historical 0.3.0 completed tasks into active lists.
2. **Same-Minute Complete → Log Completed → Complete Edge Case:**
   - Suppose `prefs.log != 0`, user completes To-Do A at local minute `M`, immediately presses `⇧⌘Y` (`Log Completed`), and 10 seconds later (still in minute `M`) completes To-Do B.
   - Because `Log Completed` advances `prefs.logged` to `M`, if To-Do B were stamped with `done_at = M`, then `B.done_at <= prefs.logged` would immediately swallow B as logged!
   - **Rule:** Whenever an item is newly completed or canceled while `prefs.log != 0`, compute its timestamp as:
     ```text
     stamp = if a.minute <= a.book.prefs.logged { a.book.prefs.logged + 1 } else { a.minute }
     ```
     This guarantees `stamp > prefs.logged` so newly finished items **always** stay visible as unlogged in `Daily` / `Manually` mode, even within the same 60-second clock minute or if the system clock stepped backward.
   - When `Log Completed` runs, it computes `top = max(done_at of all currently unlogged finished live items)` and sets `prefs.logged = max(prefs.logged, top)`.
3. **Switching `prefs.log` Mode in Settings → General:**
   - **`Immediately (0)` → `Daily (1)` or `Manually (2)`:**
     - Flush `lingering = []`.
     - Set `prefs.logged = max(prefs.logged, max_existing_done_at_in_book)` so previously logged items stay in Logbook.
   - **`Daily (1)` or `Manually (2)` → `Immediately (0)`:**
     - Flush `lingering = []`.
     - Set `prefs.logged = max(prefs.logged, max_existing_done_at_in_book)` so all currently unlogged finished items move immediately into Logbook. (Preference changes in Settings are not pushed onto the document undo stack, matching Settings behaviour across Zonu.)
   - **`Manually (2)` → `Daily (1)`:**
     - Immediately run the daily rollover check: `cutoff = a.today * 1440 - 1` (yesterday 23:59). Set `prefs.logged = max(prefs.logged, cutoff)`. Items finished on prior days move to Logbook; items finished **today** (`done_at >= a.today * 1440`) remain visible in their lists until midnight.
   - **`Daily (1)` → `Manually (2)`:**
     - Leave `prefs.logged` untouched. Currently unlogged items remain visible and will no longer auto-log at midnight.
4. **Navigation While `lingering` (`Immediately` mode):**
   - Just as in Zonu 0.3.0, ticking or canceling an item in `Immediately` mode places `id` in `App.lingering` for **180 ms** so the user sees the `✓` or `×` animation before the row fades out.
   - Navigating to another place (`App.go`), starting a search, or pressing `⇧⌘Y` immediately clears `App.lingering` (which immediately makes those items logged).
   - In `Daily` and `Manually` modes, `App.lingering` is **NOT** used on complete/cancel — the row stays in place indefinitely (until midnight or `⇧⌘Y`).

### 3.3 Exact Click & Shortcut Transition Matrix (`T-105`, `T-106`, `T-109`, `K-15`, `K-16`)

#### Single To-Do Transition Table

| Current State | Plain Click Box / `⌘K` (Complete) | `⌥`-Click Box / `⌥⌘K` (Cancel) | Context Menu Action |
| --- | --- | --- | --- |
| **Open** | → **Done** (`done_at = stamp`, `canceled = false`); play `.Done`; if `log == 0` linger 180 ms. | → **Canceled** (`done_at = stamp`, `canceled = true`); play soft `.Canceled`/`.Removed`; if `log == 0` linger 180 ms. | `Mark as Completed` (`⌘K`), `Mark as Canceled` (`⌥⌘K`). |
| **Done** *(unlogged or logged)* | → **Open** (`done_at = None`, `canceled = false`); play `.Reopened`; remove from `lingering`. | → **Canceled** (`canceled = true`, **preserve existing `done_at`** so a logged item does not jump dates in Logbook); play soft `.Canceled`/`.Removed`. | `Mark as Incomplete` (`⌘K`), `Mark as Canceled` (`⌥⌘K`). |
| **Canceled** *(unlogged or logged)* | → **Open** (`done_at = None`, `canceled = false`); play `.Reopened`; remove from `lingering`. | → **Open** (`done_at = None`, `canceled = false`); play `.Reopened`; remove from `lingering`. | `Mark as Incomplete` (`⌘K`), `Mark as Completed` *(switches `canceled = false`, keeps `done_at`)*. |

> **Why preserve `done_at` on `Done → Canceled`?** If a user opens Logbook, finds an item completed 3 weeks ago, and switches it from Done to Canceled with `⌥⌘K`, its completion date stays 3 weeks ago instead of silently teleporting to `Today`. Reopening first (`Done → Open`) and then canceling (`Open → Canceled`) stamps the new current minute.

#### Multi-Selection Rule (`App.act` on `ids.len() > 1`)

- **`Complete` (`⌘K`):**
  - `will_complete(ids) := any t in ids where !t.is_done()`.
  - If `will_complete`: complete all **Open** targets (leaving already-Done and already-Canceled targets untouched).
  - If `!will_complete` (every target is already Done and/or Canceled): reopen **all** targets (`done_at = None, canceled = false`).
- **`Cancel` (`⌥⌘K`):**
  - `will_cancel(ids) := any t in ids where !(t.is_done() && t.canceled)`.
  - If `will_cancel`: mark every non-canceled target in `ids` as **Canceled** (open ones get `done_at = stamp, canceled = true`; already-done ones keep `done_at` and set `canceled = true`).
  - If `!will_cancel` (every target is already Canceled): reopen all targets (`done_at = None, canceled = false`).
- **One undo step:** Every multi-item Complete, Cancel, or Reopen pushes a **single** atomic undo entry onto Chunk 05's stack and plays its sound **once**.

### 3.4 Checklist Item / Subtask Cancellation (`T-35`)

Each `Step` carries `done: bool = false` and `canceled: bool = false` (omitted from JSON when `false`).

| Current `Step` State | Plain Click Box | `⌥`-Click Box | `⌥⌘K` While Subtask Field / Row Focused | `⌘K` While Subtask Focused |
| --- | --- | --- | --- | --- |
| **Open** (`done: F, canceled: F`) | → **Done** (`done: T, canceled: F`), sound `.Step` | → **Canceled** (`done: T, canceled: T`), soft sound | → **Canceled** (`done: T, canceled: T`) | → **Done** (`done: T, canceled: F`) |
| **Done** (`done: T, canceled: F`) | → **Open** (`done: F, canceled: F`), sound `.Reopened` | → **Canceled** (`done: T, canceled: T`), soft sound | → **Canceled** (`done: T, canceled: T`) | → **Open** (`done: F, canceled: F`) |
| **Canceled** (`done: T, canceled: T`) | → **Open** (`done: F, canceled: F`), sound `.Reopened` | → **Open** (`done: F, canceled: F`), sound `.Reopened` | → **Open** (`done: F, canceled: F`) | → **Open** (`done: F, canceled: F`) |

- **First responder routing for `⌘K` / `⌥⌘K` inside an open to-do:**
  - When a **subtask row or its title text field** is the first responder, `⌘K` toggles Done/Open on **that subtask** and `⌥⌘K` toggles Canceled/Open on **that subtask** (`T-35`), NOT on the parent to-do.
  - When focus is on the parent to-do's title, note, or outside the checklist (or on a closed row in the list), `⌘K` / `⌥⌘K` acts on the parent to-do (or selected to-dos).
  - Subtask context menu (`Popup.Step`): add `Complete` / `Reopen` and `Cancel` above `Turn into a to-do` (`StepOut`) and `Delete subtask`.
  - **Blank draft subtask row (`App.blank`):** `⌘K` / `⌥⌘K` and `⌥`-click do nothing until the subtask has non-whitespace text.
  - **`StepOut` ("Turn into a to-do"):** preserves `canceled`: a canceled subtask becomes a to-do with `done_at = .Some(stamp), canceled = true`.
  - **Progress counters / `Todo.occurrence`:** Both `done` and `canceled` subtasks count as resolved (`done == true`). When `Todo.occurrence` clones steps for the next repeat, it resets **both** `s.done = false` and `s.canceled = false`.

### 3.5 Repeating To-Dos: Complete vs Cancel vs Reopen vs Delete

1. **Pre-Chunk 12 (current Zonu `Todo.repeat` + `made` imprint model):**
   - **Completing** a repeating to-do spawns the next occurrence via `Todo.occurrence` (`next = new_id`, `made = imprint()`), with `copy.canceled = false` and all steps reset (`done = false, canceled = false`).
   - **Canceling** an **open** repeating to-do **MUST ALSO spawn the next occurrence** identically to completing! Skipping today's occurrence by canceling it must never destroy the recurring schedule.
   - **Switching `Done ↔ Canceled`** on an already-finished repeating to-do does **NOT** spawn a second occurrence (`t.next` is already set).
   - **Reopening** a done **or** canceled repeating to-do (`T-109`) runs the exact same `Book.sort_out` / `is_as_made()` check: if the spawned `t.next` occurrence is still open and untouched, it is pulled back (recorded in undo) and the reopened to-do keeps its `repeat`; if `t.next` was modified or finished, `t.next` stays and carries the series forward while the reopened to-do clears `repeat = .None`.
   - **Deleting** a repeating to-do to Trash moves it into `Book.trash` **without** spawning a next occurrence. Restoring it from Trash restores its `repeat` intact.
2. **Post-Chunk 12 (separated `templates` model):**
   - When Chunk 12 moves repeating schedules to `Book.templates`, canceling a generated copy marks that copy `done_at = .Some(stamp), canceled = true` without mutating the template; fixed-schedule templates continue spawning on schedule, and after-completion templates follow Chunk 12's scheduling rule.
3. **Imprint stability:** Because `canceled: false` is omitted from JSON serialization (Additions Rule 4), existing 0.3.0 `made` hashes continue matching unchanged to-dos.

---

## 4. Logbook, Logged Projects & Project Folded Logged Items

### 4.1 Logbook (`L-08`, `L-36`, `L-36a`, `T-110`)

- **Sidebar entry:** Built-in list in the top tier, immediately below `Someday` and above `Trash`. Cannot be renamed, deleted, or reordered (`L-01`). **Always visible** in the sidebar. Displays **no count badge** (`App.count(.Logbook)` returns `(0, 0)`).
- **Shortcut:** `⌘6` (Chunk 03).
- **Can add / Can reorder:** `can_add() == false`, `can_reorder() == false`. Pressing `⌘N` while in Logbook opens Quick Add / focuses Inbox add bar (per existing `FocusAdd` fallback to Inbox).
- **Membership:**
  1. Every live `Todo` where `is_logged(t, prefs, lingering) == true` **AND** its parent `List` is **not** logged (`list.done_at is .None` or `!is_logged(list, ...)`).
  2. Every live project `List` (with `!list.loose && list.id != INBOX`) where `is_logged(list, prefs, lingering) == true`.
  - Unlogged finished items (`prefs.log != 0` and `done_at > prefs.logged`) do **NOT** appear in Logbook yet; they remain in their active lists until logged.
- **Sorting & Section Grouping (`L-36`):**
  - Merge qualifying to-dos and logged projects into one unified timeline sorted by `done_at` **descending** (tie-break: projects before to-dos at the exact same minute, then `id` descending).
  - Partition into sections from top to bottom:
    1. **`Today` (`Heute`)**: all entries whose local completion day `done_at / 1440 == a.today`. Omitted if empty.
    2. **Calendar Months** (newest month first): all entries with `done_at / 1440 < a.today`, grouped by `(civil(day).year, civil(day).month)`.
       - Note: Entries completed **earlier in the current month** (before `a.today`) appear in a section for the current month right below `Today` (e.g., on Dec 31: `Today`, then `December`, then `November`, …).
       - **Section header label:**
         - Same year as `a.today`: full month name only — e.g., `December` / `Dezember`, `November` / `November`.
         - Any prior year (`year != civil(a.today).year`): full month name + 4-digit year — e.g., `December 2025` / `Dezember 2025`.
       - Empty months are never emitted.
- **Exact Completion Date on Every Row (`L-36a`, `T-110`):**
  - Every Logbook row displays its exact completion/cancellation date in a dedicated leading/inline metadata column — **never** relative strings like `"3 days ago"` or `"2 months ago"`:
    - Same year as `a.today`: short month + day — EN: `Dec 31` (`Today` rows still display e.g. `Dec 31` or `Today` — Things 3 displays the exact short date like `31 Dec` / `Dec 31` on every row even under `Today`, matching 3.5's *"you can always determine the exact date of completion"*). DE: `31. Dez.`.
    - Prior year: short date with year — EN: `Dec 31, 2025`, DE: `31. Dez. 2025`.
  - If the to-do belongs to an open project (not Inbox and not loose), display the project name subtly as secondary context (under or beside the title) so Logbook entries retain context.
- **Exact Date AND Time in Opened To-Do / Detail Footer (`T-110`):**
  - In `view/detail.blood` (and Chunk 13's in-place opened to-do footer / Get Info):
    - Open to-do: `"Created today at 09:15"` / `"Created on 31 Dec 2026 at 09:15"` (DE: `"Heute um 09:15 erstellt"` / `"Am 31. Dez. 2026 um 09:15 erstellt"`).
    - Done to-do: `"Completed today at 14:35"` / `"Completed on 31 Dec 2026 at 14:35"` (DE: `"Heute um 14:35 erledigt"` / `"Am 31. Dez. 2026 um 14:35 erledigt"`).
    - Canceled to-do: `"Canceled today at 14:35"` / `"Canceled on 31 Dec 2026 at 14:35"` (DE: `"Heute um 14:35 abgebrochen"` / `"Am 31. Dez. 2026 um 14:35 abgebrochen"`).
  - Note: For legacy items where `created == 0`, omit the timestamp cleanly.
- **Interactivity inside Logbook:**
  - Selecting (`↑`/`↓`, `⌘`-click, `⇧`-click, `⌘A`), opening (`Return` / double-click), editing notes/title/subtasks, reopening (`⌘K` or click checkbox), switching `Done ↔ Canceled` (`⌥⌘K` or `⌥`-click), copying (`⌘C`), printing (`⌘P`), and deleting to Trash (`Delete` / `⌘⌫`, `L-51`) all work.
  - **Reopening a to-do inside Logbook:** immediately clears `done_at` and `canceled`, removes the row from Logbook, and returns it to its original list (Inbox if `list == INBOX`, its project if open, or Anytime/Today per its dates). Focus moves smoothly to the next remaining Logbook row (`keep_picks`).
  - **No `Show More Items` button (`L-36b`):** Omitted because `view/rows.blood` virtualizes the full list.

### 4.2 Logged Projects inside Logbook (`L-36c`)

When a project `List` is logged (`list.done_at is .Some(_)` and `is_logged(list, ...)`):

1. **Collapse rule (Things 3.13.11):** Individual to-dos whose `t.list == list.id` are **excluded** from the top-level Logbook list. Only the single project row appears in Logbook, positioned by the project's own `done_at`.
2. **Project row anatomy in Logbook:**
   - Leading indicator: Completed project circle (`✓`) or Canceled project circle (`×`).
   - Exact completion date (`Dec 31` / `31. Dez.`).
   - Project title (muted; **struck through only if `list.canceled == true`**, NOT if completed).
   - Trailing count badge: count of logged (completed + canceled) to-dos inside `list.id`. **If count is `0`, omit the count badge entirely** (`L-36c`).
3. **Opening a logged project:**
   - Single click selects the row; double-click or `Return` navigates into that project's page (`Place.List { id: list.id }`), with a Back navigation target (Chunk 16) returning to Logbook.
   - Inside a logged project's page, all of its completed and canceled to-dos (and Chunk 10 archived headings) are shown directly (not hidden behind a collapsed pill, since the whole project is logged).
4. **Deleting a logged project from Logbook (`L-51`, `P-31`):**
   - Selecting a logged project row in Logbook and pressing `Delete` / `⌘⌫` moves the entire project **with all its headings and to-dos** into `Book.trash` as one atomic `Trashed::Project` unit.

### 4.3 `Logged Projects` Special List (`L-19`)

- **Identifier:** `Place.LoggedProjects`, stable URL/scripting ID `"logged-projects"`.
- **Entry points:**
  - **Not** permanently shown in the sidebar.
  - Menu bar: `View → Go To → Logged Projects` (DE: `Darstellung → Gehe zu → Abgeschlossene Projekte`).
  - Quick Find / Type-to-Go (Chunk 16): typing `"Logged Projects"` or `"Abgeschlossene Projekte"`.
  - URL scheme (Chunk 18): `zonu:///show?id=logged-projects`.
- **Contents & Grouping:**
  - Displays **only** logged completed and canceled projects (`list.done_at is .Some(_)` and `is_logged(list)`), never individual to-dos.
  - Grouped identically to Logbook: `Today`, then calendar months newest-first, with exact completion date and logged-item count badge (hidden if `0`).
  - `can_add() == false`, `can_reorder() == false`.
  - Deleting a project here moves it (with headings & to-dos) to Trash (`P-31`).

### 4.4 Project Folded "Logged items" Disclosure (`L-31a` / `P-27`)

On any **open** project page (`Place.List { id }` where `id != INBOX` and project is not logged), logged items belonging to that project appear both in Logbook AND folded at the bottom of the project under the `"Logged items"` disclosure (`L-31a` / `P-27`). **Inbox** has no folded `"Logged items"` section—logged Inbox items live solely in Logbook, matching Things 3:

1. **Visibility:** Shown at the bottom of an open project page (below all active to-dos and headings, and below any unlogged completed/canceled to-dos) **only when** the project has `N >= 1` logged items (`completed_todos + canceled_todos + archived_headings_count`).
2. **Disclosure button wording:**
   - Collapsed:
     - `N == 1`: `"Show 1 logged item"` / `"1 abgeschlossenes Element einblenden"`
     - `N > 1`: `"Show N logged items"` / `"N abgeschlossene Elemente einblenden"`
   - Expanded:
     - `"Hide logged items"` / `"Abgeschlossene Elemente ausblenden"`
3. **State reset:** Always starts **collapsed** (`a.show_done = false`) whenever navigating to a project (`App.go`). Toggling is instant (or ≤ 130 ms `QUICK` reveal).
4. **Expanded order & contents:**
   - Logged completed and canceled to-dos of this project, sorted by `done_at` **descending** (newest first).
   - **Chunk 10 hook:** Archived headings of this project appear inside this expanded section (each grouping its archived to-dos), counted in `N`.
   - Each row displays its Done (`✓`, no strikethrough) or Canceled (`×`, strikethrough) styling and its exact completion date.
   - Rows inside the expanded disclosure **cannot be drag-reordered**, but **can** be selected, opened, reopened (`⌘K` / untick), switched to canceled (`⌥⌘K`), copied, or deleted to Trash.
5. **Distinction from unlogged finished items inside a project:**
   - In `Daily` or `Manually` mode, a to-do ticked or canceled inside a project stays **in place** in the active project list until logged. It is **NOT** counted in `N` and does **NOT** move under `"Logged items"` until it is logged (midnight rollover or `⇧⌘Y` / `Log Now`).
6. **Keyboard & Accessibility:**
   - The disclosure button is keyboard-focusable via `Tab` and arrow navigation past the last active row (`Return` or `Space` toggles).
   - Exposes `ui.EXPANDED` when open, updates accessible label between `"Show N logged items"` and `"Hide logged items"`, and can also be toggled from the project's `More` menu (`Show Logged Items` / `Hide Logged Items`).

---

## 5. Logging Timing, `Log Completed` (`⇧⌘Y`) & `Log Now` (`L-48`, `L-49`, `K-17`, `S-05`)

### 5.1 Settings → General (`S-05`, `L-48`)

Add a **Logbook** row to `Settings → General` (`view/settings.blood`):

- **Label:** `"Move completed items to Logbook"` / `"Erledigte Elemente ins Logbuch verschieben"`
- **Control:** Native-style pop-up menu button (`zonu.look.menu_button`) with 3 options:
  1. `"Immediately"` / `"Sofort"` (`prefs.log = 0`, default)
  2. `"Daily"` / `"Täglich"` (`prefs.log = 1`)
  3. `"Manually"` / `"Manuell"` (`prefs.log = 2`)
- **Inline companion button:** `"Log Now"` / `"Jetzt ablegen"` (`zonu.look.button` when `a.has_unlogged()`, `zonu.look.button_off` when there are no unlogged completed/canceled items). Clicking it runs the exact same global `Log Completed` action as `⇧⌘Y`.
- **Explanatory caption** (12 pt `c.soft()`):
  - EN: `"Completed and canceled items stay in their lists until they are logged. They no longer count toward list totals."`
  - DE: `"Erledigte und abgebrochene Elemente bleiben bis zum Ablegen in ihrer Liste, zählen aber nicht mehr mit."`

### 5.2 `Log Now` Button on Pages & `Log Completed` Command (`L-49`, `K-17`)

- **When `Log Now` appears on a page:**
  - Whenever `prefs.log != 0` (`Daily` or `Manually`) AND the currently displayed page contains **at least one unlogged completed or canceled item** (in Inbox, Today, Upcoming, Anytime, Someday, Starred, an Area, or a Project):
    - Show a subtle, calm `"Log Now"` (`"Jetzt ablegen"`) action button in the page's bottom action bar / above the toolbar (or right-aligned in the page header once Chunk 09/24 adds page headers).
  - Never shown in Logbook, Logged Projects, or Trash.
  - Hidden immediately once 0 unlogged finished items remain on the page.
- **Menu bar entry (`core/menu.blood`):**
  - `To-Do → Log Completed` (DE: `To-do → Erledigte ablegen`), shortcut `⇧⌘Y` (`K-17`).
  - Enabled whenever `a.has_unlogged() == true` (across the whole book, regardless of which place is currently open, as long as no modal sheet is open). Disabled otherwise.
- **Context menu entry (`core/pop.blood`):**
  - Shown in the to-do context menu whenever any target to-do is finished and unlogged (`is_unlogged_finished`).
- **Execution semantics (global & atomic):**
  1. Collect all live unlogged finished to-dos and projects across the entire book (`done_at is .Some(at) && at > prefs.logged`).
  2. If empty (and `lingering` empty): no-op.
  3. Record `prev_logged = a.book.prefs.logged`.
  4. Advance `new_logged = max(prev_logged, max_done_at_of_collected_items)`.
  5. Set `a.book.prefs.logged = new_logged`, `a.lingering = []`, `a.dirty = true`.
  6. Push a single undo record `Undo::LogCompleted { prev_logged, new_logged, count }` onto Chunk 05's undo stack (Things 3.15.10).
  7. Play `.Placed` soft sound once.
  8. If `a.open` was an unlogged item on a non-Logbook page that just left the page (and is not visible in an expanded project disclosure), close `a.open = 0` or keep selection moving cleanly via `keep_picks`.
  9. VoiceOver announcement: `"Logged 1 item"` / `"Logged N items"` (DE: `"1 Element abgelegt"` / `"N Elemente abgelegt"`).
- **Undo / Redo of `Log Completed` (3.15.10):**
  - `⌘Z` restores `a.book.prefs.logged = prev_logged`. All items from that batch immediately reappear in their original active lists (still ticked/crossed out) and disappear from Logbook.
  - `⇧⌘Z` (Redo) restores `a.book.prefs.logged = new_logged`, logging them again.

---

## 6. Trash: Deletion, Inspection, Restoration & Emptying

### 6.1 Sidebar Entry & Count (`L-09`, `L-43b`)

- **Position:** Bottom of the built-in top tier in the sidebar, directly below **Logbook** (`Inbox`, `Today`, `Upcoming`, `Anytime`, `Someday`, `[Starred]`, `Logbook`, `Trash`).
- **Visibility:** **Always visible** in the Mac sidebar, even when empty (cannot be renamed, deleted, or reordered, `L-01`). Allows dragging items straight onto Trash at any time.
- **Count (`L-43b`):**
  - Displays the count of **top-level entries** in `Book.trash` (`a.book.trash.len()`).
  - Each trashed loose to-do counts as `1`; each trashed project (`Trashed::Project`) counts as `1` (matching the number of rows visible inside the Trash view).
  - When `a.book.trash.is_empty()`, **no number is shown** (never render `"0"`).
  - Trash never shows a red overdue pill — only the plain muted count (`c.count()`).
- **Drop target:** Dragging one or more to-dos (from any list or Logbook) or a project (from the sidebar) onto the `Trash` sidebar row moves them into `Book.trash` (same atomic undoable delete action as pressing `Delete`/`⌘⌫`).

### 6.2 Ordering & Data Shape (`L-37`)

```text
enum TrashedItem {
    Todo {
        todo: zonu.Todo
        /// Original sidebar list name snapshot for display if original list is gone.
        from_list_name: str = ""
    }
    Project {
        list: zonu.List
        headings: Vec<zonu.Heading> = []
        todos: Vec<zonu.Todo> = []
        /// Original sidebar index/order hint for Put Back placement.
        list_at: u64 = 0
        folder: u64 = 0
    }
}

struct Trashed {
    pub id: u64          // Unique stable id (equals todo.id or list.id)
    pub deleted_at: i64  // Local minutes since 1970
    pub seq: u64 = 0     // Monotonic tie-breaker within same minute
    pub item: TrashedItem
}
```

- **Display order in Trash (`L-37`):** Strictly sorted by `(deleted_at, seq)` **descending** — most recently deleted item at the top. When deleting a multi-selection of N items at once, assign `seq` so their relative top-to-bottom order is preserved at the top of Trash.
- **`Book.mend` / ID uniqueness:** `Book.mend` MUST scan `Book.trash` (including nested `Project.todos`, `steps`, `comments`, `files`, `headings`) when computing `Book.next_id` and running `mend_ids()` so newly created items never collide with trashed item IDs!

### 6.3 Deleting To-Dos, Logbook Entries & Projects (`L-09`, `L-51`, `P-31`)

1. **Deleting to-dos (from any active list, Today, Search, or Logbook `L-51`):**
   - Triggers: `Delete` (`⌫`) or `⌘⌫` (outside text fields), `To-Do → Delete`, context menu `Delete` / `Delete N to-dos`, drag onto `Trash` sidebar row, or trash icon in detail footer.
   - **Action:** Removes the target to-dos from `Book.todos` and appends them to `Book.trash` with `deleted_at = a.minute`. Preserves all fields (`done_at`, `canceled`, `starred`, `list`, `heading`, `steps`, `comments`, `files`, `tags`, `when`, `due`, `repeat`).
   - **No confirmation sheet** when moving to Trash (deletion is safely reversible via Trash or `⌘Z`).
   - **Clearing the Logbook (`L-51`):** In Logbook, `⌘A` selects all visible Logbook entries (to-dos and logged projects); pressing `Delete` or `⌘⌫` moves all of them to `Book.trash` in one atomic undoable step.
2. **Deleting a project (`P-31`, Decision 4):**
   - Triggers: `Delete` / `⌘⌫` when a project is selected, sidebar context menu `Delete Project` / `Delete List`, or project header `More → Delete Project`, or dragging a project onto `Trash`.
   - **Action:** Removes the `List`, all `Heading`s with `h.list == id`, and all `Todo`s with `t.list == id` (both open and completed/canceled!) from the live book and wraps them into one `Trashed::Project` entry in `Book.trash` with `deleted_at = a.minute`.
   - **Navigation:** If `a.place == .List { id }`, navigate immediately to `Inbox` (or previous place) and close `a.open` if it belonged to the deleted project.
   - **Reminders:** Because trashed to-dos and projects leave `Book.todos` / `Book.lists`, `Book.take_reminders` immediately stops firing future reminders for them. (Chunk 21 handles withdrawing already-delivered OS notification banners, `L-52b`.)
   - **Undo:** Single atomic undo step on Chunk 05's stack.
3. **Editing vs Row-Selected `Delete` Guard:**
   - Inside any text field (title editor, note, subtask field, comment field, search field, add bar), `Delete` (`⌫`) deletes characters and `⌘⌫` deletes to line start (or deletes focused subtask in Chunk 13 per Key Collisions table). Only when focus is on a row / non-text control does `Delete` / `⌘⌫` move the selected item(s) to Trash!

### 6.4 Read-Only Inspection Inside Trash

Inside `Place.Trash`:
- `can_add() == false`, `can_reorder() == false`.
- **Disabled mutations:** Checkboxes (to-do and subtask), stars, date pickers, tag pickers, title/note/comment editing, and `⌘K` / `⌥⌘K` are **disabled / non-interactive** inside Trash. Clicking a checkbox on a trashed row selects the row rather than toggling completion.
- **Selecting & Inspecting:**
  - Single-click or `↑`/`↓` selects trashed rows (`⌘`-click, `⇧`-click, `⌘A` all work).
  - Double-click or `Return` opens a **read-only preview** of the trashed to-do (showing title, note, checklist, metadata, deletion timestamp `"Deleted on 31 Dec 2026 at 14:40"`, and a `"Put Back"` button) or opens a **read-only view** of a trashed project (showing project title, note, headings, to-dos, and a top banner with `"Put Back"`).
- **Deleting items already inside Trash:**
  - Pressing `Delete` / `⌘⌫` (or context menu `Delete Permanently…`) on selected item(s) inside Trash opens a **destructive confirmation sheet**:
    - Title: `"Delete 1 item permanently?"` / `"Delete N items permanently?"` (DE: `"1 Element endgültig löschen?"` / `"N Elemente endgültig löschen?"`).
    - Body: `"This cannot be undone."` (DE: `"Das kann nicht widerrufen werden."`).
    - Buttons: `"Cancel"` (default/Esc) and destructive `"Delete Permanently"` (`harsh_button`, DE: `"Endgültig löschen"`).
    - Confirmed erasure removes those entries from `Book.trash` permanently and is **NOT undoable**.

### 6.5 Restoring from Trash (`L-52`)

Zonu supports **three** restoration paths (giving full Things 3 parity plus keyboard & VoiceOver accessibility):

1. **`⌘Z` Undo (immediate or anywhere in Chunk 05's session undo stack):**
   - Reverses the deletion exactly, restoring the to-do or project to its exact prior index, list, heading, folder, and completion state.
2. **Drag out of Trash onto a sidebar target (Things 3 Mac primary mouse flow):**
   - **Dragging trashed to-do(s) onto a sidebar target:**
     - Drop on **Inbox**: restores to `list = INBOX`, clears `heading`, clears `when`/`someday`. If the to-do was completed/canceled when deleted, **reopens** it (`done_at = None, canceled = false`).
     - Drop on **Today**: restores as open (`done_at = None, canceled = false`), sets `when = .Some(a.today)`, `someday = false`. If original `list` exists and is open, keeps `list`; otherwise moves to loose/Inbox.
     - Drop on **Upcoming / Anytime / Someday**: restores as open; sets `someday = true` for Someday, clears `someday` / future `when` for Anytime (for Upcoming, keeps `when` if future else defaults to tomorrow).
     - Drop on an **open Project**: restores to `list = target_project.id`, clears `heading`; if it was completed/canceled when deleted, **reopens** it.
     - Drop on an **Area (folder)**: restores to that area's loose list; reopens if finished.
     - Drop on **Logbook**: restores into Logbook! Preserves `done_at` and `canceled` if it was already finished; if it was open when deleted, stamps `done_at = .Some(a.minute)` (logged) so it lands cleanly in Logbook.
     - Drop on a **closed folder** in the sidebar: spring-loads open after hover peek (existing `FolderPeek`).
   - **Dragging a trashed Project onto the sidebar:**
     - Drop on an **Area (folder)** or top-level project area: restores the project (with all its headings and to-dos) into that area (or top-level if dropped outside a folder). If the project was completed/canceled when deleted, dragging it to the active sidebar **reopens** the project (keeping its logged to-dos folded); dragging it onto **Logbook** restores it as a logged project.
     - Cannot drop a trashed Project onto Inbox, Today, or inside another Project (cursor shows invalid drop / no highlight).
3. **`Put Back` (Context menu, Trash page/detail button, and `To-Do → Put Back` menu bar item when in Trash):**
   - Essential for keyboard-only users, Full Keyboard Access, and VoiceOver users who cannot drag out of Trash.
   - Works on single or multi-selected trashed items (to-dos and/or projects).
   - **Exact destination & fallback rules:**
     - **Trashed To-Do:**
       - Preserves its exact `done_at` and `canceled` state! (If it was deleted from Logbook, Put Back returns it to Logbook; if open, returns it open.)
       - If its original `t.list` still exists in `Book.lists` **and** (for open to-dos) that project is **not** logged: restore into `t.list`. If `t.heading != 0` and that heading still exists in `t.list`, keep `t.heading`; otherwise clear `t.heading = 0`.
       - If its original `t.list` was deleted (or is now logged while the restored to-do is open): fall back to **`INBOX` (`id = 1`)** and clear `t.heading = 0`.
     - **Trashed Project:**
       - Preserves its `done_at`, `canceled`, headings, and all bundled to-dos.
       - If its original `folder` still exists in `Book.folders`, restore inside that folder; otherwise restore at top level (`folder = 0`).
       - Restores near `list_at` clamped to `Book.lists.len()`.
   - **Undo & feedback:** Restoring via drag-out or `Put Back` is **one atomic undoable step** (pressing `⌘Z` puts the item back into Trash). Plays `.Placed` soft sound; announces via VoiceOver (e.g., `"Put back 1 item"` / `"1 Element zurückgelegt"`).

### 6.6 Empty Trash (`L-52a`)

- **Entry points:**
  1. **Trash page action bar:** Prominent `"Empty Trash…"` (`"Papierkorb leeren\u{00a0}…"`) button at top-right of the Trash page header (or bottom bar), enabled when `!a.book.trash.is_empty()`, disabled/hidden when Trash is empty.
  2. **Menu bar:** `File → Empty Trash…` (DE: `Ablage → Papierkorb leeren\u{00a0}…`), enabled whenever `!a.book.trash.is_empty()` and no modal sheet is open (works from any view, not just while viewing Trash).
  3. **Option-key immediate bypass (Things 3 Mac & Finder parity):** Holding `⌥` while opening the `File` menu transforms `"Empty Trash…"` into `"Empty Trash"` (without ellipsis); choosing it (or `⌥`-clicking the page's `"Empty Trash…"` button) empties Trash **immediately without showing the confirmation sheet**.
- **Destructive Confirmation Sheet (`view/sheets.blood`):**
  - **Title:** `"Empty Trash?"` (DE: `"Papierkorb leeren?"`)
  - **Body:**
    - 1 item: `"1 item in the Trash will be permanently erased. This cannot be undone."`  
      DE: `"1 Element im Papierkorb wird endgültig gelöscht. Das kann nicht widerrufen werden."`
    - N items: `"N items in the Trash will be permanently erased. This cannot be undone."`  
      DE: `"N Elemente im Papierkorb werden endgültig gelöscht. Das kann nicht widerrufen werden."`
  - **Buttons (macOS HIG right-aligned order):**
    1. `"Cancel"` (`"Abbrechen"`) — **initial focus / `Esc`**, non-destructive.
    2. **`"Empty Trash"`** (`"Papierkorb leeren"`) — destructive (`zonu.look.harsh_button`, `colors.alarm()` text), **exact required button title per `L-52a`**.
  - Focus trap: `Tab` / `⇧Tab` cycles strictly between `"Cancel"` and `"Empty Trash"`. Clicking the dim backdrop or pressing `Esc` dismisses without erasing.
- **On confirmation:**
  1. Clear `a.book.trash = []`, clear `a.picked`, `a.open = 0` (if inspecting a trashed item), `a.dirty = true`.
  2. **Irreversible:** Does **NOT** push an undo step. Additionally, prune/invalidate any earlier session undo entries in Chunk 05's stack whose target was only inside the now-emptied Trash (or mark those undo steps non-restorable if needed — cleaner: clearing Trash drops undo entries that moved items into Trash so `⌘Z` cannot resurrect erased Trash items after the user explicitly emptied Trash!).
  3. **Backup note:** Zonu's automatic hourly/daily backups (`backups.blood`, `File → Restore from Backup…`) remain untouched as snapshots of earlier states; emptying Trash does not delete historical backups.
  4. Play `.Removed` soft sound once. VoiceOver announces `"Trash emptied"` / `"Papierkorb geleert"`.

---

## 7. Midnight / Day-Change & Wake Behaviour (`L-48`, `L-36`)

1. **`Daily` Logging Rollover (`prefs.log == 1`):**
   - Triggered automatically whenever:
     - The local calendar day advances while the app is running (`a.today > a.last_log_day`, checked on every `.Tick`), **OR**
     - The app launches or wakes from sleep on a new local day (`a.today`).
   - Exact rule:
     ```text
     let day_start = a.today * 1440  // 00:00 local time today
     if a.book.prefs.log == 1 && a.book.prefs.logged < day_start - 1 {
         if a.book.has_unlogged_before(day_start) {
             a.book.prefs.logged = day_start - 1
             a.dirty = true
         }
     }
     ```
   - **Result:** Every item completed or canceled on **yesterday or any earlier day** (`done_at <= day_start - 1`) moves silently into Logbook at local midnight (00:00) or upon wake/launch. Any item completed at `00:00` or later on the new day (`done_at >= day_start`) remains visible in its list all day!
   - **No undo step** is pushed for automatic midnight rollover (so `⌘Z` the next morning doesn't unexpectedly undo an overnight sweep).
   - **DST transitions:** Because Zonu computes `a.today` from local civil date (`local_minutes / 1440`), both 23-hour spring-forward days and 25-hour fall-back days roll over cleanly at local `00:00`.
2. **Logbook `Today` Section Transition at Midnight:**
   - Because Logbook sections are derived purely from `a.today` (`done_at / 1440 == a.today`), the moment `a.today` advances at midnight:
     - Yesterday's `Today` entries automatically move into their calendar month section (e.g., `December`, or `December 2025` if Jan 1 just arrived).
     - `App.keeps_rows` already returns `false` when `a.picks_day != a.today`, guaranteeing row selection and rendered sections refresh automatically on the next frame.
3. **Sidebar Counts (`L-43`, `L-48`):**
   - Sidebar counts (`App.count`) filter out `t.is_done()` immediately upon ticking or canceling — **never** waiting for midnight or `Log Completed`.

---

## 8. Keyboard Paths, Mouse Paths, Menus, Multi-Selection, Empty States & Accessibility

### 8.1 Keyboard Shortcuts

| Action | Default (Things) | Classic Set | Scope / Guard |
| --- | --- | --- | --- |
| Complete / Reopen (`K-15`, `T-105`, `T-109`) | `⌘K` | `⌘D` | Selected to-do(s), or focused checklist item (`T-35`). Disabled in Trash. |
| Cancel / Reopen (`K-16`, `T-106`, `T-35`) | `⌥⌘K` | `⌥⌘K` | Selected to-do(s), or focused checklist item (`T-35`). Disabled in Trash. |
| Move completed to Logbook (`K-17`, `L-49`) | `⇧⌘Y` | `⇧⌘Y` | Global whenever `has_unlogged()` is true and no modal sheet is open. |
| Go to Logbook | `⌘6` | `⌘6` | Global (Chunk 03). |
| Delete to Trash (`L-09`, `L-51`, `P-31`) | `⌫` or `⌘⌫` | `⌫` or `⌘⌫` | Selected row(s) / project outside text fields. Inside Trash: opens `"Delete Permanently?"` confirmation sheet. |
| Select All in Logbook / Trash (`L-51`) | `⌘A` | `⌘A` | Selects all visible rows (for bulk delete in Logbook or bulk Put Back / delete in Trash). |
| Undo / Redo (`T-127`, `L-49`, `L-52`) | `⌘Z` / `⇧⌘Z` | `⌘Z` / `⇧⌘Z` | Global (Chunk 05 stack); covers Complete, Cancel, Reopen, Log Completed, Delete to Trash, Put Back / Drag out. |

### 8.2 Mouse & Trackpad Paths

- **Checkbox plain click:** Complete (if open) or Reopen (if done or canceled). Disabled in Trash.
- **Checkbox `⌥`-click:** Cancel (if open or done) or Reopen (if already canceled) — applies to both to-do checkboxes (`T-106`) and subtask checkboxes (`T-35`).
- **Right-click / `⌃`-click / `⌃Return` / `⇧F10`:** Opens native context menu (`core/pop.blood`).
- **Drag to Trash:** Dragging to-do(s) or a project onto the `Trash` sidebar row deletes to Trash.
- **Drag out of Trash:** Dragging trashed to-do(s) or a trashed project onto any valid sidebar target restores per §6.5.
- **`⌥`-click `Empty Trash…`:** Bypasses confirmation sheet and empties Trash immediately.

### 8.3 Context Menus (`core/pop.blood` — Chunk 08 Baseline Before Chunk 09)

#### Standard To-Do Context Menu (`a.place != .Trash`)

Order of items in `todo(a)` (Chunk 09 will later insert project-specific actions like *Convert to Project* / *Show in Project* on top of this clean baseline):

1. `Mark as Completed` / `Mark as Incomplete` (`checkmark.square`, key `k` or Classic `d`, `.Act { what: .Done }`)
2. `Mark as Canceled` (`xmark.square`, key `⌥⌘K`, `.Act { what: .Cancel }`) — *omitted only if all targets are already Canceled (since item 1 already offers `Mark as Incomplete`)*
3. *(If any target is unlogged finished)* `Log Completed` (`tray.and.arrow.down`, key `⇧⌘Y`, `.Logbook { act: .LogNow }`)
4. `Star` / `Remove star` (`star` / `star.slash`, `.Act { what: .Star }`)
5. *Separator*
6. Due / When quick items *(kept intact from existing `pop.blood`, evolved by Chunk 06)*
7. *Separator*
8. `Copy Link`, `Move to ▸` *(existing)*, `Move up` / `Move down` *(only when `can_reorder()` and target is open)*
9. *Separator*
10. `Delete to-do` / `Delete N to-dos` (`trash`, key `⌘⌫`, `.Act { what: .Delete }`)

#### Trash Item Context Menu (`a.place is .Trash`)

1. `Put Back` / `Put Back N items` (`arrow.uturn.backward`, `.Trash { act: .PutBack }`)
2. *Separator*
3. `Delete Permanently…` (`trash`, `.Trash { act: .AskErase }`)

### 8.4 Menu Bar Additions (`core/menu.blood`)

- **`File` menu (`Ablage`):**
  - Add separator + `Empty Trash…` (`Papierkorb leeren\u{00a0}…`) above `Restore from Backup…` (enabled when `!book.trash.is_empty()` and `popup is .None`; `⌥` alternate `Empty Trash` skips confirmation).
- **`View` menu (`Darstellung`):**
  - Under Go To list: `Logbook` (`⌘6`), `Logged Projects`, `Trash`.
- **`To-Do` menu (`To-do`):**
  - `Complete` (`⌘K` / Classic `⌘D`; tick mark when all targets are done)
  - `Cancel` (`⌥⌘K`; tick mark when all targets are canceled)
  - `Log Completed` (`⇧⌘Y`; enabled when `has_unlogged()`)
  - *(When `a.place is .Trash` and selection non-empty)* `Put Back` (replaces/enables restoration from menu bar)
  - `Delete` (`⌘⌫`; disabled in text fields as normal, prompts permanent delete when in Trash)

### 8.5 Complete Undo / Redo Table (Integration with Chunk 05)

| Operation | Undoable (`⌘Z`)? | Exact Undo Effect | Exact Redo Effect (`⇧⌘Z`) |
| --- | :---: | --- | --- |
| Complete to-do(s) | Yes | Restores open state (`done_at = None`), removes untouched spawned repeat `next` | Re-completes with original `done_at` (or re-spawns repeat) |
| Cancel to-do(s) | Yes | Restores prior state (`Open` or `Done` with prior `done_at`), removes untouched spawned repeat `next` | Re-cancels |
| Reopen to-do(s) | Yes | Restores prior `done_at`, `canceled`, and `repeat`/`next` link | Reopens again |
| Complete / Cancel / Reopen subtask | Yes | Restores prior `(done, canceled)` pair on that `Step` | Reapplies |
| `Log Completed` (`⇧⌘Y` / `Log Now`) | Yes *(3.15.10)* | Restores `prefs.logged = prev_logged` (items reappear in active lists) | Restores `prefs.logged = new_logged` |
| Delete to-do(s) to Trash | Yes | Pulls items out of `Book.trash` back to exact prior slots in `Book.todos` | Moves back into `Book.trash` |
| Delete project to Trash (`P-31`) | Yes | Pulls `Trashed::Project` out of `Book.trash` back into `lists`, `headings`, `todos`, `order` | Moves project unit back into `Book.trash` |
| Put Back / Drag out of Trash | Yes | Moves restored items back into `Book.trash` with prior `deleted_at` | Restores again |
| Midnight automatic `Daily` rollover | No | Automatic background housekeeping; does not pollute user undo stack | N/A |
| **Empty Trash** (`L-52a`) | **No** | Irreversible; also clears prior delete-to-trash undo entries whose targets were erased | N/A |
| **Delete Permanently** inside Trash | **No** | Irreversible; clears any undo entry referencing those erased items | N/A |

### 8.6 Empty States (English & Swiss German)

| View | English | Swiss German |
| --- | --- | --- |
| **Logbook** (empty) | `"Your completed and canceled items will appear here."` | `"Deine erledigten und abgebrochenen Elemente erscheinen hier."` |
| **Logged Projects** (empty) | `"Completed and canceled projects will appear here."` | `"Abgeschlossene und abgebrochene Projekte erscheinen hier."` |
| **Trash** (empty) | `"Trash is empty."` | `"Der Papierkorb ist leer."` |

### 8.7 Accessibility (VoiceOver & Full Keyboard Access)

- **Checkbox semantics (`T-107`, `T-35`):**
  - Open: label `"Complete <title>"` (or subtask title), value `"Not completed"` / `"Nicht erledigt"`.
  - Done: value `"Completed"` / `"Erledigt"`.
  - Canceled: value `"Canceled"` / `"Abgebrochen"` — VoiceOver MUST distinguish Canceled from Completed!
- **Row announcements:**
  - Logbook rows announce status (`"Completed"` or `"Canceled"`), title, project name (if any), and exact date (e.g., `"Canceled, Call dentist, 31 Dec 2026"`).
  - Trash rows announce item kind (`"Project"` or `"To-do"`), title, and `"in Trash"` / `"im Papierkorb"`.
- **Live announcements (`App.speech` when `a.ax`):**
  - Complete: `"Completed 1 to-do"` / `"Completed N to-dos"`.
  - Cancel: `"Canceled 1 to-do"` / `"Canceled N to-dos"` (DE: `"1 To-do abgebrochen"` / `"N To-dos abgebrochen"`).
  - Reopen: `"Marked as not completed"` / `"Als nicht erledigt markiert"`.
  - Log Completed: `"Logged N items"` / `"N Elemente abgelegt"`.
  - Delete to Trash: `"Moved to Trash"` / `"In den Papierkorb gelegt"`.
  - Put Back: `"Put back N items"` / `"N Elemente zurückgelegt"`.
  - Empty Trash: `"Trash emptied"` / `"Papierkorb geleert"`.
- **Focus management:**
  - Removing rows (via `Log Completed`, `Delete`, `Put Back`, or `Reopen` in Logbook) moves roving focus cleanly to the next surviving row (or previous row if the last was removed) via `zonu.rows.after_change` / `keep_picks` so keyboard users never lose focus to the void.
  - Confirmation sheets trap `Tab` / `⇧Tab`, land initial focus on `"Cancel"` (safe default for destructive actions), and restore focus to the triggering control on dismissal.

---

## 9. Visual & Spatial Inspiration (Words & Measurements Only)

*All visuals are drawn anew in Zonu's own hand (`view/look.blood`, `view/symbols.blood`); zero artwork, icons, or exact brand measurements are copied from Things.*

### 9.1 Checkbox & Row Typography States (`T-107`, `T-35`)

| State | Checkbox Box (16 × 16 pt to-do, 15 × 15 pt subtask; 3.5 pt corner radius) | Title Typography (13 pt Regular) | Row Opacity |
| --- | --- | --- | --- |
| **Open** | Unfilled (`card` / `paper` ground), 1.5 pt border (`c.line`), hover border `c.brand()` | Normal `c.ink()`, **no strikethrough** | `1.0` |
| **Done** | Solid filled muted slate/accent (`checked` token, `c.here()` in High Contrast), crisp white `✓` (`checkmark`, weight semibold, ~10 pt) | Muted secondary color (`c.soft()`), **NO strikethrough** *(change from Zonu 0.3.0!)* | `0.85` (or `1.0` in High Contrast / solid) |
| **Canceled** | Muted filled or outlined slate box (lighter/distinct neutral fill than Done, e.g. `c.faint()` / `c.line()` fill with 1.5 pt border), crisp contrasting `×` (`xmark`, ~9.5 pt) | Muted secondary color (`c.soft()` / `c.faint()`) **WITH 1.0 pt horizontal strikethrough** centered at mid-x-height across the visible title width | `0.80` (or `1.0` in High Contrast / solid) |
| **Trashed (read-only)** | Shows the item's frozen Open / Done / Canceled box at reduced emphasis (no hover border reaction) | `c.soft()`, strikethrough only if `canceled` | `0.82` (`1.0` in High Contrast) |

- **Checkbox hover hint for `⌥`-click:** When the pointer hovers over an open or done checkbox AND the `⌥` (Option) modifier is currently held down, preview a subtle faint `×` inside the box (instant snap, 0 ms) so power users get immediate tactile confirmation that clicking will Cancel instead of Complete.
- **High Contrast (`c.contrast == true`):** Never rely on opacity alone to distinguish Done vs Canceled; the `✓` vs `×` glyph and presence/absence of the 1 pt strikethrough carry full contrast at `opacity = 1.0`.

### 9.2 Logbook & Logged Projects Layout (`L-36`, `L-36c`, `T-110`)

- **Section headers (`Today`, `December`, `November 2025`):** Typographic section headers (11–12 pt Semibold, `c.soft()`, 16 pt top spacing above non-first sections, 6 pt bottom spacing; uses Zonu's existing section-pill style until Chunk 24 replaces pills with typographic headers).
- **Date column on every Logbook row:** Fixed-width leading metadata slot immediately to the right of the checkbox (e.g., `54 pt` for current-year short dates like `Dec 31`, widening smoothly to `78 pt` when a year is shown like `Dec 31, 2025`, tabular numerals, 12 pt Regular, `c.soft()`), followed by an `8 pt` gap and the title.
- **Logged project row (`L-36c`):** Same `36 pt` row height; leading `16 pt` circular project indicator (`✓` or `×`), exact date column, project title (13 pt Medium), and a muted right-aligned count (12 pt Regular, `c.count()`, omitted when `0`).

### 9.3 Trash Header Bar & `Log Now` Control

- **Trash page header bar:** Sits above the virtualized row list (in Chunk 04's header slot): title `"Trash"` with muted subtle caption `"Deleted items stay here until you empty the Trash."` on the left, and a compact `"Empty Trash…"` button (`24 pt` control height, `c.control()` background, `c.alarm()` label text on hover/press or standard secondary button) right-aligned.
- **`Log Now` bar/button:** Appears unobtrusively at the bottom of the active rows (above the floating toolbar clearance `LIST_END = 72 pt`) or right-aligned in the page header: compact pill/button (`24 pt` tall, `12 pt` Medium) reading `"Log Now"` (`"Jetzt ablegen"`) with subtle tray-down symbol.

### 9.4 Motion & Reduce Motion

- **Check-off / Cancel pop:** `POP` spring (`150 ms`, bounce `0.25`) on the `✓` or `×` glyph scale (`0.4 → 1.0`). Under `Reduce Motion`, snaps immediately (`transition: .Snap`).
- **Immediately-mode linger:** `180 ms` hold in `App.lingering`, followed by `110 ms` `QUICK.exit` fade-out as the row leaves the list. Under `Reduce Motion`, `180 ms` hold then snap removal (no fade).
- **Confirmation sheets:** `130 ms` `QUICK.enter` dim backdrop fade-in, `110 ms` `QUICK.exit` fade-out.
- **All view switches** (clicking Logbook, Trash, or Logged Projects): `0 ms` instant switch.

---

## 10. Parked / Apple Developer Account / Sync Flags & Targeted Tests

### 10.1 Parked & Future Platform Flags

- **`L-53` (iOS / iPadOS / VisionOS deletion without Trash — `parked`, Needs `iOS`):**
  - Things 3 mobile apps have no Trash sidebar; deletion is multi-step and final except for Shake / `⌘Z` undo.
  - **Zonu sync note:** When Zonu's sync engine (`sync/`, `docs/sync.md`) ships alongside mobile apps, deletions from a mobile client should propagate into the shared `trash` collection so they remain recoverable in Zonu for Mac's Trash rather than vanishing silently.
- **`L-52b` (Withdrawing already-delivered OS notifications for deleted projects — Chunk 21, `apple-later`):**
  - Chunk 08 guarantees no *future* reminder fires for trashed or finished items (`Book.take_reminders`). Withdrawing notifications *already displayed* in macOS Notification Center requires per-item notification identifiers added in Chunk 21 (`mac/remind.m`), which may require permission renewal across ad hoc builds.
- **Apple Developer Account (`parked`):** Chunk 08 itself needs no Apple Developer Account and runs fully locally under ad hoc signing. Developer ID notarization, App Intents / Shortcuts (`Log Completed` intent), and Widgets remain parked until an Apple Developer Account is available.
- **Sync field numbers (`docs/sync.md`):**
  - Before enabling `sync/flag.blood`, Chunk 02's new fields used by Chunk 08 (`Todo.canceled`, `Step.canceled`, `Book.trash`, `Prefs.log`, `Prefs.logged`) must each receive permanent, never-reused sync field numbers in `sync/observe.blood` and `sync/project.blood`.

### 10.2 Targeted Tests Required (per `AGENTS.md`)

Because Chunk 08 directly touches data loss, Trash, Undo, and backward compatibility with `zonu.json`, write targeted unit tests in `core/` and `store_tests.blood` covering:

1. **0.3.0 Round-Trip & Migration:** Opening a 0.3.0 `zonu.json` with existing completed to-dos sets `prefs.logged` so switching `prefs.log` to `Daily` or `Manually` never resurrects old completed items; saving a non-canceled to-do omits `"canceled"` so `Todo.imprint()` matches 0.3.0 byte-for-byte; saving a canceled to-do writes BOTH `done_at` and `canceled: true`; saving `Book.trash` places it at top level so 0.3.0 ignores it.
2. **Same-Minute Watermark Guard:** Complete A → `Log Completed` → complete B within the same clock minute in `Manually` mode keeps B unlogged while A is logged.
3. **Daily Rollover & Midnight Boundary:** Items with `done_at == today * 1440 - 1` auto-log on rollover; items with `done_at == today * 1440` stay unlogged all day.
4. **Repeating To-Do Cancel & Reopen:** Canceling a repeating to-do spawns the next occurrence with steps reset (`done: false, canceled: false`); reopening the canceled to-do pulls back the untouched next occurrence via `made` imprint; reopening after editing the next occurrence keeps both and clears `repeat` on the reopened item.
5. **Project Delete (`P-31`) & Put Back Fallbacks (`L-52`):** Deleting a project bundles its headings and to-dos into `Book.trash`; `Put Back` restores all of them; `Put Back` on a loose trashed to-do whose original project was deleted falls back cleanly to `INBOX` with `heading = 0`; `Book.mend` never generates a `fresh_id()` colliding with any trashed item or nested trashed to-do/step/file/comment ID.
6. **Undo & Empty Trash Irreversibility:** `⌘Z` undoes `Log Completed` (3.15.10), Delete to Trash, and Put Back; `Empty Trash` permanently clears `Book.trash` and prevents `⌘Z` from resurrecting erased entries.
7. **Logged Project Suppression (`L-36c`):** Once a project is logged, its to-dos disappear from top-level Logbook sections and appear inside the logged project; a logged project with `0` to-dos reports count `0` (badge hidden).

---

## 11. Sources

- Cultured Code, *The Default Lists* (Logbook, Trash, Clearing the Logbook, Empty Trash): <https://culturedcode.com/things/support/articles/4001304/>
- Cultured Code, *Frequently Asked Questions* (Trash on Mac vs iOS, restoring deleted items, `⌘Z` undo): <https://culturedcode.com/things/support/articles/2967034/>
- Cultured Code, *Keyboard Shortcuts for Mac* (`⌘K`, `⌥⌘K`, `⇧⌘Y`, `Delete`): <https://culturedcode.com/things/support/articles/2785159/>
- Cultured Code, *Things for Mac Release Notes* (Logbook grouping, logged project hiding to-dos 3.13.11, undo manual logging 3.15.10, `⌥` Empty Trash, Trash ordering, canceling checklist items 3.25/3.26, logged items disclosure): <https://culturedcode.com/things/support/articles/1100684/>
- Cultured Code Blog, *Things 3.5* (exact completion dates in Logbook): <https://culturedcode.com/things/blog/2018/04/things-3-5/>
- Cultured Code Blog, *The Quick Find Update* (`Logged Projects` special list, `logged-projects`): <https://culturedcode.com/things/blog/2019/12/the-quick-find-update/>
- Cultured Code Blog, *Things for Touch Macs* (3.25, canceling checklist items): <https://culturedcode.com/things/blog/2026/11/things-for-touch-macs/>
- Cultured Code, *AppleScript Guide* (`log completed now`, `empty trash`, Trash list): <https://culturedcode.com/things/support/articles/4562654/>
- Zonu Parity Benchmark & Architecture: [docs/parity/things3.md](../things3.md)
