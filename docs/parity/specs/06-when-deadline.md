# 06 · When and Deadline

Use the 51 IDs below to look up the Source column in [the comparison](../things3.md#lists-and-views).
The interaction rules here are for Zonu. In particular the date arithmetic, wording and defaults are ours.

## Build order

After 01–05, add `core/when.blood` and reuse `view/when.blood`, `core/draft.blood`, `core/quick.blood`,
`core/dates.blood` and `core/clock.blood`. Use 03's membership function everywhere, including counts and
`core/badge.blood`. Only 03 changes `Place`. Follow the [shared-file order](../things3.md#shared-files-and-how-to-stay-out-of-each-others-way).

- One nested message and short arm in `core/app.blood`. Keep date logic portable. Pass the local day,
  clock, date order and first weekday in from the host. Use 06's block in `core/words.blood` for English and German.
- Take `view/page.blood` and `view/rows.blood` after 04 and before 13. Preserve the header, tag and event
  slots. Agree with 04 on selectable project rows and controls for 08/09 before handing off to 13.
  Supply actions to 08's to-do menu and counts to the sidebar owner. Leave `core/pick.blood` alone.
- Share the picker with 09 (project), 13 (card) and later 15 (Quick Add). 07 owns the other date pages,
  grouping and manual order. `Book.today` is one ordered sequence of IDs for both sections.
  12 owns new repeat rules. Use 24's scale and colours, adding named light/dark values only at the end
  of `view/look.blood`. Navigation is instant, motion at most 200 ms.

## What shows up today

[Lists](https://culturedcode.com/things/support/articles/4001304/) and
[scheduling](https://culturedcode.com/things/support/articles/2803579/) cover L-03, L-04, L-23,
T-06, T-07, T-43, T-44, T-45 and T-46. The exact carry-over presentation in L-22 is [unverified].

Use the [saved fields](../../data-format.md#added-after-030) from #73. `Todo.when` and `List.when` are
`Option<When>`. Absence means undecided, `Anytime` is explicit, `Someday` parks the item, and
`Day { day, evening }` holds the start. `due` remains the independent Deadline. Both dates use local days
since 1970. Never convert a date on load.

- An open item belongs in Today once either its start day or deadline is today or earlier. Include actual
  repeat occurrences, never templates. Show it once, even if both dates qualify. A deadline wins visibility
  even with a later start or Someday. 08 keeps finished items awaiting logging visible but out of counts.
- Only a `Day` for today with `evening` set goes into This Evening at the bottom, under a crescent.
  Hide an empty section. Tomorrow the same saved value shows in ordinary Today. Leave the saved day alone.
  Use a distinct Today mark outside Today. Keep `Todo.starred` for importance and hide empty Starred.
- An undecided item outside Inbox is available like Anytime. Today items with an active start also appear
  in Anytime. Future starts and Someday wait outside Anytime, muted below active project items. Keep
  independent deadlines available to 07. Respect 09's project visibility.

**Inbox (L-21a, L-43a).** Share 03's exit rule with Move. Assigning a day, Someday or explicitly choosing
Anytime files an Inbox item in the global loose list (`List.loose = .Some(.Yes)`, `folder = 0`).
Use 03’s shared start and loose-list helpers, clearing any invalid heading. Treat an explicit Anytime
choice separately from clearing an already absent start, which is a no-op. A deadline alone leaves
Inbox membership unchanged. Repair an Inbox item with a saved start through 03’s same exit rule.
While in Inbox, keep departed IDs once at the bottom under “Moved out of the Inbox”, editable and
excluded from its counts. Remove on return, deletion or logging. Clear on navigation away.

**Countdown (T-49).** Show days left by a flag, then Today, then days overdue. Use red on the due day
and after it. Only a passed deadline is overdue. Mute finished rows. Count open Inbox items due today or
earlier in red alongside the total. Keep the Dock's Due option strictly overdue. Exact overdue wording and the
Inbox colour threshold in Things are [unverified]. See the [Mac notes](https://culturedcode.com/things/support/articles/1100684/).

**New in Today (L-41, L-42).** On launch, wake and local day changes in `main.blood`, compare membership
before and after the change. `Book.seen_day` is the optional last day Today was viewed. Record it when
Today is shown, including across midnight while visible. Use a separate in-memory last processed day.
On a cold start compare with the last view, skipping first-run backlog and entries created or manually
scheduled into Today on or after their arrival day. For a missed interval use the first qualifying date.
Record explicit acknowledgement in `Todo.changed` so the next launch can distinguish it from a new arrival.
Set `Todo.fresh = .Some(.Yes)` once on automatic entry, including a new repeat arriving today.
Show a dot only in Today. A later deadline on an already present row adds no dot. Acknowledging with
⌘T, setting a reminder, rescheduling, leaving Today or finishing clears the mark. Preserve acknowledgements
across restart. Recompute on a clock reversal without rewriting dates or replaying arrivals. There is no
`List.fresh`. See the [release notes](https://culturedcode.com/things/support/articles/2409121/).

## Choosing a date

Use the [date keys](https://culturedcode.com/things/support/articles/2785159/) through `core/keys.blood`.
Activate its reservations. Classic keeps ⌘E for Mail. Respect overrides, text editing and composition.
From a row, an open item, the add bar or a selection, target stable IDs or the draft. Right-click inside
a selection keeps it. Disable actions on historical and trashed items. Show mixed values as mixed.
Commit one change for all targets through 05, with no undo entry for cancellation or a no-op.

| Rows | Action | Result |
| --- | --- | --- |
| T-51, T-52, T-53, K-31 | ⌘S, calendar on hover or in card, When in menu | Focus typed input. Offer Today, This Evening, Someday, scrollable months, jump to today, Add Reminder and Clear. |
| K-32, K-33 | ⌘T, ⌘E | Set today with evening off or on respectively. ⌘T also accepts several new arrivals. |
| T-47, K-34, K-35 | ⌘R for Anytime, Clear or hover × to remove a start, ⌘O for Someday | Keep the deadline. Clearing never sends an item back to Inbox. |
| K-36, K-37, K-38, K-39 | ⌃] / ⌃[, add ⇧ for a week | Shift each start separately. Count forward from today if absent or stale. With only a deadline count back from it. No backward shift without a base. Stop at today, clear evening on a changed day. |
| T-54, K-40 | ⇧⌘D, flag or Deadline in menu | Same calendar, today preselected for a new deadline. Dates and Clear only. Leave When and alarms alone. |
| K-41, K-42, K-43, K-44 | ⌃. / ⌃, add ⇧ for a week | Shift each deadline from its actual day. Forward without one starts from the later of today and the start. Backward stops at today and skips absent or already due dates. |

Tab moves between controls. Arrows walk days (vertical by weeks) or results. Return takes the highlighted
choice. Clicking a day commits and closes. Show “No Results” for invalid input and disable Return there.
Escape or an outside click discards pending edits and restores focus. Revalidate targets and relative
dates if the day changes while the picker is open.

**Reminders (T-08, T-57).** [Add a time](https://culturedcode.com/things/support/articles/2803585/) before
choosing the day or type both. A new reminder requires a start day. Moving it keeps the local time of day.
Store `remind` in local minutes. Mark a newly set past time as already delivered. `Todo.reminded` is a
boolean, `List.reminded` an optional `Mark`. Removing a time keeps the day. Before losing reminders on
Clear or Someday ask once with the affected count. Cancel changes nothing. A reminder on the start day belongs to the start.
A reminder on another day or without a start day stands on its own. Changing the start leaves it alone
until a start on the reminder’s day adopts it. Ask before moving a pending reminder from today to another
day, counting snoozes by the day they will ring. Show the count and destination in the same question,
including when converting deadlines. Warn if a new date is in the past and the reminder will no longer ring.
Reconcile snoozes and pending/delivered notices via #76's `core/remind.blood`
and `remind.blood`, including undo. Never rewrite a series' usual time from a snooze.

**Edit → Convert Deadlines to Start Dates (decision 1).** For picked to-dos with deadlines, show how many
existing starts would be replaced. On confirmation move each deadline into a non-evening `Day`, clear
`due` and use the same Inbox and reminder rules. Undo restores all dates, list membership and marks.
Guard repeat edits and conversion until they preserve the series. On main, `Todo.set_due(.None)` drops
the rule and `Todo.occurrence` needs `due`. Explain skipped repeats and keep their dates and rules intact
until 12 supports start-based repeats. Keep existing repeat capture working.

## Reading dates

[Typed dates](https://culturedcode.com/things/support/articles/9780167/) work for new and existing items
(T-65). Reuse the English and German reader. A picker accepts partial words and offers alternatives.
In titles keep `zonu.quick.parse` conservative. Highlight complete phrases in purple, leave ambiguous prose
alone and protect 11's hashtag spans. Respect explicit picker values and preserve literal titles and dates
in Zonu exports.

**Title dates (decision 7).** A date typed in a title stays the Deadline, as on main and in 03 (#84):
“Call Mum tomorrow” is due tomorrow. When is set through the picker, the keys or the place it is added to.
A time typed with it rings on that day without setting a start, also as today. The start day that a new
reminder needs is a rule of the picker. The same holds in the add bar, Quick Add and ordinary pasted titles.

| Rows | Picker examples and interpretation |
| --- | --- |
| T-58 | `tod`, `tom`, `sat`, `au`, `in fou` suggest matching dates or intervals. Rank exact matches first. |
| T-59a, T-59b | `this evening`, `tonight`, `heute Abend` set evening without inventing a time. `someday` or `irgendwann` parks it. When only. |
| T-59c, T-59d | `tues` selects the next Tuesday. `next week` starts on the next first weekday, using `Prefs.week_start` (Monday 0) or the Mac default. |
| T-60a, T-60b | `17d`, `3w`, `2mo`, `1y` count calendar units. `17d from jul9` and `jul9 + 17d` agree. Clamp month ends. |
| T-61 | Read `10-3` in the Mac's regional order. Reject impossible dates. Roll a yearless date forward to its next valid occurrence. |
| T-62, T-62a, T-62b | `wed jul` lists matching Wednesdays in order. `3rd wed jul 2027` and `last fri jul` select one. Reject a missing fifth weekday. |
| T-63a, T-63b, T-63c | `2p` means the next 14:00. `10-3 9` includes an hour. In 12-hour mode offer both plausible times with the likely future one first. Honour explicit times and days. When only. |

Test data integrity at conversion, mixed reminder cancellation, same-day acknowledgement after relaunch,
missed midnight and repeat preservation. Check focus, contrast and VoiceOver on the rendered picker.
