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
  past-event greying (`L-56b`, driven by the 10 s `.Tick` of `main.blood`), Reminders eligibility
  filtering (`L-63`), single-item import (`L-62`, `L-62b`) and whole-database `Found` construction
  for `core/import.blood:merge` (`S-30`, exposing `finish` for shared validation/limits). Keep one
  nested message and short arm in `core/app.blood`, and English/German strings in 22’s block of
  `core/words.blood`.
- **`view/`.** Add `view/events.blood` wired from `view/row_slots.blood` (`calendar()` provider and
  `extra()` renderer) for quiet calendar-event rows and Inbox’s “From Reminders” preview section.
  Put events (`S-14`) and Reminders (`S-15`) on **one** new page in `core/settings.blood` and
  `view/settings.blood`, titled **Calendar** / **Kalender** with a heading for each part (decided:
  one tab for both, `WIDE` stays 520). “Kalender & Erinnerungen” needs 161 pt in the title bar, and
  there are 135. A ninth symbol of 36 pt leaves 99, too few for “Intelligente Listen” (117): let all
  symbols share the 288 pt they take today, as #90 does for Sync. Scroll the lists, the page height is
  fixed. Open a new dropdown in the Settings window (`Win.Settings` in `main.blood`). Append named light/dark
  colours only in `view/look.blood`. Motion stays within 200 ms.
- **`mac/` and host glue.** Implement `zonu_events_*` in reserved `mac/events.m` (already in
  `package.blood`) and add `"EventKit"` to its `frameworks`. Wrap it in new `events.blood` (`extern
  service Events`, uncommenting `zonu.events.Events` in both service lists of `main.blood`). Observe
  `EKEventStoreChangedNotification` and call `zonu_wake()` to refresh (`L-59`). Write
  `NSCalendarsFullAccessUsageDescription` and `NSRemindersFullAccessUsageDescription` in English and
  German in `mac/bundle.sh`, with the channel’s name. 15 already writes `NSAppleEventsUsageDescription`
  there, about Quick Add only: extend both texts to opening Calendar.
- **Saved fields & sync.** `Book.calendars: Vec<str>` and `Book.reminders: Option<str>` already
  exist, with repair, tests and sync (`docs/sync.md`: the choices sync, access stays with each Mac).
  EventKit’s identifiers belong to one Mac and can change after a full sync (`EKCalendar.h`). Keep an
  ID this Mac doesn’t know untouched in `Book`, show nothing for it and let the page ask for a choice.
  Never pick another list by itself. Whether the one-time deletion warning (`L-62a`) was answered is a
  device-local flag in `NSUserDefaults`, keyed by folder scope as in `mac/remind.m` (decided: no new
  saved field, no model pull request).

## Calendar events

See [Connecting Your Calendars](https://culturedcode.com/things/support/articles/2803583/),
[calendar troubleshooting](https://culturedcode.com/things/support/articles/2978194/),
[3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/),
[MacStories](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for L-54–L-59.

- **Read-only EventKit bridge (L-54, L-55, L-59).** Off until enabled in Settings → Calendar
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

- **List picker & Inbox preview (L-60, L-61, S-36).** Settings → Calendar lets the user pick one
  Apple Reminders list (“Show to-dos from”, saved in `Book.reminders`, requesting EventKit Reminders
  access on opt-in). Supports any account synced into Apple Reminders, including Microsoft To Do
  lists (`S-36`, documented in Help/Settings hint). Uncompleted eligible items from that list appear
  in Zonu’s **Inbox** under a dedicated **From Reminders** section (`view/events.blood`) with title,
  date/time preview, notes indicator and an **Import** button (plus **Import All**). They are not in
  `Book.todos` until imported. They count on the Dock only where the badge counts the Inbox (`S-06`).
- **Safe import — save before delete (L-62, L-62a, L-62b).** Before the very first import, show a
  one-time confirmation dialog (`zonu.restore.ask`) explaining that imported items will be deleted
  from Apple Reminders (`L-62a`). On import: create the Zonu to-do (preserving title literally — do
  **not** re-parse title dates into Deadlines — mapping Reminder due date to `when`, alarm time to
  `remind`, notes to `note`, and importing any Reminders tags by `std.text.eq_fold` / creating
  missing tags per 11 for `L-62b`; EventKit’s public headers name no tags, so how Things reads them is
  [unverified]; without them, take only `#words` in the title). If the item has a start date,
  apply 06’s Inbox-exit rule so it lands in Inbox’s transient “Moved out of the Inbox” section.
  **Atomicity rule:** refuse import if `!writable || restore`; commit to `a.book`, run an fsynced
  `Home.save(a.book, true)` in `events.blood`’s `turn`, and **only after `.Ok(_)`** call
  `zonu_events_delete` in EventKit. If saving fails, leave the Reminder untouched and roll back. Read
  the entry again before deleting: if its `lastModifiedDate` changed since the import, keep it. If
  deleting fails, keep the Zonu to-do and warn once. **No undo step:** undoing would remove the only
  copy left. Whoever doesn’t want the to-do deletes it, and it goes to the Trash (08).
- **Filtered-out reminders (L-63).** Things hides reminders with a place, attachments, subtasks or a
  repeat, those for messaging a person and those from “Siri, remind me of this”. EventKit’s public
  headers show places (`EKAlarm`), repeats, attendees and the `URL`: never offer or delete an entry
  that has one. They name nothing for the rest, so how Things tells is [unverified]. Settle this with
  a throwaway app **before** building the delete. If Zonu can’t tell either, the `L-62a` warning
  names these kinds, so that nobody picks a list that holds them.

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
entitlements, which `releases/archive.sh` refuses today: leave that change to the Developer ID
pass in [the parked work](../things3.md#parked-waits-for-the-apple-developer-account).

## Acceptance checks

Write tests only for what could lose data: **save-before-delete failure injection** (a disk error must
leave the Reminder in EventKit, a failed delete must keep the Zonu to-do, an entry edited meanwhile
stays), no undo of a single import, the `L-63` filter, the `L-62a` warning before the first delete,
`S-30` full import + undo + `core/import_limits.blood` bounds without touching Reminders. Check by hand:
denied and revoked access, declined, all-day, multi-day and midnight-end events, clock changes, greying,
contrast in light and dark, and `view/fits_tests.blood` for the Settings page.
