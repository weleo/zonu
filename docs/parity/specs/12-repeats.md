# 12 · Repeats

Use the 24 IDs below to look up the Source column in [the comparison](../things3.md#repeating-to-dos).
The catch-up safety cap, legacy migration, natural-language extensions and template storage rules
below are Zonu’s.

## Build order and split

After 01–06 (and 09/10 for projects and headings), put portable rule evaluation, template spawning,
exception logic and read-only projections in new `core/repeat.blood`. Extend `core/dates.blood` (nth
weekday, last day, multi-date stepping) and `core/quick.blood` (English/German multi-weekday and nth-weekday
phrases, which `core/quick_tests.blood` lists as refused today). Add the repeat dialog/popover in new
`view/repeat.blood`. Keep one nested message and short arm in `core/app.blood`, English/German strings in
12’s block of `core/words.blood`, and named light/dark values appended only in `view/look.blood`. Keep
`core/repeat.blood` free of `ui.` and screen points (pass `today`, `minute`, `week_start`). No `mac/` code
is needed; alarms use #76’s `core/remind.blood` and `remind.blood`.

- Follow the [shared-file order](../things3.md#shared-files-and-how-to-stay-out-of-each-others-way).
  Only 03 changes `Place`. Activate `repeat` (⇧⌘R, K-45) in `core/keys.blood`, honouring Classic and
  overrides. Supply projections to 07 (Upcoming, Tomorrow, Deadlines, project Later Items), template
  actions to 08/09’s menus and Trash, and Repeating list entries to 16.
- **Saved fields.** None to add. `#73` already stores `Book.templates` (`TodoTemplate`, `ListTemplate`),
  `Repeat`, `Rule { on, from, ends, sets, paused, moved, more }`, `Todo.template` and `List.template`
  in [core/model.blood](../../../core/model.blood), repaired by [core/mend.blood](../../../core/mend.blood).
  Keep `Repeat` populated beside `Rule` with the nearest plain rule for 0.3.0 compatibility.
- **Legacy 0.3.0 repeats.** Existing in-place repeating to-dos (`repeat.is_some()`, `template.is_none()`)
  keep working via `Todo.occurrence` until edited in the Repeat dialog, which upgrades the item into
  a `TodoTemplate` + current copy in one 05 undo step. Never silently migrate untouched books on load.

## Templates and copies

See [repeating](https://culturedcode.com/things/support/articles/2803564/) and the
[3.23 blog](https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/) for T-77, T-80,
T-81, T-94, T-95 and T-99.

- **Separation (T-80, T-99).** A template lives in `Book.templates.todos` or `Book.templates.lists`,
  holds title, note, tags, checklist, reminder time-of-day, destination (`list`/`heading` or `folder`),
  `repeat` and `rule`, and is never completed itself. Template checklist items can be edited, reordered
  and deleted, but their checkboxes stay disabled (T-99). Editing a spawned copy changes only that
  copy; editing the template affects future copies only.
- **Spawning (T-83, T-77).** On launch, wake and local day change in `main.blood`, every active
  unpaused template with `next == .Some(d)` and `d <= today` spawns a copy with fresh IDs for itself
  and all children, `template = .Some(template_id)`, `created = minute`, `fresh = .Some(.Yes)` when
  landing in Today, open steps, and `when`/`due` from `Rule.sets`. Leave `repeat`, `rule`, `next` and
  `made` empty on the copy: a to-do with a `repeat` makes its own successor when completed, so the series
  would run twice. If the template has `remind`,
  transfer its time-of-day (`remind % 1440`) onto the copy’s start day (`start_day * 1440 + tod`,
  marking past times already delivered per 06, except in copies that a new day brings: decided on 1 January 2027, the
  latest reminder missed while the Mac slept rings late, once); templates display a bell badge (T-77) and never fire
  alarms themselves. Reconcile macOS notifications via `core/remind.blood`.
- **Two devices.** Both may spawn the same date. Before templates work with sync switched on, their copies
  need an ID derived from template and rule date, like the
  [next one of a series](../../sync.md#repeating-to-dos). Agree on it with sync’s owner. No saved field.
- **Copy sign and links (T-81, T-94, T-95).** Copies show a muted repeat symbol and, when open, a
  link jumping straight to the template. On a template: **Create Next Copy** (T-94) spawns the next
  occurrence immediately (so notes/checklist can be prepared early), advances `next` (or waits if
  after-completion), and reveals the copy; **Show Previous Copy** (T-95, version [unverified]) jumps
  to the most recent non-trashed copy with `template == .Some(id)` (including in Logbook via 16).

## Rules and the Repeat dialog

See [repeat patterns](https://culturedcode.com/things/support/articles/3743733/),
[repeating](https://culturedcode.com/things/support/articles/2803564/),
[Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/),
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) and
[iPhone notes](https://culturedcode.com/things/support/articles/2409121/) for T-82–T-90a and K-45.

Open with ⇧⌘R, To-Do → Repeat…, File → New Repeating To-Do, or the card control (T-82, K-45). Show a
live preview of the next scheduled start and deadline dates before saving.

| Setting | Rules and edge cases |
| --- | --- |
| **Regularly** (`From.Schedule`, T-83) | Spawns on every rule date whether or not earlier copies were finished; missed copies pile up in Today. Cap catch-up at 365 occurrences per launch with a notice if a clock/file jumped years. |
| **After Completion** (`From.Completion`, T-84) | `next` stays `.None` while an open copy exists; finishing (complete or cancel) counts the interval from that day, clamping month ends, and sets `next`. Supports **Start Early** up to 100 days (T-90a): `next` is `early` days before the deadline, never before today. |
| **Daily / Weekly** (T-86) | Every `n` (`1..=999`) days, or every `n` weeks on one or more weekdays (`On.Weekday { day: 0..6 }`, Monday 0). The dialog starts on `App.week_start()`, but `n` counts weeks from Monday, so that this setting never shifts a series. |
| **Monthly** (T-87) | Every `n` months on one or more days (`On.Day { day: 1..31, month: 0 }`, clamping 29–31 to month end, or `day: 0` for last day) or `On.Nth { nth: 1..5 or 0 for last, weekday, month: 0 }` (skip months lacking a 5th weekday, [unverified]). |
| **Yearly** (T-88) | Every `n` years on one or more `(month, day)` dates (including last day of month `day: 0`) or `On.Nth` with `month: 1..12`. |
| **Ends** (T-89, Regular only) | `End.Never`, `End.On { day }`, or `End.After { left }`. Decrement `left` on each spawn; once `left == 0` or next date `> day`, set `next = .None` and keep the template ended until edited or deleted. |
| **Deadline & Start Early** (T-90) | `Sets.Start` sets `when = .Day { day: d }` and `due = .None`. `Sets.Deadline { early }` sets `due = .Some(d)` and `when = .Day { day: d - early }`, so `next = d - early`. |

**Zonu accent — typed repeats.** Extend `core/quick.blood` to parse multi-weekday and nth-weekday
phrases in English and German (`every Mon and Thu`, `jeden 1. Montag`). Keep the taken decision that
typed dates in titles set Deadline (`due`), and keep Zonu’s ability to create repeating items directly
from Quick Add (unlike Things 3’s T-104 restriction).

## Rescheduling, pausing and bulk actions

See [3.23 blog](https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/),
[repeating](https://culturedcode.com/things/support/articles/2803564/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for T-92, T-93, T-96 and T-98.

- **Make Exception or Update Rule (T-92, T-93).** Rescheduling a Regular template asks: **Make
  Exception** (sets `next = new_day` and saves the unmoved rule date in `Rule.moved`, so after that
  copy spawns the cadence resumes from `moved` and clears it) or **Update Rule** (clears `moved` and
  re-anchors `Repeat`/`Rule` to `new_day`). Rescheduling an After Completion template moves `next` at
  once without prompting (T-93). Moving an already-spawned copy never prompts and never alters the rule.
- **Pause, Resume and Stop (T-96, T-98).** Pause sets `Rule.paused = true`, halting future spawns
  while keeping the rule and existing copies intact. Resume sets `paused = false` and computes the
  first rule date `>= today` with no backfill for paused days. Stop Repeating removes the template in
  one undo step and clears `template` on existing copies so they stay ordinary items. Multi-selection
  of templates (T-98) enables Pause, Resume and Stop in one batch; rule editing stays single-item.
- **Deleting a template or its project.** Deleting a template sets `trashed = .Some(minute)` in
  `Book.templates` so Trash (08) shows it, Put Back restores it, and Empty Trash permanently removes
  it while clearing `template` on copies. When a parent project is trashed, `core/mend.blood` keeps
  its templates linked to the trashed list so Put Back restores them together, falling back to Inbox
  if the project is erased for good.

## Repeating projects and the Repeating list

See [repeating](https://culturedcode.com/things/support/articles/2803564/),
[3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for T-102, T-103, L-17 and L-38.

- **Repeating projects (T-102, T-103).** `ListTemplate` repeats a whole project (`Whole { list,
  headings, todos }`) with optional reminder and deadline/Start Early into its `folder` (top level if
  the area vanished). Child to-dos inside a repeating project template cannot hold `when`, `due`,
  `remind`, `repeat`/`rule` or finished states (T-103): disable those controls there, and confirm
  before stripping them when moving existing to-dos in.
- **Repeating list (L-17, L-38, id `repeating`).** Special list reached from the View menu (03), 16 and 18.
  Lists loose templates first, then grouped by area and project in sidebar order; within each group,
  order soonest `next` first with paused and waiting-after-completion templates last, showing each
  template beside its active copies. Supply read-only `project_upcoming` and `project_deadlines`
  helpers to 07 so future template dates and exceptions appear in Upcoming, Tomorrow and Deadlines.

## Acceptance checks

Every edit, upgrade, exception, pause/resume/stop and early spawn is one 05 undo step. Test Feb 29,
31st clamping, last-day and 5th-weekday rules, DST reminders, Regular catch-up cap vs paused resume
(no backfill), Make Exception (`Rule.moved`) followed by normal cadence, After Completion + Start Early
(up to 100 days), End On/After exhaustion, repeating project child stripping + Trash/restore, legacy
0.3.0 coexistence, and `core/keep_tests.blood` round-trip.
