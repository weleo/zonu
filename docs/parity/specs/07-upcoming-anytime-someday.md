# 07 · Upcoming, Anytime and Someday

Use the 20 IDs below to look up the Source column in [the comparison](../things3.md#lists-and-views).
The bucketing thresholds, Zonu Today mark, fallback order and default-book rules below are Zonu’s.

## Build order and split

After 01–06, put portable filtering, bucketing and ordering in new `core/upcoming.blood` and
`core/anytime.blood` (no `ui.` or screen points; pass local `today` and `week_start` from the host).
Use 03’s `Place` and shared membership helpers across pages, counts and `core/badge.blood`. Only 03
changes `Place`. Keep one nested message and short arm in `core/app.blood`, English/German text in
07’s block of `core/words.blood`, and named light/dark values appended only in `view/look.blood`.
No `mac/` code is needed; 07 is pure `core/` + `view/`.

- Follow the [shared-file order](../things3.md#shared-files-and-how-to-stay-out-of-each-others-way).
  Take `view/page.blood` and `view/rows.blood` **after 13 and before 10**. Leave `core/pick.blood`
  and `view/sidebar.blood` to their owners. Reuse 04’s row kinds (to-do, project, date header,
  disclosure, event slot) and 09’s project rows and headers.
- Activate `upcoming` (⌘3), `anytime` (⌘4), `someday` (⌘5, K-63) with 03’s places, and `show-later`
  (⇧⌘E, K-87) in `core/keys.blood`. Honour Classic and overrides.
- Coordinate with 08 (pending finishes stay in their list, never future days), 12 (read-only future
  repeat projections in Upcoming, Tomorrow and Deadlines), 16 (clickable headers push Back history;
  revealing a hidden item unfolds Later Items), and 22 (calendar events slot above each day’s items).
  Navigation is instant; motion lasts at most 200 ms.

## Saved fields

Use the [#73 fields](../../data-format.md#added-after-030) in [core/model.blood](../../../core/model.blood):
`Todo.when`, `List.when`, `Todo.due`, `List.due`, `Book.today: Vec<u64>`, `Prefs.group_today: bool = true`,
`Prefs.next_steps: u64 = 0` and `Prefs.week_start: Option<u8>`. No new fields are needed for core
membership or Today order.

- **Flat Today default (L-33).** Things 3 shows Today flat by default; `#73` defaulted
  `Prefs.group_today = true` so 0.3.0 files keep their grouped look on load. Seed `group_today = false`
  only when `store.blood` creates a brand-new starter book (or settle as one default; see open
  question). Never rewrite an existing book’s setting on load.
- **Someday disclosure memory (L-26).** `#73` has no field to persist the open/closed state of
  “Someday items of active projects” across restarts. Default it open per session; if cross-launch
  persistence is wanted, add one `Prefs` boolean in a separate model PR per the
  [saved-file rules](../things3.md#additions-to-the-saved-file).

## Today order and grouping

See [default lists](https://culturedcode.com/things/support/articles/4001304/),
[Things 3.5](https://culturedcode.com/things/blog/2018/04/things-3-5/) and the
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for L-32a, L-33 and L-35a.

- **Flat Today (L-33, L-32a).** When `Prefs.group_today` is `false`, render Today as one flat list
  followed by This Evening below a crescent divider (06). Both sections draw their matching to-dos
  and projects in `Book.today` order; items absent from `Book.today` appear at the top or end per
  `Prefs.add_on_top` in deterministic book/sidebar order. Reordering by drag or ⌘↑/⌘↓ updates
  `Book.today` in one 05 undo step without altering project order (`Book.todos`). Manual order in
  flat Today takes precedence over `Prefs.star_on_top` so dragged rows stay where placed.
- **Grouped Today (L-33, L-35a).** When `Prefs.group_today` is `true`, show loose items first, then
  project and area sections in sidebar order (`Book.order` and `Book.inside`), with This Evening
  below. Clicking a project or area header opens that list and pushes 16’s Back stack. Settings →
  General toggles `Prefs.group_today` immediately.
- **Adding here.** Adding in Today or This Evening sets `when = .Some(.Day { day: today, evening })`.
  Per the taken decision, dates typed in a title keep Zonu’s current Deadline (`due`) behaviour.

## Upcoming

See [default lists](https://culturedcode.com/things/support/articles/4001304/),
[scheduling](https://culturedcode.com/things/support/articles/2803579/),
[MacStories](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for L-05, L-24, L-27, L-34,
L-34a and T-48.

| Horizon | Grouping and rules |
| --- | --- |
| `today + 1` … `today + 7` (L-34) | Seven consecutive day sections starting at Tomorrow, always shown even when empty so the week reads as an agenda and accepts drops (17) or day insertion (13). Show 22’s calendar events first under each day header. |
| Remainder of coming weeks (L-34a) | Remaining calendar weeks of the current month (or next three weeks aligned to `Prefs.week_start`, Monday 0 when system-defaulted), omitting empty weeks. Exact Things 3 week/month boundaries are [unverified]. |
| Later months and years (L-34a) | One section per month (`zonu.dates.month_title`), omitting empty months. Within every week or month bucket, sort chronologically by day then stable book/sidebar order, showing the day badge on each row. |

- **Membership (L-05, L-24, L-27, T-48).** Include open to-dos and open projects with a future start
  `when == .Some(.Day { day, .. })` (`day > today`), any open item with a future deadline
  `due == .Some(d)` (`d > today`), and read-only future repeat projections from 12. Exclude today,
  overdue, logged, trashed, and plain Someday items. An item with both a future start `d1` and a
  different future deadline `d2` appears on `d1` as scheduled and on `d2` as a deadline row with its
  flag (and once if `d1 == d2`). A deadline-only item stays in Anytime while showing on `d2` here.
- **No silent mutations.** Never prune `Book.today` or rewrite dates while rendering. Recompute all
  sections on midnight rollover, wake and clock rollback.

## Anytime and Someday

See [default lists](https://culturedcode.com/things/support/articles/4001304/),
[waiting to-dos](https://culturedcode.com/things/support/articles/2237050/),
[Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for L-06, L-07, L-25, L-26,
L-31, L-35, L-35a, L-35b, K-63 and K-87.

- **Anytime (L-06, L-35, L-35a).** Show open non-Inbox to-dos whose `when` is `.None`, `.Anytime` or
  `.Day { day, .. }` with `day <= today`, and whose parent project (if any) is active (not future,
  Someday, finished or trashed). Exclude future starts and Someday (L-24). Group global loose to-dos
  first without a header, then areas (their loose to-dos) and active projects in sidebar order,
  omitting empty groups. Clicking a project or area header opens it (L-35a).
- **Today mark in Anytime (L-25, Zonu accent).** Things 3 puts a yellow star on Today’s items in
  Anytime. Zonu keeps `Todo.starred` and Starred (hidden while empty) for importance, so Anytime
  marks Today and This Evening items with Zonu’s own Today/crescent symbol from 06.
- **Next Action Steps (L-35b).** View → Next Action Steps sets `Prefs.next_steps` (`0` = All; Zonu
  offers `1`, `2`, `3`, `5`, `10` — exact Things 3 choices are [unverified]). When `> 0`, cap each
  project group in Anytime at `N` active to-dos and append a clickable/Return-activatable
  “Show M more items” row that expands that project for the current visit. Do not cap loose to-dos.
- **Someday (L-07, L-26, K-63).** Show loose Someday to-dos (`when == .Some(.Someday)`), then
  Someday projects grouped by area/standalone, then a collapsible section “Someday items of active
  projects” grouped by project header (starts open, L-26). Draw dashed outlines on Someday
  checkboxes and progress rings. Someday items stay out of Anytime and Upcoming except for an
  explicit future deadline (L-27).
- **Later items in a project or area (L-31, K-87).** Below active rows in a project or area, fold
  future-scheduled (`day > today`), Someday and 12’s repeating template items under “Show N later
  items” / “Hide Later Items”. Toggle by click, Return on the disclosure, View menu or ⇧⌘E. Order
  chronologically by start day, then Someday, then templates. Unfold automatically when 16 reveals a
  hidden target (L-31b).

## Tomorrow and Deadlines

See the [3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) and
[Quick Find](https://culturedcode.com/things/support/articles/2803584/) for L-15 and L-16.

- **Tomorrow (L-15, id `tomorrow`).** Single-day agenda for `today + 1`: scheduled starts, deadlines,
  12’s repeat projections and 22’s events. Reached via View → Go To, 16 and 18. Adding here sets
  `when = .Some(.Day { day: today + 1, evening: false })` (title dates remain Deadlines).
- **Deadlines (L-16, id `deadlines`).** Every open to-do, open project and 12’s repeating template
  with a deadline, sorted oldest-first into dated sections (Overdue, Today, Tomorrow, upcoming days,
  then months) with 06’s countdown flags.

## Acceptance checks

Test the full membership matrix (Inbox, global loose, area loose, active/later/Someday projects ×
all `When` variants × `due`), `Book.today` manual reorder + undo + stale-ID resilience, 7-day empty
sections + week/month/year/leap-day rollover, Next Action Steps cap and inline expansion, Someday
active-project folding, Later Items `⇧⌘E` toggle and reveal, and Deadlines ordering. Benchmark a
5,000-item book across Upcoming and Anytime, and inspect light/dark contrast and VoiceOver labels
via `blood run --release zonu.shot.main -- DIR` in a scratch home.
