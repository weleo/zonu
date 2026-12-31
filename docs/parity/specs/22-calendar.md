# 22 · Calendar events and import from Reminders

Use the 18 IDs below to look up the Source column in [the comparison](../things3.md#calendar-events)
(Settings rows `S-14`, `S-15` and `S-31` are folded into `L-54`, `L-55` and `L-60`–`L-63`).
Save-before-delete sequencing, contrast adjustment and Zonu’s Settings layout rules below are Zonu’s.

## Build order and split

Depends on 04 (`view/row_slots.blood` `.Event` hook), 06 (Inbox exit & moved-out section), 07
(Upcoming 7-day sections & Tomorrow), 09 (projects for `S-30`) and 11 (tags for `L-62b`/`S-30`).
Follow the [shared-file order](../things3.md#shared-files-and-how-to-stay-out-of-each-others-way):
do **not** touch `view/page.blood`; render through `view/row_slots.blood` and new `view/events.blood`.
Only 03 changes `Place`. Marked **`apple-later`**: develop with ad hoc signing.

- **`core/` (portable).** Add `core/events.blood` (no `ui.` or screen points) defining plain event
  and Reminder preview structs, multi-day expansion (`L-57`), declined filtering (`L-56c`),
  past-event greying (`L-56b`, driven by `main.blood:228`’s 10 s tick), Reminders eligibility
  filtering (`L-63`), single-item import (`L-62`, `L-62b`) and whole-database `Found` construction
  for `core/import.blood:merge` (`S-30`, exposing `finish` for shared validation/limits). Keep one
  nested message and short arm in `core/app.blood`, and English/German strings in 22’s block of
  `core/words.blood` (line 721).
- **`view/`.** Add `view/events.blood` wired from `view/row_slots.blood` (`calendar()` provider and
  `extra()` renderer) for quiet calendar-event rows and Inbox’s “From Reminders” preview section.
  Add Calendar (`S-14`) and Reminders (`S-15`) configuration in `core/settings.blood` and
  `view/settings.blood` (note: adding tabs beyond the current 8 in `WIDE = 520.0` leaves only 63 pt
  for German titles at `view/settings.blood:46`; either group Calendar & Reminders under one
  **Calendar & Reminders** tab or widen `WIDE` and verify `view/fits_tests.blood`). Route any new
  Settings dropdown `Popup` through `main.blood:350` (`Win.Settings`). Append named light/dark
  colours only in `view/look.blood`. Motion stays within 200 ms.
- **`mac/` and host glue.** Implement `zonu_events_*` in reserved `mac/events.m` (already in
  `package.blood:11,18`) and add `"EventKit"` to `ffi.macos.frameworks` in `package.blood:21`. Wrap
  it in new `events.blood` (`extern service Events`, uncommenting `zonu.events.Events` in
  `main.blood:66,103`). Observe `EKEventStoreChangedNotification` on a background queue and call
  `zonu_wake()` (`mac/appearance.m:11`) to refresh (`L-59`). Add `NSCalendarsFullAccessUsageDescription`,
  `NSRemindersFullAccessUsageDescription` and `NSAppleEventsUsageDescription` (shared with 15) to
  `mac/Info.plist`, substituting channel name (`Zonu` / `Zonu Nightly`) in `mac/bundle.sh`.
- **Saved fields & sync.** `Book.calendars: Vec<str>` and `Book.reminders: Option<str>` already
  exist in `core/model.blood:349-351`, repaired by `core/repair.blood:126-127`, round-tripped in
  `core/keep_tests.blood:80-81`, and synced in `sync/fields.blood` (`CALENDAR` kind 12 and `BOOK`
  field 7; per `docs/sync.md`, selections sync while OS access stays per-Mac). Unknown calendar or
  list IDs from another Mac stay untouched in `Book` without erroring. For the one-time Reminders
  deletion warning (`L-62a`), store a device-local flag in `NSUserDefaults` keyed by folder scope
  (like `mac/remind.m`, matching per-Mac EventKit consent without a model PR or `prefs_more` sync
  leak). If persisted in `Prefs` instead, land a small prerequisite model PR first.

## Calendar events

See [Connecting Your Calendars](https://culturedcode.com/things/support/articles/2803583/),
[calendar troubleshooting](https://culturedcode.com/things/support/articles/2978194/),
[3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/),
[MacStories](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for L-54–L-59.

- **Read-only EventKit bridge (L-54, L-55, L-59).** Off until enabled in Settings → Calendar Events
  (requests EventKit full calendar access only on opt-in, never at first launch). Lists every
  Apple Calendar (local, iCloud, CalDAV, subscribed, Google/Exchange via Apple Calendar) grouped by
  source with a checkbox per calendar saved in `Book.calendars`. Refresh on launch, day rollover,
  app activation and `EKEventStoreChangedNotification` (debounced ≤ 250 ms), never blocking UI.
  Calendar events never add to sidebar or Dock badge counts.
- **Placement & order (L-56, L-56a, L-57).** Show events above to-dos in **Today** and **Tomorrow**
  (`p.events(a, .None)`), and directly under each day’s header in **Upcoming**’s next 7 days
  (`p.events(a, .Some(s))` — showing events in later week/month buckets beyond 7 days is
  [unverified]; limit to the 7 daily sections and Tomorrow). Within each day, list all-day and
  multi-day events first (an event spanning multiple days appears as an all-day row on every day it
  covers, `L-57`, excluding midnight end-boundary overshoot), followed by timed events sorted by
  start time then title.
- **Visuals, filtering & clicking (L-55a, L-56b, L-56c, L-58).** Tint each event’s marker with its
  calendar’s colour adjusted for AA contrast against Zonu’s warm light and dark grounds (`L-55a`).
  In Today, fade timed events once `end_minute <= now_minute` (`L-56b`, updated on the 10 s tick).
  Hide events whose current-user participant status is `EKParticipantStatusDeclined` (`L-56c`).
  Clicking an event (`L-58`) sends a bounded Apple Event (≤ 500 ms) to Apple Calendar (`com.apple.iCal`)
  to show that event or day; if Automation permission is denied, fall back to opening Apple Calendar
  on that date or show a non-blocking hint.

## Reminders Inbox

See [Adding To-Dos via Apple Reminders](https://culturedcode.com/things/support/articles/2803561/),
[Microsoft To Do](https://culturedcode.com/things/support/articles/7597548/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for L-60–L-63 and S-36.

- **List picker & Inbox preview (L-60, L-61, S-36).** Settings → Reminders lets the user pick one
  Apple Reminders list (“Show to-dos from”, saved in `Book.reminders`, requesting EventKit Reminders
  access on opt-in). Supports any account synced into Apple Reminders, including Microsoft To Do
  lists (`S-36`, documented in Help/Settings hint). Uncompleted eligible items from that list appear
  in Zonu’s **Inbox** under a dedicated **From Reminders** section (`view/events.blood`) with title,
  date/time preview, notes indicator and an **Import** button (plus **Import All**). They are not in
  `Book.todos` until imported.
- **Safe import — save before delete (L-62, L-62a, L-62b).** Before the very first import, show a
  one-time confirmation dialog (`zonu.restore.ask`) explaining that imported items will be deleted
  from Apple Reminders (`L-62a`). On import: create the Zonu to-do (preserving title literally — do
  **not** re-parse title dates into Deadlines — mapping Reminder due date to `when`, alarm time to
  `remind`, notes to `note`, and importing any Reminders tags by `std.text.eq_fold` / creating
  missing tags per 11 for `L-62b`; note EventKit public-API tag access on macOS 15+ is [unverified]
  and should gracefully degrade to `#tag` extraction if unexposed). If the item has a start date,
  apply 06’s Inbox-exit rule so it lands in Inbox’s transient “Moved out of the Inbox” section.
  **Atomicity rule:** refuse import if `!writable || restore`; commit to `a.book`, run an fsynced
  `Home.save(a.book, true)` in `events.blood`’s `turn`, and **only after `.Ok(_)`** call
  `zonu_events_delete` in EventKit. If saving fails, leave the Reminder untouched and roll back. If
  EventKit deletion fails after save, keep the Zonu to-do and warn once so nothing is lost.
- **Filtered-out reminders (L-63).** Hide (never offer or delete) reminders with geofence/location
  triggers, messaging triggers (“remind me when messaging”), attachments, subtasks, recurrence rules
  or shared-list assignees so rich Reminders data is never silently lost. Flags and priorities are
  ignored (not exposed or mapped).

## Whole-database Import From Reminders (S-30)

See [Importing Data From Apple Reminders](https://culturedcode.com/things/support/articles/1477596/)
and [3.10 Mac post](https://culturedcode.com/things/blog/2019/10/things-for-macos-catalina/).
Offer **File → Import from Reminders…** (or a button beside `File → Import…`). Prompts via
`zonu.restore.ask` with an “Include completed” checkbox, then reads all top-level Reminders lists
(excluding list groups/folders per Things 3; exact macOS 15 EventKit group-exclusion behaviour is
[unverified]) into an isolated `core/import.blood:Found`, mapping each list to a project (`List`),
due dates to `when`, alarms to `remind` and tags per `L-62b`, flattening subtasks, dropping repeat
schedules, URL-field values, image attachments, flags and priorities, and showing a summary of
skipped/dropped fields before merging via `core/import.blood:merge` (one 05 undo step, respecting
`core/import_limits.blood`). **Copy only** — never deletes anything from Apple Reminders.

## Parked for the Apple developer account

Ad hoc builds can run EventKit and Apple Events (`apple-later`), but macOS may re-prompt TCC
permissions after rebuilding (`TN3127`); test across two ad hoc builds. Shipping hardened-runtime
Developer ID builds requires `com.apple.security.personal-information.calendars`,
`com.apple.security.personal-information.reminders` and `com.apple.security.automation.apple-events`
entitlements, which `releases/archive.sh:60-61` refuses today: leave that change to the Developer ID
pass in [the parked work](../things3.md#parked-waits-for-the-apple-developer-account).

## Acceptance checks

Test EventKit permission denied/restricted/revoked states, declined/all-day/multi-day/midnight-end
and DST event bucketing, past-event greying on tick, contrast adjustment in light/dark mode,
`L-63` exclusion filter, **save-before-delete failure injection** (disk save error must leave
Reminder intact in EventKit; EventKit delete error must preserve Zonu to-do), `L-62a` one-time
warning, `S-30` full import + undo + `core/import_limits.blood` bounds without touching Reminders,
and `view/fits_tests.blood` on the updated Settings tabs in English, German and `.Long`.
