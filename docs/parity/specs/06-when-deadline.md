# Chunk 06: When and Deadline — Interaction Specification

**Status:** Implementation-ready specification  
**Scope:** Start dates (`When`), `This Evening`, `Someday` state & shortcuts, `Deadline` with countdown & urgent red styling, `When`-coupled Reminders, the `When` and `Deadline` popovers, natural-language typed dates (Title Mode & Popover Mode), midnight/wake rollover, "new in Today" indicator, "Moved out of the Inbox" transient section, Inbox red deadline badge, and all 14 Date keyboard shortcuts.  
**Target files (guidance):** New logic in `core/` (pure data, zero `ui.` imports or screen points) and new popover/calendar views in `view/`; short arms only in `core/app.blood` (`App.update`), plus `core/words.blood` (EN/DE strings), `core/keys.blood` (Chunk 01), `core/menu.blood`, `core/pop.blood`, and `view/symbols.blood`.

---

## 1. Scope, Dependencies & Row Coverage Matrix

### 1.1 Dependencies & Chunk Boundaries

| Neighboring Chunk | Interface / Handoff Boundary |
| --- | --- |
| **Chunk 01** (Keys, Commands, Menu Split) | Supplies the unified key-binding table (`core/keys.blood`), default Things 3 keyset vs. `Classic` keyset, and lifts the 62-item menu-bar cap. Chunk 06 registers `K-31`–`K-44` and releases `⌘E` from `Mail List`. |
| **Chunk 02** (Saved File Schema & Unknown Fields) | Adds `Todo.when`, `Todo.evening`, `Todo.someday`, `Todo.fresh`, `Prefs.seen_day`, `Prefs.week_start`, and the hidden top-level `loose` list (no-project, no-area) for items that leave the Inbox without a project. Preserves unknown fields on save; `version` remains `1`. |
| **Chunk 03** (Built-in Lists & Inbox Exit `L-01, L-02, L-21`) | Defines Inbox membership and `Move → No Project`. Chunk 06 implements the scheduling-triggered Inbox exit, the transient `"Moved out of the Inbox"` section (`L-21a`), and the Inbox red deadline pill (`L-43a`). |
| **Chunk 07** (Upcoming, Anytime, Someday Pages `L-05..L-07, L-24..L-27, L-31, T-48`) | Renders the Upcoming timeline, Anytime grouping, Someday page, manual Today/This Evening order (`today`, `tonight`), flat vs. grouped Today, and folded `"Show x later items"` in projects. Chunk 06 establishes the underlying schedule state predicates (`is_today`, `is_evening`, `is_future`, `is_someday`, `is_anytime`) and Today's `This Evening` section so Chunk 07 consumes them directly. |
| **Chunk 08** (Logbook, Canceled, Trash) | Completed and canceled items are excluded from Today, rollover, and sidebar counts. When/Deadline popovers and shortcuts are disabled or scoped cleanly on trashed items once Chunk 08 lands. |
| **Chunk 09** (Projects & Areas `L-03a, L-10`) | Projects reuse Chunk 06's exact `When` popover, `Deadline` popover, typed-date parser, and countdown formatting on `List` fields. Chunk 06 scopes implementation to `Todo` rows/cards and keeps the popover API target-agnostic. |
| **Chunk 12** (Repeating To-Dos `T-77, K-45`) | Repeats with lead-day deadlines and repeat templates live in Chunk 12. Chunk 06 ensures existing `Todo.repeat` works with `when` (falling back to `due` for unconverted 0.3.0 items) and defines that auto-spawned repeat occurrences arriving on today receive `fresh = true`. |
| **Chunk 13** (In-Place To-Do Card `T-01`) | Replaces the right-hand detail panel with an in-place expanding card. Chunk 06's `When` and `Deadline` popovers anchor to *any* rect/view ID (row hover button, row itself, panel button, in-place card button, or Quick Add bar). |
| **Chunk 15** (Quick Add Expansion) | Reuses Chunk 06's `When` and `Deadline` popovers and `K-31`–`K-44` inside Quick Add. |
| **Chunk 21** (OS Scheduled Notifications `T-71, T-72, T-74, T-78`) | Adds macOS `UNUserNotificationCenter` scheduled triggers, Snooze/Complete actions, click-to-reveal, and stale notification withdrawal. Chunk 06 keeps Zonu's existing in-app reminder firing (`main.blood`) while enforcing `remind` ↔ `when` coupling. |
| **Chunk 24** (Visual Overhaul) | Applies warm neutral grounds and purple accent globally. Chunk 06 defines all new tokens in `view/look.blood` so Chunk 24 flips the palette cleanly in one place. |
| **Chunk 28** (Additional Languages `T-64`) | Extends the parser beyond English and German. Chunk 06 ships full **English + German** parity for every new phrase and UI string. |

### 1.2 Complete 51-Row Coverage Matrix

Every row assigned to Chunk 06 (plus merged aliases `T-42` and `T-68`) is accounted for below:

| Row ID | Feature | Priority | Covered In Section(s) |
| --- | --- | --- | --- |
| **L-03** | Today (filter across whole app: start date, deadline, repeat) | P0 | §3.1, §3.2, §4 |
| **L-04** | This Evening (bottom section of Today with moon) | P0 | §3.1, §3.3, §4.2, §8 |
| **L-21a** | "Moved out of the Inbox" transient section | P2 | §3.5, §7.4 |
| **L-22** | Unfinished items stay in Today without turning red | P0 | §3.2, §4.2 |
| **L-23** | Evening lasts one day (reverts to normal Today next day) | P1 | §3.1, §4.2 |
| **L-41** | Yellow dot "new in Today" on automatic arrivals | P1 | §3.1, §4.2, §4.3, §8 |
| **L-42** | Removing the dot (`⌘T`, multi-select, reminder, date change) | P1 | §4.3, §7.2 |
| **L-43a** | Red count for deadlines (Inbox & urgent deadline counts) | P1 | §3.6, §4.2, §8 |
| **T-06** *(also T-42)* | When and Deadline as two independent dates | P0 | §2.1, §3.1 |
| **T-07** | Deadline (optional last day, flag, countdown, brings into Today) | P0 | §3.1, §3.6 |
| **T-08** *(also T-68)* | Reminder (time tied to When; not on Anytime/Someday/Deadline) | P0 | §3.1, §3.4, §5.2 |
| **T-43** | When: Today (`⌘T`, Today mark in Anytime, fresh dot on arrivals) | P0 | §2.3, §3.3, §4.3 |
| **T-44** | When: This Evening (`⌘E`, moon section at bottom of Today) | P0 | §3.3, §4.2, §8 |
| **T-45** | When: a later day (out of Anytime, awaits in Upcoming, arrives in Today) | P0 | §3.2, §3.3, §4.2 |
| **T-46** | When: Someday (`⌘O`, dashed outline, out of Anytime/Upcoming) | P0 | §3.1, §3.3, §8 |
| **T-47** | When: Clear (`⌘R`, Clear, `×` on hover; asks before losing reminder) | P0 | §3.3, §3.4, §5.2 |
| **T-49** | Days left and red flag (countdown; red on last day & overdue) | P1 | §3.6, §4.2, §8 |
| **T-51** | Ways to open the When popover (`⌘S`, card button, row hover button) | P0 | §5.1 |
| **T-52** | When popover (Today, This Evening, Someday, scrolling calendar + jump-to-today, typed field + `No Results`, Add Reminder, Clear) | P0 | §5.2, §5.4 |
| **T-53** | When popover by keyboard (type date, arrow keys, Return, Escape, Tab) | P0 | §5.3 |
| **T-54** | Deadline popover (`⇧⌘D` or flag, Today preselected, calendar, typed date, Clear, no reminder) | P0 | §5.5 |
| **T-57** | Date and reminder in one go (add reminder first or type both) | P1 | §5.2, §5.3, §6.2 |
| **T-58** | Word prefixes (`tod…`, `tom…`, `sat…`, `au…`, `in fou…`) | P1 | §6.2 |
| **T-59a** | Typed `this evening` (and `tonight`, `heute abend`) | P0 | §6.1, §6.2 |
| **T-59b** | Typed `someday` (and `irgendwann`) | P1 | §6.1, §6.2 |
| **T-59c** | Typed weekdays (`Monday`, `tues`, `Sat`) | P1 | §6.1, §6.2 |
| **T-59d** | Typed `next week` (follows macOS first weekday) | P2 | §6.1, §6.2 |
| **T-60a** | Typed short distances (`17d`, `3w`, `2mo`, `1y`) | P1 | §6.1, §6.2 |
| **T-60b** | Typed offsets from a day (`17d from jul9`, `jul9 + 17d`) | P2 | §6.1, §6.2 |
| **T-61** | Typed numeric day/month (`10-3`, `10/3`, Mac region order) | P1 | §6.1, §6.2 |
| **T-62** | Typed `wed jul…` (multi-suggestion list of all Wednesdays in July) | P2 | §5.2, §6.2 |
| **T-62a** | Typed `3rd wed jul`, `3rd wed jul 2026` | P2 | §6.1, §6.2 |
| **T-62b** | Typed `last fri jul` | P2 | §6.1, §6.2 |
| **T-63a** | Typed `2p` (single-letter meridiem) | P2 | §6.1, §6.2 |
| **T-63b** | Typed `10-3 9` (date + bare hour without preposition) | P2 | §6.1, §6.2 |
| **T-63c** | Morning or afternoon (smart 12-hour choice + dual AM/PM offers) | P2 | §5.2, §6.2 |
| **T-65** | Where typed dates work (When & Deadline popovers, new & existing to-dos, plus titles) | P0 | §2.4, §5.2, §5.5, §6 |
| **K-31** | `⌘S` Show When | P0 | §5.1, §7.1 |
| **K-32** | `⌘T` Start Today | P0 | §3.3, §4.3, §7.1 |
| **K-33** | `⌘E` Start This Evening | P0 | §2.2, §3.3, §7.1 |
| **K-34** | `⌘R` Start Anytime (Clear When) | P0 | §3.3, §3.4, §7.1 |
| **K-35** | `⌘O` Start Someday | P0 | §3.3, §3.4, §7.1 |
| **K-36** | `⌃]` Start date +1 day | P1 | §3.7, §7.1 |
| **K-37** | `⌃[` Start date -1 day (with only a deadline, counts back from it) | P1 | §3.7, §7.1 |
| **K-38** | `⌃⇧]` Start date +1 week | P2 | §3.7, §7.1 |
| **K-39** | `⌃⇧[` Start date -1 week | P2 | §3.7, §7.1 |
| **K-40** | `⇧⌘D` Add / Edit Deadline | P0 | §5.5, §7.1 |
| **K-41** | `⌃.` Deadline +1 day | P2 | §3.7, §7.1 |
| **K-42** | `⌃,` Deadline -1 day | P2 | §3.7, §7.1 |
| **K-43** | `⌃⇧.` Deadline +1 week | P2 | §3.7, §7.1 |
| **K-44** | `⌃⇧,` Deadline -1 week | P2 | §3.7, §7.1 |

---

## 2. Zonu Decisions & Intentional Divergences

### 2.1 Decision 1: `due` Stays Deadline; `when` Holds Start Date + Edit Menu Converter

- In `zonu.json`, `due` **never changes its meaning**: it remains the **Deadline** (`Option<i64>`, days since 1970). Existing 0.3.0 files open cleanly with every saved `due` treated as a Deadline, still surfacing in Today when `due <= today`.
- New saved fields (all optional / omitted when default to preserve backward compatibility and `Todo.imprint()`):
  - `when: Option<i64>` (default `None`) — start day in local days since 1970.
  - `evening: bool` (default `false`) — scheduled for `This Evening`.
  - `someday: bool` (default `false`) — parked in `Someday`.
  - `fresh: bool` (default `false`) — arrived automatically in Today and not yet acknowledged.
  - `prefs.seen_day: i64` (default `0`) — last local calendar day processed by rollover.
  - `prefs.week_start: Option<u8>` (default `None` = follow macOS locale; `0 = Mon .. 6 = Sun`).
- **Legacy 0.3.0 Reminder Compatibility:** A 0.3.0 file may contain `remind: Some(m)` with `when: None` (previously attached to `due` or standalone). On load, Zonu **must not drop** that reminder: it still fires at `m`, displays in the open card with its day & time, and if the user later sets `When` or uses `Convert Deadlines to Start Dates`, it re-anchors cleanly onto the new `when` day.
- **Edit Menu Migration Command — `Convert Deadlines to Start Dates`** (`Bearbeiten → Fristen in Startdaten umwandeln`):
  - **Location:** `Edit` menu, below Paste / Find separator. No default keyboard shortcut.
  - **Enable rule:** Enabled iff `a.popup is .None` and at least one to-do in `App.targets()` has `t.due is .Some(_)`.
  - **Semantics (per targeted to-do `t`):**
    1. If `t.due is .None`: skip (unchanged).
    2. If `t.due is .Some(d)`:
       - Set `t.when = .Some(d)`, `t.due = .None`, `t.someday = false`, `t.evening = false`, `t.fresh = false`.
       - **Inbox exit:** If `t.list == INBOX`, move `t.list` to the hidden top-level `loose` list (and append to `inbox_moved` if currently viewing Inbox, per §3.5).
       - **Reminder preservation:** If `t.remind is .Some(m)`, preserve the time of day (`m % 1440`) on day `d`: `new_m = d * 1440 + m % 1440`. Set `t.remind = .Some(new_m)` and `t.reminded = (new_m <= a.minute)` (so a past time does not fire an immediate burst of stale alerts).
       - **Repeat preservation:** Keep `t.repeat` intact (anchoring on `t.when`).
       - Note: If `t.when` was already set to a different day alongside `t.due`, `t.due` takes precedence and overwrites `t.when` (the user explicitly requested converting the deadline into the start date).
  - **Undo:** The entire batch is **one atomic undo step** (`⌘Z` restores every modified to-do's `due`, `when`, `evening`, `someday`, `fresh`, `remind`, `reminded`, and `list`).
  - **Feedback:** Quiet toast + VoiceOver announcement: `"Converted 1 deadline to a start date"` / `"Converted N deadlines to start dates"` (DE: `"1 Frist in ein Startdatum umgewandelt"` / `"N Fristen in Startdaten umgewandelt"`).

### 2.2 Decision 2: Keyboard Shortcuts & `⌘E` Collision

- Things 3 date shortcuts (`⌘S, ⌘T, ⌘E, ⌘R, ⌘O, ⇧⌘D, ⌃], ⌃[, ⌃⇧], ⌃⇧[, ⌃., ⌃,, ⌃⇧., ⌃⇧,`) are the **default keyset**.
- `⌘E` moves from `File → Mail List` (`view/window.blood:59`, `core/menu.blood:58`, `core/pop.blood:141`) to `To-Do → Start This Evening` (`K-33`). `Mail List` stays in the File menu and toolbar More menu without a default shortcut.
- Under the `Classic` keyset in `Settings → Shortcuts` (Chunk 01), `⌘E` remains `Mail List`; `Start This Evening` remains reachable via the `When` popover, `To-Do` menu, context menu, or a custom user binding.

### 2.3 Decision 5: Distinct Today Mark in Anytime (Star Stays Importance)

- Zonu keeps the **Star** (`t.starred`) and the **Starred** list for user-marked importance.
- Consequently, where Things 3 draws a yellow star in front of Today items inside Anytime (`T-43`, `L-25`), Zonu **must not reuse its importance star**. Instead, Zonu draws a distinct, custom-painted **Today mark** (e.g., a small warm-amber sun/horizon glyph in `view/symbols.blood`, matching the Today sidebar symbol) on the leading side of rows that are in Today when viewed outside Today (Anytime / Projects). This Evening items viewed outside Today show the small **Evening crescent** glyph.

### 2.4 Decision 7: Title-Mode vs. Popover-Mode Natural Language Parsing

- Unlike Things 3 (which only parses dates inside the `When` and `Deadline` popovers), Zonu **keeps parsing dates, times, and repeats in titles while typing** (add bar, Quick Add title, pasted lines) in **both English and German** AND powers both popovers from the same `core/quick.blood` engine.
- **Crucial separation:**
  - **Title Mode** (`zonu.quick.parse`) parses mixed prose + schedule phrases and **stays conservative** so ordinary English/German prose words (`sat`, `au`, `tom`, `2p`, `in fou`) are never falsely stripped from a title.
  - **Popover Mode** (`zonu.quick.suggest`) parses an isolated date-picker input and is **aggressive, prefix-matching, and multi-candidate** (returning a ranked list of `Suggestion` values).
- **Title Mode target field change (Decision 1):** Plain dates typed in a title (`"Call Mum tomorrow"`, `"Dentist Fri 14:00"`) now populate **`when`** (Start Date), NOT `due` (Deadline), so casual planning never creates red deadline alarms. Typing `"this evening"` / `"tonight"` / `"heute abend"` populates `when = today, evening = true` (without a spurious 19:00 reminder unless a clock time is explicitly typed). Typing `"someday"` / `"irgendwann"` populates `someday = true`. Explicit `"deadline <date>"` / `"frist <date>"` (when preceded by title text) may populate `due`.

### 2.5 Decisions 8 & 10: Visual Direction, Naming, Motion & Localization

- Warm neutral grounds with Zonu's purple accent for interactive affordances, selected calendar days, and understood typed-date tokens; macOS system accent preserved for native controls (sheets, alerts, switches).
- **Red is reserved strictly for Deadlines due today or overdue** (`due <= today`). Never use red for past start dates (`when < today`).
- Zero copied Things artwork, icons, sounds, layouts, or coined brand names. Every symbol is drawn in `view/symbols.blood`.
- Every animation is `≤ 200 ms` (`zonu.look.QUICK`: 130 ms enter / 110 ms exit); instant when Reduce Motion is enabled.
- All UI copy is localized in **English and German** in `core/words.blood`.

---

## 3. Exact State Model & State Transitions

### 3.1 Data Model & Invariants

```text
Todo schedule fields:
  list:     u64           // INBOX, a user project, an area's hidden loose list, or top-level loose list
  when:     Option<i64>   // Local calendar day (days since 1970); None if unscheduled or Someday
  evening:  bool          // True only for This Evening (valid only while when == Some(today))
  someday:  bool          // True iff parked in Someday
  due:      Option<i64>   // Independent Deadline (local calendar day); orthogonal to when/someday
  remind:   Option<i64>   // Local minutes since 1970; coupled to `when`
  reminded: bool          // True once fired (or suppressed because set in the past)
  fresh:    bool          // True iff arrived automatically in Today and not yet acknowledged
```

**Canonical Invariants (enforced on every mutation in `core/`):**

1. **Mutual exclusion of Someday:** `t.someday == true` $\implies$ `t.when == None && t.evening == false && t.remind == None && t.fresh == false`.
2. **Evening requires Today:** `t.evening == true` $\implies$ `t.when == Some(today) && t.someday == false`. (At rollover when `when < today`, `evening` clears to `false`.)
3. **Reminder couples to Start Date:** For every newly mutated to-do, `t.remind == Some(m)` $\implies$ `t.when == Some(m / 1440) && t.someday == false`. *(Exception: read-only tolerance for legacy 0.3.0 files until first date edit, §2.1.)*
4. **Fresh requires Today membership:** `t.fresh == true` $\implies$ `!t.is_done() && !t.canceled && is_in_today(t, today)`.
5. **Inbox exclusion:** `t.list == INBOX` $\implies$ `t.when == None && t.someday == false && t.evening == false`. *(A Deadline `t.due` IS allowed while `t.list == INBOX`.)*

### 3.2 View Membership Predicates (Derived State)

For any open (`!t.is_done() && !t.canceled`) to-do `t` on local day `today`:

| Derived Classification | Exact Predicate | Appears In |
| --- | --- | --- |
| **In Inbox** | `t.list == INBOX && t.when == None && !t.someday` | Inbox *(plus Today if `due <= today`)* |
| **In Today (Main)** | `!is_this_evening(t, today)` AND (`(t.when == Some(d) && d <= today && !t.someday)` OR `(t.due == Some(dd) && dd <= today)`) | Today (upper section) + Anytime (if `list != INBOX` and `!someday`) + its Project |
| **In Today (This Evening)** | `t.when == Some(today) && t.evening && !t.someday` | Today (`This Evening` bottom section) + Anytime (with evening mark) + its Project |
| **Scheduled (Future)** | `t.when == Some(d) && d > today && !t.someday` | Upcoming (Chunk 07) + Project's folded "Later items" (Chunk 07); **excluded from Anytime** *(still surfaces in Today if `t.due <= today` so a hard deadline is never silently missed!)* |
| **Someday** | `t.someday == true` | Someday (Chunk 07) + Project's folded "Later items" (Chunk 07); **excluded from Anytime & Upcoming** *(surfaces in Today if `t.due <= today`)* |
| **Anytime (Unscheduled)** | `t.list != INBOX && t.when == None && !t.someday` | Anytime + its Project *(plus Upcoming on `due` day if `due > today`)* |

> **Design note on Deadline vs. Future Start Date / Someday:** If a user sets `due = Friday` and `when = next Monday` (or `Someday`), Chunk 06 **allows** saving the combination without blocking the user, and when Friday arrives (`due <= today`), the `is_in_today` predicate still brings the to-do into Today with its red deadline flag so a hard deadline can never lapse silently. (Acting on it with `⌘T` sets `when = today` and clears `someday`/`fresh`.)

### 3.3 Full State Transition Table (Direct Scheduling Commands)

All transitions below apply per targeted to-do `t` (where `LOOSE` is the hidden top-level no-project list; `exit_inbox(t)` moves `t.list` from `INBOX` to `LOOSE` and records `t.id` in `inbox_moved` if the user is viewing Inbox):

| Action | Starting State | Resulting `when` | `evening` | `someday` | `due` | `remind` | `fresh` | Inbox Exit? |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **`⌘T` / Today** | Inbox (no date) | `Some(today)` | `false` | `false` | unchanged | unchanged | `false` | **Yes** → `LOOSE` |
| **`⌘T` / Today** | Anytime / Future / Someday | `Some(today)` | `false` | `false` | unchanged | move to `today` (same time; `reminded = new_m <= now`) | `false` | — |
| **`⌘T` / Today** | Today (with `fresh == true`) | `Some(today)` | `false` | `false` | unchanged | unchanged | **`false`** (clears dot!) | — |
| **`⌘T` / Today** | Today (`evening == true`) | `Some(today)` | **`false`** (moves up to main Today) | `false` | unchanged | unchanged | `false` | — |
| **`⌘E` / This Evening** | Any (Inbox, Anytime, Today, Future, Someday) | `Some(today)` | **`true`** | `false` | unchanged | move to `today` (same time; `reminded = new_m <= now`) | `false` | **Yes** (if in Inbox) |
| **Pick Future Day `D > today`** | Any | `Some(D)` | `false` | `false` | unchanged | move to `D` (same time; `reminded = false`) | `false` | **Yes** (if in Inbox) |
| **`⌘O` / Someday** | Any **without** reminder | `None` | `false` | **`true`** | unchanged | `None` | `false` | **Yes** (if in Inbox) |
| **`⌘O` / Someday** | Any **with** reminder | **Ask confirmation alert (§3.4)** → if confirmed: `None` | `false` | `true` | unchanged | `None` | `false` | **Yes** (if in Inbox) |
| **`⌘R` / Clear When** | Inbox (already `when == None`) | `None` (no-op) | `false` | `false` | unchanged | `None` | `false` | No (stays Inbox) |
| **`⌘R` / Clear When** | Today / Evening / Future / Someday **without** reminder | `None` (→ Anytime) | `false` | `false` | unchanged | `None` | `false` | — (never returns to Inbox) |
| **`⌘R` / Clear When** | Today / Evening / Future **with** reminder | **Ask confirmation alert (§3.4)** → if confirmed: `None` | `false` | `false` | unchanged | `None` | `false` | — |
| **Set Deadline `D`** | Any (incl. Inbox) | unchanged | unchanged | unchanged | `Some(D)` | unchanged | unchanged *(user action does not set `fresh`)* | **No** (stays in Inbox!) |
| **Clear Deadline** | Any | unchanged | unchanged | unchanged | `None` | unchanged | unchanged *(if no longer in Today, `fresh = false`)* | No |
| **Add / Edit Reminder `t_min`** | `when == Some(d)` | unchanged (`Some(d)`) | unchanged | `false` | unchanged | `Some(d * 1440 + t_min)` (`reminded = new_m <= now`) | **`false`** (clears dot!) | — |
| **Add Reminder `t_min`** | `when == None` or `someday == true` | `Some(target_day)` (`today` if `t_min > now_time` or day explicitly picked; `today + 1` if bare past time typed) | `false` | `false` | unchanged | `Some(target_day * 1440 + t_min)` | `false` | **Yes** (if in Inbox) |
| **Remove Reminder only (`×`)** | `when == Some(d), remind == Some(_)` | unchanged (`Some(d)`) | unchanged | unchanged | unchanged | `None`, `reminded = false` | unchanged | No |

### 3.4 Reminder-Loss Confirmation Alert (`T-08`, `T-47`)

Whenever an action would clear `when` (`⌘R`, `Clear` button in `When` popover, `×` clear button on the `When` token) OR move to `Someday` (`⌘O`, `Someday` row in `When` popover, typing `someday` in `When` popover), inspect all targeted to-dos:

- **Zero targets have `remind.is_some()`:** Execute immediately with **no alert**.
- **One or more (`K >= 1`) targets have `remind.is_some()`:** Present a native macOS sheet alert before mutating:
  - **Single target (`K == 1`, Clear / Anytime):**
    - Title: `"Remove reminder?"` / `"Erinnerung entfernen?"`
    - Body: `"Clearing the start date will remove the reminder set for {day}, {time}."` / `"Durch das Entfernen des Startdatums wird die Erinnerung für {day}, {time} gelöscht."`
  - **Single target (`K == 1`, Someday):**
    - Title: `"Remove reminder?"` / `"Erinnerung entfernen?"`
    - Body: `"Moving this to-do to Someday will remove the reminder set for {day}, {time}."` / `"Durch das Verschieben nach Irgendwann wird die Erinnerung für {day}, {time} gelöscht."`
  - **Multiple targets (`K > 1`):**
    - Title: `"Remove reminders?"` / `"Erinnerungen entfernen?"`
    - Body (Clear): `"Clearing the start date will remove reminders from {K} to-dos."` / `"Durch das Entfernen des Startdatums werden Erinnerungen von {K} Aufgaben gelöscht."`
    - Body (Someday): `"Moving these to-dos to Someday will remove reminders from {K} to-dos."` / `"Durch das Verschieben nach Irgendwann werden Erinnerungen von {K} Aufgaben gelöscht."`
  - **Buttons:** Primary/confirm button `"Remove"` / `"Entfernen"` (`Return`), secondary button `"Cancel"` / `"Abbrechen"` (`Escape`).
  - **Cancel behavior:** Zero mutations, no undo entry pushed. If triggered from an open `When` popover, return focus to the popover; if triggered from keyboard (`⌘R` / `⌘O`), restore focus to the selected row(s).
  - **Confirm behavior:** Commit the change (clearing `when`/`evening`/`fresh`/`remind` or setting `someday = true`) for all targeted to-dos as **one single atomic undo step** (`⌘Z` restores both start dates and reminders).

### 3.5 Inbox Exit & "Moved out of the Inbox" Transient Section (`L-21a`)

- **Trigger:** While the active view is `Inbox` (`a.place == .List { id: INBOX }` and `a.query.is_empty()`), any action that moves one or more open to-dos out of the Inbox — specifically:
  - Assigning `Today` (`⌘T`), `This Evening` (`⌘E`), a future `When` date, or `Someday` (`⌘O`), OR
  - Moving to a project, area, or `No Project` (Chunk 03 `L-21`)
  — appends their IDs (deduplicated) to ephemeral `App.inbox_moved: Vec<u64>` (never saved to `zonu.json`).
- **Non-triggers:** Setting or editing a **Deadline** (`⇧⌘D`, `⌃.`, `⌃,`) leaves the to-do in the Inbox (does **not** exit Inbox, does **not** enter `inbox_moved`). Editing title, notes, subtasks, star, or tags does not exit Inbox.
- **Rendering:**
  - Hidden completely when `inbox_moved` is empty (no empty section header).
  - Appears at the bottom of the Inbox page under a quiet typographic section heading: `"Moved out of the Inbox"` / `"Aus dem Eingang verschoben"`.
  - Rows inside `inbox_moved` display their newly assigned schedule mark / date / destination project badge and remain **fully interactive**: clickable, selectable, keyboard-navigable (`↑`/`↓`), openable, editable (title, notes, tags, When, Deadline, project), completable, and deletable.
  - Items in `inbox_moved` are **excluded** from the Inbox sidebar count badge (they have already left the Inbox in `Book`).
- **Lifetime & Clearing:**
  - `inbox_moved` clears immediately when the user switches to any other sidebar place, enters a search query, or quits the app.
  - Completing or deleting a row inside `inbox_moved` removes it from `inbox_moved` (after any 180 ms completion linger).
  - **Undo (`⌘Z`):** Undoing the move/schedule that sent item `X` out of the Inbox restores `X.list = INBOX` (and original `when`/`someday`/`remind`), removes `X` from `inbox_moved`, and returns `X` to its original spot in the upper Inbox list.
  - Explicitly moving/dragging an item in `inbox_moved` back into the Inbox removes it from `inbox_moved` and puts it back in the main Inbox list.

### 3.6 Deadline Display, Countdown & Red Sidebar Count (`T-07`, `T-49`, `L-43a`)

- **Closed-row countdown (`T-49`):** Rendered on the trailing side of a closed row with Zonu's custom pennant flag glyph + short countdown text:
  - `due > today`: neutral muted ink (`c.soft()`), flag in `c.soft()`.
    - `diff == 1`: `"1 day left"` / `"Noch 1 Tag"`
    - `diff > 1`: `"{diff} days left"` / `"Noch {diff} Tage"`
  - `due == today`: **red** flag (`c.red()`) + **red** text (`c.alarm()`).
    - Text: `"Today"` / `"Heute"`
  - `due < today`: **red** flag (`c.red()`) + **red** text (`c.alarm()`).
    - `overdue == 1`: `"1 day ago"` / `"Vor 1 Tag"`
    - `overdue > 1`: `"{overdue} days ago"` / `"Vor {overdue} Tagen"`
  - Completed/canceled rows show the deadline date/flag muted (`c.faint()`, never red).
- **Open-card display:** Shows both the exact calendar date and the relative countdown (e.g., `"Fri, 15 May · 5 days left"` or `"Today"` in red), plus a hover/trailing `×` button to clear the deadline directly.
- **Red sidebar badge (`L-43a`):**
  - Define `Todo.is_deadline_urgent(today) -> bool`: `!t.is_done() && !t.canceled && t.due is .Some(d) && d <= today`.
  - **Inbox sidebar row:** Shows total open Inbox count in neutral grey AND, whenever `urgent > 0` (open Inbox items with `due <= today`), shows the red deadline pill beside it. *(Items in Inbox with a future deadline `due > today` do NOT trigger the red pill; they display their neutral countdown on the row.)*
  - **Today & Project sidebar rows:** Red pill counts `is_deadline_urgent(today)` (fixing 0.3.0's `d < today` check so deadlines due *today* are also counted as urgent red, while rolled-over `when < today` items without a deadline are **never** counted red).

### 3.7 Date-Shifting Keyboard Shortcuts (`K-36`–`K-39`, `K-41`–`K-44`)

All 8 shortcuts operate on `App.targets()` (single selected row, multi-selection, or open card; disabled while a text field has first responder or when `App.targets()` is empty, except when inside a non-text control of an open card). Each press is **one atomic undo step**.

#### Start-Date Shifts (`⌃]` +1d, `⌃[` -1d, `⌃⇧]` +1w, `⌃⇧[` -1w)

For each targeted to-do `t` with shift `delta ∈ {+1, -1, +7, -7}`:

| Current Schedule of `t` | Forward (`+1` / `+7`) | Backward (`-1` / `-7`) |
| --- | --- | --- |
| `when == Some(d)` (`d <= today`, Today or This Evening) | `new_when = today + delta` *(rolls forward from `today`, NOT from stale `d`!)*; `evening = false`; `fresh = false`; move `remind` to `new_when` (`reminded = false`). | **No-op** *(start dates never move into the past; Today and This Evening items remain untouched so accidental `⌃[` cannot alter them).* |
| `when == Some(d)` (`d > today`, Future) | `new_when = d + delta`; `fresh = false`; move `remind` to `new_when`. | `new_when = max(d + delta, today)` *(clamps at `today`, never `< today`)*; `evening = false`; `fresh = false`; move `remind` to `new_when` (`reminded = new_m <= now`). |
| `when == None` & `due == Some(dd)` **(Deadline only, incl. Inbox/Anytime/Someday)** | `new_when = today + delta`; `someday = false`; `evening = false`; `fresh = false`; `exit_inbox(t)`. | **Counts back from Deadline (`K-37`):** `new_when = max(dd + delta, today)` *(e.g. `⌃[` on a Friday deadline sets start date to Thursday; `⌃⇧[` sets to previous Friday, clamped at `today`)*; `someday = false`; `evening = false`; `fresh = false`; `exit_inbox(t)`. |
| `when == None` & `due == None` (Unscheduled Inbox / Anytime / Someday) | `new_when = today + delta`; `someday = false`; `evening = false`; `fresh = false`; `exit_inbox(t)`. | **No-op** *(no date or deadline to count back from)*. |

#### Deadline Shifts (`⌃.` +1d, `⌃,` -1d, `⌃⇧.` +1w, `⌃⇧,` -1w)

For each targeted to-do `t` with shift `delta ∈ {+1, -1, +7, -7}`:

| Current Deadline of `t` | Forward (`+1` / `+7`) | Backward (`-1` / `-7`) |
| --- | --- | --- |
| `due == Some(dd)` | `new_due = dd + delta`. *(Note: an overdue deadline at `today - 1` shifted `+1` becomes `today`.)* | If `dd > today`: `new_due = max(dd + delta, today)` *(clamps at `today` so shifting backward never accidentally creates an already-overdue deadline)*. If `dd <= today`: **No-op**. |
| `due == None` | `base = max(t.when ?? today, today)`; `new_due = base + delta`. *(Does NOT alter `when`, `someday`, `remind`, or Inbox membership.)* | **No-op** *(no existing deadline to shift earlier)*. |

> **Verification note:** In Things 3, `⌃[` counting backward from a deadline when no start date is set is documented in Cultured Code's Mac release notes (`K-37`). Clamping backward shifts at `today` and treating backward shifts on completely undated items as no-ops are explicit Zonu invariants to prevent accidental past-date creation.

---

## 4. Midnight / Day-Change & Wake-from-Sleep Behaviour

### 4.1 Rollover Trigger & Idempotence

- `main.blood` already ticks every 10 seconds (`.Tick`) and samples `zonu.host.clock()` on every turn.
- Add pure core function `Book.rollover(mut b, new_today: i64) -> bool` called on app launch (immediately after loading `zonu.json`) and whenever `a.today != b.prefs.seen_day`:
  - **First run / upgrade from 0.3.0 (`seen_day == 0`):** Set `b.prefs.seen_day = new_today`, return `false`. Do **not** stamp `fresh = true` on pre-existing items.
  - **Same day (`new_today == seen_day`):** Return `false` (no-op).
  - **Backward clock jump (`new_today < seen_day`, e.g. westward timezone travel or manual clock rewind):** Do **not** overwrite `seen_day`, do **not** strip `evening` or `fresh`, do **not** mutate user dates. Live view predicates (`Place.includes`, countdowns, sidebar counts) evaluate dynamically against the current `a.today`. Return `false`.
  - **Forward day rollover (`new_today > seen_day`, normal midnight or waking after N days asleep):** Execute §4.2, set `b.prefs.seen_day = new_today`, mark `a.dirty = true`, recompute Dock badge and sidebar counts, and re-render.

### 4.2 Forward Rollover Rules (`new_today > seen_day`)

For every open (`!t.is_done() && !t.canceled`) to-do `t`:

1. **This Evening expires (`L-23`):** If `t.evening && t.when is .Some(d) && d < new_today`, set `t.evening = false`. *(The item remains in regular Today without turning red and without becoming `fresh`, since it was already in Today yesterday.)*
2. **Unfinished Today items roll over calmly (`L-22`):** If `t.when is .Some(d) && d <= seen_day`, keep `t.when` as-is (still satisfies `d <= new_today`, so it stays in Today, **never red** unless `t.due <= new_today`). Preserve its existing `t.fresh` flag (do not re-add `fresh` if already cleared; do not clear `fresh` if still unacknowledged).
3. **Future-start arrivals (`L-41`, `T-45`):** If `!t.someday && t.when is .Some(d) && d > seen_day && d <= new_today`, set `t.fresh = true`. *(Multi-day sleep: a task scheduled for Tuesday when the Mac slept Monday–Thursday still arrives on Thursday with `fresh = true`.)*
4. **Deadline arrivals (`L-41`, `T-07`):** If `t.due is .Some(dd) && dd > seen_day && dd <= new_today` AND `t` was not already in Today on `seen_day` (`!(t.when is .Some(d) && d <= seen_day && !t.someday)`), set `t.fresh = true`.
5. **Repeat arrivals (`L-41`):** Any repeating occurrence generated for `d ∈ (seen_day, new_today]` (Chunk 12) gets `t.fresh = true`.
6. **Live-rendered consequences:** All Deadline countdowns (`T-49`) update automatically (`"1 day left"` $\to$ `"Today"` in red $\to$ `"1 day ago"` in red); Inbox and Today red deadline counts (`L-43a`) recompute automatically.

### 4.3 The "New in Today" Indicator (`L-41`, `L-42`)

- **Visibility:** Shown **only** inside the `Today` view (as a small warm-amber dot preceding the title or checkbox area, §8). Never shown in Anytime, Inbox, Projects, or Search.
- **Actions that CLEAR `fresh = false` (`L-42`):**
  1. Explicitly choosing **Today** again (`⌘T`, `When` popover → `Today`, menu `To-Do → Start Today`) — works on a single to-do **or a multi-selection** (even when all selected items already have `when <= today`!).
  2. Setting or modifying a **Reminder** on the to-do.
  3. Changing `When` to **This Evening** (`⌘E`), **another date** (popover, typed date, or `⌃]`/`⌃[`/`⌃⇧]`/`⌃⇧[`), **Someday** (`⌘O`), or **Clear / Anytime** (`⌘R`).
  4. Dragging/reordering the to-do within Today (once manual Today ordering ships in Chunk 07).
  5. Completing (`⌘K`), canceling (`⌥⌘K`), or deleting (`⌘⌫`).
- **Actions that do NOT clear `fresh`:**
  - Opening or viewing the Today list.
  - Selecting/highlighting the row via mouse click or `↑`/`↓`.
  - Opening and closing the to-do card without changing schedule/reminder.
  - Switching away from Today and back.

---

## 5. When Popover & Deadline Popover Interaction Specs

### 5.1 Entry Points (`T-51`, `T-54`, `K-31`, `K-40`)

| Entry Point | Opens | Anchor | Targets |
| --- | --- | --- | --- |
| `⌘S` (`K-31`) | `When` popover | Focused/primary selected row (or card's When button if open; Quick Add button if in Quick Add) | `App.targets()` (1 or N rows) |
| Row hover calendar button (`T-51`) | `When` popover | The hovered row's leading calendar button | `App.targets()` if hovered row is in `picked`, else `[hovered_row_id]` |
| Open card When button / existing When token | `When` popover | Card's When button/token | `[open_todo_id]` |
| Context menu `When…` / Menu bar `To-Do → When…` | `When` popover | Clicked row / selected row | `App.targets()` |
| Add bar calendar button | `When` popover (with repeat selector preserved for new-item draft) | Add bar calendar button | Add bar draft plan |
| `⇧⌘D` (`K-40`) | `Deadline` popover | Focused/primary selected row (or card's Deadline button if open) | `App.targets()` (1 or N rows) |
| Open card Deadline button / existing Deadline flag | `Deadline` popover | Card's Deadline button/token | `[open_todo_id]` |
| Context menu `Deadline…` / Menu bar `To-Do → Deadline…` | `Deadline` popover | Clicked row / selected row | `App.targets()` |

**Row hover calendar button (`T-51`):**
- Appears at the leading edge of a closed to-do row on pointer hover (left of the checkbox or in the leading gutter, without shifting row title text horizontally).
- Hidden during drag-and-drop, hidden on completed/canceled rows, and skipped from Tab order (keyboard users press `⌘S` directly).
- Accessibility: exposed as a secondary action on the row (`"When"`, `"Wann"`).

### 5.2 When Popover Layout & Interactive Elements (`T-52`, `T-57`)

Popover container: frosted elevated surface (`240 pt` wide, max height `430 pt`, clamped within viewport with `8 pt` screen margin; opens below anchor if room, else flips above or beside).

#### Default State (Typed-Date Input Empty)

1. **Typed-Date Input Field (top):**
   - Single-line text field with subtle calendar/search icon and placeholder `"When"` / `"Wann"`.
   - **Auto-focused as first responder** immediately upon opening (with caret ready; no pre-filled text so typing starts immediately).
2. **Quick-Pick Rows:**
   - **Today:** Today symbol + `"Today"` / `"Heute"` + trailing muted shortcut hint `⌘T`. Highlighted with active mark if all targets are in main Today (`when <= today && !evening`).
   - **This Evening:** Moon symbol + `"This Evening"` / `"Heute Abend"` + trailing hint `⌘E`. Highlighted if all targets are `This Evening`.
   - Clicking either commits immediately and closes the popover. *(If a pending reminder time was entered in step 5, it is applied on `today` with that quick pick!)*
3. **Continuous Scrolling Month Calendar:**
   - **Header bar:** Displays the topmost visible month & year (e.g., `"May 2026"`) on the left, and a compact **jump-to-today control** (small circle/dot or `"Today"` pill) on the right whenever scrolled away from today's month. Clicking it scrolls smoothly (`≤ 180 ms`, instant under Reduce Motion) back to today's month and focuses `today`.
   - **Weekday header row:** 7 two-letter column labels ordered by macOS first weekday (`prefs.week_start ?? system_first_weekday`).
   - **Scrollable grid:** Continuous vertical stream of weeks (visible viewport ≈ 6 rows / ~156 pt tall). Shows the current month (or the target's `when` month if `> today`) on open, allowing vertical trackpad/wheel scroll and keyboard arrow traversal across months without pagination buttons (supports scrolling at least 5 years ahead).
   - **Inline month headers:** First week of each new month displays a subtle month title (`"June"`, `"July"`, `"January 2027"` on year rollover).
   - **Day cell states:**
     - Past days (`< today`): muted (`c.faint()`), non-interactive (`click` ignored).
     - `today`: bold numeral in purple accent (`c.brand()`).
     - Currently assigned `when` day (when uniform across selection): filled purple circle with contrasting numeral.
     - Hover / keyboard focus: subtle tinted pill + crisp focus ring when keyboard-navigated.
   - **Click behavior (`T-57`):** Clicking any day `D >= today` **immediately commits** `when = Some(D)` (applying any pending reminder time entered in step 5, or moving an existing reminder to `D`) and **closes the popover**.
4. **Someday Row:**
   - Separated by a hairline above. Dashed-box symbol + `"Someday"` / `"Irgendwann"` + trailing hint `⌘O`.
   - Clicking commits `someday = true` (triggering the reminder-loss alert §3.4 if any target has a reminder) and closes.
5. **Add Reminder Row (`T-08`, `T-57`):**
   - Separated by a hairline.
   - **Collapsed (no reminder on targets, or mixed in multi-select):** Single row `"+ Add Reminder"` / `"+ Erinnerung hinzufügen"` with bell symbol.
   - **Expanded (clicking `+ Add Reminder`, or clicking an existing reminder row):**
     - **Keeps the popover OPEN** (`T-57`!) and reveals an inline time input field (auto-focused on click) pre-hinted with the default smart time (next full hour or `09:00` if future day) or existing reminder time, plus a `×` button to clear the reminder.
     - Accepts typed times (`9`, `930`, `2p`, `14:30`, `17 Uhr`, `noon`) and `↑`/`↓` arrow stepping by 15 minutes.
     - **Staging behavior (`T-57`):** Once a valid time is entered in the inline reminder field, the user can either:
       - Press `Return` → commits immediately (onto existing `when`, or `today` if unscheduled — or `tomorrow` if the entered time is already past on `today` — and closes popover), OR
       - Click `Today`, `This Evening`, or any day `D` in the calendar grid → commits **both** that day AND the staged reminder time in one go and closes!
   - **Existing reminder (single item or uniform time across selection):** Displays bell + formatted time (e.g., `"14:00"` / `"2:00 PM"`) clickable to edit inline, plus a trailing `×` button that immediately removes **only the reminder** (keeping `when` intact, no confirmation alert needed since the user explicitly clicked remove-reminder).
6. **Clear Footer Button (`T-47`):**
   - Visible iff at least one targeted to-do has `when.is_some()` or `someday == true`.
   - Full-width quiet button `"Clear"` / `"Entfernen"` (shortcut hint `⌘R`).
   - Clicking clears `when`/`evening`/`someday`/`fresh` (triggering §3.4 alert if any target has a reminder) and closes.

#### Typed-Input Active State (Input Field Non-Empty)

As soon as the typed-date field contains non-whitespace text:

- Quick-pick rows, scrolling calendar, Someday row, and Add Reminder row collapse/hide, replaced by the **Suggestion List** (up to 6 visible rows, scrollable if more):
  - Each row renders: leading semantic icon + primary date/time label (e.g., `"Tomorrow at 14:00"`, `"Wed, 15 Jul"`, `"This Evening"`) + trailing relative metadata (e.g., `"in 14 days"`, `"Today"`, `"Someday"`).
  - Row `0` is automatically active/highlighted (purple accent selection bar).
  - Clicking any suggestion row commits it immediately and closes.
- **`No Results` empty state (`T-52`):** If `zonu.quick.suggest(...)` returns `[]`, display centered muted text `"No Results"` / `"Keine Ergebnisse"` inside a ~72 pt body area. Pressing `Return` does not close or mutate (optional subtle system alert sound or silent no-op).
- Deleting all text in the field immediately restores the Default State (quick-picks + scrolling calendar).

### 5.3 Keyboard Traversal & Focus Semantics (`T-53`)

- **First responder on open:** Typed-date input field.
- **When input is non-empty (Suggestion List mode):**
  - `↓` / `↑`: Move active suggestion index (wrapping or clamping at ends; roving highlight while caret stays in the text input so typing continues seamlessly).
  - `Return`: Commit active suggestion (if any) and close popover; restore focus to opener.
  - `Escape`: Clear nothing in the model; close popover and restore focus to opener.
  - `Tab`: Moves to `Clear` button (if visible), then back to input.
- **When input is empty (Calendar & Quick-Picks mode):**
  - **Typing any printable character** anywhere in the popover (except while editing the inline Reminder time field!) redirects focus to the typed-date input field and inserts the character.
  - `↓` from input → `Today` → `This Evening` → Calendar grid (lands on target's current `when` day if `>= today`, else `today`) → `Someday` → `Add Reminder` → `Clear`.
  - **Inside Calendar grid (single `Tab` stop, roving focus):**
    - `←` / `→`: Move focus `-1` / `+1` day (skipping/stopping at `today` when going backward; seamlessly crossing week and month boundaries and auto-scrolling the grid to keep the focused day in view).
    - `↑` / `↓`: Move focus `-7` / `+7` days (`↑` from a day whose `-7` is `< today` moves focus up out of the grid to `This Evening`).
    - `Return` or `Space`: Commit focused day (+ any staged reminder) and close popover.
  - `Tab` / `⇧Tab`: Cycles cleanly between major stops (Input → `Today` → `This Evening` → Calendar Grid [single stop] → `Someday` → `Add Reminder` → `Clear` → wraps to Input). Focus stays trapped inside the popover while open.
  - `Escape`:
    - If inline Reminder editor is expanded and focused: collapses/cancels the inline reminder edit and returns focus to the typed-date input (or closes popover on second Escape).
    - Otherwise: cancels without mutating and closes popover, restoring focus to the exact row or card button that opened it.
- **VoiceOver / Accessibility:**
  - Popover declares dialog role (`describe_dialog()`) with label `"When"` / `"Wann"` (or `"Deadline"` / `"Frist"`).
  - Suggestion list announces result count and active suggestion on change via live region (`"3 suggestions, Wednesday 8 July selected"` / `"No Results"`).
  - Calendar day cells announce full date + selected state (`"Wednesday, 8 July 2026, selected"`).

### 5.4 Backdrop & Dismissal Semantics

- Clicking outside the popover (backdrop) cancels uncommitted typed text / staged reminder edits and closes the popover cleanly (same as `Escape`), without forwarding the click to underlying rows.
- Switching windows or pressing `⌘W` closes the popover without mutating.

### 5.5 Deadline Popover (`T-54`, `K-40`)

Shares the exact visual shell, typed-date engine (Deadline mode), scrolling calendar, jump-to-today button, and keyboard traversal of the `When` popover, with these **strict differences**:

1. **Placeholder & label:** `"Deadline"` / `"Frist"`.
2. **No `Today`, `This Evening`, `Someday`, or `Add Reminder` rows.**
3. **Preselected day (`T-54`):**
   - If the target(s) have **no deadline** (or mixed deadlines in multi-select): **`today` is preselected** in the calendar grid. Pressing `Return` immediately while the input field is empty commits `due = Some(today)` and closes! (Two-keystroke fast path: `⇧⌘D`, `Return`.)
   - If all target(s) share an existing deadline `D`: `D` is preselected and scrolled into view (if `D < today`, it is highlighted in red; pressing `Return` keeps `D` and closes).
4. **Typed-date restrictions:** Only pure dates are accepted (no `this evening`, no `someday`, no times/reminders). Typing `"this evening"`, `"someday"`, `"2p"`, or `"tomorrow at 2pm"` yields `No Results` so the user is never misled into believing a deadline has a reminder.
5. **Clear button:** Visible whenever any targeted to-do has `due.is_some()`. Clicking removes `due = .None` immediately (no confirmation alert) and closes.
6. **Commit effect:** Mutates ONLY `t.due`; never touches `t.when`, `t.evening`, `t.someday`, `t.remind`, or Inbox membership.

---

## 6. Natural-Language Date Parser Specification (`T-58`–`T-65`)

All parsing lives in `core/quick.blood` (pure Blood, no `ui.`), parameterized by a portable `LocaleInfo` struct supplied by the host:

```text
LocaleInfo:
  date_order:    DateOrder  // MDY (e.g. en_US), DMY (e.g. de_DE, en_GB), YMD (e.g. ja_JP)
  first_weekday: i64        // 0 = Monday .. 6 = Sunday (macOS NSLocale.firstWeekday, overridden by prefs.week_start)
  clock_12h:     bool       // True when macOS uses 12-hour clock format
```

### 6.1 Title Mode (`zonu.quick.parse`) — Conservative Rules

Used in the add bar, Quick Add title field, and pasted lines. Continues supporting all existing English and German phrases in `core/quick.blood` (`today`, `tomorrow`, `heute`, `morgen`, `übermorgen`, `in 5 weeks`, `every Monday`, `um 17 Uhr`, German front-dates, `#tags` at end), plus these Chunk 06 updates:

| Row | Form (EN / DE) | Title-Mode Parsing Rule | Output |
| --- | --- | --- | --- |
| **T-59a** | `this evening`, `tonight`, `heute abend`, `heute Abend` | Recognised at end (or front in German) when title stands without it. | `when = Some(today), evening = true, remind = None` *(unless an explicit clock time accompanies it, e.g. `"tonight at 8pm"` → `when = Some(today), evening = true, remind = Some(today 20:00)`)*. |
| **T-59b** | `someday`, `irgendwann` | Recognised at end (or front in German) when not blocked by `OPEN_ENDS` and not followed by prose. | `someday = true, when = None, remind = None`. |
| **T-59c** | Full weekdays (`Monday`, `Montag`) & short weekdays (`tues`, `Sat`, `Sa`) | Full names accepted standalone; short English forms (`sat`, `tues`) require a time or `on`/`by` preposition; 2-letter German (`sa`, `so`) require `am`/`bis` + capital letter (prevents false positives on `"I sat down"` / `"so"`). | `when = Some(next_weekday)`. |
| **T-59d** | `next week`, `next <weekday>`, `nächste Woche`, `nächsten Montag` | Uses `locale.first_weekday`: `next week` resolves to the **first day of the next calendar week**; `next <weekday>` resolves to `<weekday>` in the calendar week starting on the next `first_weekday` after today. | `when = Some(day)`. |
| **T-60a** | `in 17d`, `in 3w`, `in 2mo`, `in 1y` (`in 17t`, `in 3w`, `in 2mo`, `in 1j`) | In Title Mode, requires leading `in` (so `"2d model"` or `"3w LED"` is never eaten!). Units: `d`/`t` = days, `w` = weeks, `mo` = months, `y`/`j` = years (count `1..999`). | `when = Some(offset_day)`. |
| **T-60b** | `17d from jul9`, `jul9 + 17d`, `3w from mon` (`17t ab 9. jul`, `9. jul + 17t`) | Compound anchor + offset (`from`/`ab`/`+`/`-`). Month+digits with no space (`jul9`) accepted inside offset phrases. | `when = Some(anchor ± offset)`. |
| **T-61** | `10-3`, `10/3` | In Title Mode, requires leading `on`/`by`/`am`/`bis` OR an accompanying time (`10-3 9`, `10/3 at 2pm`) so ratios/scores (`"score 10-3"`) are never falsely eaten! Uses `locale.date_order` (`MDY` → Oct 3, `DMY` → 10 Mar); auto-disambiguates if one number `> 12`. | `when = Some(next_matching_date)`. |
| **T-62a** | `3rd wed jul`, `3rd wed jul 2026` (`3. mi jul`, `3. mittwoch juli 2026`) | Ordinal `1st`–`5th` (`1.`–`5.`) + weekday + month (+ optional 4-digit year). Rejects non-existent 5th weekday (`None`). | `when = Some(nth_weekday_of_month)`. |
| **T-62b** | `last fri jul`, `last fri jul 2026` (`letzter fr jul`, `letzten freitag im juli`) | `last`/`letzter`/`letzten`/`letzte` + weekday + month (+ optional year). | `when = Some(last_weekday_of_month)`. |
| **T-63a** | `2p`, `2a`, `9:30p` | In Title Mode, accepted behind `at`/`@` or paired with a day (`tomorrow 2p`, `fri 9a`), NOT bare `"2p"` alone. | `remind` with AM/PM resolved. |
| **T-63b** | `10-3 9`, `jul9 14` | Date immediately followed by bare hour `1..23` (or `HH:MM`). | `when = Some(date), remind = Some(date + resolved_time)`. |
| **T-63c** | Bare hour (`at 5`, `tomorrow 9`) | In Title Mode (single resolved result): `< 7` → PM (`13:00–18:00`), `7..12` → AM unless that hour has already passed on `today` (in which case PM if still ahead, else tomorrow AM). | Single best `remind`. |

**What does NOT run in Title Mode:** Word-prefix guessing (`T-58`: `tod`, `tom`, `au`, `in fou`) and multi-candidate weekday lists (`T-62`: `wed jul`) are **Popover Mode only**.

### 6.2 Popover Mode (`zonu.quick.suggest`) — Aggressive, Prefix & Multi-Candidate Rules

Used exclusively in the `When` popover (`allow_evening = true, allow_someday = true, allow_time = true`) and `Deadline` popover (`allow_evening = false, allow_someday = false, allow_time = false`). Returns `Vec<Suggestion>` (deduplicated, deterministic ranking).

| Row | Input Examples (EN / DE) | Popover-Mode Resolution & Ranking |
| --- | --- | --- |
| **T-58** | `tod`, `to`, `tom`, `sat`, `au`, `in fou`, `he`, `mor`, `irg`, `so` | Prefix-matches keywords (`today`, `tomorrow`, `this evening`, `tonight`, `someday`, `heute`, `heute abend`, `morgen`, `übermorgen`, `irgendwann`), weekdays (all 7 EN + DE), months (all 12 EN + DE), and relative phrases (`in fou…` matches number word `four` → suggests `in 4 days`, `in 4 weeks`, `in 4 months`, `in 4 years`, ranked shortest unit first!). For `to`, suggests `Today` then `Tomorrow`; for `au`, suggests upcoming `August 1` (or current August if in August). |
| **T-59a** | `this evening`, `thi`, `ev`, `ton`, `heute ab` | Suggests `This Evening` (`when = today, evening = true`). Excluded in Deadline popover. |
| **T-59b** | `someday`, `som`, `irg` | Suggests `Someday` (`someday = true`). Excluded in Deadline popover. |
| **T-59c** | `Monday`, `mon`, `tues`, `Sat`, `sa`, `mi` | Bare short/prefix weekdays always resolve (no `on`/`am` needed!). Suggests the **next** occurrence of that weekday strictly after `today` (so typing `Mon` on a Monday suggests next Monday, +7d). |
| **T-59d** | `next week`, `next w`, `nächste w`, `next fri` | Follows `locale.first_weekday`: `next week` = start day of next calendar week; `next fri` = Friday of next calendar week. |
| **T-60a** | `17d`, `3w`, `2mo`, `1y`, `17t`, `15 Tage` | Accepted **without** leading `in`! Counts forward from `today` (`d`/`t`: `+n` days; `w`: `+7n` days; `mo`: `add_months(today, n, 0)`; `y`/`j`: `add_months(today, 12*n, 0)`). |
| **T-60b** | `17d from jul9`, `jul9 + 17d`, `jul9 - 3d`, `3w from mon` | Parses compact `jul9` / `9jul` / `10-3` / weekday / `today` as anchor date, then adds/subtracts offset (`d`, `w`, `mo`, `y`). Rejects result if `< today` (returns `No Results`). |
| **T-61** | `10-3`, `10/3`, `10.3`, `10-3-27`, `2027-03-10` | Accepted bare (no preposition needed). Orders two-part numeric dates by `locale.date_order` (`MDY` vs `DMY`). If one component is `13..31` and the other `1..12`, auto-disambiguates unambiguously. If the resulting date in the current year is `< today` and no year was typed, advances to next year (handles Feb 29 by advancing to next leap year!). |
| **T-62** | `wed jul`, `wed jul…`, `mi jul` | **Multi-suggestion list:** Lists **every matching weekday in that month** in chronological order (4 or 5 rows, e.g., `Wed, 1 Jul`, `Wed, 8 Jul`, `Wed, 15 Jul`, `Wed, 22 Jul`, `Wed, 29 Jul`). If the current month is July, shows only Wednesdays `>= today` (if none remain this year, shows all Wednesdays of next July). |
| **T-62a** | `3rd wed jul`, `3rd wed jul 2026`, `3. mi jul` | Computes exact `n`-th weekday of target month (`1 <= n <= 5`); if that month has no 5th occurrence, returns `No Results`. Without a year, picks current year if `>= today`, else next year. |
| **T-62b** | `last fri jul`, `last fri jul 2026`, `letzter fr jul` | Computes exact final occurrence of weekday in target month. Without a year, picks current year if `>= today`, else next year. |
| **T-63a** | `2p`, `2a`, `930p`, `9:30a`, `tom 2p` | Single-letter `a`/`p` (case-insensitive) parsed identically to `am`/`pm`. Standalone time resolves to `today` if still in the future, else `tomorrow`. Excluded in Deadline popover. |
| **T-63b** | `10-3 9`, `10/3 14`, `jul9 8`, `fri 3` | Date immediately followed by space + hour (`0..23`) or `HH:MM` (with optional `a`/`p`/`am`/`pm`). Excluded in Deadline popover. |
| **T-63c** | `10-3 9`, `tomorrow 6`, `8`, `12` | **Smart 12-hour AM/PM & dual offers:** When `locale.clock_12h == true` (or an unadorned `1..12` hour without leading zero is entered) in the `When` popover, emit the most sensible meridiem FIRST and the alternate SECOND when both are plausible: <br>• `7..11`: AM first, PM second (if date is `today` and AM already passed, PM first, then `Tomorrow` AM second). <br>• `1..6`: PM first, AM second (if date is `today` and PM already passed, `Tomorrow` AM / PM). <br>• `12`: 12:00 PM (noon) first, 12:00 AM second (if future). <br>• Unambiguous 24-hour inputs (`09:00`, `14`, `17 Uhr`, `2p`, `8am`) emit a **single** suggestion. |

**Past-date rule in Popover Mode:** Any typed date that explicitly resolves to a day strictly before `today` (e.g., `"2024-01-15"`, `"yesterday"`, `"jul9 - 300d"`) returns `No Results` in both `When` and `Deadline` popovers (preventing accidental scheduling in the past).

---

## 7. Menus, Multi-Selection, Edge Cases, Empty States & Undo

### 7.1 Menus & Enable/Disable States

#### Menu Bar (`To-Do` Menu — Default Things 3 Keyset)

| Menu Item (EN / DE) | Shortcut | Enabled When | Checkmark / State |
| --- | --- | --- | --- |
| `When…` / `Wann…` | `⌘S` | `free && !targets.is_empty()` | — |
| `Start Today` / `Heute starten` | `⌘T` | `free && !targets.is_empty()` | Checked if all targets in main Today (`!evening`) |
| `Start This Evening` / `Heute Abend starten` | `⌘E` | `free && !targets.is_empty()` | Checked if all targets in This Evening |
| `Start Anytime` / `Jederzeit starten` | `⌘R` | `free && targets.any(when.is_some() \|\| someday)` | — |
| `Start Someday` / `Irgendwann starten` | `⌘O` | `free && !targets.is_empty()` | Checked if all targets are Someday |
| `Add Deadline…` / `Frist hinzufügen…` *(or `Deadline…` when any target has `due`)* | `⇧⌘D` | `free && !targets.is_empty()` | — |
| `Date` submenu → `Start +1 Day` (`⌃]`), `Start -1 Day` (`⌃[`), `Start +1 Week` (`⌃⇧]`), `Start -1 Week` (`⌃⇧[`), separator, `Deadline +1 Day` (`⌃.`), `Deadline -1 Day` (`⌃,`), `Deadline +1 Week` (`⌃⇧.`), `Deadline -1 Week` (`⌃⇧,`) | `K-36`–`K-39`, `K-41`–`K-44` | `free && !targets.is_empty()` | — |

#### Menu Bar (`Edit` Menu)

- `Convert Deadlines to Start Dates` / `Fristen in Startdaten umwandeln` (no shortcut) — enabled iff `free && targets.any(t.due.is_some())`.

#### Menu Bar (`File` Menu)

- `Mail List` (`Liste mailen`) — **no shortcut** in default Things 3 keyset (`⌘E` freed for `K-33`); retains `⌘E` in `Classic` keyset.

#### Context Menu on To-Do Row(s) (`core/pop.blood`)

Replaces the old `Due Today / Due Tomorrow / Remove Due Date` trio with:
- `When…` (`⌘S`) — opens the `When` popover anchored to the clicked/selected row.
- `Deadline…` (`⇧⌘D`) — opens the `Deadline` popover anchored to the clicked/selected row.
- *(Optionally a compact `When` submenu offering `Today`, `This Evening`, `Someday`, `Clear` for pure mouse-menu users, while clicking `When…` opens the full popover.)*

### 7.2 Multi-Selection Semantics

When `N > 1` rows are selected (`App.targets().len() > 1`):

- **Opening `When` popover (`⌘S`):**
  - If all `N` share the same state (`Today`, `This Evening`, `Someday`, or exact `when` day `D`): highlight that row/day.
  - If mixed: show no pre-highlighted quick-pick or calendar day; calendar opens on `today`'s month; `Clear` button is visible if **any** item has `when` or `someday`; `Add Reminder` shows collapsed `"+ Add Reminder"` if mixed (or shared time if identical).
  - Committing any choice applies uniformly to all `N` items in **one atomic undo step**.
- **Opening `Deadline` popover (`⇧⌘D`):**
  - If all `N` share the same `due` day `D`: preselect `D`.
  - If none have `due` OR `due` is mixed: preselect `today` (`T-54`); `Clear` button visible if **any** item has `due.is_some()`.
- **`⌘T` on mixed `fresh` selection (`L-42`):** Clears `fresh = false` on every item in the selection and sets `when = today, evening = false, someday = false` for all of them.
- **Date shifting (`⌃]`/`⌃[`/`⌃.`/`⌃,`) on heterogeneous selection:** Computes each item's new date independently according to §3.7 (e.g., an item on Tue moves to Wed while an item on Thu moves to Fri; a deadline-only item shifts from its deadline on `⌃[`), committed as **one atomic undo step**.
- **Reminder-loss confirmation (§3.4):** Counts `K` items in the selection that have a reminder; shows a single aggregated alert for all `K` items rather than `K` separate dialogs.

### 7.3 Edge Cases

- **Feb 29 & Month-Length Clamping:** `add_months` clamps to month end (`Jan 31 + 1mo` → `Feb 28` / `Feb 29` in leap year; `2-29` without year picks the next leap year's Feb 29, up to 8 years ahead).
- **Year Boundaries:** Typing `jan 5` in December resolves to next year (`Jan 5, Y+1`). Typing `dec 31` on Dec 31 resolves to `today`.
- **Start Date > Deadline / Deadline < Start Date:** Permitted without blocking dialog; deadline still surfaces the item in Today once `due <= today` (§3.2).
- **Completed / Canceled Items:** In Completed/Logbook or expanded completed rows: `When` and `Deadline` editing commands (`⌘S`, `⇧⌘D`, `⌘T`, `⌘E`, `⌘R`, `⌘O`, `⌃]`/`⌃[`/`⌃.`/`⌃,`) are disabled (no-op) so historical records aren't silently mutated. (Reopening a completed item first re-enables scheduling.)
- **Reminder in the Past on Today:** Setting a reminder time earlier than `a.minute` on `today` via the manual inline editor sets `reminded = true` so it does not fire an immediate burst notification; typing a bare past time like `"8am"` at 14:00 in the typed-date field resolves to **Tomorrow at 8:00 AM** (matching `core/quick.blood` & Things 3).
- **DST Transitions:** Relative spans (`in 2 hours`) continue using `Now.later()` (`core/dates.blood:79`). Whole-day schedules (`when`, `due`) and time-of-day reminders (`day * 1440 + minutes`) remain local wall-clock days/times (09:00 stays 09:00 across DST switches).
- **Open Card + Quick Shortcut:** Pressing `⌘S`, `⌘T`, `⌘E`, `⌘R`, `⌘O`, `⇧⌘D`, or `⌃]`/`⌃[`/`⌃.`/`⌃,` while a to-do card is open (and focus is NOT inside a text editor like title/notes/subtask/comment) acts on the open to-do immediately and updates the card's displayed badges in place.

### 7.4 Empty States

- **Today empty:** Shows Today's calm empty-state view (no `This Evening` header).
- **`This Evening` empty (`L-04`):** The `This Evening` section header and moon divider are **completely hidden** when zero open items are scheduled for `This Evening`. Appears immediately when the first item is moved to `This Evening` (`⌘E`).
- **`Moved out of the Inbox` empty (`L-21a`):** Section header is completely hidden until at least one item leaves Inbox during the current visit.
- **Popover `No Results` (`T-52`):** Centered muted label `"No Results"` / `"Keine Ergebnisse"` inside the popover suggestion area when a non-empty query yields 0 candidates.

### 7.5 Undo / Redo Expectations

- Every committed scheduling action — `⌘T`, `⌘E`, `⌘R`, `⌘O`, calendar click, suggestion commit, reminder add/edit/remove, deadline set/clear, date shift (`⌃]`/`⌃[`/`⌃.`/`⌃,`), and `Edit → Convert Deadlines to Start Dates` — pushes **one single atomic Undo entry** (`Removed`/`Was` snapshot covering `when`, `evening`, `someday`, `due`, `remind`, `reminded`, `fresh`, `repeat`, and `list`).
- Canceling a popover (`Escape` or backdrop click) or canceling a reminder-loss confirmation alert pushes **zero** undo entries.
- Undoing an Inbox-exit schedule restores the item into the Inbox and removes it from `inbox_moved`.

---

## 8. Visual & Spatial Inspiration (Words & Measurements Only)

*No Things artwork, icons, screenshots, or trademarked terms are copied. All colors, dimensions, and motion tokens belong in `view/look.blood` with calibrated light, dark, and high-contrast values.*

- **Popover Geometry:**
  - Width: `240 pt`; corner radius: `12 pt` (`SHEET_R` or dedicated `POPOVER_R`); frosted translucent material (`c.frost()` + `c.popover()`), `1 pt` hairline rim (`c.rim()`), soft drop shadow (`blur 18 pt, dy 5 pt, alpha 0.24`).
  - Internal padding: `10 pt` horizontal, `10 pt` vertical; `6 pt` vertical gap between sections; `1 pt` hairline dividers (`c.hairline()`).
  - Typed-date input: `28 pt` height, `6 pt` radius, `13 pt` regular system font.
  - Quick-pick rows (`Today`, `This Evening`, `Someday`, `Add Reminder`) & Suggestion rows: `28 pt` row height, `6 pt` horizontal padding, `6 pt` radius on hover/focus, `13 pt` regular label, `11 pt` muted right-aligned shortcut/relative hint.
  - Calendar grid: `220 pt` inner width (`~31.4 pt` column width), `24 pt` row height, `12 pt` tabular numerals (`FACE_MEDIUM` for current month, `FACE_BOLD` for today/selected), `10 pt` semibold weekday header, `156 pt` scroll viewport height (6 visible weeks).
- **Row & Section Indicators (drawn in `view/symbols.blood`):**
  - **Today section header / `This Evening` section header:** Quiet typographic section title (`13 pt` semibold) with a `14 pt` custom crescent-moon symbol in cool indigo/slate beside `"This Evening"` / `"Heute Abend"`, separated from upper Today rows by `20 pt` vertical breathing room (space before lines).
  - **"New in Today" dot (`L-41`):** `6 pt` solid warm-amber circle (light: `#d99a1e`, dark: `#f0b43a`, high-contrast adjusted) placed `6 pt` to the left of the row's checkbox/title gutter — calm, instantly scannable, never confused with red alarm color.
  - **Today mark in Anytime (`T-43`, Decision 5):** `12 pt` warm-amber sun/horizon glyph (distinct from Zonu's importance star); Evening mark in Anytime: `12 pt` cool slate crescent moon.
  - **Someday visual cue (`T-46`):** Dashed checkbox outline (`1.25 pt` stroke, `2.5 pt` dash / `2 pt` gap) and slightly softened title ink in projects/Inbox-moved so parked items read at a glance.
  - **Deadline flag & countdown (`T-49`):** `11 pt` custom pennant flag + `12 pt` tabular countdown text (`"3 days left"` in `c.soft()`; `"Today"` / `"2 days ago"` in `c.red()` flag + `c.alarm()` text).
  - **Reminder bell:** `11 pt` custom bell glyph + `12 pt` clock time (`c.soft()` when active, `c.faint()` when already fired/past).
- **Color Semantics (Light & Dark):**
  - Interactive selections, active calendar day, focused suggestion row, and understood date spans in titles use Zonu's **purple accent** (`c.brand()`, once Chunk 24 flips the palette; wired through `view/look.blood` tokens).
  - **Red (`c.red()` / `c.alarm()`)** is used **only** for Deadlines where `due <= today` (flag, countdown text, and sidebar red deadline pill).
- **Motion (`≤ 200 ms` hard ceiling):**
  - Popover open/close: `zonu.look.QUICK` (`130 ms` enter with `-4 pt` subtle glide + fade, `110 ms` exit).
  - Inline Reminder row expand/collapse: `130 ms` height/fade glide.
  - Jump-to-today calendar scroll: `≤ 180 ms` smooth ease-out.
  - Reduce Motion (`c.reduce_motion`): all transitions become instant (`0 ms`).

---

## 9. Parked & Apple Developer Account Flags

| Capability | Status in Chunk 06 | Notes |
| --- | --- | --- |
| Core `When`, `This Evening`, `Someday`, `Deadline`, popovers, typed dates, rollover, in-app reminders | **Ships in Chunk 06** | Fully local, works under ad hoc signing with zero entitlements. |
| OS-scheduled notifications (`UNUserNotificationCenter`) with Snooze / Complete / Stale withdrawal (`T-71, T-72, T-74, T-78`) | **Deferred to Chunk 21** | Ad hoc builds can schedule local notifications, though macOS may re-prompt notification permissions across rebuilds (verify in Chunk 21). |
| Time Sensitive notifications (`T-75`) & rich expanded notification extension (`T-73`) | **Parked (`apple`)** | Requires Apple Developer Account, entitlements, and separate notification content extension. |
| Cross-device reminder push (`T-70`) & sync field numbers | **Parked (`sync`)** | Chunk 02/sync must assign permanent field numbers to `when`, `evening`, `someday`, `fresh`, `prefs.seen_day`, `prefs.week_start` before sync ships. |
| Widgets, Siri / App Intents, Apple Watch | **Parked (`apple` / `iOS`)** | Out of scope for Chunk 06. |

---

## 10. Verified Sources & Unverified Nuances

### Primary Cultured Code Documentation Verified
- Scheduling, When & Deadlines: `https://culturedcode.com/things/support/articles/2803579/`
- Lists in Depth (Inbox, Today, This Evening, Upcoming, Anytime, Someday): `https://culturedcode.com/things/support/articles/4001304/`
- Natural Language Input (typed dates, prefixes, `wed jul`, `3rd wed jul`, `last fri jul`, `17d`, `17d from jul9`, `jul9 + 17d`, `10-3`, `2p`, `10-3 9`, AM/PM): `https://culturedcode.com/things/support/articles/9780167/`
- Reminders (coupled to When, Add Reminder, date+time in one go): `https://culturedcode.com/things/support/articles/2803585/`
- Mac Keyboard Shortcuts (Dates section `K-31`–`K-44`): `https://culturedcode.com/things/support/articles/2785159/`
- Things for Mac Release Notes (yellow dot, `⌘T` multi-select dot clearing, `"Moved out of the Inbox"`, Inbox red deadline badge fix in 3.15.9, `No Results`, `⌃[` from deadline, reminder loss prompt on Clear, scrolling calendar): `https://culturedcode.com/things/support/articles/1100684/`
- Things 3.1 Blog Post (localized date parsing): `https://culturedcode.com/things/blog/2017/07/things-3-1-repeating-to-dos-date-parsing/`

### Nuances Explicitly Resolved by Zonu Spec (Where Cultured Code Docs Are Brief or Unverified)
1. **Exact overdue wording (`T-49`):** Cultured Code's support docs describe "days left" and "days overdue"; `"1 day ago"` / `"N days ago"` matches community-observed Mac UI and is specified with matching German strings (`"Vor 1 Tag"` / `"Vor N Tagen"`).
2. **Exact backward-shift behavior on undated items (`K-37`, `K-39`, `K-42`, `K-44`):** Cultured Code documents `⌃[` counting backward from a deadline when no start date is set; Zonu explicitly specifies clamping backward shifts at `today` and treating backward shifts on completely undated items as no-ops.
3. **Future `when` + `due <= today` visibility:** Specified so a hard deadline due today/overdue always surfaces in Today even if `when > today` or `someday == true`, preventing silent deadline misses.
4. **Inbox red deadline pill (`L-43a`):** Specified to count open Inbox items with `due <= today` (consistent with `T-49` and Decision 8's rule that red is reserved for urgent today/overdue deadlines), rather than future deadlines.
