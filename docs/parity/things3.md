# Parity with Things 3

This page compares Zonu with Things 3 for the Mac, feature by feature, and plans the work that closes the gap. Things 3 is
the benchmark: the goal is that everything a person does there can be done in Zonu, with the same keys and the same
flow, and that Zonu keeps a light accent of its own.

- **Zonu** as of version 0.3.0 (`main` at `c368247`, 31 December 2026), read from the code. Nothing here was measured in a
  running app.
- **Things 3** as of version 3.26 (December 2026), read from Cultured Code's public support pages, release notes and blog,
  and from published reviews. Every row names its source. Rows marked `[unverified]` describe behaviour that no fetched
  page states word for word; rows marked `[archived]` cite a copy in the Wayback Machine.
- Terms such as Inbox, Today, This Evening, Upcoming, Anytime, Someday, Logbook, Quick Entry, Type Travel and Magic Plus are
  used here as Cultured Code uses them, so that each row can be checked against its source.

Zonu isn't affiliated with Cultured Code. Things is their product and their trademark. Zonu uses none of its code,
pictures, icons, sounds or texts, and this page proposes none: it lists what the app *does*, and
[Interface direction](#interface-direction) says what Zonu draws for itself.

[docs/parity.md](../parity.md) stays the record of the design Zonu started from. Where the two pages disagree about
where Zonu is going, this one is newer.

## Contents

- [Scorecard](#scorecard)
- [How to read the tables](#how-to-read-the-tables)
- [Decisions](#decisions)
- The tables: [Lists and views](#lists-and-views) · [Areas, projects, headings and tags](#areas-projects-headings-and-tags) · [To-dos, dates and repeats](#to-dos-dates-and-repeats) · [Quick Entry, navigation and windows](#quick-entry-navigation-and-windows) · [Keyboard shortcuts](#keyboard-shortcuts) · [Automation and system integration](#automation-and-system-integration) · [Settings, appearance, import, export and print](#settings-appearance-import-export-and-print) · [iPhone, iPad, Watch and Vision](#iphone-ipad-watch-and-vision)
- [Where Zonu has more](#where-zonu-has-more)
- [Candidates to leave out](#candidates-to-leave-out)
- [Interface direction](#interface-direction)
- [Build plan](#build-plan)
  - [The chunks](#the-chunks) · [Order](#order) · [Shared files](#shared-files-and-how-to-stay-out-of-each-others-way) ·
    [Additions to the saved file](#additions-to-the-saved-file) · [Parked](#parked-waits-for-the-apple-developer-account) ·
    [Keeping the core portable](#keeping-the-core-portable)
- [Sources and method](#sources-and-method)

## Scorecard

**729 rows.** 47 present, 157 partial, 525 missing.

| Area | Present | Partial | Missing | Rows |
| --- | ---: | ---: | ---: | ---: |
| [Lists and views](#lists-and-views) | 3 | 22 | 49 | 74 |
| [Areas, projects, headings and tags](#areas-projects-headings-and-tags) | 4 | 20 | 50 | 74 |
| [To-dos, dates and repeats](#to-dos-dates-and-repeats) | 13 | 45 | 58 | 116 |
| [Quick Entry, navigation and windows](#quick-entry-navigation-and-windows) | 7 | 21 | 50 | 78 |
| [Keyboard shortcuts](#keyboard-shortcuts) | 10 | 34 | 91 | 135 |
| [Automation and system integration](#automation-and-system-integration) | 0 | 2 | 187 | 189 |
| [Settings, appearance, import, export and print](#settings-appearance-import-export-and-print) | 9 | 12 | 19 | 40 |
| [iPhone, iPad, Watch and Vision](#iphone-ipad-watch-and-vision) | 1 | 1 | 21 | 23 |
| **All** | **47** | **157** | **525** | **729** |

What the 682 partial and missing rows wait for:

| Waits for | Rows | Of them P0 | P1 | P2 |
| --- | ---: | ---: | ---: | ---: |
| Nothing: in the [build plan](#build-plan) | 568 | 80 | 224 | 264 |
| The Apple developer account ([parked](#parked-waits-for-the-apple-developer-account)) | 39 | 0 | 8 | 31 |
| Sync between devices, or a server | 11 | 0 | 4 | 7 |
| An app for iPhone, iPad, Watch or Vision | 41 | 0 | 5 | 36 |
| A decision: [candidates to leave out](#candidates-to-leave-out) | 23 | 0 | 0 | 23 |

Of the 568 rows in the build plan, 156 are partial and 412 missing. The plan assumes the 24 marked `apple-later` can be
developed with ad hoc signing, though macOS may ask for permission again after an update.

## How to read the tables

| Column | Meaning |
| --- | --- |
| **ID** | Stable name of the row. The letter is the area: `L` lists, `P` projects, areas, headings and tags, `T` to-dos, dates and repeats, `Q` Quick Entry, navigation and windows, `K` keyboard shortcuts, `A` automation and integration, `S` settings, import, export and print, `M` iPhone, iPad, Watch and Vision |
| **In Things 3** | What it does there. In the rows, "the reference app" means Things 3 |
| **Zonu** | `present`: a person can do the same thing today, even if Zonu names it differently. `partial`: part of it is there, and the next column says what is missing. For a shortcut, `partial` means the function exists on another key. `missing`: not there |
| **P** | `P0`: part of the daily loop; without it Zonu can't be used the way Things is. `P1`: regular users expect it and notice within weeks. `P2`: rare, a detail, or cosmetic. `skip?` after it marks a [candidate to leave out](#candidates-to-leave-out) |
| **Needs** | What the row waits for. `—`: nothing. `apple`: the Apple developer account (signing with a Developer ID, a team, an entitlement, a sandboxed extension, or an interface that needs Swift and the full Xcode). `apple-later`: can be developed with ad hoc signing, though permissions may need renewing after an update. `sync`: sync between devices, which is built separately. `iOS`, `watch`, `vision`: an app for that device. `server`: a service that somebody runs |
| **Chunk** | The part of the [build plan](#the-chunks) that delivers the row. `—`: nothing to build. `parked`: waits for what **Needs** names. `skip?`: proposed to be left out |
| **Source** | Where the behaviour of Things is documented |

Code is named as `file:line`, as it was at the commit above.

## Decisions

These change what several chunks build. Decisions 1 to 10 were taken on 31 December 2026. Decision 11 is open.

| # | Question | Decision | Why |
| --- | --- | --- | --- |
| 1 | Zonu has one date, `due`. Things has two: When (the day to start) and Deadline (the day it must be done). Which of them is `due`? | `due` stays the **Deadline**, and a new field holds When. A to-do that is due today still appears in Today, as a Deadline does in Things | [data-format.md](../data-format.md) promises that a saved field never changes its meaning, and the sync format can't change one either. Version 0.3.0 keeps showing existing to-dos correctly. An item in the Edit menu can turn the due dates of the picked to-dos into start dates for whoever used them that way |
| 2 | Six of Zonu's shortcuts mean something else in Things: ⌘1 and ⌘2 (sidebar; there Inbox and Today), ⌘D (complete; there duplicate), ⌘E (mail; there This Evening), ⌘L (new list; there Show in Project), ⇧⌘C (copy the list; there a new checklist item) | The keys of Things are the default set. Today's stay as a second set called Classic in Settings → Shortcuts, and single keys can be changed | Parity of the hands is the point of the exercise. One table of keys ([chunk 01](#the-chunks)) makes both sets and changeable keys cheap: today the keys are written in three files. ⌘D then does nothing until duplicating exists, so that an old habit doesn't make copies. ⌘3, which [parity.md](../parity.md) keeps for a mini window, goes to Upcoming. [Keys that collide](#keys-that-collide) has all thirteen cases |
| 3 | A to-do opens in a panel at the right. In Things it opens in place, inside the list | The to-do opens in place ([chunk 13](#the-chunks)). Files and comments, which Things doesn't have, move into the opened to-do. The panel goes | Opening in place is the centre of how Things feels, and a narrow window ([chunk 26](#the-chunks)) has no room for a panel |
| 4 | Folders and lists, or areas and projects? | A folder becomes an area and a list becomes a project that may never be completed. Both keep their place in the saved file | Nothing has to be converted, and 0.3.0 still reads the file. An area needs one thing a folder lacks: to-dos of its own. They live in a list of the area that the sidebar doesn't show |
| 5 | The star and the Starred list have no counterpart in Things | Both stay as Zonu's own, with Starred hidden until something is starred | It is part of where Zonu comes from, and it costs nothing |
| 6 | `#words` in a title are Zonu's tags. Things has tags as data: named once, nested, on projects and areas too | Tags become data ([chunk 11](#the-chunks)). Typing `#word` in a title stays as the quick way to give one, and the word then leaves the title | Renaming, nesting and inheritance need tags that exist apart from a title |
| 7 | Zonu reads "tomorrow at 5" in the title. Things reads dates only in its When and Deadline fields | Zonu keeps reading the title, and reads the same words in the new When and Deadline fields. A date in a title stays the Deadline | Reviews name the missing title parsing as a weakness of Things ([PCMag](https://au.pcmag.com/productivity/95231/things-3)) |
| 8 | Colours. Controls take the Mac's accent colour and dates, links and tags are a fixed blue (`view/look.blood:106`, `:157`). The brief for this work asks for warm neutral grounds and a purple accent | Purple for what acts and for what Zonu understood (typed dates, found tags). Controls that belong to the system keep the Mac's accent. [Chunk 24](#the-chunks) applies it | It changes every picture of the app, so it changes once |
| 9 | Version 0.3.0 opens a newer file, but drops what it doesn't know the next time it saves | From [chunk 02](#the-chunks) on, Zonu keeps the fields it doesn't know and writes them back unchanged. 0.3.0 itself still drops them: whether that gets a note in the release notes or a 0.3.1 that keeps them too is decided at the first release with new fields | Going back to an older version would otherwise lose start dates, tags and headings without a word. See [Additions to the saved file](#additions-to-the-saved-file) |
| 10 | Names. Some of Things' names are ordinary words (Inbox, Today, Upcoming, Anytime, Someday, Logbook, Trash, area, project, heading, tag, deadline). Others were coined for it (Magic Plus, Type Travel, Jump Start, Slim Mode, Things Cloud, Mail to Things) | Zonu uses the ordinary words. The coined ones get names of Zonu's own; Quick Add keeps its name | Their names are theirs |
| 11 | The [candidates to leave out](#candidates-to-leave-out) | **Open.** To go through the list once | Each is one line |

## Lists and views

### Default lists

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| L-01 | Built-in lists (also P-55) | Inbox, Today, Upcoming, Anytime, Someday, Logbook and, on the Mac, Trash stand at the top of the sidebar. They cannot be renamed, removed or reordered. | partial | Inbox, Starred, Today, Week, All, Completed in a fixed order (`core/settings.blood:15` `SMART`), and each smart list can also be hidden. No Upcoming, Anytime, Someday, Logbook or Trash as such. | P0 | — | 03 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [default lists](https://culturedcode.com/things/support/articles/4001304/), [AppleScript](https://culturedcode.com/things/support/articles/4562654/) |
| L-02 | Inbox | Collects unsorted to-dos until they are moved to a list or given a future start date. | partial | Quick Add defaults to the permanent Inbox (`core/bar.blood:31`, `core/model.blood:5`). Choosing a date leaves the to-do there because membership depends only on its list ID (`core/app.blood:413`, L-21). | P0 | — | 03 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| L-03 | Today | Filter across the whole app: every to-do whose start date, deadline or repeating rule falls on today. | partial | Every open to-do with `due` today or earlier, repeats included (`core/app.blood:411` `Place.includes`). No start date, so nothing can be planned for today without looking due. | P0 | — | 06 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [scheduling](https://culturedcode.com/things/support/articles/2803579/) |
| L-03a | Projects in Today | A project whose start date or deadline is today appears in Today as a row, beside single to-dos. | missing | Lists have no dates (`core/model.blood:15` `List`), and a page only draws to-do rows (`view/page.blood:328`). Needs project fields and a project row. | P1 | — | 09 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [FAQ](https://culturedcode.com/things/support/articles/2967034/) |
| L-04 | This Evening | Section with a moon at the bottom of Today for what is left for later the same day; set in When. | missing | “Tonight” in a typed title only sets due today and a reminder at 19:00 (`core/quick.blood:171` `hours`). Needs a saved evening mark, a section in Today and a When entry. | P0 | — | 06 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [features](https://culturedcode.com/things/features/) |
| L-05 | Upcoming | Agenda of the future: scheduled to-dos and projects, repeating items, deadlines and calendar events by date. | partial | Week shows overdue, today and six more days (`core/app.blood:451`). Nothing after that, no future repeats, no projects, no events. | P0 | — | 07 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| L-06 | Anytime (also L-25 in part) | Active to-dos, including Today’s, appear here. Future starts and Someday items stay out. An active to-do with a future deadline also appears in Upcoming (L-27). | partial | All shows every open to-do, whatever its date (`core/app.blood:417`), Inbox included. Nothing can be hidden for later, because start dates and Someday don’t exist. | P0 | — | 07 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [scheduling](https://culturedcode.com/things/support/articles/2803579/) |
| L-07 | Someday (also L-26 in part) | Holds to-dos and projects without a plan. They stay out of Anytime and Upcoming until activated. Dashed outlines distinguish their checkboxes and progress circles. | missing | No state for it in `Todo` (`core/model.blood:65`) and no place (`core/app.blood:6` `Place`). A list of one’s own called “Someday” would still fill All and the counts. | P0 | — | 07 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [waiting to-dos](https://culturedcode.com/things/support/articles/2237050/) |
| L-08 | Logbook | Keeps every completed or canceled to-do and project indefinitely. | partial | Completed holds all done to-dos (`core/app.blood:462`), without limit. Missing: canceled to-dos and finished projects, since neither state exists. | P0 | — | 08 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| L-09 | Trash | Mac only: deleted to-dos and projects go to a sidebar list and stay there until it is emptied. | missing | Deleting is final except for ⌘Z until Zonu quits and the backups (`core/many.blood` `remove_todos`). Needs a saved trash, a place and a sidebar entry. | P1 | — | 08 | [FAQ](https://culturedcode.com/things/support/articles/2967034/), [AppleScript](https://culturedcode.com/things/support/articles/4562654/) |
| L-10 | Later Projects | Sidebar entry “x later projects” that opens a list of inactive projects (scheduled for later or in Someday). | missing | Every list always stands in the sidebar (`core/arrange.blood:78` `Book.lines`), as none can be inactive. Belongs under the lists in `view/sidebar.blood:59`. | P1 | — | 09 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |

### Special lists

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| L-15 | Tomorrow | To-dos, repeats, deadlines and events of the next day. Opened by name in Quick Find, View → Go To, or `things:///show?id=tomorrow`. | partial | `/tomorrow` in search finds what is due tomorrow (`core/search.blood:14` `COMMANDS`), and Week has a section for it. Existing repeat occurrences count. There is no separate page, menu entry, projection of future repeats or calendar integration. | P1 | — | 07 | [3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/), [Quick Find](https://culturedcode.com/things/support/articles/2803584/), [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| L-16 | Deadlines (also L-39) | Every item with a deadline, passed or coming, in order of date and in dated sections. Includes repeating templates since 3.23. Id `deadlines`. | partial | Week shows overdue and seven days by date, and `/overdue` finds late ones (`core/search.blood:14`). Nothing lists all due dates; Sort by due date works in one list only. | P1 | — | 07 | [3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/), [Quick Find](https://culturedcode.com/things/support/articles/2803584/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |
| L-17 | Repeating (also L-28 in part) | All repeating templates together with their copies in one list. Id `repeating`. | missing | Repeating to-dos only show an arrow in their row (`view/page.blood:404`). No list and no search command for them; there are no templates apart from the to-do itself. | P1 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/), [3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |
| L-38 | Order of the Repeating list | Loose items first, then by project or area. Soonest next occurrence first; paused and waiting templates last. | missing | Follows from L-17. Pausing doesn’t exist either (`core/model.blood:52` `Repeat`). | P2 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/) |
| L-18 | All Projects (also P-29) | Overview of every open project, active or later. Found by name in Quick Find, in View → Go To, or by the id `all-projects`. | missing | The sidebar names all lists (`view/sidebar.blood:59`), but no page shows them as rows with progress and dates. New place beside `core/app.blood:6`. | P1 | — | 09 | [3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/), [Quick Find](https://culturedcode.com/things/support/articles/2803584/), [stuck to-dos](https://culturedcode.com/things/support/articles/8491676/) |
| L-18a | Show Logged Projects toggle | A line in All Projects that adds the finished projects; it can be chosen from the keyboard (3.11.1). | missing | No finished lists and no such page. The “N completed items” pill (`view/page.blood:275`) is the pattern to reuse. | P2 | — | 09 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-18b | New project inside All Projects | A toolbar button in All Projects adds a project straight into that list. | missing | New lists start from “+” under the sidebar or ⌘L (`view/sidebar.blood:28`). The page itself doesn’t exist. | P2 | — | 09 | [3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-19 | Logged Projects | Only the completed and canceled projects of the Logbook, without single to-dos. Id `logged-projects`. | missing | Lists can’t be completed, only deleted (`core/model.blood:402` `remove_list`). | P2 | — | 08 | [3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/), [Quick Find](https://culturedcode.com/things/support/articles/2803584/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### What belongs where

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| L-21 | Leaving the Inbox | A to-do leaves the Inbox once it gets a project, an area or a future start date. Move → No Project sends it to Anytime without filing it in a project. | partial | Moving it to a list takes it out (`core/many.blood:189` `move_all_to_list`). A due date leaves it in Inbox. It can also appear in Today or Week if the date falls within their range. | P0 | — | 03 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [scheduling](https://culturedcode.com/things/support/articles/2803579/) |
| L-21a | “Moved out of the Inbox” section | What has just left stays in a section at the bottom of the Inbox until another list is opened, so it can still be edited. | missing | The row disappears at once. `App.lingering` keeps ticked rows for 180 ms (`core/pick.blood:236`) and is the nearest thing to build on. | P2 | — | 06 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-22 | Unfinished items stay in Today | What wasn’t finished yesterday is still in Today, not marked late unless its deadline has passed. | partial | It stays (`core/app.blood:411`), but as overdue: red date and red count (`core/model.blood:200` `is_overdue`). Needs a start date apart from the deadline. | P0 | — | 06 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) [unverified] |
| L-23 | Evening lasts one day | This Evening only counts while the start date is today. The next day the item stands in normal Today again. | missing | No evening mark exists (L-04). The rule belongs where Today is worked out, `core/app.blood:411`. | P1 | — | 06 | [Shortcuts](https://culturedcode.com/things/support/articles/9596775/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |
| L-24 | Future to-dos wait | A to-do with a future start date is only in Upcoming and under the later items of its project, until it moves to Today by itself. | partial | A later due date keeps it out of Today and it arrives on its day (`core/app.blood:411`). Until then it still stands among the active ones in All and in its list. | P0 | — | 07 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [scheduling](https://culturedcode.com/things/support/articles/2803579/) |
| L-25 | Star on Today’s items in Anytime | In Anytime, to-dos that are also in Today carry a yellow star in front. | missing | All shows no such mark. Zonu’s star means “important” (`core/model.blood:65`), so this needs another sign. | P1 | — | 07 | [default lists](https://culturedcode.com/things/support/articles/4001304/) |
| L-26 | Someday items of active projects | Someday lists these to-dos in a section that opens and closes; it starts open and remembers its state (3.7.4). | missing | No Someday (L-07) and no sections that fold: titles are plain pills (`view/page.blood:294` `section_title`). | P1 | — | 07 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [default lists](https://culturedcode.com/things/support/articles/4001304/) |
| L-27 | Where a deadline shows | A deadline alone leaves the to-do in Anytime, adds it to Upcoming on that day, and brings it into Today when the day comes. | partial | A due date does this: All, its day in Week, then Today (`core/app.blood:411`). In Week it is only seen up to six days ahead. | P0 | — | 07 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [scheduling](https://culturedcode.com/things/support/articles/2803579/) |
| L-31 | Later items in a project (also P-28) | Scheduled, Someday and repeating to-dos fold up under the active ones: “Show x later items” / “Hide Later Items”. | missing | A list mixes all open to-dos (`core/app.blood:446`). The pill for completed ones (`view/page.blood:275`) shows how it could look. | P1 | — | 07 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [templates](https://culturedcode.com/things/support/articles/2693493/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| L-31a | Logged items in a project (also P-27) | Completed and canceled to-dos and archived headings fold up at the bottom of the project. | partial | Pill “N completed items” shows and hides them, latest first (`view/page.blood:275`, `core/app.blood:491` `finished`). Missing: canceled ones and archived headings; it closes on every visit. | P1 | — | 08 | [headings](https://culturedcode.com/things/support/articles/2803577/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-31b | Hidden items reveal themselves | Going to an item from search or a link opens the folded section it stands in. | missing | A result opens on the results page, never in its list (`core/search.blood:183` `sections`). Needs “go to this to-do” that also unfolds. | P2 | — | 16 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Order and grouping

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| L-32 | Order by hand in a list | To-dos in a project are dragged into order, one or several. | present | Dragging, several at once, and ⌥↑ / ⌥↓ or the context menu for one (`core/pick.blood:321` `landing`, `core/app.blood:524` `can_reorder`). The keys are rows of their own. | P0 | — | — | [FAQ](https://culturedcode.com/things/support/articles/2967034/), [moving](https://culturedcode.com/things/support/articles/9651894/) |
| L-32a | Order by hand in Today | The day’s to-dos are dragged into the order they will be done, whatever project they are from. | missing | Only a list of one’s own can be reordered (`core/app.blood:524`). Needs a saved order for Today that the lists don’t share. | P0 | — | 07 | [default lists](https://culturedcode.com/things/support/articles/4001304/) |
| L-33 | Flat Today | Today is one list by default. A setting groups it by project or area in sidebar order instead, on all devices. | partial | Always grouped by list in sidebar order (`core/app.blood:431` `by_list`), so the optional form exists. The flat list and the choice are missing. | P0 | — | 07 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-33a | ⌘-click a group header | With Today grouped, ⌘-click on a project or area header opens it in a new window (3.13.9). | missing | Headers can’t be clicked (`view/page.blood:294`), and there is one main window (`host.blood:25`). | P2 | — | 27 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-34 | Next seven days, one by one | Upcoming begins with tomorrow and gives each of the next seven days its own section. | partial | Week starts with Overdue and today and goes six days on, but leaves out days without to-dos (`core/app.blood:454`). | P0 | — | 07 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [MacStories review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/) |
| L-34a | Later weeks and months | After the seven days, Upcoming groups by week and by month. The exact boundaries aren’t documented. | missing | Nothing due after six days appears in Week (`core/app.blood:454`). `core/ago.blood:5` `heading` would need month titles. | P0 | — | 07 | [MacStories review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) [unverified] |
| L-34b | Reschedule by dragging | Dragging a to-do to another day in Upcoming changes its start date. | missing | Rows in Week can be carried to a list in the sidebar but not to another day (`core/pick.blood:356` `drop`). | P1 | — | 17 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [gestures](https://culturedcode.com/things/support/articles/2803582/) |
| L-34c | New to-do on a certain day | On iPhone and iPad the plus button is dropped on a day in Upcoming; the new to-do starts on that day. | missing | What is added in Week is due today unless the text names a day (`core/share.blood:663` `place_new`). On the Mac: insert below a row of that day. | P2 | — | 13 | [MacStories review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/), [gestures](https://culturedcode.com/things/support/articles/2803582/) |
| L-35 | Grouping in Anytime | Loose to-dos first, then groups by project or area in sidebar order. Groups with nothing active are left out. | partial | All groups by list in sidebar order and leaves out empty lists (`core/app.blood:431`). Areas and their loose to-dos don’t exist, and folders aren’t shown. | P0 | — | 07 | [default lists](https://culturedcode.com/things/support/articles/4001304/) |
| L-35a | Click a group header to go there | A project or area header in Anytime, Someday or grouped Today leads to that list, and Back returns (3.15.17). | missing | Section titles are only text (`view/page.blood:294`); there is no way back either (`core/app.blood:575` `go`). | P1 | — | 07 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-35b | Next Action Steps | Mac only: View → Next Action Steps limits how many to-dos each project shows in Anytime; “Show # more items” opens the rest. | missing | All shows everything (`core/app.blood:478`). Would be a saved number and a line at the end of a group. Possible numbers aren’t documented. | P2 | — | 07 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) [unverified] |
| L-36 | Sections of the Logbook | Newest first, under Today and then under months. | partial | Completed is newest first with one section per day (`core/app.blood:462`). Old entries aren’t gathered by month, so years of them have hundreds of headers. | P1 | — | 08 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/) |
| L-36a | Exact completion date | Each entry shows its full completion date, however old (3.5). | present | The day stands above each group, with the year for older ones (`core/ago.blood:5` `heading`), and the open to-do says “Completed on …” (`view/detail.blood:578` `footer`). | P2 | — | — | [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-36b | Show More Items | The Logbook loads older entries with a button at its end. | missing | Not needed: Completed shows all of it and draws only the rows near the window (`view/page.blood:202`, `view/rows.blood`). | P2 skip? | — | skip? | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-36c | A logged project holds its to-dos | Once a project is logged, its to-dos no longer stand in the Logbook one by one (3.13.11). The count is hidden if it has none. | missing | No logged projects; every done to-do is a row of its own (`core/app.blood:462`). | P2 | — | 08 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-37 | Order of the Trash | Most recently deleted first. | missing | No Trash (L-09). Needs the time of deletion saved. | P2 | — | 08 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### New in Today

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| L-41 | Yellow dot “new in Today” | Marks items that came into Today by themselves, by start date, deadline or repeat. Only seen in Today. | missing | To-dos appear at midnight without a sign (`main.blood:237`). Needs the day an item was last seen or accepted. | P1 | — | 06 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |
| L-42 | Removing the dot | Choosing Today again (⌘T, also for several) or setting a reminder removes it. Moving the item to another date does too. | missing | Follows from L-41; the action would be one more `Act` (`core/pick.blood:10`). | P1 | — | 06 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |

### Counts in the sidebar

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| L-43 | Counts for Inbox and Today | A number of open items beside the name. Completed ones that still wait to be logged don’t count. | present | Inbox, Today and other lists count open to-dos and show late ones separately. Completed has no count (`core/app.blood:501`, `view/sidebar.blood:204`). | P0 | — | — | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-43a | Red count for deadlines | The Inbox shows a red count when it holds items with deadlines. | partial | A red pill counts late to-dos in every place (`view/sidebar.blood:204`). What is due today isn’t red yet, only from the day after (`core/model.blood:200`). | P1 | — | 06 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-43b | Counts for Later Projects and Trash | Both entries show how many items they hold. For the Trash the only written source is from before version 3. | missing | Neither entry exists (L-09, L-10). `App.count` (`core/app.blood:501`) would get two more cases. | P2 | — | 08 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) [unverified] |

### Logging and Trash

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| L-48 | When completed items are logged | Immediately, daily or manually. Until then they stay visible in their place, ticked, but no longer count. | partial | Always at once: the row stays for 180 ms, then goes under the pill of its list (`core/pick.blood:236`). Daily and manual are missing. The setting itself is S-05. | P1 | — | 08 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |
| L-49 | Log Completed | Command in the menus, and a Log Now button, that moves completed and canceled items to the Logbook. Can be undone since 3.15.10. | missing | Nothing ever waits to be logged (L-48). Would be an entry in `core/menu.blood:42` and an undo step. Its key is K-17. | P1 | — | 08 | [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-51 | Clearing the Logbook | ⌘A and Delete remove entries; on the Mac they go to the Trash first. | partial | ⌘A and ⌘⌫ in Completed delete them (`core/pick.blood:141` `pick_all`, `core/many.blood:94`). Missing: they go for good, as there is no Trash (L-09). | P2 | — | 08 | [default lists](https://culturedcode.com/things/support/articles/4001304/) |
| L-52 | Restore from the Trash | To-dos and projects are dragged out of the Trash to a list, or brought back with ⌘Z. | partial | ⌘Z brings back what was deleted until Zonu quits, and so does the message for 7 seconds. Later only a whole backup helps. No Put Back. | P1 | — | 08 | [FAQ](https://culturedcode.com/things/support/articles/2967034/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-52a | Empty Trash | Erases everything in the Trash after a confirmation whose button says “Empty Trash”. | missing | No Trash (L-09). Would be a button on its page, a menu entry and a dialog. | P1 | — | 08 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-52b | A deleted project’s reminders | Deleting a project cancels its reminders and withdraws notifications already shown (3.10.1). | partial | Its to-dos are gone, so no reminder fires (`core/model.blood:415` `take_reminders`). A notification already shown stays, as none has an identifier (`main.blood:412`). | P2 | — | 21 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-53 | Deleting without a Trash | iPhone, iPad and Vision have no Trash. Deletion takes several steps, is final, and only shake or ⌘Z right after brings the last one back. | missing | No app for these devices yet. With sync, a deletion there should reach the Mac’s Trash instead. | P2 | iOS | parked | [FAQ](https://culturedcode.com/things/support/articles/2967034/), [default lists](https://culturedcode.com/things/support/articles/4001304/) |

### Calendar events

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| L-54 | Show Apple Calendar events | Reads the calendars of this Mac and shows events beside the to-dos. Read only; set up on each device; other services only through Apple Calendar. | missing | Nothing reads the calendar (no EventKit in `*.blood` or `mac/*.m`). Needs a new `mac/events.m` and a permission text in `mac/Info.plist`. | P1 | apple-later | 22 | [calendars](https://culturedcode.com/things/support/articles/2803583/), [calendar troubleshooting](https://culturedcode.com/things/support/articles/2978194/) |
| L-55 | Choose calendars | A checkbox for each calendar decides which ones are shown. | missing | Nothing yet; a page in `core/settings.blood:11` `TABS`. The settings page itself is S-14. | P1 | apple-later | 22 | [calendars](https://culturedcode.com/things/support/articles/2803583/), [features](https://culturedcode.com/things/features/) |
| L-55a | Calendar colours | Each event has the colour of its calendar, adjusted for contrast. | missing | Nothing yet; colours would need a light and a dark value as in `view/look.blood`. | P2 | apple-later | 22 | [MacStories review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-56 | Events in Today and Tomorrow | The day’s events stand together above the to-dos. | missing | Pages begin with the add bar and rows (`view/page.blood:202`). Needs a kind of row for events. | P1 | apple-later | 22 | [features](https://culturedcode.com/things/features/), [default lists](https://culturedcode.com/things/support/articles/4001304/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |
| L-56a | Events in Upcoming | Under the header of each day, before its to-dos. | missing | Week’s day sections only hold to-do ids (`core/app.blood:454`). | P1 | apple-later | 22 | [features](https://culturedcode.com/things/features/), [calendars](https://culturedcode.com/things/support/articles/2803583/) |
| L-56b | Past events turn grey | In Today, an event fades once it is over. | missing | Nothing yet; the 10-second tick (`main.blood:205`) can drive it. | P2 | apple-later | 22 | [MacStories review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/) |
| L-56c | Declined events are hidden | Events the user has declined don’t appear (3.0.3). | missing | Nothing yet; a filter when reading events. | P2 | apple-later | 22 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-57 | Events over several days | Shown as an all-day entry on every day they cover (3.5). | missing | Nothing yet; part of sorting events into days. | P2 | apple-later | 22 | [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/) |
| L-58 | Click an event | Opens Apple Calendar at that event or day. Needs the Automation permission too; other calendar apps can’t be chosen. | missing | Nothing yet; would need Apple Events to Calendar and `NSAppleEventsUsageDescription`. | P2 | apple-later | 22 | [calendar troubleshooting](https://culturedcode.com/things/support/articles/2978194/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |
| L-59 | Events stay current | Changes in Apple Calendar appear soon after. Changes from Google or Exchange follow once Apple Calendar has fetched them. | missing | Nothing yet; listen for calendar changes and wake the loop as in `mac/appearance.m:12` `zonu_wake`. | P1 | apple-later | 22 | [calendar troubleshooting](https://culturedcode.com/things/support/articles/2978194/) |

### Reminders Inbox

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| L-60 | Choose a Reminders list | One list of Apple Reminders is chosen for each device: “Show to-dos from”. Useful with Siri, which can write to that list. | missing | Nothing reads Reminders. Shares `mac/events.m` with L-54 and needs its own permission text. Gives Siri capture without a developer account. Settings page: S-15. | P1 | apple-later | 22 | [Reminders Inbox](https://culturedcode.com/things/support/articles/2803561/) |
| L-61 | “From Reminders” in the Inbox | The entries of that list stand in the Inbox as a preview, under their own heading, until they are imported. | missing | The Inbox is one untitled section (`core/app.blood:446`). Needs rows that aren’t to-dos of the book. | P1 | apple-later | 22 | [Reminders Inbox](https://culturedcode.com/things/support/articles/2803561/) |
| L-62 | Importing moves the entry | It becomes a to-do and is deleted from Reminders. One with a date lands in the “moved out” section (3.13.10). | missing | Nothing yet. Delete there only after Zonu has saved (`store.blood:178`), or an entry could be lost. | P1 | apple-later | 22 | [Reminders Inbox](https://culturedcode.com/things/support/articles/2803561/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-62a | Warning before the first import | Says once that entries will be deleted from Reminders (3.1). | missing | Nothing yet; a dialog and one remembered answer in `Prefs` (`core/model.blood:103`). | P2 | apple-later | 22 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-62b | Tags come along | Tags from Reminders are imported and created if they don’t exist (3.15). | missing | Nothing yet; without saved tags they could become `#words` in the title. | P2 | apple-later | 22 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| L-63 | Entries that aren’t offered | Reminders with places, attachments, subtasks, repeats or a person, and “remind me of this”, are hidden so nothing is lost. Flags and priorities can’t be read. | missing | Nothing yet; the same filter protects data in Zonu, though repeats and subtasks could be taken over. | P1 | apple-later | 22 | [Reminders Inbox](https://culturedcode.com/things/support/articles/2803561/) |

## Areas, projects, headings and tags

### Areas

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P-01 | Area (also P-03) | Ongoing part of life or work that groups projects and to-dos. Has only a title and tags, and is never completed. | partial | A folder groups lists under a name (`core/model.blood:8` `Folder`) and is never completed either. It has no page, no to-dos and no tags. | P0 | — | 09 | [guide](https://culturedcode.com/things/guide/), [areas](https://culturedcode.com/things/support/articles/6037627/), [AppleScript](https://culturedcode.com/things/support/articles/4562654/) |
| P-02 | Area page | Opening an area shows its active projects first, then its own to-dos. | missing | A click on a folder only opens or closes it (`core/app.blood:1017`); there is no `Place` for it (`core/app.blood:6`). | P0 | — | 09 | [areas](https://culturedcode.com/things/support/articles/6037627/), [guide](https://culturedcode.com/things/guide/) |
| P-02a | To-dos directly in an area | An area holds to-dos that belong to no project. | missing | A to-do must have a list (`core/model.blood:65`); an unknown one is sent to the Inbox at the next start (`core/mend.blood:37`). Decide how it is saved in chunk 02. | P0 | — | 09 | [guide](https://culturedcode.com/things/guide/), [areas](https://culturedcode.com/things/support/articles/6037627/), [MacStories review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/) |
| P-04 | Tags on an area | Set in the area’s menu or in its title. All to-dos of the area and of its projects inherit them; the area’s own filter bar leaves them out. | missing | Folders have only a name (`core/model.blood:8`), and tags are words in titles. | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [areas](https://culturedcode.com/things/support/articles/6037627/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-04a | Tags command on an area header | Control-click on an area header in Anytime, Someday or grouped Today offers Tags (3.21). | missing | Section titles have no menu (`view/page.blood:294`). | P2 | — | 11 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-05 | Collapsing areas | An area folds up in the sidebar and hides its projects. | present | A click or ← / → closes and opens a folder, and it stays that way (`view/sidebar.blood:288` `folder`). ⌘-click and ⌥⌘-click are K-88 and K-89. | P1 | — | — | [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/) |
| P-06 | Reordering areas | Dragged in the sidebar with all their projects. The order also decides the groups in Anytime and grouped Today. | present | Folders are dragged with their lists, or moved with ⌥↑ / ⌥↓ (`core/arrange.blood:113` `place`). `settle` makes All and Today follow. | P1 | — | — | [moving](https://culturedcode.com/things/support/articles/9651894/), [gestures](https://culturedcode.com/things/support/articles/2803582/), [default lists](https://culturedcode.com/things/support/articles/4001304/) |
| P-07 | Renaming areas in place | The title is edited in the header of the area’s page or right in the sidebar. | partial | Rename folder… in the context menu opens a sheet (`core/pop.blood:53`, `view/sheets.blood:157`). No editing in the sidebar, and no page with a header. | P1 | — | 09 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-08 | Deleting an area | The area itself is gone; its projects and to-dos go to the Trash. What was completed stays in the Logbook. | partial | “Remove folder, keep lists” leaves everything in place (`core/arrange.blood:152`), which is safer. Deleting with contents isn’t offered; it should wait for the Trash. | P1 | — | 09 | [AppleScript](https://culturedcode.com/things/support/articles/4562654/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-09 | Later items in an area | Scheduled and Someday projects and to-dos fold up at the bottom of the area’s page. | missing | No page for a folder (P-02) and nothing that is for later (L-24, L-07). | P1 | — | 09 | [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-10 | New project inside an area | ⌥⌘N or a toolbar button while the area is open creates the project there. | partial | The sheet for a new list (⌘L, “+”) lets you choose a folder or name a new one (`view/sheets.blood:183` `folders`). It never starts with the folder at hand. | P1 | — | 09 | [3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| P-60 | New List: project or area | A button at the foot of the sidebar offers New Project or New Area. The File menu has both. | partial | “+” only makes a list (`view/sidebar.blood:28`). A folder comes from the sheet, or from dropping one list on another (`core/arrange.blood:132` `pair`), never by itself. | P1 | — | 09 | [iPad release notes](https://culturedcode.com/things/support/articles/2409117/), [areas](https://culturedcode.com/things/support/articles/6037627/) |

### Projects

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P-12 | Project | A goal with an end: title, notes, tags, When, reminder, deadline, area, headings and to-dos. It can be completed. | partial | A list has a name, a folder and to-dos (`core/model.blood:15` `List`). All other fields are missing, and the page doesn’t even show the name (`view/page.blood:79`). | P0 | — | 09 | [guide](https://culturedcode.com/things/guide/), [stuck to-dos](https://culturedcode.com/things/support/articles/8491676/), [Shortcuts](https://culturedcode.com/things/support/articles/9596775/) |
| P-13 | Project notes | Free text under the title, with the same Markdown and Find in Text as in to-dos. | missing | Only to-dos have a note (`core/model.blood:65`, `view/note.blood`). Needs a field on the list and a header on its page; Markdown comes with chunk 14. | P1 | — | 09 | [notes](https://culturedcode.com/things/support/articles/4438545/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-14 | Tags on a project | Set in the project’s menu or title, or by Control-click in the sidebar (3.20.7). Its to-dos inherit them; its own filter bar leaves them out. | missing | Lists have no tags (`core/model.blood:15`), and their menu has only rename, move and delete (`core/pop.blood:46`). | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-15 | When for a project | The same choices as for a to-do: Today, This Evening, a date, Someday, Clear. | missing | Lists have no dates (`core/model.blood:15`). | P0 | — | 09 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [Shortcuts](https://culturedcode.com/things/support/articles/9596775/) |
| P-15a | Reminder for a project | A project can remind at a time on its start date. | missing | Reminders are only looked for in to-dos (`core/model.blood:415`). | P2 | — | 09 | [Shortcuts](https://culturedcode.com/things/support/articles/9596775/), [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| P-16 | Deadline for a project | Set with the flag in its header. The project stays active and also shows in Upcoming, Deadlines and, on the day, Today. | missing | No date on lists (`core/model.blood:15`). | P0 | — | 09 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| P-16a | Deadline from the sidebar | Control-click on a project offers Deadline (3.20.7). | missing | The menu of a list has no dates (`core/pop.blood:46`). | P2 | — | 09 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-17 | Progress pie (also P-18) | A circle fills as to-dos get done; it stands in the sidebar, the project header and wherever a project is a row. The exact formula isn’t documented. | missing | The sidebar counts open and overdue to-dos (`core/counts.blood:6`). A progress pie also needs a total and a rule for Someday and canceled items. It belongs in `view/symbols.blood`. | P1 | — | 09 | [features](https://culturedcode.com/things/features/), [MacStories review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) [unverified] |
| P-19 | Completing a project | By ⌘K, a click on its circle, or Complete in the context menu; it moves to the Logbook. | missing | A finished list can only be deleted with its to-dos (`core/app.blood:996` `ListDelete`). | P0 | — | 09 | [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [default lists](https://culturedcode.com/things/support/articles/4001304/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-19a | Canceling a project | By ⌥⌘K, ⌥-click on its circle, or Cancel in the context menu. It is logged as canceled, not completed. | missing | No canceled state for lists or to-dos (`core/model.blood:65`). | P1 | — | 09 | [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-20 | Open to-dos when a project ends (also L-50) | A dialog asks what to do with to-dos that are still open, with one answer preselected. Its wording isn’t documented. | missing | No completing of lists (P-19). Needs a dialog in `view/sheets.blood` and one undo step. | P1 | — | 09 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [URL scheme](https://culturedcode.com/things/support/articles/2803573/) [unverified] |
| P-20a | Reopening a logged project | Marking it incomplete also brings back its completed to-dos from the Logbook (3.15). | missing | No logged projects. To-dos themselves can be reopened (`core/many.blood:103` `set_done`). | P2 | — | 09 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-21 | Someday projects | The project leaves the sidebar and its to-dos leave Anytime. It stays findable in Someday, All Projects and among its area’s later items. | missing | Every list is always active and always in the sidebar (`core/arrange.blood:78`). | P1 | — | 09 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [FAQ](https://culturedcode.com/things/support/articles/2967034/), [templates](https://culturedcode.com/things/support/articles/2693493/) |
| P-22 | Projects with a future start (also L-24 in part) | Out of the sidebar and Anytime until the start date; then back in the sidebar and in Today. | missing | As P-21: no dates and no inactive lists. | P1 | — | 09 | [default lists](https://culturedcode.com/things/support/articles/4001304/), [scheduling](https://culturedcode.com/things/support/articles/2803579/), [FAQ](https://culturedcode.com/things/support/articles/2967034/) |
| P-24 | Duplicate Project | Copies a project with headings and to-dos; dates stay as they were. Used for templates. Repeating projects can’t be copied. | partial | Duplicate list in the More menu copies every to-do with subtasks, note, files and comments, as one undo step (`core/share.blood:138`). Chunk 09 needs to copy project fields, and 10 must preserve headings when it introduces them. | P1 | — | 09 | [templates](https://culturedcode.com/things/support/articles/2693493/), [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| P-25 | Share a project as text | Share… or copy gives the titles of the project, its headings and to-dos as plain text, without the notes and tags of single to-dos. | partial | ⇧⌘C, ⌘E and ⌘P copy, mail and print a list, with notes and subtasks (`core/share.blood:195` `lines`). Missing: the macOS share menu and headings. | P1 | — | 20 | [sharing](https://culturedcode.com/things/support/articles/2803566/), [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/) |
| P-26 | Convert to Project | Turns a to-do into a project; each checklist item becomes a to-do. Not for repeating ones. | missing | Only the reverse in small exists: a subtask becomes a to-do (`core/steps.blood:154` `step_out`). | P1 | — | 09 | [stuck to-dos](https://culturedcode.com/things/support/articles/8491676/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-31 | Deleting a project | Moves it with all headings and to-dos to the Trash. | partial | Delete list removes it with its to-dos at once; ⌘Z brings it back until Zonu quits. Not to a Trash, and without asking. | P1 | — | 08 | [AppleScript](https://culturedcode.com/things/support/articles/4562654/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Headings

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P-32 | New heading (also P-42) | ⇧⌘N, File → New Heading or a toolbar button adds a heading, below the selected to-do if there is one. Only in projects; a title and nothing else. | missing | A list is one untitled section (`core/app.blood:446`). Titled sections are already drawn (`view/page.blood:294`), but nothing is saved. | P0 | — | 10 | [headings](https://culturedcode.com/things/support/articles/2803577/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-33 | New Heading with Selection | ⌥⇧⌘N, or ⌥ in the File menu, puts the selected to-dos under a new heading. | missing | No headings (P-32). Picking several exists (`core/pick.blood:103`). | P1 | — | 10 | [headings](https://culturedcode.com/things/support/articles/2803577/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| P-34 | Dragging a heading | Moves it with all its to-dos inside the project. | missing | No headings. Drags are counted in rows of one height (`core/pick.blood:321` `landing`), so rows of several kinds (chunk 04) come first. | P0 | — | 10 | [headings](https://culturedcode.com/things/support/articles/2803577/), [moving](https://culturedcode.com/things/support/articles/9651894/) |
| P-34a | Heading above loose to-dos | Dragged above the to-dos at the top of a project, it takes them over (3.15.2). | missing | Comes with P-34 if the order alone decides what is under a heading. | P2 | — | 10 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-34b | Headings in a selection | Headings can be selected together with to-dos (3.16). | missing | Only to-dos can be picked (`core/pick.blood:103` `pick`). | P2 | — | 10 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-35 | Moving a heading to another project | By Move in its menu or by dragging it onto a project in the sidebar; its to-dos come along. Other lists refuse it. | missing | No headings. Several to-dos can be moved to a list at once (`core/many.blood:189`). | P1 | — | 10 | [headings](https://culturedcode.com/things/support/articles/2803577/), [moving](https://culturedcode.com/things/support/articles/9651894/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-35a | Dragging a heading to another window | Dropped into a project open in a second window. | missing | One main window only (`host.blood:25`). | P2 | — | 27 | [headings](https://culturedcode.com/things/support/articles/2803577/) |
| P-36 | Headings as a target | In Move and in Quick Entry, typing a heading’s name finds it, also with part of the project’s name (“far prep”). They are hidden until then. | missing | “Move to” is a menu of lists without search (`core/pop.blood:109`); Quick Add offers lists only (`core/bar.blood`). | P1 | — | 09 | [headings](https://culturedcode.com/things/support/articles/2803577/), [moving](https://culturedcode.com/things/support/articles/9651894/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-37 | Duplicate heading | ⌘D or the context menu copies a heading with its to-dos (3.5). | missing | No headings. `share.duplicate` (`core/share.blood:138`) copies whole lists only. | P2 | — | 10 | [headings](https://culturedcode.com/things/support/articles/2803577/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-37a | Copy and paste a heading | ⌘C and ⌘V put a heading with its to-dos into the same or another project, or as text into another app. | missing | Group titles are copied as text lines (`core/share.blood:195`), but pasting ignores them (`:282` `read`). | P2 | — | 10 | [headings](https://culturedcode.com/things/support/articles/2803577/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-37b | Paste lines under a heading | With a heading selected, pasted lines become to-dos under it (3.11.1). | missing | Pasted lines go to the top or end of the list (`core/share.blood:100` `paste`). | P2 | — | 10 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-38 | Convert heading to project | The heading becomes a project with its to-dos (3.15.9). | missing | No headings. Belongs with P-26, as both make a list out of something smaller. | P2 | — | 10 | [headings](https://culturedcode.com/things/support/articles/2803577/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-39 | Archiving a heading | Archive moves a finished heading with its to-dos to the logged items of the project. | missing | No headings. The place for it is the completed section (`view/page.blood:275`). | P1 | — | 10 | [headings](https://culturedcode.com/things/support/articles/2803577/) |
| P-39a | Archiving with open to-dos | A dialog asks what happens to to-dos that aren’t done; the heading can only be archived without open ones. | missing | Can share the dialog of P-20. | P2 | — | 10 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| P-40 | Deleting a heading | Through Shortcuts its to-dos are deleted with it. What the app asks when open to-dos are left isn’t documented; under an archived heading they stay. | missing | No headings. Safest for Zonu: keep the to-dos, or ask, and make it one undo step. | P1 | — | 10 | [Shortcuts](https://culturedcode.com/things/support/articles/9596775/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) [unverified] |
| P-41 | Headings in Quick Find | Typing a heading’s name leads straight to it inside its project (3.11). | missing | Search only knows to-dos (`core/search.blood:160` `find`). | P1 | — | 16 | [3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/), [Quick Find](https://culturedcode.com/things/support/articles/2803584/) |

### Tags

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P-43 | Starter tags | A new installation has Home, Office, Errand, Important and Pending. They can be changed or deleted. | missing | The first to-dos have no tags (`store.blood:188`). Easy once tags are saved. | P2 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/) |
| P-44 | Tags window | Window → Tags (⌃⌘T), also from Quick Entry: create, rename, delete, order and nest tags and give them keys. | missing | Tags exist only as `#words` in titles; the one list of them is the suggestions while typing (`core/tags.blood:115` `tag_hints`). | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-45 | Creating a tag | In an open to-do, in the Tags window, or in the ⇧⌘T popover by typing a new name (3.13.9). | partial | Typing `#word` in a title makes one (`core/tags.blood:14` `find`). It is one word, part of the title, and gone when the last title drops it. | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-45a | Renaming a tag everywhere | A new name in the Tags window applies to every item. | missing | Each title would have to be edited by hand. | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [AppleScript](https://culturedcode.com/things/support/articles/4562654/) |
| P-45b | Deleting a tag everywhere | Removes it from all items. | missing | As P-45a. | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-45c | Order of tags | The order in the Tags window is the order in the filter bar. | missing | Suggestions are sorted by how often a tag is used (`core/tags.blood:63` `list`). | P2 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/) |
| P-46 | Nested tags | A tag dropped on another goes under it. Filtering or searching for the parent also finds what has a child tag (3.5). | missing | Flat words (`core/tags.blood:39`); search wants the whole tag (`core/search.blood:114` `whole_tag`). | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-47 | Inherited tags | To-dos inherit the tags of their project and area. The row doesn’t show them, but filters and searches count them. | missing | Lists and folders have no tags (`core/model.blood:8`), so there is nothing to inherit. | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [areas](https://culturedcode.com/things/support/articles/6037627/), [Shortcuts](https://culturedcode.com/things/support/articles/9596775/) |
| P-48 | Tag filter bar (also L-40) | A bar above any list with tags in it, showing only the tags used there. A click filters, All clears. | partial | A click on a `#tag` searches for it in all lists (`view/page.blood:474`), and commands such as `/today` narrow it. No bar, and no filter on the list at hand. | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [priorities](https://culturedcode.com/things/support/articles/3289315/) |
| P-48a | Filter by several tags | ⌘-click adds tags; only items with all of them stay. | partial | Several `#tags` in the search field must all match (`core/search.blood:97` `left`). Only by typing, and never within one list. | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| P-48b | When a filter ends | It clears when another list is opened (3.15.7) or when an item it hides is revealed (3.8.1). | partial | Opening another place ends the search (`core/app.blood:575` `go`). Revealing hidden items doesn’t exist, nor a filter within a list. | P2 | — | 11 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-49 | No Tag | A filter for everything without tags (3.5). | missing | The search has no command for it (`core/search.blood:14`). | P2 | — | 11 | [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/), [MacStories on 3.5](https://www.macstories.net/news/things-3-5-brings-ui-refinements-tagging-and-automation-improvements-clipboard-integration/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-50 | Keys for tags | In the Tags window a tag gets one key; ⌃ with it toggles the tag, ⌃⌥ with it filters. Reserved keys are refused (3.0.3). | missing | No keys for tags, and none of Zonu’s can be changed (`core/menu.blood:42`). The presses are K-81 and K-82. | P2 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-51 | Tags popover for several to-dos | ⇧⌘T tags all selected to-dos, open or closed. A tag some already have isn’t taken away by the first press (3.15.2). | missing | No tag action for picked to-dos (`core/pick.blood:10` `Act`); each title has to be edited. | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-51a | Dragging tags | To-dos are dropped on a tag in the Tags window, or a tag on a to-do, also in Upcoming. | missing | No Tags window (P-44). | P2 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-52 | Removing a tag from an item | Click the tag and press Delete, or its key again. The tag itself stays. | partial | Deleting the word from the title removes it (`view/title.blood:83`). Not for several, not for lists, and an unused tag is gone. | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/) |
| P-53 | All items with a tag (also L-20) | Typing a tag’s name in Quick Find opens everything that has it, grouped by list, with child and inherited tags. | partial | `#tag` in search, or a click on one, shows all to-dos with it, grouped by list (`core/search.blood:183`). Without child or inherited tags, projects, or the name alone. | P1 | — | 11 | [tags](https://culturedcode.com/things/support/articles/2803581/), [priorities](https://culturedcode.com/things/support/articles/3289315/), [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/) |
| P-53a | Forgiving tag search | Finds tags by parts of their name (3.13.8) and whatever the accents. | partial | Accents and case are ignored (`core/search.blood:214` `fold`), but the whole tag has to be typed (`:114`). Suggestions only complete the beginning. | P2 | — | 11 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Sidebar and dragging

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| P-56 | Areas and projects in the sidebar | Below the built-in lists: areas in bold with their projects under them, and projects without an area. Only active projects are shown. | partial | Folders with their lists, and loose lists, share one order (`core/arrange.blood:65` `top`). Without inactive lists, all are always shown. | P0 | — | 09 | [features](https://culturedcode.com/things/features/), [FAQ](https://culturedcode.com/things/support/articles/2967034/), [MacStories review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/) |
| P-59 | Projects show progress, not numbers | In the sidebar a project has its progress pie instead of a count. | missing | A list shows open and late numbers (`view/sidebar.blood:261` `list_inside`). The pie itself is P-17; whether numbers stay is a design choice. | P1 | — | 09 | [features](https://culturedcode.com/things/features/), [MacStories review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/) |
| P-59a | Deadline beside the project | A project’s deadline stands next to its name in the sidebar, with a warning look when it has passed. | missing | Lists have no deadline (`core/model.blood:15`). Belongs in `view/sidebar.blood:261`. | P1 | — | 09 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-57 | Moving projects into and out of areas | Dragged in the sidebar, or with Move. | present | Lists are dragged into and out of folders, also closed ones (`core/arrange.blood:292` `put_down`), or a folder is chosen in the sheet (`view/sheets.blood:183`). | P1 | — | — | [moving](https://culturedcode.com/things/support/articles/9651894/), [gestures](https://culturedcode.com/things/support/articles/2803582/) |
| P-57a | Remove from Project/Area | Control-click or Items menu takes a to-do out of its project or area; “No Area” does it for a project. | partial | “Move to” includes the Inbox (`core/pop.blood:109`), and a list can leave its folder. A to-do without any list, active but not in the Inbox, isn’t possible. | P1 | — | 09 | [moving](https://culturedcode.com/things/support/articles/9651894/) |
| P-58 | To-dos onto a project | One or several to-dos are dropped on a project in the sidebar. | present | Dropped on a list, all picked ones move there (`core/pick.blood:356` `drop`), and the sidebar scrolls near its ends (`main.blood:38` `creep`). | P0 | — | — | [moving](https://culturedcode.com/things/support/articles/9651894/), [gestures](https://culturedcode.com/things/support/articles/2803582/) |
| P-58a | To-dos onto a built-in list | Dropping on Today, Upcoming, Anytime or Someday schedules them, on Trash deletes them; Inbox works too. | partial | Only the Inbox and lists accept a drop (`main.blood:5` `list_at`). Today, Starred and the others don’t. | P1 | — | 17 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [moving](https://culturedcode.com/things/support/articles/9651894/) |
| P-58b | To-dos onto an area | They become loose to-dos of that area. | missing | A folder opens when something is held over it, but accepts no to-dos (`core/arrange.blood:317` `hold_over`). | P1 | — | 17 | [moving](https://culturedcode.com/things/support/articles/9651894/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-58c | Projects onto a built-in list | A project dropped on Today, Upcoming or Someday is scheduled, on Trash deleted. | missing | Carried lists only land among lists and folders (`core/arrange.blood:233` `aim`). | P2 | — | 17 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| P-58d | Opening a list during a drag | A harder press on a trackpad with Force Touch opens the list under the pointer, so the item can be placed exactly. | partial | A closed folder opens after half a second (`core/arrange.blood:317`). A list doesn’t; waiting over it would work with every pointer, not only Force Touch. | P2 | — | 17 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

<details>
<summary>Areas, projects, headings and tags: dropped as duplicates</summary>

- L-11 → T-123, T-124 (contacts)
- L-12 → M-14 (Watch shows only Today)
- L-13, P-61 → Q-20 (Slim Mode)
- L-14, P-62 → Q-21, K-46, K-49–K-51 (several windows, also “Open in New Windows”)
- L-20, L-40 → P-53, P-48
- L-28, L-29, P-23 → T-80–T-104 (repeating to-dos and projects; the list is L-17)
- L-30 → P-01, P-05, P-17, P-32–P-39
- L-39 → L-16; L-25 and L-26 in part → L-06, L-07
- L-44, L-45 → S-06, S-24 (badge on the app icon)
- L-46 → A-155, A-157, M-16 (progress ring)
- L-47 → T-105–T-107, P-19, P-19a
- L-50 → P-20, P-39a; L-51 in part and L-52 in part → Q-10a (search in Logbook and Trash)
- L-64 → M-17, A-149; L-65 → A-158; L-66 → M-26, M-09, A-166; L-67 → A-166, A-140, A-149, T-71
- L-68 → M-27; L-69 → M-28; L-70 → A-133, A-135
- P-03 → P-01; P-42 → P-32; P-27 → L-31a; P-28 → L-31
- P-18 → P-17; P-29 → L-18, L-19; P-30 → T-125; P-55 → L-01

</details>

<details>
<summary>Areas, projects, headings and tags: dropped as not a feature</summary>

- P-11 (advice on splitting areas) and P-54 (advice on tags for priority and waiting). Zonu’s star already covers “important” (`core/model.blood:65`).

</details>

<details>
<summary>Areas, projects, headings and tags: not in the reference app</summary>

- Alphabetical or other sorting (L-32): Zonu sorts a list once by name, due date, creation date or star (`core/model.blood:303` `sort_list`).
- Sorting by reminder time (L-32): Zonu doesn’t have it either.
- Notes, dates or completion for areas (P-03) and headings outside projects (P-42): Zonu has neither.
- Special lists pinned to the sidebar (L-15): Zonu’s Week, Starred and Completed always can be.
- To-dos sent to the calendar, events in widgets, other calendar apps on a click (L-54, L-58, L-59): Zonu has nothing with calendars yet.
- A Trash on iPhone and iPad (L-53): Zonu has none anywhere yet.

</details>

## To-dos, dates and repeats

### The to-do and its fields

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-01 | To-do card | Return or a double-click opens the to-do as a card inside its list. Unused fields (When, Tags, Checklist, Deadline) wait as small buttons at the bottom right; ⌘Return closes it. | partial | Opens as a panel at the right (`view/detail.blood:29 draw`). Missing: opening in place in the list, and hiding unused fields behind buttons. | P0 | — | 13 | [features](https://culturedcode.com/things/features/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [3.23 blog](https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/) |
| T-02 | Title | One plain line without Markdown. Arrow keys move between title and notes. | partial | One plain line, hashtags in colour (`view/title.blood:83`, `core/title.blood`). Missing: arrow keys from the title into the note and back. | P1 | — | 13 | [notes](https://culturedcode.com/things/support/articles/4438545/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-03 | Notes | Free text of many lines under the title; long texts are fine. | present | Note in the panel, also in a large view (`view/note.blood`, `core/note.blood`). Formatting is in the rows below. | P0 | — | — | [notes](https://culturedcode.com/things/support/articles/4438545/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-05 | Checklist (also T-33) | A list of small steps inside one to-do. Return makes the next item; an emptied checklist keeps one line to type in. | present | Called subtasks (`view/detail.blood:375 steps`, `core/steps.blood:101 step_next`). Return makes the next one. The key is K-04. | P0 | — | — | [features](https://culturedcode.com/things/features/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-06 | When and Deadline as two dates (also T-42) | When is the day you want to start and decides the list; Deadline is the day it must be done. A to-do or project can have both. | partial | Only one date, `due` (`core/model.blood` Todo), which acts as the deadline. Missing: a start date beside it, on to-dos and on projects. | P0 | — | 06 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [lists in depth](https://culturedcode.com/things/support/articles/4001304/) |
| T-07 | Deadline | Optional last day, shown with a flag, independent of When. Counts down and brings the to-do into Today when it is reached. | partial | `due` is saved and brings to-dos into Today (`core/app.blood:411 Place.includes`). Missing: flag, countdown, and independence from When. | P0 | — | 06 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-08 | Reminder (also T-68) | A time added in the When popover with Add Reminder or typed with the date. Needs a start date; not possible for Anytime, Someday or Deadlines. | partial | Any day and minute, set in the panel or typed in the title (`view/detail.blood:322 remind`). Missing: tied to When, so moving the date leaves the reminder behind. | P0 | — | 06 | [reminders](https://culturedcode.com/things/support/articles/2803585/), [notification help](https://culturedcode.com/things/support/articles/1665164/), [features](https://culturedcode.com/things/features/) |

### Notes and Markdown

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-09 | Markdown while typing | Notes are styled as you type. The Markdown signs always stay visible; proportional and fixed-width type are mixed. | missing | The note is drawn as plain text (`view/note.blood`, own editor). The styling belongs there; the saved text can stay as it is. | P1 | — | 14 | [notes](https://culturedcode.com/things/support/articles/4438545/), [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [3.14 blog](https://culturedcode.com/things/blog/2021/08/remarkable-notes/) |
| T-10 | Headings | Lines beginning with `# ` to `###### ` become six sizes of heading; closing hashes are accepted. | missing | Shown as typed. Would go into `view/note.blood`. Keys: K-90 and following. | P1 | — | 14 | [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-11 | Italic | `*text*` or `_text_`, ⌘I. | missing | Shown as typed; would go into `view/note.blood`. | P1 | — | 14 | [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-12 | Bold | `**text**` or `__text__`, ⌘B. | missing | Shown as typed; would go into `view/note.blood`. | P1 | — | 14 | [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-13 | Highlight | `::text::`, ⇧⌘U. | missing | Shown as typed; would go into `view/note.blood`. | P2 | — | 14 | [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-14 | Strikethrough | `~~text~~`, ⌥⌘U. | missing | Shown as typed; would go into `view/note.blood`. | P2 | — | 14 | [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-15 | Quote | Lines beginning with `> `, ⌘'. | missing | Shown as typed; would go into `view/note.blood`. | P2 | — | 14 | [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-16 | Bulleted lists | `- `, `* `, `+ ` or `• ` with hanging indent. Return makes the next bullet, Return on an empty one ends the list, ⇧Return breaks the line only. Two spaces nest. | missing | Return and ⇧Return both only start a new line (`view/note.blood:405 press`). Missing: continuing, ending, indenting, and cleaning pasted double bullets. | P1 | — | 14 | [notes](https://culturedcode.com/things/support/articles/4438545/), [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-17 | Numbered lists | `1. ` with nesting by leading spaces, ⌥⌘L. | missing | Return does not continue the numbers (`view/note.blood:405 press`). | P2 | — | 14 | [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-18 | Task lists in notes | `- [ ] ` in a note; ⌘K sets `- [x]`, ⌥⌘K sets `- [~]`. Separate from the checklist field. | missing | Shown as typed, no box to click. Would go into `view/note.blood` and `core/note.blood`. | P1 | — | 14 | [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-19 | Code in a line | Text in single backticks, ⇧⌘J. | missing | Shown as typed; would go into `view/note.blood`. | P2 | — | 14 | [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-20 | Code block | Lines between triple backticks, ⌥⇧⌘J. No colouring by language; automatic quotes and dashes are off inside. | missing | Shown as typed. Zonu never replaces quotes or dashes anyway; missing is the fixed-width block. | P2 | — | 14 | [notes](https://culturedcode.com/things/support/articles/4438545/), [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-21 | Markdown link | `[Text](address)`, ⇧⌘K. The whole syntax stays visible. | missing | A web address inside the brackets is found (`core/note.blood:70 links`), but the link form itself and its key are missing. | P2 | — | 14 | [notes](https://culturedcode.com/things/support/articles/4438545/), [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-22 | Divider | Three or more `-` or `*` draw a line across the note. No key. | missing | Shown as typed; would go into `view/note.blood`. | P2 | — | 14 | [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| T-23 | Markdown menu | The styles are also in Edit → Markdown and in the context menu of selected text. | missing | The note has cut, copy, paste and undo only. Would go into `core/menu.blood` and `core/pop.blood`. | P2 | — | 14 | [notes](https://culturedcode.com/things/support/articles/4438545/), [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [3.14 blog](https://culturedcode.com/things/blog/2021/08/remarkable-notes/) |
| T-25 | Spelling and substitutions | Spelling, grammar and automatic replacements can be switched on or off by Control-clicking in a note. | missing | No spelling check anywhere (searched `mac/`, `core/`, `view/`). The note is drawn by Zonu, so it must ask the system's checker itself. | P1 | — | 14 | [notes](https://culturedcode.com/things/support/articles/4438545/) |
| T-26 | Find in Text | ⇧⌘F searches the notes and checklist of the open item; ⌘G and ⇧⌘G go on and back. | missing | Search covers whole to-dos (`core/search.blood`), not places in one text. Would go into `core/note.blood`; with Q-12, K-54. | P2 | — | 13 | [notes](https://culturedcode.com/things/support/articles/4438545/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-27 | Find and Replace | ⌥⇧⌘F replaces matches in the open item. Mac only. | missing | Would follow Find in Text in `core/note.blood`. | P2 | — | 13 | [notes](https://culturedcode.com/things/support/articles/4438545/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-28 | Writing Tools | The system's Writing Tools proofread, rewrite or shorten selected note text (macOS 15.1 with Apple Intelligence). | missing | The note is not a system text view, so macOS offers nothing there. It would have to be connected by hand; same as A-137. | P2 | — | 14 | [3.21 blog](https://culturedcode.com/things/blog/2024/10/writing-tools/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-30 | Live Text | On iPhone and iPad the camera reads text straight into a note. | missing | Needs the iPhone app. | P2 | iOS | parked | [from other apps](https://culturedcode.com/things/support/articles/2803569/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |
| T-32 | Notes stay plain text | Notes are stored as plain text; links and file paths are shown in full. | present | `note` is a plain string (`core/model.blood:79`), addresses are shown in full. | P2 | — | — | [Mac notes](https://culturedcode.com/things/support/articles/1100684/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |

### Checklists

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-34 | Check off an item | A click on its round box (or ⌘K). Checked items stay visible in the to-do. | present | A click on the box (`core/steps.blood:124 step_done`); checked ones stay. The key is K-15. | P0 | — | — | [gestures](https://culturedcode.com/things/support/articles/2803582/), [features](https://culturedcode.com/things/features/) |
| T-35 | Cancel an item | ⌥-click on the box or ⌥⌘K marks an item as canceled instead of done. | missing | A subtask is only open or done (`core/model.blood` Step). Needs a saved mark, and the ⌥-click in `view/detail.blood:398 step_row`. | P2 | — | 08 | [Mac notes](https://culturedcode.com/things/support/articles/1100684/), [3.25 blog](https://culturedcode.com/things/blog/2026/11/things-for-touch-macs/) |
| T-36 | Reorder items | Drag the grip at the right. ⌘-click on grips selects several. | partial | One at a time: grip or ⌥↑ and ⌥↓ (`core/steps.blood:142 step_drop`). Missing: selecting and moving several. | P1 | — | 13 | [gestures](https://culturedcode.com/things/support/articles/2803582/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-37 | Delete and cut items | Delete on selected items, ⌘Delete while typing, ⌘X for selected items. All can be undone. | partial | Cross, context menu, or Backspace in an empty one (`core/steps.blood:133 step_delete`). ⌘Z brings it back. Missing: ⌘Delete, and cutting several. | P1 | — | 13 | [gestures](https://culturedcode.com/things/support/articles/2803582/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-38 | Paste several lines into a checklist | Each pasted line becomes an item. Bullets and `- [ ]` are removed, empty lines skipped. | missing | A subtask is a field of one line, so the text stays in one item. The splitting exists for lists (`core/share.blood:282 read`) and can be used here. | P1 | — | 13 | [features](https://culturedcode.com/things/features/), [from other apps](https://culturedcode.com/things/support/articles/2803569/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-39 | Paste limit | At most 100 lines per paste, into lists and checklists alike. | partial | Lists take 500 lines (`core/share.blood:18 MOST_LINES`). Subtasks need a limit once T-38 exists. | P2 | — | 13 | [from other apps](https://culturedcode.com/things/support/articles/2803569/), [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| T-40 | Links in items | Web addresses in checklist items can be clicked; ⌘-click opens them in the background. | missing | Links are found in notes and comments only (`view/detail.blood:485 linked`). Would go into `step_row`. | P2 | — | 14 | [3.5 blog](https://culturedcode.com/things/blog/2018/04/things-3-5/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-41 | Checklist sign in the list | A closed to-do with a checklist shows a small checklist sign. | missing | Rows show signs for comments, files and repeats (`view/page.blood:404 row_inside`), none for subtasks, notes or reminders. | P1 | — | 04 | [features](https://culturedcode.com/things/features/), [3.5 blog](https://culturedcode.com/things/blog/2018/04/things-3-5/) |

### When and Deadline

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-43 | When: Today | ⌘T puts it into Today, with a yellow star, also in Anytime. Arrivals show a yellow dot until you act on them. | partial | Due today puts it into Today (`core/pop.blood:105`, `core/menu.blood:85`). Missing: a start day apart from the deadline, the star in Anytime, and the dot. | P0 | — | 06 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [lists in depth](https://culturedcode.com/things/support/articles/4001304/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-44 | When: This Evening | ⌘E moves it into a section of its own at the bottom of Today, with a moon. | missing | No evening mark. Needs a saved field and a section in `core/app.blood:442 App.sections`. | P0 | — | 06 | [features](https://culturedcode.com/things/features/), [scheduling](https://culturedcode.com/things/support/articles/2803579/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-45 | When: a later day | Out of Anytime and below the active to-dos of its project until then; listed in Upcoming; comes into Today by itself. | partial | A to-do with a later `due` appears in Week and moves into Today on the day (`core/app.blood:411`). Missing: hiding it until then, and days beyond a week. | P0 | — | 06 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [lists in depth](https://culturedcode.com/things/support/articles/4001304/) |
| T-46 | When: Someday | ⌘O sets it aside without a date. It is absent from Anytime and Upcoming, and pale in its project. | missing | No such mark; undated to-dos stay in All. Needs a saved field and a place in `core/app.blood` Place. | P0 | — | 06 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [lists in depth](https://culturedcode.com/things/support/articles/4001304/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-47 | When: Clear | ⌘R, Clear, or the × on hover takes the start date away: back to Anytime. If a reminder would be lost, the app asks first. | partial | Remove due date in menus, also for several (`core/many.blood:177 set_all_due`). It also ends the repeat and leaves the reminder. Missing: for a start date, the question, the key. | P0 | — | 06 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-48 | Where a deadline shows | The to-do stays in Anytime, stands in Upcoming on its last day, and comes into Today when due or late. | partial | In All, in Week, and in Today when due or overdue (`core/app.blood:411 Place.includes`). Missing: Upcoming beyond seven days. | P0 | — | 07 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [lists in depth](https://culturedcode.com/things/support/articles/4001304/) |
| T-49 | Days left and red flag | A flag with the days left; red on the last day and after it, with the days gone by. | partial | The row shows the date, red only once overdue (`view/page.blood:404`, `core/dates.blood:109 friendly`). Missing: flag, days left, red on the day itself. | P1 | — | 06 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) ["days ago" wording unverified] |
| T-51 | Ways to open the When popover | ⌘S on open or selected to-dos, the calendar button in the card, or a calendar button that appears in front of a row on hover. | partial | The Due part of the panel and menu items with fixed days (`view/detail.blood:178 due`). Missing: a popover for a row or several, the hover button, the key. | P0 | — | 06 | [features](https://culturedcode.com/things/features/), [scheduling](https://culturedcode.com/things/support/articles/2803579/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| T-52 | When popover | Today, This Evening, Someday, a scrolling calendar with a way back to today, a typed-date field that says No Results, Add Reminder and Clear. | partial | Today, Tomorrow, Next week and a month with arrows (`view/detail.blood:214 month_grid`). Missing: one popover with typed dates, This Evening and Someday, and scrolling months. | P0 | — | 06 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [natural language](https://culturedcode.com/things/support/articles/9780167/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-53 | When popover by keyboard | Type a date or walk the days with the arrow keys; Return takes it, Escape closes. | partial | Arrows, Space and Return work in the panel's calendar (`view/detail_keys.blood:45 day_key`). Missing: typing a date there, and use on closed or several to-dos. | P0 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-54 | Deadline popover | ⇧⌘D or the flag, also for several to-dos. Today is preselected; calendar, typed date and Clear; no reminder. | partial | The panel's calendar for one to-do, fixed days for several (`view/detail.blood:178`, `core/pop.blood:105`). Missing: the popover itself, typed dates, the key. | P0 | — | 06 | [scheduling](https://culturedcode.com/things/support/articles/2803579/), [natural language](https://culturedcode.com/things/support/articles/9780167/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-57 | Date and reminder in one go | Choosing a day closes the popover, so add the reminder first or type both, as in `tomorrow at 2pm`. | partial | New to-dos: typed together, or set in the calendar, which stays open (`view/when.blood:25`). Missing: the same for an existing to-do. | P1 | — | 06 | [reminders](https://culturedcode.com/things/support/articles/2803585/), [natural language](https://culturedcode.com/things/support/articles/9780167/) |

### Typed dates

Zonu reads dates in the title: in the add bar, in Quick Add and in pasted lines, in English and German at once (`core/quick.blood:885 parse`). The reference app reads them only in its When and Deadline popovers and leaves the title alone. "Present" below means that Zonu understands the form there; that Zonu has no field for typed dates on an existing to-do is row T-65.

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-58 | Beginnings of words: `tod…`, `tom…`, `sat…`, `au…`, `in fou…` | A few letters are enough; the rest is guessed. | partial | Whole words and fixed short forms only (`mon`, `tues`, `aug`, `sept`; `core/quick.blood:201 weekday`). `tod`, `tom`, `au` and `in fou` are not read. | P1 | — | 06 | [features](https://culturedcode.com/things/features/), [natural language](https://culturedcode.com/things/support/articles/9780167/) |
| T-59 | `today`, `tomorrow` | Sets that day. | present | Read, also `day after tomorrow`, `heute`, `morgen` (`core/quick.blood:337 day`). | P0 | — | — | [natural language](https://culturedcode.com/things/support/articles/9780167/), [scheduling](https://culturedcode.com/things/support/articles/2803579/) |
| T-59a | `this evening` | Puts it into This Evening. | partial | `this evening` and `tonight` are read as due today with a reminder at 19:00 (`core/quick.blood:364`). Missing: the evening section (T-44). | P0 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/), [scheduling](https://culturedcode.com/things/support/articles/2803579/) |
| T-59b | `someday` | Puts it into Someday. | missing | Stays part of the title. Belongs into the parser once Someday exists (T-46). | P1 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/), [scheduling](https://culturedcode.com/things/support/articles/2803579/) |
| T-59c | `Monday`, `tues`, `Sat` | The next such weekday. | partial | Full names are read. Short ones only with a time or behind `on` or `by` (`sat 10am`, `on sat`; `core/quick.blood:201`), because titles are ordinary text. | P1 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/) |
| T-59d | `next week` | A week ahead; follows the first weekday set in macOS. | partial | Read as today plus 7 days, also next month and year (`core/quick.blood:337`). `next Friday` always counts weeks from Monday. Missing: the system's first weekday. | P2 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-60 | `in 5 weeks`, `in 35 days` | A distance from today in words. | present | Read for days, weeks, months and years, numbers up to 999, one to twelve also as words (`core/quick.blood:432 ahead`). | P1 | — | — | [natural language](https://culturedcode.com/things/support/articles/9780167/), [3.1 blog](https://culturedcode.com/things/blog/2017/07/things-3-1-repeating-to-dos-date-parsing/) |
| T-60a | `17d`, `3w`, `2mo`, `1y` | Short distances: d, w, mo, y. | missing | Not read, also not as `in 17d`; behind `in` only hours and minutes are short (`in 2h`). Would go into `core/quick.blood:432 ahead`. | P1 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/) |
| T-60b | `17d from jul9`, `jul9 + 17d` | Counts from a given day. | missing | Not read, and `jul9` needs a space (`jul 9`). Would go into `core/quick.blood:296 date`. | P2 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/) |
| T-61 | `10-3` | Day and month as numbers, in the order of the Mac's region. | partial | Not read. Numbers work as `2027-02-01` and `24.12.` (always day first; without a year only behind `on` or with a time; `core/quick.blood:296`). Missing: `10-3`, `10/3`, the region's order. | P1 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/), [3.1 blog](https://culturedcode.com/things/blog/2017/07/things-3-1-repeating-to-dos-date-parsing/) |
| T-62 | `wed jul…` | Offers all Wednesdays in July to choose from. | missing | Not read, and there is no list of suggestions. Belongs into the popover (T-52). | P2 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/) |
| T-62a | `3rd wed jul`, `3rd wed jul 2026` | The third Wednesday of that month. | missing | Not read. Would go into `core/quick.blood:296 date`. | P2 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/) |
| T-62b | `last fri jul` | The last Friday of that month. | missing | Not read. Would go into `core/quick.blood:296 date`. | P2 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/) |
| T-63 | `tues 8am`, `Wed 8pm`, `tomorrow at 2pm` | Day and reminder together. | present | Read as day and reminder (`core/quick.blood:535 time`), also `at 14:00`, `noon`, `half past 7`. | P0 | — | — | [natural language](https://culturedcode.com/things/support/articles/9780167/), [reminders](https://culturedcode.com/things/support/articles/2803585/) |
| T-63a | `2p` | A time alone, with one letter for pm. | partial | `2pm`, `2 pm` and `at 2` are read, `2p` is not (`core/quick.blood:535 time`). | P2 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/) |
| T-63b | `10-3 9` | Date and hour without any word between them. | missing | Not read; `3 Oct at 9` is. Follows T-61 in `core/quick.blood`. | P2 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/) |
| T-63c | Morning or afternoon | With a 12-hour clock the app picks am or pm sensibly and sometimes offers both. | partial | A bare hour before 7 counts as afternoon, later ones as morning unless that is over (`core/quick.blood:650 minute_of`). Missing: offering both. | P2 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-64 | Languages | English, German, French, Italian, Spanish, Russian, Chinese and Japanese, such as `15 jours` or `15 Tage`. | partial | English and German (`core/quick.blood`); `in 15 Tagen` is read, `15 Tage` alone is not. Missing: six languages. | P2 | — | 28 | [natural language](https://culturedcode.com/things/support/articles/9780167/), [3.1 blog](https://culturedcode.com/things/blog/2017/07/things-3-1-repeating-to-dos-date-parsing/), [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| T-65 | Where typed dates work | In the When and the Deadline popover, for new and existing to-dos. | partial | Only when a to-do is added (`core/app.blood` App.add, `core/bar.blood` App.bar_parsed). Missing: a typed date for existing to-dos; the parser can serve both popovers. | P0 | — | 06 | [natural language](https://culturedcode.com/things/support/articles/9780167/) |

### Reminders and notifications

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-69 | One short notification | A reminder is a single notification of the system with its usual sound. The app must be running. | present | Zonu posts once while running and catches up at launch (`core/model.blood:415`, `main.blood:409`). Its own reminder sound has a separate switch (`core/sounds.blood:30`). | P0 | — | — | [reminders](https://culturedcode.com/things/support/articles/2803585/), [notification help](https://culturedcode.com/things/support/articles/1665164/) |
| T-70 | Reminders on every device | A new reminder is pushed to all devices at once. | missing | No sync; reminders stay on this Mac. | P1 | sync | parked | [features](https://culturedcode.com/things/features/), [notification help](https://culturedcode.com/things/support/articles/1665164/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-71 | Snooze | From the notification: 15 minutes, 1 hour, 3 hours or Tomorrow. | missing | The notification has no buttons (`main.blood:409`). Would need actions and an identifier per to-do; `remind` can hold the new time. | P1 | — | 21 | [reminders](https://culturedcode.com/things/support/articles/2803585/), [3.24 blog](https://culturedcode.com/things/blog/2026/09/things-for-os-27-and-siri-ai/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-72 | Complete from the notification | A button in the notification completes the to-do without opening the app, repeating ones too. | missing | No buttons (`main.blood:409`). `core/many.blood:103 set_done` can do the rest. | P1 | — | 21 | [iPhone notes](https://culturedcode.com/things/support/articles/2409121/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-73 | To-do in the opened notification | Expanding the notification shows the to-do with notes, checklist, tags and dates. | missing | It shows the title only. A drawn preview needs a separate extension; the first lines of the note as text would work in chunk 21. | P2 | apple | parked | [Mac notes](https://culturedcode.com/things/support/articles/1100684/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/), [Vision notes](https://culturedcode.com/things/support/articles/2094967/) |
| T-74 | Click shows the to-do | A click opens the app and reveals the to-do in Today, past a tag filter; dismissing opens nothing. | partial | A click brings Zonu forward but doesn't show the to-do; the toolkit's click report is never read (`main.blood:409`). | P1 | — | 21 | [Mac notes](https://culturedcode.com/things/support/articles/1100684/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |
| T-75 | Time Sensitive | Reminders get through a Focus if the user allows it. | missing | Ordinary notifications. Time Sensitive needs an entitlement from Apple. | P2 | apple | parked | [notification help](https://culturedcode.com/things/support/articles/1665164/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-77 | Reminder on repeating to-dos | The time is part of the rule and returns with every copy; the template shows a bell. | partial | The reminder moves along to the next one (`core/model.blood:224 Todo.occurrence`). Missing: a sign for it on the row. | P1 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-78 | Stale notifications go away | A delivered notification disappears when its reminder is moved or its project is trashed. | missing | Once posted it stays: Zonu keeps no identifier (`main.blood:409`). Belongs to the same work as T-71. | P2 | — | 21 | [notification help](https://culturedcode.com/things/support/articles/1665164/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-79 | Reminders on the watch | The watch mirrors the iPhone's reminders and needs the iPhone nearby. | missing | No iPhone app yet. Skip: iPhone notifications reach the watch without any work of ours. | P2 skip? | iOS, watch | skip? | [notification help](https://culturedcode.com/things/support/articles/1665164/) |

### Repeating to-dos

In Zonu one to-do carries the rule. Completing it makes the next one, an ordinary to-do with the same rule; there is no hidden template.

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-80 | Template and copies | A template holds rule, title, notes, tags and checklist and makes copies when due. Editing a copy changes only that one, editing the template all later ones. | partial | The next one is made from the completed one (`core/model.blood:224 Todo.occurrence`), so every edit carries on. Missing: changing just this one. | P1 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/) |
| T-81 | Sign and link on copies | Copies have a grey repeat sign; an open copy links to its template. | partial | Rows with a repeat rule show the sign even when completed (`view/page.blood:437-441`). There is no separate template to link to (T-80). | P2 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/), [3.23 blog](https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/) |
| T-82 | Make it repeat | File → New Repeating To-Do, Items → Repeat or ⇧⌘R, with a dialog that shows the next date. | partial | Repeat in the panel and add bar, or typed as `every 2 weeks` (`view/detail.blood:295 repeat`, `core/quick.blood:463 every`). Missing: menu items, key, and the next date in the dialog. | P1 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [3.23 blog](https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/) |
| T-83 | Regular schedule | A new copy comes on every date of the rule, whether or not the last one was done; missed ones pile up in Today. | partial | Dates are fixed, but the next one comes only after completing, and missed dates are skipped (`core/dates.blood:30 advance`). Missing: copies that come by themselves. | P1 | — | 12 | [repeat patterns](https://culturedcode.com/things/support/articles/3743733/), [repeating](https://culturedcode.com/things/support/articles/2803564/) |
| T-84 | After completion | The next copy comes a set number of days, weeks, months or years after the last was done. | missing | `advance` always counts from the old date. Needs a saved mark beside `repeat` and a choice in `view/detail.blood:295`. | P1 | — | 12 | [repeat patterns](https://culturedcode.com/things/support/articles/3743733/), [repeating](https://culturedcode.com/things/support/articles/2803564/) |
| T-85 | Daily | Every N days. | present | Every 1 to 999 days (`core/model.blood` Repeat, `view/detail.blood:295`). | P1 | — | — | [repeating](https://culturedcode.com/things/support/articles/2803564/), [repeat patterns](https://culturedcode.com/things/support/articles/3743733/) |
| T-86 | Weekly on chosen days | Every N weeks, on one or more weekdays. | partial | Every N weeks on the weekday of the date. `every Monday and Thursday` is not read (`core/quick_tests.blood:224`). Missing: several weekdays. | P1 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/), [repeat patterns](https://culturedcode.com/things/support/articles/3743733/) |
| T-87 | Monthly | Every N months on one or more dates, on a weekday such as the third Tuesday, or on the last day. | partial | Every N months on one date; the 31st falls on the last day of shorter months (`core/dates.blood:30`, `core/quick_tests.blood:176`). Missing: nth weekday, several dates, last day as a choice. | P1 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/), [repeat patterns](https://culturedcode.com/things/support/articles/3743733/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |
| T-88 | Yearly | Every N years on one or more dates, or the last day of a month. | partial | Every N years on one date (`core/dates.blood:30 advance`). Missing: several dates. | P2 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/), [repeat patterns](https://culturedcode.com/things/support/articles/3743733/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |
| T-89 | End | Never, on a date, or after a number of times. Regular schedules only. | missing | A repeat runs until it is set to Once. Needs an end date and a count beside `repeat` (`core/model.blood` Todo). | P1 | — | 12 | [repeat patterns](https://culturedcode.com/things/support/articles/3743733/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |
| T-90 | Deadline on each copy | Add Deadlines sets the deadline to the repeat day; a number of days earlier brings the copy into Today before it. | missing | Only one date. Needs the start date (T-06) and a saved number of days; `Todo.occurrence` would set both. | P1 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/) |
| T-90a | Start Early after completion | Repeats after completion can also appear early, by up to 100 days. | missing | Follows T-84 and T-90 with the same saved number. | P2 | — | 12 | [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |
| T-91 | Complete early | A coming repeat has an ordinary checkbox; ticking it plans the next one by the rule. | present | The next one is an ordinary to-do and can be ticked any time (`core/many.blood:103 set_done`, `core/dates.blood:30`). | P1 | — | — | [3.23 blog](https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/), [repeating](https://culturedcode.com/things/support/articles/2803564/) |
| T-92 | Make Exception or Update Rule | Moving a regular repeat asks: move only this one, or change the rule. | partial | A new date always becomes the rule from then on (`core/model.blood:270 Todo.set_due`), without asking. Missing: moving just this one. | P1 | — | 12 | [3.23 blog](https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-93 | Move an after-completion repeat | It moves at once, without a question. | missing | Comes with T-84. | P2 | — | 12 | [3.23 blog](https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-94 | Create Next Copy | Makes the next copy now, to prepare its notes or checklist. | missing | The next one exists only after completing (`core/model.blood:224`). Would be a line in the repeat part of the card. | P2 | — | 12 | [3.23 blog](https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/), [repeating](https://culturedcode.com/things/support/articles/2803564/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-95 | Show Previous Copy | Jumps from the template to the last copy. | missing | A finished one knows its next one (`next` in `core/model.blood` Todo), but nothing in the app goes there. | P2 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/) [unverified version] |
| T-96 | Pause and Resume | Stops new copies for a while and keeps the rule. | missing | Only Once, which forgets the rule (`view/detail.blood:295`). Needs a saved mark beside `repeat`. | P1 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/) |
| T-97 | Stop | Ends the repeating and leaves an ordinary to-do. | present | Once in the panel (`view/detail.blood:295`, `core/model.blood:279 set_repeat`). Removing the date does the same. | P1 | — | — | [repeating](https://culturedcode.com/things/support/articles/2803564/) |
| T-98 | Pause, resume or stop several | Works on all selected repeating to-dos; the rule itself can't be changed for several. | missing | Selected to-dos have no repeat command (`core/pop.blood`). Would go into `core/many.blood`. | P2 | — | 12 | [3.23 blog](https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/), [repeating](https://culturedcode.com/things/support/articles/2803564/) |
| T-99 | Checklist of a template | Items can be edited there but only be checked off in a copy. | missing | No templates; in Zonu the next one starts with all subtasks open (`core/model.blood:224`). Follows T-80. | P2 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/) |
| T-101 | Repeating to-dos in projects | An ordinary project may contain repeating to-dos, also under headings. | partial | Repeats work in every list and the next occurrence stays in it (`core/model.blood:224`). Lists have no headings yet. | P1 | — | 10 | [3.1 blog](https://culturedcode.com/things/blog/2017/07/things-3-1-repeating-to-dos-date-parsing/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-102 | Repeating projects | A whole project with headings, to-dos and checklists returns by a rule, with reminder and deadline if wanted. | missing | Lists have no dates or repeats (`core/model.blood` List). Needs project dates first; same as P-23. | P1 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/), [3.23 blog](https://culturedcode.com/things/blog/2026/08/repeating-to-dos-refined/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-103 | Limits inside repeating projects | Their to-dos have no dates, repeats or done marks of their own; these are removed when moved in. | missing | Comes with T-102. | P2 | — | 12 | [repeating](https://culturedcode.com/things/support/articles/2803564/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-104 | Where repeats are refused | Not in Quick Entry and not on copies; a repeating to-do can't become a project. | missing | Skip: Zonu can already repeat from Quick Add (`core/bar.blood` bar_parsed), which is better. Only the project rule matters, in P-26. | P2 skip? | — | skip? | [repeating](https://culturedcode.com/things/support/articles/2803564/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/), [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |

### Completing, canceling, reopening

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-105 | Complete | A click on the box or ⌘K. | present | A click on the box or ⌘D, also for several (`core/pick.blood:218 App.act`). The key is K-15. | P0 | — | — | [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-106 | Cancel | ⌥⌘K, ⌥-click on the box, or Cancel in the context menu: finished without being done, and kept in the Logbook. | missing | Only done or deleted. Needs a saved mark beside `done_at` and an arm in `core/pick.blood:218 App.act`. | P1 | — | 08 | [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-107 | Look of done and canceled | Done has a tick; canceled has an × and a line through the title. | partial | Done has a tick, and the title is struck through (`view/look.blood:373 checkbox`, `view/page.blood:474`). Missing: the canceled look, and telling the two apart. | P1 | — | 08 | [iPhone notes](https://culturedcode.com/things/support/articles/2409121/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-109 | Reopen | Unticking a done or canceled item makes it open again. | partial | Unticking a completed to-do reopens it and takes back an untouched next repeat (`core/many.blood:103`). There is no canceled state yet (T-106). | P0 | — | 08 | [Mac notes](https://culturedcode.com/things/support/articles/1100684/), [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| T-127 | Undo and redo | ⌘Z takes back the last action, also a deletion; redo brings it back. Across the app on iPhone and iPad since 3.6. How far back it reaches on the Mac is `[unverified]`. | partial | ⌘Z and ⇧⌘Z take back and bring back every action, step by step and without a time limit, until Zonu quits (`core/undo.blood`, `core/deeds.blood`). It keeps the last 5,000 steps, or fewer if they need more than 16 MB. A title or note that was left is one step. The menu says what it takes back, also for links, scripts and imports. In the empty field for a new to-do, and in a title, note or subtask where nothing was typed yet, ⌘Z does the same. Missing: that in the empty fields for a search and a comment, and going to where the step happened. | P0 | — | 05 | [FAQ](https://culturedcode.com/things/support/articles/2967034/), [3.6 post](https://culturedcode.com/things/blog/2018/05/desktop-class-productivity-for-ipad/) |
| T-110 | Completion date | The Logbook shows the full date on each item; Get Info also has the time. | partial | Completed is grouped by day; rows say how long ago, the panel the day (`core/clock.blood:28 since`). Missing: the time, although it is saved. | P2 | — | 08 | [3.5 blog](https://culturedcode.com/things/blog/2018/04/things-3-5/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |

### Duplicate, convert, paste, links, dates

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-112 | Duplicate a to-do | ⌘D copies it with notes, tags and checklist; the copy gets new creation dates. | missing | Only whole lists can be duplicated (`core/share.blood:138 duplicate`). ⌘D completes in Zonu today. Would go into `core/pick.blood`. | P1 | — | 09 | [templates](https://culturedcode.com/things/support/articles/2693493/), [shortcuts](https://culturedcode.com/things/support/articles/2785159/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |
| T-116 | Paste lines as to-dos | ⌘V in a list makes one to-do per line, without bullets; at most 100 lines. | present | The same with up to 500 lines; indented ones become subtasks and dates are read (`core/share.blood:100 paste`). | P1 | — | — | [3.5 blog](https://culturedcode.com/things/blog/2018/04/things-3-5/), [from other apps](https://culturedcode.com/things/support/articles/2803569/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-117 | Paste lines into a title | The first line becomes the title, the rest goes into the notes. | missing | The title is a field of one line (`core/title.blood`); nothing reaches the note. Would go there. | P2 | — | 13 | [3.5 blog](https://culturedcode.com/things/blog/2018/04/things-3-5/), [from other apps](https://culturedcode.com/things/support/articles/2803569/) |
| T-118 | Links everywhere | Web addresses, links to other apps and the app's own links can be clicked in titles, notes and checklists. | partial | Only `http` and `https`, in notes and comments (`core/note.blood:87 is_web`). Missing: other kinds of link, titles and subtasks. | P1 | — | 14 | [3.5 blog](https://culturedcode.com/things/blog/2018/04/things-3-5/), [Markdown guide](https://culturedcode.com/things/support/articles/4651820/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-120 | Links to files and folders | Dropping a file from Finder inserts its full path as a link; a click shows it in Finder. | partial | Files are attached by path to an existing to-do (`core/files.blood`, `drops.blood:24 landing`). Missing: a drop on a list that makes a new to-do. | P2 | — | 17 | [from other apps](https://culturedcode.com/things/support/articles/2803569/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-123 | Contacts (also T-124) | Old lists of people in the sidebar for handed-on to-dos, reached with ⌥ in the File menu. | missing | Nothing like it. Skip: the maker plans to retire it and recommends tags. | P2 skip? | — | skip? | [contacts](https://culturedcode.com/things/support/articles/2803571/) |
| T-125 | Get Info | Shows when an item was created and completed, with the time. In the Items and the context menu. | partial | The panel's footer has the created or completed day (`view/detail.blood:583`). Missing: the time, the creation day once done, and lists. | P2 | — | 09 | [Get Info](https://culturedcode.com/things/support/articles/8453951/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| T-126 | Modification date | Kept for every item and reset in a duplicate; not shown in Get Info. | missing | Not saved. A new field in `core/model.blood` Todo; useful for AppleScript and sync. | P2 | — | 02 | [iPhone notes](https://culturedcode.com/things/support/articles/2409121/), [Get Info](https://culturedcode.com/things/support/articles/8453951/) |

<details>
<summary>To-dos, dates and repeats: dropped as duplicates</summary>

- T-04 (tags on to-dos) → P-47, P-51, K-80
- T-29 (syncing parts of notes) → A-173
- T-31 (searching notes) → Q-10
- T-50 (Tomorrow and Deadlines lists) → L-15, L-16
- T-55 (keys that move the start date) → K-36 to K-39; that ⌃[ counts from the deadline when there is no start date belongs to K-37
- T-56 (keys that move the deadline) → K-41 to K-44
- T-100 (where repeating templates are listed) → L-17, L-38
- T-108 (Logbook and when things move there) → L-08, L-48, L-49
- T-113 (Convert to Project) → P-26
- T-114 (Copy Link) → A-05
- T-115 (Copy As) → A-138, S-43
- T-119 (opening links by keyboard and in the background) → K-85, K-86
- T-121 (links to mails, Mail to Things) → Q-17, A-145
- Merged inside this part: T-33 into T-05, T-42 into T-06, T-68 into T-08, T-124 into T-123

</details>

<details>
<summary>To-dos, dates and repeats: dropped as not a feature</summary>

- T-122 (phone numbers and mail addresses in notes): not documented by the maker, only an open question. `mailto:` and `tel:` links are part of T-118.

</details>

<details>
<summary>To-dos, dates and repeats: not in the reference app</summary>

- T-24, coloured text and attachments in notes: Zonu has no coloured text, but it has files on to-dos (`core/files.blood`).
- T-66, dates read in the title: Zonu has them (`core/quick.blood:885 parse`).
- T-67 and T-76, reminders on deadlines or on to-dos without a day: Zonu has them, since a reminder can stand on any day (`core/clock.blood:99 App.remind_at`).
- T-69, a choice of notification sound and sorting by reminder: Zonu has neither.
- T-111, changing the completion date by hand [unverified]: Zonu can't either. The URL scheme's `completion-date` is in A-25 and A-63.
- Repeats typed in the title (`every 2 weeks`, `täglich`): Zonu has them (`core/quick.blood:463 every`).

</details>

## Quick Entry, navigation and windows

### Quick Entry

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-01 | Quick Entry: panel over any app | ⌃Space in any app opens a floating panel for a new to-do; the app in front stays where it is. | present | Quick Add on ⌃⌥W (Nightly ⌃⌥⇧W), a panel that takes the keyboard without bringing Zonu forward: `host.blood:118 quick_window`, `core/bar.blood`. Needs Zonu running. Its key: K-08. | P0 | — | — | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) · [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| Q-01a | Change or switch off its shortcut | Settings → Quick Entry takes any keys, function keys included, and can switch the shortcut off. ⇧ alone isn't accepted (macOS 15.2). | missing | The key is fixed as key code 13 with ⌃⌥: `host.blood:27`, `core/build.blood`. No setting. The check for a clash with another app exists (`mac/bar.m:21`) and can be reused. | P1 | — | 01 | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-01b | Drag the panel by its top edge | The Quick Entry window can be moved by its top edge. | missing | Quick Add always opens in the upper middle of the screen under the pointer and stays there: `host.blood:128 quick_spot`. | P2 | — | 15 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-01c | Drop something on the Dock icon | Files, links, mails or text dropped on the app's Dock icon become a new to-do with a link in its notes. | missing | The app takes no drops on its Dock icon: `mac/Info.plist` names no document types, and the toolkit handles no open events. Same path as links that start the app (chunk 18). | P2 | — | 17 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-01d | New To-Do from the Dock | Control-clicking the Dock icon offers New To-Do. | missing | A click reopens the main window (`mac/menu.m:30-31`, `main.blood:317`). There is no Dock menu command to create a to-do. | P2 | — | 21 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-02 | Notes in Quick Entry | The panel has the whole notes field, with Markdown and the emoji picker (⌃⌘Space). | missing | One line of text only: `view/quick.blood:80 field`. The panel's height is computed for lists of lines (`core/bar.blood App.bar_height`), so it must learn to grow with fields. | P0 | — | 15 | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-02a | Tags in Quick Entry | ⇧⌘T opens the tag picker in the panel; ⌃⌘T the tag window. | partial | A typed `#tag` in the title counts (`core/tags.blood:14`), but the panel doesn't suggest tags as the add bar does (`view/hints.blood:49`), and there is no picker. | P1 | — | 15 | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-02b | When in Quick Entry | Start date, This Evening, Someday and a reminder, picked or typed in the When popover. | partial | A date, time or repeat typed in the title is understood and turns blue; a list offers the next seven days: `core/bar.blood App.bar_days`. That sets the due date. No start date, evening or Someday. | P0 | — | 15 | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) |
| Q-02c | Deadline in Quick Entry | ⇧⌘D sets a deadline beside the start date. | partial | The one date of Quick Add is the due date (`core/bar.blood App.bar_parsed`). A deadline next to a start date isn't possible. | P1 | — | 15 | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) · [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| Q-02d | Checklist in Quick Entry | ⇧⌘C starts a checklist in the panel; ⌘⌫ deletes the item being edited. | missing | No subtasks in Quick Add: `core/bar.blood Bar` has text, star, day and list only. | P1 | — | 15 | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-02e | Destination button | A button, `Inbox` at first, opens the Move popover: type to find a project, area or heading, or make a new project on the spot. | partial | The list button or ↓ unfolds all lists (`core/bar.blood`, `.Lists`). No typing to narrow them, no folders or headings, no new list from there. | P0 | — | 15 | [Moving items](https://culturedcode.com/things/support/articles/9651894/) · [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) |
| Q-02f | Default destination: Inbox or Today | A setting decides whether Quick Entry files new to-dos in Inbox or in Today. | missing | A used or cancelled panel always starts at Inbox again: `core/bar.blood:31`. A setting goes into `Prefs`. | P2 | — | 15 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-03 | Save with ⌘Return or the Save button | ⌘Return or a click on Save saves the to-do and closes the panel; Return in the notes makes a new line. | partial | Return saves and closes: `core/bar.blood:255`. ⌘Return does nothing and there is no Save button. With notes in the panel, Return can't save from every field. | P0 | — | 15 | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) |
| Q-03a | Esc throws the entry away | In Quick Entry, Esc closes the panel and discards what was typed. | present | The same: `core/bar.blood:265`. Beyond that, a panel that merely loses the keyboard keeps its text for the next time. | P0 | — | — | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) |
| Q-03b | The app's shortcuts work in the panel | Date, tag, move, checklist and deadline shortcuts of the main window also work in Quick Entry. | missing | Only ⌘N and ⌘F reach the panel, to switch between adding and finding: `core/menu.blood:165`. The keys of `view/window.blood:39` belong to the main window. | P1 | — | 15 | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) · [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| Q-03c | Back to the app in front | After saving or cancelling, the keyboard returns to the app used before. | present | The panel never activates Zonu, and the front app gets the keyboard back: `core/bar.blood App.bar_close`, `main.blood:335`. | P0 | — | — | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-04 | Quick Entry on iPhone and iPad | Inside the app only: drag the + button to the `Inbox` target at the lower left, or press ⌃Space on a keyboard. | missing | No iPhone or iPad app on `main` (a draft shows a list only). | P2 | iOS | parked | [Gestures](https://culturedcode.com/things/support/articles/2803582/) · [Moving items](https://culturedcode.com/things/support/articles/9651894/) · [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |

### Quick Entry with Autofill

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-05 | Quick Entry with Autofill | A second shortcut, ⌃⌥Space, opens the panel with a link to the current page, message or file in the notes. The user adds the title. | missing | Nothing asks the app in front. Needs a second hotkey beside `HOTKEY` (`host.blood:27`), a new `mac/*.m` for Apple Events and `NSAppleEventsUsageDescription`. | P1 | apple-later | 15 | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) · [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| Q-05a | Switch Autofill on, and the Helper | A checkbox in Settings → Quick Entry; it leads to installing the separate Things Helper app, which talks to other apps. | missing | A switch belongs into the settings with chunk 15. Skip the helper: Zonu isn't sandboxed and can send Apple Events itself. | P2 skip? | — | skip? | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) |
| Q-06 | Autofill from Safari, Mail and Finder | The note links to the current Safari page, selected Mail message or selected Finder file. | missing | None. Links in notes open only as http and https (`core/note.blood:87 is_web`), so mail and file links need chunk 14 too. | P1 | apple-later | 15 | [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-06a | Autofill from other browsers | Also from ten more browsers that the release notes name, most of them built on Chromium. | missing | None. One generic script per browser family is likely enough; macOS asks for permission per browser. | P1 | apple-later | 15 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-06b | Autofill from mail, note and research apps | Airmail, MailMate, Missive, DEVONthink, DEVONagent, Evernote, Keep It, Bike, Obsidian, Drafts, Agenda, Keyboard Maestro, HoudahSpot, NetNewsWire; other apps may work. | missing | None. A plain fallback for unknown apps (window title, no link) would cover most of the use. | P2 | apple-later | 15 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) · [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) |

### Type Travel and Quick Find

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-07 | Type Travel | With no field active, just typing opens Quick Find; Return goes to the list, project, area, heading, tag or to-do found. | missing | Letters without a field do nothing: `view/window.blood:39 keys`. Needs a catch-all for letters there and a finder for places. | P0 | — | 16 | [Quick Find](https://culturedcode.com/things/support/articles/2803584/) · [Features](https://culturedcode.com/things/features/) |
| Q-08 | Quick Find as a popover | ⌘F or typing opens a popover over the page; the page stays until a result is chosen. | partial | ⌘F puts the caret in the title bar's field (`view/window.blood:111`) and results replace the page while typing. Quick Add's find mode is a panel of that kind. | P0 | — | 16 | [Quick Find](https://culturedcode.com/things/support/articles/2803584/) |
| Q-08a | ⌘F without a window | If no window is open, ⌘F opens one and starts the search. | present | The menu item opens the main window first, then focuses the search: `core/menu.blood:162 msgs`. | P2 | — | — | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-08b | Recents | Before anything is typed, Quick Find shows the lists viewed last, to hop between them. | missing | `App.go` (`core/app.blood:575`) forgets where it was. A short history also serves K-67 (back). | P1 | — | 16 | [Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-09 | Finds to-dos, projects and areas by name | The first results are titles of to-dos, projects and areas, as soon as typing starts. | partial | To-dos, best first and grouped by list: `core/search.blood:160`. Lists and folders are never results, so search can't be used to go somewhere. | P0 | — | 16 | [Quick Find](https://culturedcode.com/things/support/articles/2803584/) |
| Q-09a | Finds headings | Typing a heading's name goes to that heading inside its project. | missing | Zonu has no headings yet (chunk 10). | P1 | — | 16 | [Quick Find](https://culturedcode.com/things/support/articles/2803584/) · [Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |
| Q-09b | Finds tags | Tags are results too; small typing slips and missing accents don't matter. | partial | `#tag` finds to-dos with that whole tag, accents and case don't matter (`core/search.blood:114, 214`). Tags aren't results themselves, and slips aren't forgiven. | P1 | — | 16 | [Quick Find](https://culturedcode.com/things/support/articles/2803584/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-09c | Finds built-in lists and Settings | `tod…` goes to Today; `Settings` or `Preferences` opens the settings. | missing | `/today`, `/week` and six more commands filter to-dos (`core/search.blood:14`); they don't go anywhere. The View menu has the lists. | P1 | — | 16 | [Quick Find](https://culturedcode.com/things/support/articles/2803584/) · [Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |
| Q-09d | Special lists by name | Tomorrow, Deadlines, Repeating, All Projects and Logged Projects appear when their name is typed, and under View → Go To. | missing | Search has `/tomorrow` and `/overdue` filters. Chunks 07, 08, 09 and 12 supply the lists for Quick Find (L-15 to L-19). Keys are in K-74 to K-78. | P1 | — | 16 | [Quick Find](https://culturedcode.com/things/support/articles/2803584/) · [Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |
| Q-10 | Continue Search | A last line in the popover widens the search to notes, checklists and the Logbook. | partial | Zonu searches titles, notes, subtasks, comments and file names in one pass, including completed items (`core/search.blood:121,160`). There is no narrower initial search to expand. | P0 | — | 16 | [Quick Find](https://culturedcode.com/things/support/articles/2803584/) |
| Q-10a | Logbook and Trash sections in the results | The full results on the Mac list hits in the Logbook and the Trash apart. | partial | Zonu groups results by list. Within each match rank, open hits come before completed hits (`core/search.blood:160,183`). Neither Logbook nor Trash has a section. | P2 | — | 16 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-10b | Sign that the search is running | A small spinner while the full search works. | missing | Zonu's search answers with each letter typed, so there is nothing to wait for. Reason to skip: a search that slow would be a fault. | P2 skip? | — | skip? | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-11 | A result opens in its place | A to-do found is shown in Today or in its list, scrolled to; a tag filter that would hide it is cleared and hidden later items unfold. | partial | From Quick Add a hit opens in its list in the window (`core/bar.blood:165 App.reveal`). In the window it opens on the results page; its list isn't shown. | P1 | — | 16 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) · [Quick Find](https://culturedcode.com/things/support/articles/2803584/) |

### Navigation

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-24 | Back keeps the view | ⌘← returns to the list before, with its tag filter and unfolded later items; also after a jump to a parent list. | missing | No history (`core/app.blood:575 App.go`). Scroll position per place survives, the "completed" pill closes. Key: K-67. | P1 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-24a | Project and area headers lead there | In Anytime, Someday and grouped Today, a click on a project or area header opens that list. | missing | The headers in Today, All and Starred are pills that can't be clicked: `view/page.blood:294 section_title`. | P1 | — | 16 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) · [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| Q-24b | Click the list's title to go elsewhere | With the sidebar hidden, a click on the list name at the top opens the navigation popover. | missing | The page shows no title at all; needs the page header of chunk 04. Same popover as K-58. | P1 | — | 16 | [Quick Find](https://culturedcode.com/things/support/articles/2803584/) · [Features](https://culturedcode.com/things/features/) |

### Magic Plus

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-13 | Drag the + into a list | On iPhone and iPad the + button is dragged to a place in a list, and the new to-do starts there. The Mac has no such button. | missing | New to-dos go to the top or the end of a list: `core/model.blood:210 Book.add`. On the Mac this would be an extra; inserting at a place is needed for K-02 anyway. | P2 | — | 13 | [Gestures](https://culturedcode.com/things/support/articles/2803582/) · [Features](https://culturedcode.com/things/features/) |
| Q-13a | Drag the + for a heading or a project | Dropped at the left edge of a project it makes a heading, dropped in the sidebar a project in that area. | missing | Neither. Follows from Q-13 and headings (chunk 10). | P2 | — | 13 | [Gestures](https://culturedcode.com/things/support/articles/2803582/) · [Headings](https://culturedcode.com/things/support/articles/2803577/) |

### Selecting several

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-14 | Select with ⇧-click and ⌘-click | ⇧-click takes a range, ⌘-click adds or removes single items. | present | The same: `view/page.blood:397 press`, `core/pick.blood:103 App.pick`. | P0 | — | — | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-14a | Headings and to-dos in one selection | In a project, headings can be selected together with to-dos. | missing | Needs headings as rows of their own; `App.visible` holds ids of to-dos only (`core/pick.blood`). | P2 | — | 10 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) · [Stage Manager post](https://culturedcode.com/things/blog/2022/10/things-for-ipados-16-and-macos-13/) |
| Q-14b | Several projects selected in the sidebar | Several projects or areas can be selected in the sidebar and dragged or acted on together. | missing | The sidebar drags and acts on one line at a time: `core/arrange.blood:233`, `view/sidebar.blood:392`. | P2 | — | 17 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) · [Gestures](https://culturedcode.com/things/support/articles/2803582/) |
| Q-15 | Act on the whole selection | When, Deadline, Move, tags, complete, cancel, duplicate, copy and delete apply to everything selected, as one step. | partial | Complete, star, due today, tomorrow or none, move, delete, copy, print and mail do: `core/pick.blood:218 App.act`. Any other date, deadline, tags, cancel and duplicate for several are missing. | P0 | — | 17 | [Tags](https://culturedcode.com/things/support/articles/2803581/) · [Moving items](https://culturedcode.com/things/support/articles/9651894/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Drag and drop inside the app

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-16 | Drag to-dos into another order | To-dos are dragged up and down in a list, several selected ones together. | present | One or several rows can move within their own list (`core/pick.blood:356`). Today has no manual order (L-32a). All follows list order (L-35). | P0 | — | — | [Moving items](https://culturedcode.com/things/support/articles/9651894/) · [Gestures](https://culturedcode.com/things/support/articles/2803582/) |
| Q-16a | Pull a heading over loose to-dos | A heading dragged above to-dos at the top of a project takes them under it. | missing | No headings yet. | P2 | — | 10 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-16b | Open a list while dragging | Pressing harder on the trackpad over a project or area opens it, so the item can be put at an exact place. | partial | A closed folder opens when something is held over it for half a second (`core/arrange.blood:317 hold_over`). A list doesn't open that way. The same delay would work without Force Touch. | P2 | — | 17 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-16c | Drag between two windows | To-dos and headings are dragged from one window into another, to an exact place. | missing | There is one main window: `host.blood:25`. Follows Q-21. | P1 | — | 27 | [Windows](https://culturedcode.com/things/support/articles/2803580/) · [Features](https://culturedcode.com/things/features/) |

### Drag and drop with other apps

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-17 | Drop text, links and mails into a list | Text, web addresses or several mails dropped into a list become new to-dos with a link in the notes. | missing | The window accepts files only (`mac/drop.m:65`), and no drop on empty space (`drops.blood:24 landing`). | P1 | — | 17 | [From other apps](https://culturedcode.com/things/support/articles/2803569/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-17a | Drop into a to-do | Dropped on an open to-do, a link or text goes into its notes or checklist. | partial | Files dropped on a row or the open card are attached (`drops.blood:24`), which the reference app can't. Text, links and mails are refused. | P1 | — | 17 | [From other apps](https://culturedcode.com/things/support/articles/2803569/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-17b | Drop a file into a list | A file from the Finder dropped into a list makes a to-do with a `file://` link; the file isn't attached. | missing | Files need an existing to-do. A drop between rows should make a new one with the file attached. | P2 | — | 17 | [From other apps](https://culturedcode.com/things/support/articles/2803569/) |
| Q-17c | Drop a person from Contacts | A contact dropped into the window becomes a to-do linked to that person. | missing | None. Reason to skip: the reference app has retired its contacts feature (T-123), so little depends on it. | P2 skip? | — | skip? | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) · [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/) |
| Q-18 | Drag to-dos out as text | To-dos, headings or projects dragged into another app arrive as plain text. | missing | Nothing can be dragged out of Zonu; rows are dragged inside the window only (`view/page.blood:365`). The text exists: `core/share.blood:195 lines`. | P2 | — | 17 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) · [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/) |

### Moving

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-19 | Move popover | ⇧⌘M, the toolbar arrow or the menu opens a list of targets that fit: to-dos to Inbox, projects, areas; projects to areas; headings to projects. | partial | "Move to" is a submenu with all lists, for one or several to-dos: `core/pop.blood:96 todo`. No popover, no folders as targets, no key. | P0 | — | 09 | [Moving items](https://culturedcode.com/things/support/articles/9651894/) |
| Q-19a | Type the target | Typing narrows the targets; headings appear only then. Part of the project name plus part of the heading works (`far prep`). | missing | The submenu can't be searched. The finder of chunk 16 should serve both. | P0 | — | 09 | [Moving items](https://culturedcode.com/things/support/articles/9651894/) |
| Q-19b | New project while moving | If the name typed doesn't exist, + New Project "name" creates it and moves the items there. | missing | A list must be made first with ⌘L. | P1 | — | 09 | [Moving items](https://culturedcode.com/things/support/articles/9651894/) |
| Q-19c | `No Project/Area` in Move | The Move popover can remove a to-do from its project or area, or a project from its area. | missing | The Move submenu only lists destinations (`core/pop.blood:109-111`). Removing a list from its folder by other means is covered in P-57a. | P1 | — | 09 | [Moving items](https://culturedcode.com/things/support/articles/9651894/) |
| Q-19d | Move projects and headings by popover | The same popover moves a project to another area and a heading to another project. | partial | A list changes its folder in the sheet `view/sheets.blood:167` or by dragging. No headings. | P1 | — | 09 | [Moving items](https://culturedcode.com/things/support/articles/9651894/) · [Headings](https://culturedcode.com/things/support/articles/2803577/) |

### Slim Mode

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-20 | Slim Mode | Without the sidebar the window can shrink to one narrow list. | partial | The sidebar can be hidden (`view/window.blood:6`), but the window never gets smaller than 900 × 520 pt (`host.blood:97`), and an open to-do needs a card of 340 pt beside the list. | P1 | — | 26 | [Sidebar](https://culturedcode.com/things/support/articles/3238254/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-20a | Drag the sidebar's edge | Pulling the edge of the sidebar changes its width, hides it and brings it back. | missing | The width is a constant, 234 pt: `view/look.blood:9`. | P1 | — | 26 | [Sidebar](https://culturedcode.com/things/support/articles/3238254/) |
| Q-20b | Two-finger swipe for the sidebar | A swipe left or right on the trackpad hides or shows the sidebar. | missing | No swipe is read anywhere; the toolkit passes scrolling only. | P1 | — | 26 | [Sidebar](https://culturedcode.com/things/support/articles/3238254/) · [Features](https://culturedcode.com/things/features/) |
| Q-20c | The sidebar stays as it was | Shown or hidden is remembered over a restart. | present | `Prefs.side_hidden`, `core/model.blood:118`. | P2 | — | — | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Windows

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-21 | Several windows | Each window shows its own list with its own selection, on any display or desktop. | missing | One main window; `App` holds one place, one open to-do and one selection (`core/app.blood:88`). A second window makes the toolkit poll every 16 ms (`main.blood:196`), to be solved first. | P1 | — | 27 | [Windows](https://culturedcode.com/things/support/articles/2803580/) · [Features](https://culturedcode.com/things/features/) |
| Q-21a | New Window button | A button at the upper right opens a window with Today; its key is ⌃⌘N (K-46). | missing | The title bar has only the Zonu menu and the search field: `view/window.blood:79`. | P2 | — | 27 | [Windows](https://culturedcode.com/things/support/articles/2803580/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-21b | Show in Project in a new window | ⌥ held in a to-do's context menu turns Show in Project into opening the project in a new window. | missing | Neither the command (see K-65) nor windows. The menu is built in `core/pop.blood:96`. | P2 | — | 27 | [Windows](https://culturedcode.com/things/support/articles/2803580/) |
| Q-21c | Open in New Windows for several projects | With several projects selected, the context menu opens each in its own window. | missing | No selection in the sidebar (Q-14b) and no windows. | P2 | — | 27 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-21d | Windows come back after a restart | The app opens with its windows, their size and their lists as they were. | missing | Every start opens Inbox (`core/app.blood:100`) at 1180 × 760 in the middle of the screen (`host.blood:93`). Size and place would be saved in `Prefs`. | P1 | — | 26 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-22 | Full screen, Split View, tiling, Stage Manager | The app works full screen, beside another app and in tiles, down to a narrow width. | partial | Full screen works (View menu). The minimum width of 900 pt is too wide for half of a small display. Follows Q-20. | P1 | — | 26 | [Features](https://culturedcode.com/things/features/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) · [Stage Manager post](https://culturedcode.com/things/blog/2022/10/things-for-ipados-16-and-macos-13/) |

### Context menus and toolbar

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-25 | Context menu of a to-do | When, Move, Tags, Deadline, Repeat, Complete, Cancel, Log Completed, Convert to Project, Remove from Project, Duplicate, Delete, Share, Get Info. | partial | Complete, star, due today, tomorrow or none, move to a list, up, down, delete: `core/pop.blood:96`. The other entries come with their features. | P0 | — | 09 | [Moving items](https://culturedcode.com/things/support/articles/9651894/) · [Get Info](https://culturedcode.com/things/support/articles/8453951/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-25a | Context menu of a project or area | Open in New Window, When, Tags, Deadline, Move, Complete, Cancel, Duplicate, Delete, Share, Get Info. | partial | Lists: rename or move to folder, up, down, delete; folders: rename, up, down, remove (`core/pop.blood:46-59`). Duplicating a list is in the toolbar's More menu. | P1 | — | 09 | [Moving items](https://culturedcode.com/things/support/articles/9651894/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) · [Sharing](https://culturedcode.com/things/support/articles/2803566/) |
| Q-25b | Context menu of Inbox and the other fixed lists | Control-click on a fixed list offers Share… and a new window. | missing | No menu on Inbox and the smart lists: `view/sidebar.blood:341`. What it would offer today sits in the toolbar's More menu. | P2 | — | 20 | [Sharing](https://culturedcode.com/things/support/articles/2803566/) · [Windows](https://culturedcode.com/things/support/articles/2803580/) |
| Q-25c | Context menu of a heading | Move, duplicate, convert to project, archive and delete, by right-click or the ••• at its end. | missing | No headings. What each entry does: P-35 to P-40. | P1 | — | 10 | [Headings](https://culturedcode.com/things/support/articles/2803577/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-26 | Toolbar at the foot of the window | New To-Do, New Heading, When, Move, Quick Find and More, changing with the list and the selection and with the window's width. | partial | A floating toolbar with Sort, Scene, Print and More, the same everywhere: `view/tools.blood:9`. No new to-do, when, move or search in it. | P1 | — | 26 | [Moving items](https://culturedcode.com/things/support/articles/9651894/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) · [Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |
| Q-26a | Shortcuts in tooltips | A tooltip on each toolbar button names its shortcut, also a changed one. | missing | No tooltips in Zonu. They should read the key table of chunk 01. | P2 | — | 26 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| Q-26b | Touch Bar | Buttons for the most used commands on the Touch Bar, which the user can arrange. | missing | None. Reason to skip: Apple no longer builds Macs with a Touch Bar. | P2 skip? | — | skip? | [3.5 post](https://culturedcode.com/things/blog/2018/04/things-3-5/) · [Features](https://culturedcode.com/things/features/) |

### Launchers

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| Q-27 | Alfred workflow | Keyword `+`, then `title #tag1 #tag2 [project] ::note >duedate`; other launchers send the same line by AppleScript. | missing | Quick Add fills this place without another app. For launchers: an AppleScript command (A-113) or a URL (chunk 18) that takes such a line. | P2 | — | 19 | [Launchers](https://culturedcode.com/things/support/articles/2803574/) |
| Q-27a | LaunchBar's Add to Things | LaunchBar brings a command of its own for adding to-dos. | missing | It is made by LaunchBar. Reason to skip: only its makers can add Zonu; Q-27 gives them the way in. | P2 skip? | — | skip? | [Launchers](https://culturedcode.com/things/support/articles/2803574/) |
| Q-27b | Raycast extension | A community extension with 13 commands: quick add, new to-do or project, search, the lists, Today in the menu bar, tags. | missing | None. Reason to skip: it isn't Cultured Code's. A Zonu extension can be built once URLs (chunk 18) and AppleScript (chunk 19) exist. | P2 skip? | — | skip? | [Raycast](https://www.raycast.com/loris/things) |

## Keyboard shortcuts

None of Zonu's shortcuts can be changed yet, and each is written three times (`view/window.blood:39`, `core/menu.blood:42`, `view/settings.blood:197`). Chunk `01` puts them into one table. "Free" means that Zonu does nothing with the keys today.

### The shortcuts as a whole

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-216 | Shortcuts of one's own | Any command in the app's menus can get another shortcut in the Mac's own System Settings. | partial | Zonu's commands are real menu items (`mac/menu.m:78`), so that should work for them (not tried), but the built-in key stays active in `view/window.blood:39`. Zonu's own settings only show the keys. | P1 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-217 | Shortcuts follow the keyboard layout | Shortcuts adapt to the active keyboard, so each layout has its own list. | partial | Keys are matched by character, except Quick Add, which is the place of W on a US keyboard (`host.blood:29`). ⌘/, ⌃[ and ⌃] need extra keys on a German keyboard and want others there. | P1 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Sidebar](https://culturedcode.com/things/support/articles/3238254/) |
| K-218 | Help → Keyboard Shortcuts | The Help menu opens a page with all shortcuts. | partial | Settings → Shortcuts lists 20 entries (`view/settings.blood:197`). Help links only to the website (`core/menu.blood:95`). It needs a link to the full list from chunk 01. | P2 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |

### Create

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-01 | ⌘N New to-do | Creates a to-do in the current list. | present | ⌘N puts the caret in the add bar; Return adds the to-do to the list on screen: `view/window.blood:45`. Starting it in place inside the list is chunk 13. | P0 | — | — | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-02 | Space New to-do below selection | Inserts a to-do directly under the selected one. | missing | Taken: Space on a focused row opens it, as Return does (`view/page.blood:359`, toolkit). To-dos can't be inserted at a place (`core/model.blood:210`). | P0 | — | 13 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-03 | ⌘V New to-dos from clipboard | Makes one to-do of each line of text on the clipboard, up to 100. | present | ⌘V, or ⇧⌘V from anywhere; up to 500 lines, with bullets, ticks, dates, subtasks and notes read: `core/share.blood:100 paste`. | P1 | — | — | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [From other apps](https://culturedcode.com/things/support/articles/2803569/) |
| K-04 | ⇧⌘C New checklist in open to-do | Adds a checklist, or an item to it, in the open to-do. | partial | Function there by clicking "Add a subtask" in the card (`view/detail.blood:389`). No key. ⇧⌘C is taken by Copy List (`core/menu.blood:64`), which ⌘C does as well. | P1 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-05 | ⌥⌘N New project | Creates a project. | partial | ⌘L makes a new list, which becomes the project: `view/window.blood:47`. ⌥⌘N is free; ⌘L is wanted for K-65. | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-06 | ⇧⌘N New heading | Creates a heading in the project. | missing | No headings. Keys free. | P0 | — | 10 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Headings](https://culturedcode.com/things/support/articles/2803577/) |
| K-07 | ⌥⇧⌘N New heading with selection | Creates a heading and moves the selected to-dos under it. | missing | No headings. Keys free. | P1 | — | 10 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Headings](https://culturedcode.com/things/support/articles/2803577/) |
| K-08 | ⌃Space Open Quick Entry | Opens Quick Entry from any app; can be changed. | partial | ⌃⌥W does it: `host.blood:32 call_by_key`. ⌃Space is free in Zonu, but macOS uses it to switch keyboard languages, so it should be a choice (Q-01a). | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) |
| K-09 | ⌃⌥Space Quick Entry with Autofill | Opens Quick Entry with the link of the app in front; can be changed. | missing | No Autofill (Q-05) and room for one hotkey only. Free in Zonu; macOS uses the keys for the next keyboard language. | P1 | apple-later | 15 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) |

### Edit

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-10 | Return Open selected item | Opens the selected to-do. | present | The same: `view/page.blood:360`. | P0 | — | — | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-11 | ⌘Return Save and close item | Closes the open to-do; Esc does too. Changes are kept. | partial | Esc closes it, and everything is saved while typing: `core/app.blood:707`. ⌘Return is taken: on a row it selects or deselects, in a note it opens the link. | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-12 | ⌘D Duplicate selected item | Duplicates to-dos, a heading or a project. | partial | A list can be duplicated in the More menu (`core/share.blood:138`), a to-do can't. ⌘D is taken by Complete (`view/window.blood:54`). | P1 | — | 09 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-13 | ⌘C Copy to-do or project | Copies to-dos, a heading or a project, for other apps as text and for other lists as items. | partial | ⌘C copies the picked to-dos or the whole page as text: `view/window.blood:62`, `core/share.blood:72 copy`. Star, reminder, comments and files are lost on pasting back. | P1 | — | 17 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-14 | ⌘V Paste to-do or project | Pastes copied items into the current list. | partial | ⌘V turns copied text back into to-dos with subtasks, notes, due date and repeat (`core/share.blood:282 read`). No full copy, no lists as a whole. | P1 | — | 17 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-15 | ⌘K Complete selected item | Completes or reopens the selection. | partial | ⌘D does it: `view/window.blood:54`, `core/menu.blood:82`. ⌘K is free; ⌘D should then duplicate (K-12). | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-16 | ⌥⌘K Cancel selected item | Marks the selection as canceled; ⌥-click on the box does the same. | missing | No canceled state. Keys free; a click on the box ignores ⌥. | P1 | — | 08 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-17 | ⇧⌘Y Move completed to Logbook | Clears completed and canceled items out of the lists at once. | missing | Completed to-dos leave by themselves after 180 ms (`core/pick.blood:235`). Keys free. | P2 | — | 08 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Select

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-18 | ⌥↑ Select first | Selects the first item of the list. | missing | Taken: on a row, ⌥↑ moves the to-do up (`view/page.blood:385`); in the sidebar and on a subtask it moves the line. | P1 | — | 17 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-19 | ⌥↓ Select last | Selects the last item of the list. | missing | Taken in the same way: ⌥↓ moves the to-do, list or subtask down. | P1 | — | 17 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-20 | ⇧↑ Extend selection upwards | Adds the item above. | present | The same: `view/window.blood:69`, `core/pick.blood:150 App.walk`. | P0 | — | — | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-21 | ⇧↓ Extend selection downwards | Adds the item below. | present | The same: `view/window.blood:70`. | P0 | — | — | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-22 | ⌥⇧↑ Extend selection to top | Selects from here to the top of the list. | missing | Keys free. ⇧-click on the first row does it with the mouse. | P2 | — | 17 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-23 | ⌥⇧↓ Extend selection to bottom | Selects from here to the end of the list. | missing | Keys free. ⇧-click on the last row does it with the mouse. | P2 | — | 17 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-24 | ⌘A Select all | Selects the current section; pressed again, all sections of the list. | partial | ⌘A picks all rows of the page at once: `core/pick.blood:141 App.pick_all`. The step by section, in Today or under a heading, is missing. | P1 | — | 17 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Move

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-25 | ⇧⌘M Move item to another list | Opens the Move popover, for closed and open to-dos, several at once, and in Quick Entry. | partial | Moving is in the context menu and by dragging (`core/pop.blood:109`). No popover (Q-19), no key. Keys free. | P0 | — | 09 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Moving items](https://culturedcode.com/things/support/articles/9651894/) |
| K-26 | ⌥⌘V Move copied item to here | After ⌘C, moves the original items to this list and doesn't make a copy. | missing | Copying keeps text only, not which to-dos it came from. Keys free. | P2 | — | 17 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-27 | ⌘↑ Move item up | Moves the selection up by one. | partial | ⌥↑ on a row does it, for one to-do and only in its own list: `view/page.blood:385`, `core/app.blood:779`. ⌘↑ is free on rows; in text fields it goes to the start. | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-28 | ⌘↓ Move item down | Moves the selection down by one. | partial | ⌥↓, with the same limits as K-27. ⌘↓ is free on rows. | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-29 | ⌥⌘↑ Move item to top of list | Moves the selection to the top. | missing | Only by dragging. Keys free. | P1 | — | 17 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-30 | ⌥⌘↓ Move item to bottom of list | Moves the selection to the end. | missing | Only by dragging. Keys free. | P1 | — | 17 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |

### Dates

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-31 | ⌘S Show When | Opens the When popover for the selection; dates can be typed there. | missing | The date panel exists only in the open card and at the add bar (`view/detail.blood:178`, `view/when.blood:25`). Keys free. | P0 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-32 | ⌘T Start Today | Plans the selection for Today. | partial | To-Do → Due Today puts it into Today by its due date, without a key: `core/menu.blood:85`. No start date. Keys free. | P0 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-33 | ⌘E Start This Evening | Plans the selection for This Evening. | missing | No evening section. Taken: ⌘E mails the list (`view/window.blood:59`, `core/menu.blood:58`). | P0 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-34 | ⌘R Start Anytime | Takes the start date away; the item goes to Anytime. | partial | To-Do → Remove Due Date is the nearest, without a key: `core/menu.blood:87`. Keys free. | P0 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-35 | ⌘O Start Someday | Puts the selection into Someday. | missing | No Someday. Keys free. | P0 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-36 | ⌃] Start date +1 day | Moves the start date a day later. | missing | No start date, and no key that shifts a date. Free. | P1 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-37 | ⌃[ Start date -1 day | Moves the start date a day earlier; with only a deadline, counts back from that. | missing | As K-36. Free. | P1 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-38 | ⌃⇧] Start date +1 week | Moves the start date a week later. | missing | As K-36. Free. | P2 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-39 | ⌃⇧[ Start date -1 week | Moves the start date a week earlier. | missing | As K-36. Free. | P2 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-40 | ⇧⌘D Add a Deadline | Opens the Deadline popover, for open, closed and several to-dos; Clear removes it. | partial | The due date is set in the open card with the mouse (`view/detail.blood:178`), for one to-do. No popover on rows. Keys free. | P0 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-41 | ⌃. Deadline +1 day | Moves the deadline a day later. | missing | `Due` exists, a key that shifts it doesn't: `core/pick.blood:10 Act`. Free. | P2 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-42 | ⌃, Deadline -1 day | Moves the deadline a day earlier. | missing | As K-41. Free. | P2 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-43 | ⌃⇧. Deadline +1 week | Moves the deadline a week later. | missing | As K-41. Free. | P2 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-44 | ⌃⇧, Deadline -1 week | Moves the deadline a week earlier. | missing | As K-41. Free. | P2 | — | 06 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-45 | ⇧⌘R Add repetition schedule | Opens the repeat dialog for the selected item. | partial | The open card has Once, Daily, Weekly, Monthly, Yearly with an interval: `view/detail.blood:295`. No dialog on rows. Keys free. | P1 | — | 12 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |

### Windows

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-46 | ⌃⌘N Open new window | Opens another window with Today. | missing | One main window (Q-21). Keys free. ⌘0 brings that window back. | P1 | — | 27 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Windows](https://culturedcode.com/things/support/articles/2803580/) |
| K-47 | ⌘/ Show/hide sidebar | Switches the sidebar on and off. | partial | ⌘1 shows it, ⌘2 hides it: `view/window.blood:49`. ⌘/ is free, and freeing ⌘1 and ⌘2 for K-59 and K-60 depends on it. | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Sidebar](https://culturedcode.com/things/support/articles/3238254/) |
| K-48 | ⌥⌘T Show/hide toolbar | Switches the toolbar at the foot on and off. | missing | The toolbar always shows: `view/tools.blood:9`. Keys free. | P2 | — | 26 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-49 | ⌘Return or ⌘-click on a Quick Find result | Opens the list found in a new window. | missing | No second window, no lists in the results. Taken on result rows: both select or deselect a to-do (`view/page.blood:382, 397`). | P2 | — | 27 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-50 | ⌘Return, ⌘-double-click or ⌘-click on a project or area | Opens a project selected in a list, or a project or area header, in a new window. | missing | No second window, no projects as rows. ⌘Return and ⌘-click select on to-do rows; headers take no click. | P2 | — | 27 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-51 | ⌥ and the New Window button | Opens a new window with the list on screen. | missing | No such button (Q-21a). | P2 | — | 27 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Windows](https://culturedcode.com/things/support/articles/2803580/) |
| K-52 | ⌘-click on an app link | Opens a link to an item of the app in a new window. | missing | No links to items (chunk 18) and no second window. ⌘-click on a web address in a note opens the browser (`view/note.blood:380`). | P2 | — | 27 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Search and find

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-53 | ⌘F Search the app | Opens Quick Find. | present | ⌘F puts the caret in the search field: `view/window.blood:46`. What the search can find and where it shows: Q-08 to Q-11. | P0 | — | — | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Quick Find](https://culturedcode.com/things/support/articles/2803584/) |
| K-54 | ⇧⌘F Find in text | Searches inside the open note or checklist. | missing | No search inside a note: `view/note.blood`, `core/note.blood`. Keys free. | P2 | — | 13 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-55 | ⌥⇧⌘F Find & Replace in text | Searches and replaces inside the open note or checklist. | missing | None. Keys free. | P2 | — | 13 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-56 | ⌘G Find next in text | Goes to the next hit. | missing | None. Keys free. | P2 | — | 13 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-57 | ⇧⌘G Find last in text | Goes to the hit before. | missing | None. Keys free. | P2 | — | 13 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Go to a list

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-58 | ⇧⌘O Show navigation popover | Opens a list of all lists, projects and areas to go to, handy without a sidebar. | missing | None. Keys free. Same panel as Quick Find with nothing typed. | P1 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Sidebar](https://culturedcode.com/things/support/articles/3238254/) |
| K-59 | ⌘1 Go to Inbox | Shows Inbox. | partial | View → Inbox, without a key: `core/menu.blood:73`. Taken: ⌘1 shows the sidebar (`view/window.blood:49`). | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-60 | ⌘2 Go to Today | Shows Today. | partial | View → Today, without a key: `core/menu.blood:74`. Taken: ⌘2 hides the sidebar (`view/window.blood:50`). | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-61 | ⌘3 Go to Upcoming | Shows Upcoming. | partial | View → Week, the nearest list, without a key. ⌘3 is free, but `docs/parity.md:64` had meant it for the mini window. | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-62 | ⌘4 Go to Anytime | Shows Anytime. | partial | View → All, the nearest list, without a key. ⌘4 is free. | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-63 | ⌘5 Go to Someday | Shows Someday. | missing | No Someday list. ⌘5 is free. | P0 | — | 07 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-64 | ⌘6 Go to Logbook | Shows the Logbook. | partial | View → Completed, without a key: `core/menu.blood:78`. ⌘6 is free. | P0 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-65 | ⌘L Show in parent list | Shows the selected to-do in its project or area. | missing | Quick Add does it for a hit (`core/bar.blood:165 App.reveal`), rows in Today or All can't. Taken: ⌘L makes a new list (`view/window.blood:47`). | P1 | — | 09 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-66 | Return or ⌘→ Enter selected project | Opens the project selected in a list. | missing | Projects aren't rows in lists yet. In the sidebar, Return goes to a list. ⌘→ is free outside text fields. | P1 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-67 | ⌘← Go back | Returns to the list before. | missing | No history: `core/app.blood:575 App.go`. Free outside text fields. | P1 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-72 | ⌃⌥⌘↑ Navigate up in the sidebar | Goes to the list above. | partial | F6 into the sidebar, then ↑ and Return: `view/sidebar.blood:328`. No key that works from the list. Keys free. | P2 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-73 | ⌃⌥⌘↓ Navigate down in the sidebar | Goes to the list below. | partial | As K-72, with ↓. Keys free. | P2 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-74 | ⌘F + "Tomo…" Tomorrow | Opens the Tomorrow list. | partial | `/tomorrow` in the search finds what is due then (`core/search.blood:14`). Not a list, and the word alone searches titles. | P1 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |
| K-75 | ⌘F + "Dead…" Deadlines | Opens the Deadlines list. | missing | `/week` and `/overdue` find a part. The list: L-16. | P1 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |
| K-76 | ⌘F + "Repe…" Repeating | Opens the list of repeating items. | missing | No way to see all repeating to-dos. The list: L-17. | P1 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |
| K-77 | ⌘F + "Proj…" All Projects | Opens the list of open projects. | missing | The sidebar shows all lists. The list: L-18. | P2 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |
| K-78 | ⌘F + "Logg…" Logged Projects | Opens the list of completed projects. | missing | Lists can't be completed yet. The list: L-19. | P2 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |

### Scroll

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-68 | fn↑ Scroll upwards | Scrolls the page up by a screen. | missing | Page Up scrolls only the card of the open to-do (`view/detail.blood:32`); neither Zonu nor the toolkit scrolls the list with it. | P1 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-69 | fn↓ Scroll downwards | Scrolls the page down by a screen. | missing | As K-68, with Page Down. | P1 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-70 | fn← Jump to top | Scrolls to the top of the page. | missing | The Home key moves the caret in text fields and does nothing else. Free elsewhere. | P2 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-71 | fn→ Jump to bottom | Scrolls to the end of the page. | missing | As K-70, with the End key. | P2 | — | 16 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Tags and filters

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-79 | ⌃⌘T Open tag window | Opens the window that manages all tags. | missing | No tag window; tags exist only as `#words` in titles (`core/tags.blood`). Keys free. | P1 | — | 11 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-80 | ⇧⌘T Edit tags for selected item | Opens the tag picker for open, closed or several to-dos, and in a project's title. | partial | A tag is added by typing it into the title, one to-do at a time. No picker. Keys free. | P0 | — | 11 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-81 | ⌃ and a tag's key Toggle tag | Adds or removes a tag that was given a key in the tag window. | missing | No keys for tags. Free on rows; in text fields macOS uses ⌃ with A, B, D, E, F, H, K and U for editing. | P2 | — | 11 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Tags](https://culturedcode.com/things/support/articles/2803581/) |
| K-82 | ⌃⌥ and a tag's key Filter by tag | Filters the list by that tag. | missing | No filter. Free, except ⌃⌥W, which is Quick Add in every app: `host.blood:29`. | P2 | — | 11 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Tags](https://culturedcode.com/things/support/articles/2803581/) |
| K-83 | ⌘-click tags Filter by several tags | Shows only items that have all the tags clicked. | missing | No tag bar. Several `#tags` in the search are joined with "and", across all lists: `core/search.blood:114`. | P1 | — | 11 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Tags](https://culturedcode.com/things/support/articles/2803581/) |
| K-84 | ⌃Esc Escape filtered state | Clears the tag filter. | missing | No filter. Keys free. | P2 | — | 11 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |

### Links

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-85 | ⌥⌘Return Open link | Opens the link at the caret, or all links in the selected text. | partial | ⌘Return in a note opens the link at the caret: `view/note.blood:413`. It has to move, as K-11 needs that key. All links of a selection at once is missing. ⌥⌘Return is free. | P1 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-86 | ⌘-click Open link in background | Opens a link without leaving the app. | partial | ⌘-click in a note opens the link, but the browser comes to the front (`pen.blood:7` runs `/usr/bin/open`). Links in titles and subtasks can't be clicked. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Sidebar and later items

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-87 | ⇧⌘E Show/hide later items | Shows or hides planned and someday items at the end of a project or area. | missing | No later items. Keys free. | P1 | — | 07 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |
| K-88 | ⌘-click a triangle Expand/collapse all areas | Opens or closes all areas in the sidebar. | missing | A click opens one folder; ⌘ is ignored (`view/sidebar.blood:297`). Free. | P2 | — | 09 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-89 | ⌥⌘-click a triangle Expand one area only | Opens this area and closes all others. | missing | As K-88. Free. | P2 | — | 09 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Markdown in notes

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
Zonu's note is plain text with links (`core/note.blood`). None of these keys is used inside a note today; where a key means something in the window, the row says so.

| K-90 | ⌃⌘1 Heading 1 | Makes the line a first-level heading (`#`). | missing | Nothing like it in the note. Keys free. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-91 | ⌃⌘2 Heading 2 | Makes the line a second-level heading (`##`). | missing | Nothing like it in the note. Keys free. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-92 | ⌃⌘3 to ⌃⌘6 Headings 3 to 6 | Makes the line a heading of level 3 to 6. | missing | Nothing like it in the note. Keys free. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| K-93 | ⌘I Italics | Puts `*` around the selection. | missing | Nothing like it in the note. Key free. | P1 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| K-94 | ⌘B Bold | Puts `**` around the selection. | missing | Nothing like it in the note. Key free. | P1 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| K-95 | ⇧⌘L Bulleted list | Turns the lines into a list with `-`. | missing | Nothing like it in the note. Keys free. | P1 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| K-96 | ⌥⌘L Numbered list | Turns the lines into a list with `1.`; a list numbered wrongly gets counted anew. | missing | Nothing like it in the note. Keys free. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-97 | ⌃⌘L Task list | Turns the lines into `- [ ]` tasks. | missing | Nothing like it in the note. Keys free. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| K-98 | ⌘K Complete task | Ticks the `- [ ]` task at the caret. | missing | Free; in the window ⌘K becomes Complete (K-15), so the note has to take it first. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-99 | ⌥⌘K Cancel task | Marks the task at the caret as canceled, `- [~]`. | missing | Keys free; the note comes first as in K-98. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-100 | ⌘' Quote | Makes the lines a quote (`>`). | missing | Nothing like it in the note. Key free. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| K-101 | ⇧⌘U Highlight | Puts `::` around the selection. | missing | Nothing like it in the note. Keys free. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| K-102 | ⇧⌘K Link | Makes a `[…](address)` link of the selection. | missing | Nothing like it in the note. Keys free. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| K-103 | ⌥⌘U Strikethrough | Puts `~~` around the selection. | missing | Nothing like it in the note. Keys free. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| K-104 | ⇧⌘J Code | Puts backticks around the selection. | missing | Nothing like it in the note. Keys free. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| K-105 | ⌥⇧⌘J Code block | Puts the selection into a fenced code block; quotes and dashes stay as typed. | missing | Nothing like it in the note. Keys free. | P2 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| K-106 | ⌘] Increase indent | Indents the lines by two spaces. | missing | Nothing like it in the note. Key free. | P1 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-107 | ⌘[ Decrease indent | Takes two spaces away. | missing | Nothing like it in the note. Key free. | P1 | — | 14 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) |

### Other Mac shortcuts

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
| K-211 | ⌥Space Toggle tag in the Tags popover | Ticks or unticks the tag that is lit in the tag picker (from the 3.15.2 notes, not in the public table). | missing | No tag picker. Keys free. | P2 | — | 11 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-212 | ⌘. Dismiss popovers (also K-184) | Closes dialogs and popovers, as Esc does. | partial | Esc closes them: `core/app.blood:707`. ⌘. is free. | P2 | — | 01 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) · [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-213 | ⌘⌫ Delete checklist item | Deletes the item being edited, in Quick Entry too. | partial | The cross, the context menu, or ⌫ in an empty subtask: `view/detail.blood:413-434`. In a subtask, ⌘⌫ clears back to the start of the line; outside fields it deletes the whole to-do. | P2 | — | 13 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-214 | ⌘: Spelling and Grammar, ⌘; Check Spelling | Shows the Mac's spelling panel, or goes to the next mistake. | missing | No spell check in Zonu's fields. Keys free. What it checks: T-25. | P2 | — | 14 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| K-215 | ⌘W, ⌘M, 🌐F Window keys | Close, minimise and full screen, as in every Mac app; File → Close All. | present | Closing the main window leaves Zonu running (`main.blood:194`). The toolkit supplies window commands. macOS adds Close All to Window (`mac/menu.m:93`, `mac/menu_test.m:52-53`). | P1 | — | — | [Stage Manager post](https://culturedcode.com/things/blog/2022/10/things-for-ipados-16-and-macos-13/) · [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### iPhone, iPad and Vision keyboard

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
|---|---|---|---|---|---|---|---|---|
The support page lists 103 shortcuts for these devices. 96 of them mirror a Mac shortcut above and are only counted here; ⌘. is in K-212, and the six without a row in the Mac table have their own.

| K-108 | iPad/iPhone keyboard: Create items (also K-109 to K-115) | 8 shortcuts, same as Mac; ⌃Space opens Quick Entry only inside the app. Space and ⌃Space can be switched off. No Autofill. | missing | No iPhone or iPad app. The switch for keys that clash: S-26. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-116 | iPad/iPhone keyboard: Edit items (also K-117 to K-123) | 8 shortcuts, same as Mac. | missing | No iPhone or iPad app. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-124 | iPad/iPhone keyboard: Select items (also K-125 to K-130) | 7 shortcuts, same as Mac; ⌘A isn't described as working in two steps. | missing | No iPhone or iPad app. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-131 | ⌥⌘A De-select all | Clears the selection. | partial | On the Mac, Esc or a click on the background does it: `core/app.blood:707`. ⌥⌘A is free there and easy to add in chunk 01. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-132 | iPad/iPhone keyboard: Move items (also K-133 to K-136) | 5 shortcuts, same as Mac, without ⌥⌘V. | missing | No iPhone or iPad app. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-137 | iPad/iPhone keyboard: Edit dates (also K-138 to K-151) | 15 shortcuts, same as Mac; the ⌃ keys also work inside the When and Deadline popovers. | missing | No iPhone or iPad app. Shifting dates inside the open popover is worth copying to the Mac in chunk 06. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) · [iPad release notes](https://culturedcode.com/things/support/articles/2409117/) |
| K-152 | iPad/iPhone keyboard: Control windows (also K-153, K-155) | 3 shortcuts, same as Mac; ⌘Return also opens a built-in list in a new window. No toolbar key. | missing | No iPhone or iPad app. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) · [iPadOS post](https://culturedcode.com/things/blog/2019/09/things-for-ipados/) |
| K-154 | ⌘` Switch between open windows | Goes to the app's next window. The Mac table leaves it out, as macOS does it itself. | missing | Nothing to switch to with one main window. With chunk 27 the Mac's own key should simply work. | P2 | — | 27 | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) · [iPadOS post](https://culturedcode.com/things/blog/2019/09/things-for-ipados/) |
| K-156 | iPad/iPhone keyboard: Search (also K-157 to K-159) | 4 shortcuts, same as Mac; no Find & Replace, and Find in text covers to-do notes only. | missing | No iPhone or iPad app. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-160 | iPad/iPhone keyboard: Navigate (also K-161 to K-176) | 17 shortcuts, same as Mac, without the fn keys for scrolling. | missing | No iPhone or iPad app. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-177 | iPad/iPhone keyboard: Tag and filter (also K-178, K-179, K-181) | 4 shortcuts, same as Mac; keys for tags are set on the Mac only. No tag window, no ⌃Esc. | missing | No iPhone or iPad app. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-180 | ⌥⌘T Choose tag to filter by | Opens a picker with the tags of this list. | missing | No tag filter (chunk 11). On the Mac these keys switch the toolbar (K-48), so a Mac version needs others. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-182 | iPad/iPhone keyboard: Save Quick Entry | ⌘Return saves and closes the popover, same as Mac. | missing | No iPhone or iPad app. On the Mac: Q-03. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-183 | ⌃Return Open the context menu | Opens the menu of the selected item without a mouse. | present | The same on the Mac, and ⇧F10: `view/popups.blood:8 menu_key`. The iPad app would be new. | P2 | — | — | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-185 | ↑ ↓ Move inside popovers | Goes through the rows of an open popover. | present | The same in Zonu's menus, calendar, sheets and Quick Add: `view/detail_keys.blood:45 day_key`, `view/quick.blood:87`. New popovers must do it too. | P1 | — | — | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) · [iPad keyboard post](https://culturedcode.com/things/blog/2018/05/desktop-class-productivity-for-ipad/) |
| K-186 | ⌘, Open Settings | Opens the settings. | present | The same: `view/window.blood:48`, `core/menu.blood:43`. | P1 | — | — | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-187 | iPad/iPhone: Use a mouse (also K-188 to K-191) | 5 combinations: ⌃-click for the menu, ⌘- and ⇧-click to select, ⌘- and ⌥⌘-click to unfold areas, same as Mac. | missing | No iPhone or iPad app. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) · [iPad mouse post](https://culturedcode.com/things/blog/2020/04/the-ipad-the-keyboard-and-the-mouse/) |
| K-192 | iPad/iPhone keyboard: Later items | ⇧⌘E, same as Mac. | missing | No iPhone or iPad app. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) |
| K-193 | iPad/iPhone keyboard: Markdown (also K-194 to K-210) | 18 shortcuts, same as Mac. | missing | No iPhone or iPad app. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) · [Markdown guide](https://culturedcode.com/things/support/articles/4651820/) |
| Q-29 | Hold ⌘ to see the shortcuts | Holding ⌘ shows the most common shortcuts of the view. | missing | No such overview on the Mac either; Settings → Shortcuts shows a fixed list (`view/settings.blood:197`). | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/) · [iPad keyboard post](https://culturedcode.com/things/blog/2018/05/desktop-class-productivity-for-ipad/) |

### Keys that collide

Shortcuts of the reference app whose keys do something else in Zonu today. `01` can settle all that concern functions
Zonu already has; the others stay as they are until their chunk arrives.

| Keys | In Things 3 | In Zonu today | What has to move |
|---|---|---|---|
| ⌘1 | Go to Inbox (K-59) | Shows the sidebar (`view/window.blood:49`) | Sidebar to ⌘/ (K-47), in `01` |
| ⌘2 | Go to Today (K-60) | Hides the sidebar (`view/window.blood:50`) | Sidebar to ⌘/ (K-47), in `01` |
| ⌘3 | Go to Upcoming (K-61) | Nothing yet; meant for the mini window (`docs/parity.md:64`) | Drop that plan; Slim Mode takes its place |
| ⌘D | Duplicate (K-12) | Completes or reopens (`view/window.blood:54`) | Complete to ⌘K (K-15), in `01`. ⌘D must rest until duplicating exists, or old habits make copies unnoticed |
| ⌘E | This Evening (K-33) | Mails the list (`view/window.blood:59`) | Mail loses its key or gets another, with `06` at the latest |
| ⌘L | Show in parent list (K-65) | New list (`view/window.blood:47`) | New list to ⌥⌘N (K-05), in `01` |
| ⇧⌘C | New checklist (K-04) | Copy List (`core/menu.blood:64`) | Copy List loses its key; ⌘C does the same outside text fields |
| ⌘Return | Close the open to-do (K-11); open in a new window (K-49, K-50); save Quick Entry (Q-03) | On a row: select or deselect (`view/page.blood:382`). In a note: open the link (`view/note.blood:413`). In the add bar's calendar: Done (`view/when.blood`) | Links to ⌥⌘Return (K-85). Selecting single rows without a mouse needs another key |
| Space | New to-do below (K-02) | Presses what has the focus: opens a row, ticks a box (toolkit) | On a row only, with `13`. On boxes, buttons and with VoiceOver it has to stay |
| ⌥↑ ⌥↓ | Select first, last (K-18, K-19) | Moves a to-do, a list or folder in the sidebar, or a subtask (`view/page.blood:385`, `view/sidebar.blood:346`, `view/detail.blood:434`) | Moving to ⌘↑ ⌘↓ (K-27, K-28), in `01`, the same in all three places |
| ⌘⌫ | Delete the checklist item being edited (K-213) | Deletes the to-do outside fields (`view/window.blood:55`), clears to the start of the line inside one | A case of its own for subtask fields, with `13` |
| ⌘-click on a row | Open a project in a new window, with a double click (K-50); select, as in Zonu | Select or deselect (`view/page.blood:397`) | Nothing for to-dos; only project rows and headers differ |
| ⌃⌥ and W | Filter by a tag with the key W (K-82) | Quick Add from every app (`host.blood:29`) | Nothing if Quick Add moves to ⌃Space; otherwise don't offer W as a tag key |

Not taken by Zonu but by macOS: ⌃Space and ⌃⌥Space switch the keyboard language where several are set up (K-08, K-09).
In text fields the Mac's own ⌃ keys (A, B, D, E, F, H, K, U) come before tag keys (K-81), and ⌘↑ ⌘↓ ⌘← ⌘→ move the caret
there, so K-27, K-28, K-66 and K-67 work only outside fields.

Zonu's own keys without a counterpart there can stay: ⌘0 (main window), ⇧⌘V (paste as to-dos), F6 (next area), ⌘P (print),
⌘⌫ outside fields.

<details>
<summary>Keyboard shortcuts: not in the reference app</summary>

- Tabs inside a window (Q-21): not there, not in Zonu.
- Dragging to-dos into Apple Calendar to block time (Q-18): not supported there ([Calendars](https://culturedcode.com/things/support/articles/2803583/)), nor in Zonu.
- A general "forward" beside back (Q-24): neither. Chunk 16 may add it.
- Selecting by drawing a box around rows (Q-14) `[unverified]`: not documented there; Zonu doesn't have it.
- Global Quick Entry on iPhone and iPad (Q-04): not possible there.
- Repeating to-dos from Quick Entry (Q-02): switched off there. Zonu understands "every Monday" in Quick Add (`core/quick.blood`).
- Dates understood in the title of Quick Entry: not there. Zonu has them (`core/bar.blood App.bar_parsed`), and searching from the same panel.

</details>

<details>
<summary>Keyboard shortcuts: dropped as duplicates</summary>

- Q-11 (tag part) → P-53, P-46, P-47; Q-11 (⌘Return, ⌘-click) → K-49
- Q-12 → T-26, T-27, with the keys in K-54 to K-57
- Q-13 (iPad spacing) → S-27
- Q-15 (pause, resume, stop several repeats) → T-98
- Q-16: checklist items → T-36; headings with their to-dos → P-34; projects and areas in the sidebar → P-06, P-57; onto sidebar lists → P-58; out of the Trash → L-52; tags → P-51a; days in Upcoming → L-34b; order in Today → L-32a
- Q-17 (iPhone and iPad) → M-12
- Q-18 (Copy As, Share, Services) → A-138, A-160, A-163
- Q-19 (Move Here) → K-26
- Q-20 (keep the window's width; iPad, Vision, Duo) → S-07, M-17, M-27
- Q-21, Q-22 (iPad, Vision, Duo) → M-09, M-17, M-27; Q-22 (MCP, Control Center) → A-133, A-158
- Q-23 → M-28
- Q-25 (Ask Siri; menu on notes; repeat commands) → A-141; T-23, T-25; T-94
- Q-26 (iPhone and iPad toolbar) → M-02
- Q-27 (AppleScript command) → A-113
- Q-28 → T-116, T-117, T-38, A-161, T-30, with the key in K-03
- Q-29 (pointer, trackpad gestures) → M-11, M-10
- K-184 → K-212

</details>

<details>
<summary>Keyboard shortcuts: dropped as not a feature</summary>

- Old keys kept alive: ⌘. and ⌥⌘. for complete and cancel (K-15, K-16), which also contradicts K-212
- Autofill for Firefox 3, Word 2008, Mailplane, Entourage (Q-06): last seen in versions 1.x
- "What to do when Quick Entry with Autofill freezes" (Q-05): help for a fault of the helper app
- Unified order of results across devices (Q-11): history

</details>

## Automation and system integration

### URL scheme: the scheme itself

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-01 | `things:///` URL scheme, enabling setting | `things:///command?param=value` opens the app and runs a command. The first link asks whether to enable the scheme; Settings switch it later. Scheme version 2. | missing | No scheme in `mac/Info.plist`, no handler. Goes in new `mac/link.m` and `core/link.blood`, with one scheme each for Zonu and Nightly, and a saved switch. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/), [3.4](https://culturedcode.com/things/blog/2018/02/hey-things/) |
| A-02 | Authorization token (`auth-token`) | A secret per installation. Commands that change existing data require it. Settings show it under Manage. | missing | No token. Chunk 18 needs a per-installation secret and a way to manage it in Settings (`core/settings.blood:11`). Saving it in `Book` would include it in copies and exports of `zonu.json`. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-03 | x-callback-url | Every command calls `x-success`, `x-error` or `x-cancel`; results such as `x-things-id` are added to the success address. | missing | No replies to other apps. Zonu can already open addresses with `/usr/bin/open` (`handout.blood:18 mail`); parsing and the reply address are missing. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-04 | Link Builder | A form on the support page that writes percent-encoded links for `add`, `add-project`, `update`, `update-project`, `show`, `search` and `json`. | missing | No such page. Belongs on the website, not in the app; documentation with examples does the same job. | P2 skip? | — | skip? | [URL scheme](https://culturedcode.com/things/support/articles/2803573/), [3.4](https://culturedcode.com/things/blog/2018/02/hey-things/) |
| A-05 | Copy Link, getting IDs | Control-click a to-do or a list, Share → Copy Link. The link opens that item, and its end is the ID that commands ask for. | missing | No links. Every list and to-do already has a number from one counter (`core/model.blood:140 Book.fresh_id`); missing are the command in `core/pop.blood` and the scheme. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-06 | Data types and limits | Strings up to 4,000 characters, notes 10,000. Dates `today`, `tomorrow`, `yyyy-mm-dd` or English phrases, times `9:30PM` or `21:30`, `date@time`, ISO 8601, booleans. | missing | No link parser. `core/quick.blood:885 parse` reads English and German dates and times in a title; ISO dates with a zone, percent encoding and limits are missing. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |

### URL scheme: `add`

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-07 | `add` command | Creates one or more to-dos, in the Inbox without `when` or `list-id`. At most 250 items in 10 seconds. Returns `x-things-id`. | missing | Nothing can add from outside except typing in Quick Add. `core/model.blood:210 Book.add` does the inner step; the command and the limit are missing. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-08 | `add`: `title` | Title of the new to-do. Ignored when `titles` is there. | missing | To-dos have a title (`core/model.blood:65 Todo`); no command sets it. Decide whether date words in it are read, as in the add bar. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-09 | `add`: `titles` | Several titles, one per line (`%0a`). Wins over `title` and `show-quick-entry`; the other parameters apply to all. | missing | Pasting several lines makes several to-dos (`core/share.blood:100 paste`); not from a link. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-10 | `add`: `notes` | Notes text, up to 10,000 characters. | missing | To-dos have a plain-text note (`core/model.blood:79`); no command sets it. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-11 | `add`: `when` | `today`, `tomorrow`, `evening`, `anytime`, `someday`, a date, or `date@time`, which also sets a reminder. | missing | One date only, `due` (`core/model.blood:74`), and a separate reminder. Start date, evening and someday do not exist. | P1 | — | 18 (after 06) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-12 | `add`: `deadline` | Date of the deadline. | missing | `due` can carry it (`core/model.blood:74`); it becomes the deadline once the start date is separate. | P1 | — | 18 (after 06) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-13 | `add`: `tags` | Comma-separated titles of existing tags; unknown ones are ignored. | missing | Only `#words` inside titles (`core/tags.blood:14 find`). Tags as data are missing. | P1 | — | 18 (after 11) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-14 | `add`: `checklist-items` | Checklist items, one per line, at most 100. | missing | Subtasks exist (`core/model.blood:80 steps`); no command fills them. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-15 | `add`: `use-clipboard` | `replace-title` (further lines go to the notes), `replace-notes` or `replace-checklist-items`. Wins over the three text parameters. | missing | Zonu reads the clipboard for Paste as To-Dos (`handout.blood:38`); not through a link. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-16 | `add`: `list-id` | ID of the project or area to add to. Wins over `list`. | missing | Lists have numbers and can be a target (`core/model.blood:15 List`). Folders hold no to-dos, so areas come later. | P1 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-17 | `add`: `list` | Title of the project or area to add to. | missing | Lists have names, which may repeat; a rule for that is needed. Folders hold no to-dos. | P1 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-18 | `add`: `heading-id` | ID of a heading in the given project. Wins over `heading`; ignored without a project. | missing | No headings in lists. | P2 | — | 18 (after 10) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-19 | `add`: `heading` | Title of a heading in the given project; ignored if it does not exist. | missing | No headings in lists. | P2 | — | 18 (after 10) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-20 | `add`: `completed` | `true` creates the to-do already completed. `canceled` wins over it. | missing | Pasting `[x]` lines creates completed to-dos (`core/share.blood:282 read`); not through a link. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-21 | `add`: `canceled` | `true` creates it canceled. Wins over `completed`. | missing | No canceled state; only `done_at` (`core/model.blood:72`). | P2 | — | 18 (after 08) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-22 | `add`: `show-quick-entry` | Opens Quick Entry filled in instead of saving. Ignored with `titles`. | missing | Quick Add can be opened in code (`core/bar.blood:42 BarAct`) but has only title, star, day and list. Notes, checklist and deadline have no field there. | P2 | — | 18 (after 15) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-23 | `add`: `reveal` | Goes to the new to-do and shows it, the first one if there are several. | missing | `core/app.blood:575 App.go` and `.Open` (`:772`) do that inside the app; not through a link. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-24 | `add`: `creation-date` | ISO 8601 date and time stored as creation date; ignored in the future. | missing | `created` is saved in local minutes (`core/model.blood:71`) and never editable. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-25 | `add`: `completion-date` | ISO 8601 date and time stored as completion date; ignored if the to-do is open or the date in the future. | missing | `done_at` is saved (`core/model.blood:72`); it is always the moment of ticking. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |

### URL scheme: `add-project`

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-26 | `add-project` command | Creates a project; all parameters are optional. Returns its ID as `x-things-id`. | missing | `core/model.blood:330 Book.add_list` makes a list, the future project. No command. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-27 | `add-project`: `title` | Title of the project. | missing | Lists have a name (`core/model.blood:17`); no command sets it. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-28 | `add-project`: `notes` | Notes of the project, up to 10,000 characters. | missing | Lists have only a name and a folder; no notes. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-29 | `add-project`: `when` | Same values as for a to-do; `date@time` adds a reminder. | missing | Lists have no dates. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-30 | `add-project`: `deadline` | Deadline of the project. | missing | Lists have no dates. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-31 | `add-project`: `tags` | Comma-separated titles of existing tags. | missing | Lists have no tags. | P2 | — | 18 (after 11) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-32 | `add-project`: `area-id` | ID of the area to put it in. Wins over `area`. | missing | A list can sit in a folder, the future area (`core/model.blood:19`), and folders have numbers. No command. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-33 | `add-project`: `area` | Title of the area; ignored with `area-id`. | missing | As A-32, by the name of the folder. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-34 | `add-project`: `to-dos` | Titles of to-dos to create inside, one per line. | missing | To-dos can be added to any list; not together with a new one. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-35 | `add-project`: `completed` | Completes the project and all to-dos in it. | missing | Lists cannot be completed. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-36 | `add-project`: `canceled` | Cancels the project and all to-dos in it. Wins over `completed`. | missing | Neither lists nor to-dos can be canceled. | P2 | — | 18 (after 08, 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-37 | `add-project`: `reveal` | Goes into the new project. | missing | `core/app.blood:575 App.go` opens a list; not through a link. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-38 | `add-project`: `creation-date` | Creation date of the project and of the to-dos created with it. | missing | Lists have no creation date; to-dos do. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-39 | `add-project`: `completion-date` | Completion date of the project and of the to-dos created with it. | missing | Lists have no completion date; to-dos do. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |

### URL scheme: `update`

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-40 | `update` command | Changes an existing to-do. A parameter with `=` and no value clears the field. Returns `x-things-id`. | missing | Every edit exists as a function on `Book`, none from outside. Should be undoable, which needs the undo stack. | P1 | — | 18 (after 05) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-41 | `update`: `auth-token` | The authorization token; required. | missing | See A-02. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-42 | `update`: `id` | ID of the to-do; required. | missing | To-dos have stable numbers (`core/model.blood:140`); nothing shows them to people. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-43 | `update`: `title` | Replaces the title. | missing | Titles are edited in the app only. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-44 | `update`: `notes` | Replaces the notes, up to 10,000 characters. | missing | Notes are edited in the app only. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-45 | `update`: `prepend-notes` | Puts text before the notes. | missing | No such edit. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-46 | `update`: `append-notes` | Puts text after the notes. | missing | No such edit. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-47 | `update`: `when` | As in `add`, without `anytime`. Not on repeating to-dos. | missing | `core/model.blood:266 set_due` changes the one date there is. Start date, evening and someday are missing. | P1 | — | 18 (after 06) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-48 | `update`: `deadline` | Sets the deadline, or clears it with `deadline=`. Not on repeating to-dos. | missing | `set_due` sets and clears it in the app, the repeat included. | P1 | — | 18 (after 06) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-49 | `update`: `tags` | Replaces all tags; unknown ones are ignored. | missing | Tags are words in the title. | P2 | — | 18 (after 11) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-50 | `update`: `add-tags` | Adds tags and keeps the others. | missing | Tags are words in the title. | P2 | — | 18 (after 11) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-51 | `update`: `checklist-items` | Replaces the checklist, at most 100 items. | missing | Subtasks exist (`core/model.blood:80`); no way to replace them all at once. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-52 | `update`: `prepend-checklist-items` | Puts items at the start of the checklist, at most 100. | missing | Subtasks are added in the open to-do only. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-53 | `update`: `append-checklist-items` | Puts items at the end of the checklist, at most 100. | missing | Subtasks are added in the open to-do only. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-54 | `update`: `list-id` | Moves the to-do into the project or area with this ID. Wins over `list`. | missing | `core/many.blood:189 move_all_to_list` moves to lists; folders take no to-dos. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-55 | `update`: `list` | Moves it into the project or area with this title. | missing | As A-54, by name. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-56 | `update`: `heading-id` | Moves it under the heading with this ID, also together with `list` or `list-id`. | missing | No headings. | P2 | — | 18 (after 10) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-57 | `update`: `heading` | Moves it under the heading with this title. | missing | No headings. | P2 | — | 18 (after 10) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-58 | `update`: `completed` | `true` completes, `false` reopens, also a canceled one. Not on repeating to-dos. | missing | `core/many.blood:103 set_done` does both in the app, for repeating to-dos too. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-59 | `update`: `canceled` | `true` cancels, `false` reopens. Wins over `completed`. Not on repeating to-dos. | missing | No canceled state. | P2 | — | 18 (after 08) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-60 | `update`: `reveal` | Goes to the changed to-do and shows it. | missing | See A-23. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-61 | `update`: `duplicate` | Changes a copy and leaves the original alone. Not for repeating to-dos. | missing | Only whole lists can be duplicated (`core/share.blood:138 duplicate`), not to-dos. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-62 | `update`: `creation-date` | Changes the creation date; ignored in the future. | missing | `created` is saved and never editable (`core/model.blood:71`). | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-63 | `update`: `completion-date` | Changes the completion date; ignored if open or in the future. Not on repeating to-dos. | missing | `done_at` is saved and never editable (`core/model.blood:72`). | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |

### URL scheme: `update-project`

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-64 | `update-project` command | Changes an existing project; `param=` clears a field. Returns `x-things-id`. | missing | A list can be renamed and moved to a folder in a sheet (`view/sheets.blood:167`); nothing from outside. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-65 | `update-project`: `auth-token` | The authorization token; required. | missing | See A-02. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-66 | `update-project`: `id` | ID of the project; required. | missing | Lists have stable numbers; nothing shows them to people. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-67 | `update-project`: `title` | Replaces the title. | missing | Lists can be renamed in the app only. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-68 | `update-project`: `notes` | Replaces the notes. | missing | Lists have no notes. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-69 | `update-project`: `prepend-notes` | Puts text before the notes. | missing | Lists have no notes. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-70 | `update-project`: `append-notes` | Puts text after the notes. | missing | Lists have no notes. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-71 | `update-project`: `when` | As in `add-project`, without `anytime`. Not on repeating projects. | missing | Lists have no dates. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-72 | `update-project`: `deadline` | Sets or clears the deadline. Not on repeating projects. | missing | Lists have no dates. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-73 | `update-project`: `tags` | Replaces all tags. | missing | Lists have no tags. | P2 | — | 18 (after 11) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-74 | `update-project`: `add-tags` | Adds tags and keeps the others. | missing | Lists have no tags. | P2 | — | 18 (after 11) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-75 | `update-project`: `area-id` | Moves the project into the area with this ID. Wins over `area`. | missing | A list moves into a folder by dragging or in a sheet; not from outside. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-76 | `update-project`: `area` | Moves it into the area with this title. | missing | As A-75, by the name of the folder. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-77 | `update-project`: `completed` | Completes or reopens. `true` is ignored unless all to-dos are done and all headings archived. Not on repeating projects. | missing | Lists cannot be completed; headings do not exist. | P2 | — | 18 (after 09, 10) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-78 | `update-project`: `canceled` | Cancels or reopens, under the same condition. Wins over `completed`. | missing | Lists cannot be canceled. | P2 | — | 18 (after 08, 09, 10) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-79 | `update-project`: `reveal` | Goes into the changed project. | missing | See A-37. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-80 | `update-project`: `duplicate` | Changes a copy and leaves the original alone. Not for repeating projects. | missing | `core/share.blood:138 duplicate` copies a list with everything in it; not from outside. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-81 | `update-project`: `creation-date` | Changes the creation date; ignored in the future. | missing | Lists have no creation date. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-82 | `update-project`: `completion-date` | Changes the completion date; ignored if open or in the future. | missing | Lists have no completion date. | P2 | — | 18 (after 09) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |

### URL scheme: `show`, `search`, `version`

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-83 | `show` command | Goes to an area, project, tag, to-do or built-in list. Needs `id` or `query`. | missing | `core/app.blood:575 App.go` goes to lists and smart lists. No command, no pages for folders or tags. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-84 | `show`: `id` | An ID, or `inbox`, `today`, `anytime`, `upcoming`, `someday`, `logbook`, `tomorrow`, `deadlines`, `repeating`, `all-projects`, `logged-projects`. Wins over `query`. | missing | Today and Inbox exist; Week, All and Completed are near Upcoming, Anytime and Logbook (`core/app.blood:6 Place`). The other names have no page yet. | P1 | — | 18 (after 07, 08) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-85 | `show`: `query` | Name of an area, project, tag or built-in list; takes the first Quick Find result. Never a to-do. | missing | Search finds only to-dos, not lists, folders or tags (`core/search.blood:160 find`). | P2 | — | 18 (after 16) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-86 | `show`: `filter` | Comma-separated tags the list is filtered by. | missing | A list cannot be filtered by tag; `#tag` searches all lists. | P2 | — | 18 (after 11) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-87 | `search` command and `query` | Opens the search screen, with `query` already filled in or empty. | missing | ⌘F search exists and takes text (`core/app.blood:680 .Search`); no link opens it. | P1 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-88 | `version` command | Returns `x-things-scheme-version` and `x-things-client-version` (the build number). | missing | Version and build are known (`core/build.blood`); needs A-03 for the reply. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |

### URL scheme: `json`

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-89 | `json` command | Creates and changes many items from one JSON array. Returns the IDs of the top-level items as `x-things-ids`, not those inside projects. | missing | Nothing takes JSON; only text by clipboard (`core/share.blood:282 read`). `std.json` is already used for the saved file. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-90 | `json`: `auth-token` | Required as soon as the data contain an `update`. | missing | See A-02. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-91 | `json`: `data` | The array of `to-do` and `project` objects, percent-encoded. | missing | No import format. Its objects need types of their own, apart from `Book`. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-92 | `json`: `reveal` | Shows the first new to-do or project. | missing | See A-23. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-93 | `json`: operation fields | `type` and `attributes` are required; `operation` is `create` or `update`, the latter only for to-dos and projects and with `id`. | missing | Nothing. | P2 | — | 18 | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-94a | `json`: `to-do` attributes | The attributes `add` has, without `titles`, clipboard, Quick Entry and reveal. `tags` is an array, `checklist-items` holds objects. List and heading are ignored inside a project. | missing | Same gaps as for `add` (A-08 to A-25). | P2 | — | 18 (after 06, 08, 09, 10, 11) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-94b | `json`: `to-do` attributes for `update` | `prepend-notes`, `append-notes`, `add-tags`, `prepend-checklist-items`, `append-checklist-items`. | missing | Same gaps as for `update` (A-45, A-46, A-50, A-52, A-53). | P2 | — | 18 (after 11) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-95a | `json`: `project` attributes | The attributes `add-project` has, without `to-dos` and reveal. `completed` and `canceled` count only if all to-dos inside are done. Update adds `prepend-notes`, `append-notes`, `add-tags`. | missing | Same gaps as for `add-project` (A-27 to A-39). | P2 | — | 18 (after 08, 09, 11) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-95b | `json`: `project` → `items` | Array of `to-do` and `heading` objects that fills a new project; only with `create`. | missing | A pasted text can fill a list with to-dos, subtasks and notes, but not create the list or headings. | P2 | — | 18 (after 10) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-96 | `json`: `heading` object | Inside `items`: `title` and `archived`, which counts only if all to-dos under it are done. | missing | No headings. | P2 | — | 18 (after 10) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-97 | `json`: `checklist-item` object | `title`, `completed`, `canceled`; the last one wins. | missing | Subtasks have title and done (`core/model.blood:23 Step`); no canceled. | P2 | — | 18 (after 08) | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-98 | `add-json` command | Older form of `json`, documented as deprecated. | missing | Nothing. Skip: kept only for old links of the reference app. | P2 skip? | — | skip? | [URL scheme](https://culturedcode.com/things/support/articles/2803573/) |
| A-99 | Things JSON Coder | Open-source Swift classes with which other developers write the JSON for `json`. | missing | Nothing. Skip: a library for other apps; a documented format is enough. | P2 skip? | — | skip? | [URL scheme](https://culturedcode.com/things/support/articles/2803573/), [JSON Coder](https://raw.githubusercontent.com/culturedcode/ThingsJSONCoder/master/README.md) |

### AppleScript: classes

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-100 | `application` and its dictionary | `tell application "Things3"`. Collections of to-dos, projects, areas, tags, lists and windows; Script Editor shows the dictionary. | missing | No dictionary; only the quit and reopen events are handled (`mac/menu.m:101`). Goes in new `mac/script.m` and `mac/Zonu.sdef`. | P1 | — | 19 | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [using AppleScript](https://culturedcode.com/things/support/articles/2803572/) |
| A-101 | `list` class | Built-in lists `Inbox`, `Today`, `Anytime`, `Upcoming`, `Someday`, `Logbook`, `Trash`, by their localised name. `to dos` and `projects` come in screen order. | missing | The order on screen is available (`core/app.blood:442 App.sections`). Anytime, Upcoming, Someday, Logbook and Trash do not exist as such. | P1 | — | 19 (after 07, 08) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [AppleScript guide](https://web.archive.org/web/20240919132108if_/https://culturedcode.com/things/download/Things3AppleScriptGuide.pdf) `[archived]` |
| A-102a | `to do` class: text and place | By name, or as `to dos` of a list, project, area or tag. `name`, `notes`, `project`, `area`; `""` clears a property. | missing | Title, note and list exist (`core/model.blood:65 Todo`); nothing can be scripted. No areas with to-dos. | P1 | — | 19 (after 09) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [AppleScript guide](https://web.archive.org/web/20240919132108if_/https://culturedcode.com/things/download/Things3AppleScriptGuide.pdf) `[archived]` |
| A-102b | `to do` class: dates | `due date` (the deadline), `activation date` (the start), `creation date`, `modification date`, `completion date`, `cancellation date`. | missing | `due`, `created` and `done_at` exist; start, modification and cancellation dates are missing. | P1 | — | 19 (after 06, 08) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [using AppleScript](https://culturedcode.com/things/support/articles/2803572/), [AppleScript guide](https://web.archive.org/web/20240919132108if_/https://culturedcode.com/things/download/Things3AppleScriptGuide.pdf) `[archived]` |
| A-102c | `to do` class: `status` | `open`, `completed` or `canceled`; setting it moves the to-do to the Logbook. | missing | Open and completed exist; canceled is missing. | P1 | — | 19 (after 08) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-102d | `to do` class: `tag names`, `tags` | `tag names` is a comma-separated text that can be set, `tags` a list of tag objects. | missing | Tags are words in the title (`core/tags.blood`). | P2 | — | 19 (after 11) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-103 | `project` class | Its `to dos`, and the same properties as a to-do, with `area` as parent. | missing | Lists have a name, a folder and to-dos; notes, dates, status and tags are missing. | P1 | — | 19 (after 09, 11) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [AppleScript guide](https://web.archive.org/web/20240919132108if_/https://culturedcode.com/things/download/Things3AppleScriptGuide.pdf) `[archived]` |
| A-104 | `area` class | `to dos`, `projects`, `name`, `tag names`, `tags`. | missing | Folders have a name and lists, but no to-dos or tags (`core/model.blood:8 Folder`). | P2 | — | 19 (after 09, 11) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-105 | `tag` class | `name` (renaming works everywhere), `parent tag`, `to dos of tag`. | missing | Tags exist only as words in titles; no rename, no parent. | P2 | — | 19 (after 11) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [AppleScript guide](https://web.archive.org/web/20240919132108if_/https://culturedcode.com/things/download/Things3AppleScriptGuide.pdf) `[archived]` |
| A-106 | `contact` class | Older lists of people to-dos are assigned to, and `add contact named`. Marked for removal; no longer in the current web guide. | missing | Nothing. Skip: the reference app retires it and advises tags with names. | P2 skip? | — | skip? | [contacts](https://culturedcode.com/things/support/articles/2803571/), [AppleScript guide](https://web.archive.org/web/20240919132108if_/https://culturedcode.com/things/download/Things3AppleScriptGuide.pdf) `[archived]` |
| A-107 | `selected to dos` | The to-dos selected in the window; inside a project without a selection, the project itself. | missing | Zonu knows its selection (`core/app.blood:107 picked`); scripts cannot ask. | P1 | — | 19 | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |

### AppleScript: commands

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-108a | `make new to do` | `with properties {…}`, and `at beginning of` a list, project or area, or inside a `tell` block for it. | missing | `core/model.blood:210 Book.add` puts to-dos at the top or the end of a list; no script command. | P1 | — | 19 | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-108b | `make new project` | Creates a project with properties such as name and notes. | missing | `core/model.blood:330 Book.add_list`; no script command, no notes. | P2 | — | 19 (after 09) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-108c | `make new area` | Creates an area, with `name` and `tag names`. | missing | `core/model.blood:337 Book.add_folder`; no script command, no tags. | P2 | — | 19 (after 11) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-108d | `make new tag` | Creates a tag; returns the existing one if the name is taken. | missing | No tags apart from titles. | P2 | — | 19 (after 11) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [AppleScript guide](https://web.archive.org/web/20240919132108if_/https://culturedcode.com/things/download/Things3AppleScriptGuide.pdf) `[archived]` |
| A-108e | `make new window`, `windows` | Opens another window and lists the open ones. | missing | One main window (`host.blood:25 Win`). | P2 | — | 19 (after 27) | [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-108f | `delete` | Puts to-dos and projects in the Trash. An area disappears at once, its contents go to the Trash. Tags are deleted. | missing | Deleting is final once Zonu quits, as ⌘Z ends there (`core/many.blood` `remove_todos`). Scripts should wait for the Trash. | P2 | — | 19 (after 08) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-108g | `delete project of`, `delete area of` | Takes a to-do or project out of its parent. | missing | A list can leave its folder in the app; a to-do always needs a list. | P2 | — | 19 (after 09) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-109a | `move … to list` | Moves a to-do or project to a built-in list; Logbook completes it. Not to Upcoming, and not repeating to-dos. | missing | Moving to another list exists in the app (`core/many.blood:189`); Someday, Anytime and Trash do not. | P1 | — | 19 (after 07, 08) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-109b | `schedule … for` | Sets the start date; the only way into Upcoming. Not for repeating to-dos. | missing | No start date. | P2 | — | 19 (after 06) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-109c | Setting `project` or `area` | Moves a to-do or project by setting its parent. | missing | `move_all_to_list` does it for lists in the app; no to-dos in folders. | P2 | — | 19 (after 09) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-110a | `show` | Goes to a to-do, project or area and selects it. | missing | Inside the app `App.go` and `App.pick` do it (`core/app.blood:575`, `core/pick.blood:103`); no page for folders. | P2 | — | 19 (after 09) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-110b | `edit` | Shows a to-do or project and opens it for editing. Not for areas. | missing | `.Open` opens a to-do (`core/app.blood:772`); lists have no editable header. | P2 | — | 19 (after 09) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-111a | `show quick entry panel` | Opens Quick Entry, empty or filled `with properties {name:…, notes:…}`. | missing | Only ⌃⌥W and the File menu open Quick Add; it has no note field. | P2 | — | 19 (after 15) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [using AppleScript](https://culturedcode.com/things/support/articles/2803572/) |
| A-111b | `show quick entry panel with autofill yes` | Opens Quick Entry with a link from the app in front. | missing | Nothing reads the app in front. | P2 | apple-later | 19 (after 15) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-112a | `log completed now` | Moves completed items to the Logbook when logging is set to Manually. | missing | Completed to-dos always leave after 180 ms (`core/pick.blood:236`); no manual logging. | P2 | — | 19 (after 08) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-112b | `empty trash` | Empties the Trash for good. | missing | No Trash. | P2 | — | 19 (after 08) | [AppleScript commands](https://culturedcode.com/things/support/articles/4562654/) |
| A-113 | `parse quicksilver input` | Reads one line from a launcher: `title #tag1 #tag2 [project/area] ::note >duedate`, also `>+n` days. | missing | The add bar reads dates and `#tags` in a title (`core/quick.blood:885 parse`); no list, note or script command. | P2 | — | 19 (after 11) | [launchers](https://culturedcode.com/things/support/articles/2803574/) |
| A-114a | Scripts menu in the app | Scripts in the folder `Things Scripts` appear in a menu of the app's own menu bar and can get a key. | missing | No such menu; `core/menu.blood:42` has a fixed list. macOS's global Scripts menu could replace it. | P2 | — | 19 | [using AppleScript](https://culturedcode.com/things/support/articles/2803572/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-114b | Scripts from outside | Scripts run from Script Editor, the global Scripts menu, Shortcuts' Run AppleScript or as saved apps. | missing | Nothing to script. Comes with the dictionary, without extra work. | P2 | — | 19 | [using AppleScript](https://culturedcode.com/things/support/articles/2803572/) |

### Shortcuts

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-116 | `Item` type | A to-do, heading, project or area with 21 properties, among them parent, start, evening, reminder, deadline, inherited tags, status, checklist, dates and ID. | missing | No App Intents: they need Swift and a build with full Xcode. Whether ad hoc signing is enough is untested. Zonu lacks about half of the properties. | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-117 | `List` type | Six sidebar lists, the hidden `Tomorrow`, `Deadlines`, `Repeating`, `All Projects`, `Logged Projects`, and all areas, projects and tags. | missing | Nothing; most of these lists do not exist yet. | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-118 | `Create To-Do` | Title, parent, heading, start with date, evening and reminder time, deadline, tags, status, notes, checklist, Show When Run. Returns the item. | missing | Nothing. Until then, Shortcuts could open a Zonu link in place of this action (chunk 18). | P1 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-119 | `Create To-Do with Quick Entry` | Same fields without heading; opens Quick Entry filled in. Returns nothing. | missing | Nothing; `show-quick-entry` in a link would come close (A-22). | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-120 | `Create Heading` | Title, project, Show When Run. Returns the heading. | missing | Nothing; no headings yet. | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-121 | `Create Project` | Title, area, start with date, evening and reminder, deadline, tags, status, notes, Show When Run. Returns the project. | missing | Nothing; `add-project` in a link would come close (A-26). | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-122 | `Find Items` | Filters over all fields, sorts by title, any of the dates or at random, limits the number; at most 500 results. | missing | Nothing. No other way to read to-dos from Shortcuts before AppleScript (chunk 19). | P1 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-123 | `Get Items` | Lets the user choose items of one type and hands them on. | missing | Nothing. | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-124 | `Get Selected Items` | The items selected in the last active window; not those in the sidebar. | missing | Nothing; `selected to dos` covers it by script (A-107). | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-125 | `Edit Items` | Sets, appends, prepends, adds or removes title, parent, start, reminder, deadline, tags, status, notes, checklist or dates. No undo; warns above 99 items. | missing | Nothing; `update` in a link changes one to-do at a time (A-40). | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-126 | `Duplicate Items` | Copies to-dos, headings or projects and returns the copies. | missing | Nothing. | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-127 | `Delete Items` | Moves to-dos, headings and projects to the Trash, or deletes at once if `Delete Immediately` is on. Warns above 99. | missing | Nothing. | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-128 | `Open List` | Opens a list, area, project or tag, filtered by tags if wanted. | missing | Nothing; `show` in a link covers it (A-83). | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-129 | `Show Items` | Shows one item in its list, or several together in a special list. | missing | Nothing; no page for a loose set of to-dos either. | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-130 | `Run Things URL` | Runs a link in the background without bringing the app forward; not for commands that have to show something. | missing | Nothing. Zonu's link handler should not come forward for `add` and `update`, which gives most of it. | P2 | apple | parked | [Shortcuts actions](https://culturedcode.com/things/support/articles/9596775/) |
| A-131 | Gallery and ways to start shortcuts | 27 example shortcuts to download; they run from widgets, menu bar, Dock, keys, Spotlight and voice. | missing | Nothing to call from a shortcut. The ways to start one are the system's. | P2 | apple | parked | [using Shortcuts](https://culturedcode.com/things/support/articles/2955145/) |
| A-132 | Automations and `Use Model` | System triggers (time, place, mail) run Things actions, on Macs from macOS 26; `Use Model` passes found to-dos to an AI model. | missing | Nothing. The system does the work once actions exist. | P2 | apple | parked | [Shortcuts automation](https://culturedcode.com/things/support/articles/8085279/), [OS 26](https://culturedcode.com/things/blog/2025/09/things-for-os-26/) |

### AI apps (MCP)

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-133 | Local MCP server (beta) | `thingscli mcp` in the app bundle, off by default. AI apps read, create, change and complete items, move windows and change settings. | missing | Nothing. A command-line tool and a local server on the command layer of chunk 18 (`core/command.blood`), off until switched on. The open JSON file already lets tools read. | P2 | — | 29 | [AI apps](https://culturedcode.com/things/support/articles/8842121/), [MCP post](https://culturedcode.com/things/blog/2026/12/hi-there-mcp/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-134 | Set-up for assistant apps | Documented steps for several desktop and command-line assistant apps, one of them through an extension to download, and a prompt to copy. | missing | Nothing. Documentation, once A-133 exists. | P2 | — | 29 | [AI apps](https://culturedcode.com/things/support/articles/8842121/) |
| A-135 | Cloud MCP server (beta) | AI apps can create to-dos and projects and edit those created in the same chat. They cannot read existing lists. Users can review and revoke connections. Connecting requires 3.26 or later on every syncing device. | missing | Nothing. Zonu's planned sync server can't read or write contents (`docs/sync.md`), so this would need another design. | P2 | sync, server | parked | [AI apps](https://culturedcode.com/things/support/articles/8842121/), [MCP post](https://culturedcode.com/things/blog/2026/12/hi-there-mcp/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |

### Siri

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-139a | Siri creates to-dos and projects | “In Things, remind me to buy milk tomorrow at 10 AM”, also into a named list; projects too. | missing | Nothing. Needs App Intents in Swift. Importing from Reminders (L-62) gives capture by voice before that. | P2 | apple | parked | [Siri](https://culturedcode.com/things/support/articles/2877019/), [iOS 11](https://culturedcode.com/things/blog/2017/09/exciting-new-things-for-ios-11/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |
| A-139b | Siri shows lists | “Show my Today list in Things”, also for projects, areas and tags. | missing | Nothing. Needs App Intents. | P2 | apple | parked | [Siri](https://culturedcode.com/things/support/articles/2877019/), [iOS 11](https://culturedcode.com/things/blog/2017/09/exciting-new-things-for-ios-11/) |
| A-140 | Siri AI (OS 27, beta) | Free wording, follow-up corrections, typing instead of speaking, saving results from the Siri app, to-dos as context. | missing | Nothing. Needs App Intents and the Spotlight index. | P2 | apple | parked | [OS 27](https://culturedcode.com/things/blog/2026/09/things-for-os-27-and-siri-ai/), [Siri](https://culturedcode.com/things/support/articles/2877019/) |
| A-141 | `Ask Siri` in the context menu | Control-click a to-do or project → Ask Siri. | missing | Not in `core/pop.blood:96`; pointless before A-140. | P2 | apple | parked | [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-142 | Voice phrases and suggestions | A shortcut runs when its name is spoken. iPhones suggest often used lists on the Lock Screen. | missing | Nothing. Follows from Shortcuts actions; suggestions need an iPhone app. | P2 | apple, iOS | parked | [Siri](https://culturedcode.com/things/support/articles/2877019/), [Siri limits](https://culturedcode.com/things/support/articles/1384628/), [3.7](https://culturedcode.com/things/blog/2018/09/things-3-7-brings-siri-shortcuts-and-more/) |

### Mail to Things

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-144 | Private address | Things Cloud gives each account its own `@things.email` address, switched on in Settings; anyone who has it can add to-dos. | missing | Only mail out: ⌘E opens a draft (`handout.blood:18`). Mail in needs a mail server; the planned sync server cannot read contents (`docs/sync.md`). | P2 | sync, server | parked | [Mail to Things](https://culturedcode.com/things/support/articles/2908262/), [3.3](https://culturedcode.com/things/blog/2017/12/mail-to-things/) |
| A-145 | Mail becomes a to-do | Subject becomes the title, body the notes, in the Inbox. A mail forwarded from an iPhone keeps a link to the original. | missing | Nothing; see A-144. | P2 | sync, server | parked | [Mail to Things](https://culturedcode.com/things/support/articles/2908262/) |
| A-146 | Limits | Plain text and Markdown only, 4,000 characters, no attachments, tags or dates; 100 mails in 24 hours, the rest is discarded without notice. | missing | Nothing; see A-144. | P2 | sync, server | parked | [Mail to Things](https://culturedcode.com/things/support/articles/2908262/) |
| A-147 | New address | Switching the feature off and on creates another address; the old one stops at once. | missing | Nothing; see A-144. | P2 | sync, server | parked | [Mail to Things](https://culturedcode.com/things/support/articles/2908262/) |
| A-148 | Web services through mail | Documented recipes for Zapier, IFTTT and TaskClone that send mail to the address. | missing | Nothing; follows from A-144. | P2 | sync, server | parked | [Mail to Things](https://culturedcode.com/things/support/articles/2908262/), [FAQ](https://culturedcode.com/things/support/articles/2967034/), [3.3](https://culturedcode.com/things/blog/2017/12/mail-to-things/) |

### Widgets and controls

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-149a | List widget, small | One list in the Notification Center or on the desktop. | missing | No widgets. They need Swift, a sandboxed extension and an App Group for the data, so a developer team. | P1 | apple | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [Big Sur](https://culturedcode.com/things/blog/2020/11/new-things-for-macos-big-sur/), [Sonoma](https://culturedcode.com/things/blog/2023/09/things-for-macos-14-sonoma/) |
| A-149b | List widget, medium | The same, wider. | missing | As A-149a. | P1 | apple | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [Sonoma](https://culturedcode.com/things/blog/2023/09/things-for-macos-14-sonoma/), [iOS 14](https://culturedcode.com/things/blog/2020/09/the-all-new-widgets/) |
| A-149c | List widget, large | The same, taller, with more rows. | missing | As A-149a. | P1 | apple | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [Sonoma](https://culturedcode.com/things/blog/2023/09/things-for-macos-14-sonoma/), [iOS 14](https://culturedcode.com/things/blog/2020/09/the-all-new-widgets/) |
| A-149d | List widget, extra large | One list in two columns. | missing | As A-149a. | P2 | apple | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [Sonoma](https://culturedcode.com/things/blog/2023/09/things-for-macos-14-sonoma/), [iOS 15](https://culturedcode.com/things/blog/2021/09/things-for-ios-15/) |
| A-149e | List widget, extra tall | For long lists; needs OS 27. | missing | As A-149a. | P2 | apple | parked | [OS 27](https://culturedcode.com/things/blog/2026/09/things-for-os-27-and-siri-ai/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-150 | `Up Next` widget | Extra large: to-dos of today, tomorrow and the two days after, side by side. | missing | As A-149a. Zonu's Week already groups by day (`core/app.blood:451`). | P2 | apple | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [iOS 15](https://culturedcode.com/things/blog/2021/09/things-for-ios-15/), [Sonoma](https://culturedcode.com/things/blog/2023/09/things-for-macos-14-sonoma/) |
| A-151 | Choice of list and tag filter | Each widget shows any built-in or hidden list, project, area or tag, and can filter by a second tag. | missing | As A-149a; also needs tags as data. | P1 | apple | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [Big Sur](https://culturedcode.com/things/blog/2020/11/new-things-for-macos-big-sur/) |
| A-152 | `Plus Button` setting | The + adds to the Inbox (blue) or to the list shown (grey), or is hidden. | missing | As A-149a; the button would open a Zonu link. | P2 | apple | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [iOS 15](https://culturedcode.com/things/blog/2021/09/things-for-ios-15/) |
| A-153 | Ticking off in the widget | Completes to-dos without opening the app; the `Checkbox` setting turns it off per widget. | missing | As A-149a; needs a safe way for the extension to write to the to-dos. | P1 | apple | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [3.19](https://culturedcode.com/things/blog/2023/09/interactive-widgets-and-more/), [Sonoma](https://culturedcode.com/things/blog/2023/09/things-for-macos-14-sonoma/) |
| A-154a | Widget styles | Light, Dark, Tinted or Clear, on the Mac set by the system; on iPhone and iPad also a theme in the app. | missing | As A-149a. | P2 | apple | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [OS 26](https://culturedcode.com/things/blog/2025/09/things-for-os-26/), [OS 18](https://culturedcode.com/things/blog/2024/09/things-for-the-latest-os-releases/) |
| A-154b | Hidden on a locked device | To-dos in widgets are blanked out while the iPhone or iPad is locked. | missing | Nothing; needs an iPhone app. | P2 | apple, iOS | parked | [iOS 15](https://culturedcode.com/things/blog/2021/09/things-for-ios-15/) |
| A-155a | Lock Screen: List | A list with tag filter on the Lock Screen of iPhone and iPad. | missing | Nothing; needs an iPhone app. | P2 | apple, iOS | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [iOS 16](https://culturedcode.com/things/blog/2022/09/lock-screen-widgets-for-ios-16/), [3.19](https://culturedcode.com/things/blog/2023/09/interactive-widgets-and-more/) |
| A-155b | Lock Screen: Progress | A ring that fills as Today is completed. | missing | Nothing; needs an iPhone app. | P2 | apple, iOS | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [iOS 16](https://culturedcode.com/things/blog/2022/09/lock-screen-widgets-for-ios-16/) |
| A-155c | Lock Screen: New To-Do | A button that opens an empty to-do for the Inbox. | missing | Nothing; needs an iPhone app. | P2 | apple, iOS | parked | [widgets](https://culturedcode.com/things/support/articles/2803567/), [iOS 16](https://culturedcode.com/things/blog/2022/09/lock-screen-widgets-for-ios-16/) |
| A-156 | StandBy | Large widgets while an iPhone charges on its side, red in the dark. | missing | Nothing; needs an iPhone app. | P2 | apple, iOS | parked | [3.19](https://culturedcode.com/things/blog/2023/09/interactive-widgets-and-more/) |
| A-158a | Control: New To-Do (Mac) | A button for Control Center or the menu bar, from macOS 26. | missing | No control and no menu bar item. ⌃⌥W does the same from any app. | P2 | apple | parked | [OS 26](https://culturedcode.com/things/blog/2025/09/things-for-os-26/) |
| A-158b | Control: List (Mac) | A button that opens a chosen list, project, area or tag. | missing | No control; a link (A-83) placed in a shortcut could do it. | P2 | apple | parked | [OS 26](https://culturedcode.com/things/blog/2025/09/things-for-os-26/) |
| A-158c | Controls on iPhone, iPad and Watch | Both controls in Control Center and on the iPhone Lock Screen; New To-Do on the Watch. | missing | Nothing; needs an iPhone app. | P2 | apple, iOS, watch | parked | [OS 18](https://culturedcode.com/things/blog/2024/09/things-for-the-latest-os-releases/), [OS 26](https://culturedcode.com/things/blog/2025/09/things-for-os-26/), [Watch](https://culturedcode.com/things/support/articles/2157909/) |

### System integration

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-159 | Handoff | Continue with the list, project or to-do on screen on another Mac, iPhone or iPad. | missing | No `NSUserActivity`. Both devices need access to the same to-dos. An iPhone app is needed only for handoff involving an iPhone. | P2 | apple, sync, iOS | parked | [features](https://culturedcode.com/things/features/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |
| A-160 | Share… | Sends a to-do or a list as plain text to Mail, Messages or other apps. A list goes without notes and tags. | partial | Copy as text and mail exist, with notes, subtasks and dates (`core/share.blood:72 copy`, `:92 mail`). Missing: the system's share menu for a to-do, a list and the page. | P1 | — | 20 | [OS share](https://culturedcode.com/things/support/articles/2803566/) |
| A-161 | Share extension “Add to Things” | Other apps' Share menu makes a to-do from links and text; in Safari with page title and selection. A Finder file becomes a link. | missing | No extension; it needs a sandboxed bundle with a team. A Services entry “Add to Zonu” for selected text and links could come earlier, in chunk 20. | P1 | apple | parked | [from other apps](https://culturedcode.com/things/support/articles/2803569/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/), [3.10](https://culturedcode.com/things/blog/2019/09/things-3-10-for-ios-13/) |
| A-138 | `Edit → Copy As`, `Copy as JSON` | Copies an item as plain text, as JSON or as a link; the same commands are in the Share menu. | partial | Plain text exists, also with several to-dos: `⇧⌘C` (`core/share.blood:72 copy`). Missing: JSON in the format of A-91, the link (A-05) and the submenu in `core/menu.blood`. | P2 | — | 18 | [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-165 | iPad Quick Note link | Starting Quick Note while a list is open offers a link back to that list (iPadOS 15). | missing | Nothing; needs an iPad app. | P2 | iOS | parked | [iOS 15](https://culturedcode.com/things/blog/2021/09/things-for-ios-15/) |
| A-163 | Services menu gets the to-dos | Selected to-dos and the contents of lists are offered to macOS Services as text. | missing | The toolkit's app menu has no Services submenu, and Zonu offers no selection. The text exists (`core/share.blood:195 lines`). Goes in new `mac/services.m`. | P2 | — | 20 | [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |
| A-166a | `Create To-Do` in Spotlight | From macOS 26: type `Create To-Do`, Return, then the title. Works while the app is closed. iPhones suggest `Add To-Do`. | missing | Nothing; this is an App Intent. ⌃⌥W covers it while Zonu runs. | P2 | apple | parked | [OS 26](https://culturedcode.com/things/blog/2025/09/things-for-os-26/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/), [iPhone notes](https://culturedcode.com/things/support/articles/2409121/) |
| A-166b | To-dos and projects in Spotlight | System search finds them and Siri AI can use them. Needs OS 27; a setting turns it off. | missing | Nothing. `CSSearchableIndex` in new `mac/spotlight.m`. Try first, unverified: Apple wants a signed app and does not say whether ad hoc counts. | P2 | apple | parked | [OS 27](https://culturedcode.com/things/blog/2026/09/things-for-os-27-and-siri-ai/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |

### Things Cloud

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-173 | Things Cloud sync | Free account; works offline, merges conflicts by itself, also inside notes. Encrypted on the way and on the server. | missing | Not in the app. Design, format and a test server exist (`docs/sync.md`, `sync/`), end-to-end encrypted and without an account. Outside this plan. | P1 | sync | parked | [Things Cloud](https://culturedcode.com/things/cloud/), [syncing](https://culturedcode.com/things/support/articles/2803586/) |
| A-174 | Push | Changes and new reminders reach other devices at once, over Apple's push service and a wake-up call in the local network. | missing | Not in the app. The design uses an open connection to the server (`docs/sync.md`). | P2 | sync | parked | [Things Cloud](https://culturedcode.com/things/cloud/), [local network](https://culturedcode.com/things/support/articles/9706121/), [Mac notes](https://culturedcode.com/things/support/articles/1100684/) |

<details>
<summary>Automation and system integration: dropped as duplicates</summary>

| Dropped | Kept in |
| --- | --- |
| A-137 (Writing Tools) | T-28 |
| A-157 (Watch complications, Smart Stack) | M-16 |
| A-162 (Quick Entry, Autofill) | Q-01 to Q-06 |
| A-164 (drag and drop, paste, Live Text) | Q-17, Q-18, T-30, T-116, T-117 |
| A-165 (links to other apps in notes) | T-118 |
| A-168 (Apple Calendar) | L-54 to L-59 |
| A-169 (Reminders Inbox; importing whole databases) | L-60 to L-63; S-30, S-32, S-33, S-35 |
| A-170 (Microsoft To Do) | S-36 |
| A-171 (Alfred, LaunchBar) | Q-27; the script command is in A-113 |
| A-172 (notifications, Complete, Snooze, time-sensitive, read aloud) | T-68 to T-79 |
| A-176 (what depends on Things Cloud) | A-135, A-144, A-173, M-13 |
| A-178 (data file, backups, export from iPhone) | S-40, S-45, S-46 |

</details>

<details>
<summary>Automation and system integration: dropped as not a feature</summary>

- A-136: warning against other makers' MCP servers, and a privacy notice.
- A-175: Things Cloud's server rewritten in Swift, invisible to users.
- A-177: statement that there is no public web API, and which interfaces are allowed.

</details>

<details>
<summary>Automation and system integration: not in the reference app</summary>

- Focus filters (A-167): not supported there. Zonu: no; they would need App Intents (`apple`).
- AppleScript for headings and checklists (A-115): not possible there. Zonu: no scripting; subtasks could be offered from the start.
- Siri with deadlines, checklists or repeats, or several to-dos in one request (A-143). Zonu: no Siri.
- Calendar events in widgets (A-154). Zonu: no widgets.
- The reference app's shortcuts running on the Watch (A-131). Zonu: no.
- An entry in the Services menu that adds selected text: none documented there. Zonu: no; planned in chunk 20.
- A setting to launch at login: none found in the pages read. Zonu: no; try `SMAppService.mainApp` first in an ad hoc signed app, unverified.
- Shared lists and a web app (A-160, A-173). Zonu: no.

</details>

## Settings, appearance, import, export and print

### Settings window and its Mac options

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| S-01 | Settings window (also S-16) | `⌘,`, or typing "Settings" in Quick Find. Panes: General, Quick Entry, Things Cloud, Calendar Events, Reminders Inbox, Advanced (3.26). Which switches moved to Advanced: `[unverified]`. | partial | `⌘,` and six pages: `core/settings.blood:11 TABS`, `view/settings.blood:14 draw`. Missing: pages for Quick Entry, calendars, Reminders and advanced options, and the jump from search. | P1 | — | 23 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |
| S-02 | Appearance: Automatic, Light, Dark | General → Appearance runs the app light or dark whatever macOS uses; Automatic follows macOS, also at sunset. | partial | Follows macOS at once (`host.blood:47 colors`, `mac/appearance.m`). No choice of its own; needs a saved setting that also covers menus, sheets and print. | P1 | — | 23 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [3.7 post](https://culturedcode.com/things/blog/2018/09/night-and-day/), [3.10 Mac post](https://culturedcode.com/things/blog/2019/10/things-for-macos-catalina/) |
| S-03 | Text Size slider (also S-61, Mac part) | General → Text Size: 14 steps that scale text, icons and layout together; the sidebar grows a little less. | missing | Sizes are constants (`view/look.blood:9-55`, `core/app.blood:381 ROW_STEP`, others per view). One scale factor has to reach row height, drag arithmetic and the note. | P1 | — | 23 | [text size](https://culturedcode.com/things/support/articles/8537373/), [3.18 post](https://culturedcode.com/things/blog/2023/09/things-big-and-small/) |
| S-06 | Badge Count (also L-44, L-45) | General → Badge Count chooses what the Dock number counts, e.g. Today or with Inbox. Projects count, as can Reminders awaiting import. Calendar events never count. Shown only while running. Exact options `[unverified]`. | partial | Always open to-dos in Today, late ones included (`main.blood:354-357`); also only while running. Missing: off, Inbox, and other choices. | P1 | — | 21 | [badge count](https://culturedcode.com/things/support/articles/3340494/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| S-07 | Preserve window width when resizing sidebar | Checkbox: hiding or resizing the sidebar changes the content width, or the window width instead. Tiled windows always keep their tile. | partial | The window always keeps its width and the page grows (`view/window.blood:6 App.side_w`). Missing: the other behaviour as a choice, which a narrow one-list window needs. | P2 | — | 26 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [3.21 post](https://culturedcode.com/things/blog/2024/09/things-for-the-latest-os-releases/) |
| S-09 | Spotlight on/off | A setting takes to-dos and projects out of system search and its Siri context; on by default on OS 27. Its pane is `[unverified]`. | missing | Nothing is indexed yet, so there is nothing to switch off. Belongs with Spotlight indexing (A-166b). Whether Spotlight takes an index from a build without a Developer ID is unverified: try first. | P2 | apple | parked | [3.24 post](https://culturedcode.com/things/blog/2026/09/things-for-os-27-and-siri-ai/) |
| S-23 | First day of the week, Gregorian calendar | Date pickers follow macOS Language & Region → First day of week; iPhone and iPad have their own setting. Always the Gregorian calendar. | missing | Weeks always start on Monday (`view/detail.blood:220 month_grid`, `core/dates.blood:12 weekday`). Read the system value in `mac/appearance.m`; use it in both calendars and for "next week". Gregorian already. | P1 | — | 23 | [first day of week](https://culturedcode.com/things/support/articles/6033907/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| S-25 | Trackpad haptics (also M-25) | A Force Touch trackpad taps when a to-do or checklist item is completed (3.23). iPhone and iPad also when dragging, selecting and completing projects. No off switch documented `[unverified]`. | missing | No haptic call in `mac/*.m`. Zonu rings a bell instead (`core/sounds.blood`), which the reference app does not. A few lines of Objective-C beside `App.hear`. | P2 | — | 25 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/), [reminders](https://culturedcode.com/things/support/articles/2803585/) |
| S-20 | App icon styles: Default, Dark, Tinted, Clear | The icon follows the system's icon style (Tinted and Dark on iOS 18, all four on OS 26). No icon picker of its own. | missing | Five Dock icons to choose from instead (`dock.blood:11 apply`, `core/dock_icon.blood`), but the bundle has one plain `.icns` (`mac/bundle.sh`). Layered icons may need Apple's full Xcode `[unverified]`. | P2 | — | 24 | [3.21 post](https://culturedcode.com/things/blog/2024/09/things-for-the-latest-os-releases/), [3.22 post](https://culturedcode.com/things/blog/2025/09/things-for-os-26/) |
| M-48a | What's New banner | The app shows a "What's New" banner; the release notes name it but not when it appears `[unverified]`. | missing | Update state is in Settings → General of builds with an updater (`view/settings.blood:120 updates`); the notes are only on the website. Nothing says what changed after an update. | P2 | — | 23 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Importing

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| S-30 | Import From Reminders (whole database) | File → Import, optionally with completed. Lists and templates become projects, due dates become When, tags stay. Copies only. Groups and the lists inside them are excluded. Repeating items lose their schedules. URLs in the URL field, subtask levels, image attachments, flags and priority are lost. | missing | No import from other apps. Shares EventKit access with the Reminders Inbox (new `mac/events.m`) and needs projects, When and tags in the model first. | P1 | apple-later | 22 | [Reminders import](https://culturedcode.com/things/support/articles/1477596/), [3.10 Mac post](https://culturedcode.com/things/blog/2019/10/things-for-macos-catalina/) |
| S-32 | Import From Todoist | File → Import, login in the app. Projects and boards become projects, sections kept, due dates When, labels tags, comments notes. Repeats, attachments and priority are lost. | missing | Nothing. It would be Zonu's first request to another company's server, which `README.md` Privacy would have to say; reading an exported file avoids login and network. | P2 | — | 23 | [Todoist import](https://culturedcode.com/things/support/articles/5117528/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| S-33 | Import from OmniFocus | Downloaded AppleScript for OmniFocus Pro. Folders become areas, due dates deadlines, planned or defer dates When, flags a tag. Repeats, attachments and durations are lost. | missing | Nothing. Skip: few people, a paid edition, and once Zonu has AppleScript (chunk 19) a script outside the app can do it. | P2 skip? | apple-later | skip? | [OmniFocus import](https://culturedcode.com/things/support/articles/1298518/) |
| S-34 | Migration from version 2 of the reference app | Needs an archived 3.9.2 trial on the Mac, or Settings → Import on iPhone and iPad. | missing | Skip: concerns only that app's own older data. | P2 skip? | — | skip? | [Things 2 migration](https://culturedcode.com/things/support/articles/8312002/) |
| S-35 | Plain text file import | A downloadable script makes one to-do per line of a `.txt` or `.md` file; what follows a tab becomes the note. | partial | Pasting does this for 500 lines, with ticks, subtasks, notes and dates (`core/share.blood:100 paste`, `:282 read`). Missing: opening a file, and tab as start of the note. | P2 | — | 23 | [importing](https://culturedcode.com/things/support/articles/2803555/) |
| S-36 | Microsoft To Do, one by one | Add the Microsoft account to Apple Reminders, choose its list as Reminders Inbox, import items singly; they disappear from Microsoft To Do. | missing | Works by itself once the Reminders Inbox exists (L-60); then only a line of help is needed. | P2 | apple-later | 22 | [Microsoft To Do](https://culturedcode.com/things/support/articles/7597548/), [importing](https://culturedcode.com/things/support/articles/2803555/) |
| S-37 | Retired importers: Wunderlist, Outlook, Toodledo | Wunderlist import was built in until 3.12.4; scripts for Outlook and Toodledo were documented in 2020 and are gone. | missing | Nothing. Skip: Wunderlist closed in 2020 and the reference app dropped all three. | P2 skip? | — | skip? | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [importing, 2020](https://web.archive.org/web/20200510070701/https://culturedcode.com/things/support/articles/2803555/) `[archived]` |

### Exporting and printing

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| S-40 | Whole database as a file | Quit, copy the SQLite bundle from the Group Container; every field is in it. iPhone and iPad export it through a diagnostics code. | present | `zonu.json` holds everything as documented, readable JSON (`docs/data-format.md`); Settings → About → Show in Finder leads there (`view/settings.blood:264`). Attached files are listed by path only. | P1 | — | — | [exporting](https://culturedcode.com/things/support/articles/2982272/) |
| S-41 | Print to PDF (also S-53) | File → Print, whole list with full notes, then PDF → Save as PDF; searchable, selectable text. Recommended as the readable export. | present | `⌘P` opens the Mac's print dialog with PDF; text stays text (`core/share.blood:87 print`, `mac/print.m:33 zonu_print`). | P1 | — | — | [exporting](https://culturedcode.com/things/support/articles/2982272/) |
| S-51 | Print options: Scope, Notes | A first step asks for Scope (Entire List, others `[unverified]`) and Notes (Full, others `[unverified]`), then the macOS dialog follows. | partial | Prints what is picked, else the whole page, always with full notes (`core/share.blood:87`, `:580 page`). Missing: choosing the scope, and leaving out or shortening notes. | P2 | — | 23 | [exporting](https://culturedcode.com/things/support/articles/2982272/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| S-52 | What a printed list contains | Any list, project, area, Upcoming with its date headers, or search results: titles, notes, checklists, own tags, page headers and footers. | partial | Prints lists, smart lists and search results with sections, subtasks, notes and dates (`core/share.blood:580 page`). Missing: page headers, footers and page numbers; tags print only as words in titles. | P2 | — | 23 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [exporting](https://culturedcode.com/things/support/articles/2982272/) |

### Backups and restoring

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| S-45 | Automatic daily backups | While running, the Mac app copies its database every 24 hours and keeps the last ten days. | partial | Hourly at most, only after changes, 12 kept, checked by checksum (`backups.blood:231 next_slot`, `:263 backup`). Gap: with much work it reserves seven days, not ten. | P1 | — | 23 | [backing up](https://culturedcode.com/things/support/articles/2803570/), [restoring](https://culturedcode.com/things/support/articles/2803595/) |
| S-46 | Copying the data by hand | Quit and copy the database bundle to another drive. | present | Quit and copy `zonu.json`, reached by Settings → About → Show in Finder. Described in `docs/data-format.md`; attached files need their own backup. | P2 | — | — | [backing up](https://culturedcode.com/things/support/articles/2803570/) |
| S-47 | Restoring a backup | By hand in the Finder: quit, rename the database, copy a backup over it, start; with sync, choose "Keep only the to-dos from this device". | present | File → Restore from Backup… lists copies by date and number of to-dos and keeps the present state first (`restore.blood:56 offer`). The question about sync comes with sync. | P1 | — | — | [restoring](https://culturedcode.com/things/support/articles/2803595/) |
| S-48 | System backups | Time Machine includes the Mac data by default; iCloud and Finder backups include the mobile apps. | present | The data is an ordinary file in Application Support, and no code excludes it from Time Machine (by search, not tried). | P2 | — | — | [backing up](https://culturedcode.com/things/support/articles/2803570/) |

### Languages

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| S-55 | Interface in nine languages | English, French, German, Italian, Spanish, Russian, Japanese, Simplified and Traditional Chinese; English for all others. | partial | English and Swiss-style German (`core/lang.blood:5 Lang`). `Lang.say(en, de)` takes exactly two texts, so `core/words.blood` needs another form before a third language. | P1 | — | 28 | [language](https://culturedcode.com/things/support/articles/2538669/), [App Store](https://apps.apple.com/us/app/things-3/id904280696?mt=12) |
| S-56 | Another language for this app only | Set in macOS under Language & Region → Applications, not in the app. | present | Follows the same system setting (`mac/appearance.m:7 zonu_language`, `CFBundleLocalizations` in `mac/Info.plist:9`; announced in `CHANGELOG.md`). | P2 | — | — | [language](https://culturedcode.com/things/support/articles/2538669/) |
| S-57 | Shortcuts adapted to language and keyboard | Shortcuts differ by language and keyboard, e.g. the one for `⌘/`. Non-US layouts are supported. | partial | Window keys go by character (`view/window.blood:39 keys`), but Quick Add is fixed to the US position of W (`host.blood:27-37`). Keys like `⌘/`, `⌃]`, `⌃.` need a check per layout in the key table. | P1 | — | 01 | [sidebar](https://culturedcode.com/things/support/articles/3238254/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [iPad release notes](https://culturedcode.com/things/support/articles/2409117/) |

### Accessibility

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| S-59 | VoiceOver | Rebuilt in 3.10; reordering, links and Settings improved since. The App Store lists it for iPhone and iPad, not for the Mac. | present | Zonu exposes the visible controls to VoiceOver with labels, state and actions (`access.blood`, `view/access.blood`, `mac/access.m`). Coverage of every control is unverified. | P1 | — | — | [3.10 iOS post](https://culturedcode.com/things/blog/2019/09/things-3-10-for-ios-13/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/), [App Store, iPhone](https://apps.apple.com/us/app/things-3/id904237743), [App Store, iPad](https://apps.apple.com/us/app/things-3-for-ipad/id904244226), [App Store, Mac](https://apps.apple.com/us/app/things-3/id904280696?mt=12) |
| S-60 | Voice Control | Listed for iPhone and iPad: naming controls aloud to tap, swipe and dictate. | partial | The elements made for VoiceOver have names and press actions that Voice Control should be able to use (`mac/access.m`). Never tried or documented; `docs/testing.md` covers VoiceOver only. | P2 | — | 23 | [App Store, iPhone](https://apps.apple.com/us/app/things-3/id904237743), [App Store, iPad](https://apps.apple.com/us/app/things-3-for-ipad/id904244226), [3.10 iOS post](https://culturedcode.com/things/blog/2019/09/things-3-10-for-ios-13/) |
| S-62 | Dark interface, sufficient contrast, reduced motion | The App Store lists all three for the Mac. Calendar colours are adjusted for contrast. | present | Follows dark, Increase Contrast, Reduce Motion and Reduce Transparency at once (`mac/appearance.m`, `host.blood:40 appearance`, `view/look.blood:126 Colors.motion`). Calendar colours come with chunk 22. | P1 | — | — | [App Store](https://apps.apple.com/us/app/things-3/id904280696?mt=12), [App Store, Vision](https://apps.apple.com/us/app/things-3-for-vision/id6475688586), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| S-63 | Full Keyboard Access and own menu shortcuts | All dialogs and popovers work by keyboard, also with Full Keyboard Access. Menu shortcuts can be changed in macOS System Settings. | partial | Tab and `F6` reach all areas (`view/access.blood:96`). Own shortcuts from System Settings are untested, and the window keeps the old key because keys are defined twice (`view/window.blood:39`, `core/menu.blood`). | P1 | — | 01 | [Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Account, encryption and local use

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| S-65 | Works offline without an account | One device needs no account; the unencrypted database is local. | present | Always so: no account, one local, unencrypted file (`store.blood`, `README.md` Privacy). | P0 | — | — | [Things Cloud](https://culturedcode.com/things/support/articles/2803586/), [exporting](https://culturedcode.com/things/support/articles/2982272/) |
| S-12 | Sync switch and account (also S-49, S-72) | On/off, account by email and password, change either, delete account and server data. On reconnecting, choose which side wins. The server keeps only the current state. | missing | No sync in the app. The design has a random Sync ID and no account, email or password (`docs/sync.md` "What it is"), so most of this pane falls away on purpose. | P1 | sync | parked | [Things Cloud](https://culturedcode.com/things/support/articles/2803586/), [password](https://culturedcode.com/things/support/articles/2803588/), [deleting the account](https://culturedcode.com/things/support/articles/2803591/) |
| S-64 | Encryption of synced data | TLS on the way, AES-256 on the server. Not end-to-end: the maker holds the keys. | missing | Nothing to encrypt before sync. The design encrypts on the device, so the server cannot read (`docs/sync.md` "What it is"); that goes further than the reference app. | P1 | sync | parked | [encryption](https://culturedcode.com/things/support/articles/2803605/), [Things Cloud](https://culturedcode.com/things/support/articles/2803586/) |

### Settings only on iPhone and iPad

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| S-19 | Light, Dark, Black (also M-08) | Settings → Appearance: Light, Dark or true black, by hand or with the system. Not on the Mac. | missing | No iPhone app. Black is for OLED phones and not planned on the Mac; light and dark there are S-02. | P2 | iOS | parked | [3.8 post](https://culturedcode.com/things/blog/2018/12/dark-mode-for-ios/), [3.10 iOS post](https://culturedcode.com/things/blog/2019/09/things-3-10-for-ios-13/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |
| S-21 | System text size (also S-61, mobile part) | iPhone, iPad and Watch follow Dynamic Type; iPhone and iPad can override it in Settings → Appearance. Scales to 200 % or more. | missing | No iPhone app. The scale factor from S-03 should live in shared code (`view/look.blood`) so that both use it. | P1 | iOS | parked | [text size](https://culturedcode.com/things/support/articles/8537373/), [3.18 post](https://culturedcode.com/things/blog/2023/09/things-big-and-small/), [App Store, iPhone](https://apps.apple.com/us/app/things-3/id904237743) |
| S-24 | Badge on the phone's icon (also L-45) | Settings → General → Badge Count. Updates in the background when iOS allows; force-quitting stops it, Focus may hide it. | missing | No iPhone app. The choice of what counts is S-06 on the Mac. | P1 | iOS | parked | [badge count](https://culturedcode.com/things/support/articles/3340494/) |
| S-26 | Keyboard settings and language recall (also M-07) | Settings → General → Keyboard switches off clashing shortcuts. Editing a to-do again brings back the keyboard language it was written in. | missing | No iPhone app. On the Mac, changeable shortcuts (chunk 01) solve clashes; the reference app has language recall only on iPhone, iPad and Vision. | P2 | iOS | parked | [iPad shortcuts](https://culturedcode.com/things/support/articles/2939808/), [iPad release notes](https://culturedcode.com/things/support/articles/2409117/), [3.21 post](https://culturedcode.com/things/blog/2024/09/things-for-the-latest-os-releases/) |
| S-27 | Plus Button → Increase Spacing | Moves the plus button up so that dragging it does not resize a full-screen Stage Manager window. | missing | Skip: works around an iPadOS bug. | P2 skip? | iOS | skip? | [windows](https://culturedcode.com/things/support/articles/2803580/), [iPad release notes](https://culturedcode.com/things/support/articles/2409117/) |

## iPhone, iPad, Watch and Vision

### Gestures

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| M-01 | Swipe right to schedule | Swiping a to-do or project right opens When; pulling down in it starts typing a date. On iPad also with two fingers on a trackpad. | missing | Rows take no swipes (none in `*.blood`, `mac/*.m`). Useful on a Mac trackpad: open When for the row (`view/page.blood:365`). The reference Mac app uses that swipe to show or hide the sidebar. | P2 | — | 17 | [gestures](https://culturedcode.com/things/support/articles/2803582/), [3.12.2 iPad post](https://culturedcode.com/things/blog/2020/04/the-ipad-the-keyboard-and-the-mouse/), [sidebar](https://culturedcode.com/things/support/articles/3238254/) |
| M-02 | Swipe left to select, sweep for a range | Swiping left starts a selection and a toolbar; swipe or tap more, or drag down the right edge for a range. Then schedule, move, tag, delete together. | missing | Selecting several works by `⌘`, `⇧` and keys (`core/pick.blood:6 How`), without swipe or sweep. A two-finger swipe left could toggle a row; same conflict with the sidebar swipe as M-01. | P2 | — | 17 | [gestures](https://culturedcode.com/things/support/articles/2803582/), [3.12.2 iPad post](https://culturedcode.com/things/blog/2020/04/the-ipad-the-keyboard-and-the-mouse/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |
| M-03 | Pull down to search | Pulling down in any list, or tapping its title once scrolled, opens Quick Find; the title tap also shows recent lists. | missing | Search opens with `⌘F` or a click (`view/window.blood:111 search`). On the Mac: scrolling past the top could open Quick Find, and a click on the page title the navigation popover. | P2 | — | 16 | [gestures](https://culturedcode.com/things/support/articles/2803582/), [Quick Find](https://culturedcode.com/things/support/articles/2803584/), [3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/) |
| M-04 | Swipe back | A swipe from the left edge returns to the list before. | missing | No history at all (`core/app.blood:575 App.go`). On the Mac the trackpad swipe would call the same "back" as `⌘←` (K-67), if it does not serve the sidebar. | P2 | — | 16 | [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/), [Vision release notes](https://culturedcode.com/things/support/articles/2094967/) |
| M-05 | Touch and hold: drag, or cancel by the checkbox | Holding lifts a to-do, selection, heading or list to reorder, reschedule or file it. Holding a checkbox offers complete or cancel. Checklist rows have a grip; swiping one deletes it. | missing | No iPhone app. With the mouse, rows, lists and subtasks already drag (`core/pick.blood:321 App.landing`, `core/arrange.blood`). Holding or `⌥`-clicking the box to cancel fits chunk 08. | P1 | iOS | parked | [gestures](https://culturedcode.com/things/support/articles/2803582/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |
| M-06 | Magic Plus button: drop a new item in place (also Q-13) | Drag the round "+" to a gap to add there, to the lower left for Inbox, to a project's left edge for a heading, into an area for a project. | missing | New to-dos go to the top or end (`core/model.blood:210 Book.add`). With a pointer: drag a "+" from the toolbar (`view/tools.blood`) to a gap. The reference Mac app has no such button. | P2 | — | 13 | [gestures](https://culturedcode.com/things/support/articles/2803582/), [3.22 post](https://culturedcode.com/things/blog/2025/09/things-for-os-26/) |
| M-07 | System text gestures and shake to undo | Shake or tap with three fingers to undo, copy and paste; undo and redo work across the app since 3.6. | missing | No iPhone app. App-wide undo and redo on the Mac is chunk 05; the shared stack should not depend on the window. | P2 | iOS | parked | [3.10 iOS post](https://culturedcode.com/things/blog/2019/09/things-3-10-for-ios-13/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |

### iPhone and iPad

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| M-58 | Home Screen Quick Actions | Holding the app icon on iPhone or iPad opens a menu of quick actions. | missing | No iPhone or iPad app. | P2 | iOS | parked | [features](https://culturedcode.com/things/features/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/), [iPad release notes](https://culturedcode.com/things/support/articles/2409117/) |
| M-08 | Landscape and 120 Hz | iPhone works in landscape; iPhone and iPad use ProMotion displays. | missing | No iPhone app. The draft (PR #2) shows one list with sample to-dos and has not run on a phone. | P2 | iOS | parked | [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/), [iPad release notes](https://culturedcode.com/things/support/articles/2409117/) |
| M-09 | Several windows on iPad | Split View, Slide Over, Stage Manager with up to four windows, free windows on iPadOS 26. To-dos and headings drag between windows; menu bar at the top edge. | missing | No iPad app. Several windows on the Mac are chunk 27; the same split of shared and per-window state would serve both. | P1 | iOS | parked | [3.10 iPadOS post](https://culturedcode.com/things/blog/2019/09/things-for-ipados/), [3.16 post](https://culturedcode.com/things/blog/2022/10/things-for-ipados-16-and-macos-13/), [iPad release notes](https://culturedcode.com/things/support/articles/2409117/) |
| M-11 | iPad pointer support | Pointer snaps to buttons and boxes. Right-click menus on to-dos, projects, areas and lists; `⌥`-click selects without opening, `⌘`/`⇧`-click several, a click in empty space deselects. | missing | No iPad app. On the Mac the equivalents exist (`core/pop.blood:42 lines`, `view/page.blood:397 press`); there a plain click already selects. | P1 | iOS | parked | [3.12.2 iPad post](https://culturedcode.com/things/blog/2020/04/the-ipad-the-keyboard-and-the-mouse/), [iPad release notes](https://culturedcode.com/things/support/articles/2409117/) |
| M-12 | Apple Pencil: Scribble | Handwriting in open list space makes a to-do; in title, note or checklist it becomes text. | missing | Skip for now: tied to iPad and Pencil. The Mac's system text input is unaffected. | P2 skip? | iOS | skip? | [3.13 post](https://culturedcode.com/things/blog/2020/09/the-all-new-widgets/), [iPad release notes](https://culturedcode.com/things/support/articles/2409117/) |
| M-27 | Foldable iPhone layout (also L-68) | Adapts to closed, open and half-folded; sidebar when open in landscape, two windows side by side with drags between them, buttons at the thumb, full keyboard support. | missing | Skip: one foldable device, and no iPhone app yet. | P2 skip? | iOS | skip? | [iPhone Duo post](https://culturedcode.com/things/blog/2026/10/hello-duo/), [iPhone release notes](https://culturedcode.com/things/support/articles/2409121/) |

### Apple Watch

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| M-13 | Watch app that syncs by itself | Comes with the iPhone app, talks to the sync service directly over Wi-Fi or LTE, also with several watches. | missing | No watch app. Needs the iPhone app and sync first. | P2 | watch, iOS, sync | parked | [3.12 post](https://culturedcode.com/things/blog/2020/03/new-things-for-apple-watch/), [Apple Watch](https://culturedcode.com/things/support/articles/2157909/), [Watch release notes](https://culturedcode.com/things/support/articles/2409123/) |
| M-14 | Today on the wrist (also L-12, L-46) | Shows only Today, in its hand-made order, with a progress ring. Complete, open checklists, move to a later day, Clear, add to notes. No canceling, no deadlines. | missing | No watch app. The ring needs Today's share of done to-dos, which Zonu could count from `done_at` (`core/counts.blood`). | P2 | watch, iOS, sync | parked | [Apple Watch](https://culturedcode.com/things/support/articles/2157909/), [Watch page](https://culturedcode.com/things/watch/), [Watch release notes](https://culturedcode.com/things/support/articles/2409123/) |
| M-15 | Adding on the wrist | By `+`, watch face, Control Center or Siri; typed, scribbled or dictated. Goes to Inbox, one tap moves it to Today; a setting makes Today the default. | missing | No watch app. | P2 | watch, iOS, sync | parked | [Apple Watch](https://culturedcode.com/things/support/articles/2157909/), [Watch release notes](https://culturedcode.com/things/support/articles/2409123/), [3.12 post](https://culturedcode.com/things/blog/2020/03/new-things-for-apple-watch/) |
| M-16 | Watch faces and Smart Stack (also A-157) | Faces show a ring, the next one or three titles, or a `+`. Siri face shows timed to-dos; Smart Stack shows the next three. | missing | Skip: tied to hardware Zonu does not target. | P2 skip? | watch | skip? | [Apple Watch](https://culturedcode.com/things/support/articles/2157909/), [Watch release notes](https://culturedcode.com/things/support/articles/2409123/) |

### Vision Pro and looks shared by all devices

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| M-17 | Vision Pro app (also L-64) | Own app with a glass sidebar, floating menus, several windows in space, Slim Mode, keyboard and trackpad support, widgets on walls. | missing | Skip: hardware Zonu does not target. Slim Mode and several windows on the Mac are chunks 26 and 27. | P2 skip? | vision | skip? | [Vision Pro post](https://culturedcode.com/things/blog/2024/02/things-for-apple-vision-pro/), [Vision release notes](https://culturedcode.com/things/support/articles/2094967/), [gestures](https://culturedcode.com/things/support/articles/2803582/) |
| M-26 | OS 26 look (also L-66) | Tinted glass sidebar, rounder windows, to-dos and controls, more spacing, buttons that glow and grow when pressed. | partial | Sheets, switches, popovers and search follow macOS 27 (`docs/parity.md`, "Part of the system"). The sidebar is opaque grey, rows have 3 pt corners (`view/look.blood:9-55`). To decide with the new look. | P2 | — | 24 | [3.22 post](https://culturedcode.com/things/blog/2025/09/things-for-os-26/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |
| M-28 | Touchscreen Macs (also Q-23, L-69) | Swipe right for When, left to select, two fingers up or down for a range; tap again to open; hold a box to cancel; roomier menus and larger targets by touch. | missing | Skip as touch work: only the newest MacBook Pros have it. The swipes themselves are M-01 and M-02 for the trackpad. | P2 skip? | — | skip? | [touch Macs post](https://culturedcode.com/things/blog/2026/11/things-for-touch-macs/), [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

### Mac features found only in the release history

| ID | Feature | In Things 3 | Zonu | In Zonu today, and the gap | P | Needs | Chunk | Source |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| M-43a | Native on Apple silicon | Runs natively on M1 and later since 3.13.2. | present | Built for `macos-arm64` only (`mac/bundle.sh:105`), macOS 15 or later. Macs with Intel processors are left out on purpose (`README.md`, Known limits). | P1 | — | — | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/), [3.13.2 post](https://culturedcode.com/things/blog/2020/11/new-things-for-macos-big-sur/) |
| M-46a | Link to a filtered list | Share → Copy Link of a project or area filtered by tag puts the filter into the link (3.16). | missing | No links to lists and no tag filter yet. Add it when "Copy Link" is built: `show` with `filter` (A-86) reads such a link. | P2 | — | 18 | [3.16 post](https://culturedcode.com/things/blog/2022/10/things-for-ipados-16-and-macos-13/) |
| M-50a | Edit menu: Substitutions, Transformations, Speech | The Edit menu has the Mac's text commands: smart quotes and dashes, upper and lower case, reading aloud (3.20). | missing | The Edit menu has only undo, clipboard, select, paste and find (`core/menu.blood:62-67`). Title and note are Zonu's own fields, so each command must be written for them (`core/note.blood`). | P2 | — | 14 | [Mac release notes](https://culturedcode.com/things/support/articles/1100684/) |

<details>
<summary>iPhone, iPad, Watch and Vision: dropped as duplicates</summary>

| Dropped | Kept in |
| --- | --- |
| S-04 | L-33 |
| S-05 | L-48, L-49 |
| S-08 | A-01, A-02 |
| S-10 | Q-01, Q-02 (default destination: Inbox or Today), K-08 |
| S-11 | Q-05, Q-06, K-09 |
| S-13 | A-144, A-146, A-147 |
| S-14 | L-54, L-55 |
| S-15, S-31 | L-60, L-61, L-62, L-63 |
| S-17 | A-133, A-134, A-135 |
| S-18 | A-149 to A-154, A-158, Q-26 (Touch Bar) |
| S-22, S-67 | A-154 |
| S-28 | A-116 to A-132, A-139 to A-142 |
| S-29 | Q-08, Q-09 |
| S-38 | T-116 (paste), A-89 to A-97 (JSON), A-100 to A-113 (AppleScript), A-118 to A-121 (Shortcuts) |
| S-42 | A-160, T-115 |
| S-43 | A-138, T-115 |
| S-44 | A-102, A-122, A-123, A-133 |
| S-70 | A-174 |
| S-71 | A-136, A-177 |
| M-07 (Live Text part) | T-30, Q-28 |
| M-10 | K-108 to K-210, Q-07, Q-29 (`⌘` overlay); key clashes in S-26, keyboard layouts in S-57 |
| M-12 (drag and drop, Quick Note parts) | Q-17, A-164, A-165 |
| M-18 | A-149 to A-154 |
| M-19 | A-155, A-156 |
| M-20 | A-158, L-65 |
| M-22 | A-116 to A-132 (Action button in A-131) |
| M-23 | A-139 to A-143 |
| M-24 | A-166 |
| M-29 | L-01 to L-08, T-01, T-05, T-08, P-32, Q-07, Q-13, Q-20, Q-21 |
| M-30 | S-32, L-56 (declined events) |
| M-31 | T-64, T-101 |
| M-32 | A-139, A-164, A-165 |
| M-33 | A-144 |
| M-34 | A-01, A-04, A-07, A-83, A-87, A-99, Q-09 (accents) |
| M-35 | P-05, P-45, P-49, T-40, T-115, T-116, A-40, L-33, L-57, Q-26 |
| M-36 | K-108 to K-210, Q-07, K-15, K-16; undo in M-07 |
| M-37 | S-02, M-08, M-16, T-71, A-131, A-142; password autofill in S-12 |
| M-38 | S-02, S-19 |
| M-40 | M-09, S-30, S-59, S-60, A-131, A-161, L-60 |
| M-41 | L-15 to L-19, Q-08, Q-09, P-41, T-125, K-86, Q-28, T-63 |
| M-42 | M-11, M-13, M-14, M-15, Q-15 |
| M-43 (all but Apple silicon) | A-149, M-12, M-16, T-71, T-72, T-73 |
| M-44 | T-09 to T-26, T-29 |
| M-45 | A-116, A-150, A-154, T-30, T-75, M-14, S-57 |
| M-46 (all but filtered links) | A-155, L-58, M-09, Q-14, Q-22, T-23 |
| M-47 | A-116 to A-131 |
| M-48 (all but the banner) | S-03, S-21 |
| M-49 | A-153, A-155, A-156, A-157 |
| M-50 (all but the Edit menu) | M-17, A-174 |
| M-51 | A-158, S-20, S-26, Q-22, T-28 |
| M-52 | A-175 |
| M-53 | M-26, S-20, A-158, A-166, A-132 |
| M-54 | T-91 to T-98, T-81, S-25 |
| M-55 | A-140, A-141, A-166, T-71 |
| M-56 | M-27, M-28 |
| M-57 | A-133 to A-136 |

</details>

<details>
<summary>iPhone, iPad, Watch and Vision: dropped as not a feature</summary>

- S-68: company, data protection law and uninstall instructions. Deleting the account is in S-12.
- S-69: privacy statements and crash reports sent to the maker. Zonu sends no statistics and no crash reports (`README.md`, Privacy).
- S-73: prices and licences.
- M-39: internal rebuild and faster start of version 3.9.
- M-56 (award): prizes.

</details>

<details>
<summary>iPhone, iPad, Watch and Vision: not in the reference app</summary>

- S-39: no export to CSV, Markdown, OPML or one JSON file of everything (single items can be copied as JSON, A-138). Zonu: its whole file is
  documented JSON, and `⇧⌘C` copies a list as Markdown-like text (`core/share.blood:195 lines`); no CSV or OPML either.
- S-50: no automatic backups on iPhone, iPad and Vision. Zonu: no such app yet; the Mac app has them (S-45).
- S-54: no printing on iPhone, iPad and Vision beyond sharing text. Zonu: no such app yet.
- S-58: no right-to-left interface. Zonu: neither, but printed lines in Hebrew or Arabic run from the right (`core/share.blood:626 side`).
- S-66: no lock by password, Face ID or Touch ID `[unverified]`. Zonu: neither.
- M-21: no Live Activities and nothing in the Dynamic Island. Zonu: no iPhone app.
- M-16 (part): no support for the watch's Double Tap gesture mentioned anywhere. Zonu: no watch app.
- M-25 (part): no sound when something is completed. Zonu has a bell and nine other sounds with three switches (`core/sounds.blood:23 RINGS`).

</details>

## Where Zonu has more

Things that Zonu does today and Things 3 doesn't, by its own documentation or by reviews. They stay.

| Zonu has | Where | Things 3 |
| --- | --- | --- |
| Files on a to-do, with previews of pictures | `core/files.blood`, `finder.blood`, `previews.blood` | Notes take text and links only; a dropped file becomes a link ([notes](https://culturedcode.com/things/support/articles/4438545/)) |
| Comments with a time on a to-do | `core/model.blood:30` | none |
| Dates, times and repeats read in the title while typing, in English and German | `core/quick.blood:885` | Dates are read in the When and Deadline fields only ([natural language](https://culturedcode.com/things/support/articles/9780167/)) |
| A star, a Starred list, starred to-dos rising to the top | `core/model.blood:65`, `core/settings.blood:15` | none |
| Sorting a list once by name, date, creation or star | `core/model.blood:303` | Manual ordering with no alphabetical sort ([FAQ](https://culturedcode.com/things/support/articles/2967034/)) |
| Search commands such as `/overdue`, `/files`, `/notes` | `core/search.blood:14` | Quick Find has no filters of this kind |
| Search from any app, in Quick Add's second mode | `core/bar.blood:23` | Quick Entry only adds |
| Smart lists that hide themselves while empty | `core/arrange.blood:171` | Fixed lists are always shown |
| A reminder at any minute of any day, apart from the date | `core/model.blood:77` | A reminder belongs to the When date ([reminders](https://culturedcode.com/things/support/articles/2803585/)) |
| Copy a list as text and paste it back with subtasks, notes, dates and repeats | `core/share.blood:72-138`, `:282` | Paste makes to-dos from lines; dates in them aren't read |
| One documented JSON file, automatic backups at most once an hour after changes, and a dialog to bring one back | `docs/data-format.md`, `backups.blood`, `restore.blood` | A database that isn't meant to be read by others; a daily copy, restored by hand in the Finder ([backing up](https://culturedcode.com/things/support/articles/2803570/), [restoring](https://culturedcode.com/things/support/articles/2803595/), [exporting](https://culturedcode.com/things/support/articles/2982272/)) |
| Seven wallpapers painted by code, five Dock icons, ten sounds with three switches | `art/`, `dock.blood`, `core/sounds.blood` | none |
| A warning when another app already holds the Quick Add shortcut | `mac/bar.m:21` | none documented |
| A nightly version beside the stable one, each with its own to-dos | `nightly.blood` | none |

## Candidates to leave out

Rows marked `skip?` in the tables. Each is a proposal with its reason; none is decided.

| ID | Feature | Why leave it out |
| --- | --- | --- |
| L-36b | Show More Items | Not needed: Completed shows all of it and draws only the rows near the window (`view/page.blood:202`, `view/rows.blood`). |
| T-79 | Reminders on the watch | No iPhone app yet. Skip: iPhone notifications reach the watch without any work of ours. |
| T-104 | Where repeats are refused | Skip: Zonu can already repeat from Quick Add (`core/bar.blood` bar_parsed), which is better. Only the project rule matters, in P-26. |
| T-123 | Contacts (also T-124) | Nothing like it. Skip: the maker plans to retire it and recommends tags. |
| Q-05a | Switch Autofill on, and the Helper | A switch belongs into the settings with chunk 15. Skip the helper: Zonu isn't sandboxed and can send Apple Events itself. |
| Q-10b | Sign that the search is running | Zonu's search answers with each letter typed, so there is nothing to wait for. Reason to skip: a search that slow would be a fault. |
| Q-17c | Drop a person from Contacts | None. Reason to skip: the reference app has retired its contacts feature (T-123), so little depends on it. |
| Q-26b | Touch Bar | None. Reason to skip: Apple no longer builds Macs with a Touch Bar. |
| Q-27a | LaunchBar's Add to Things | It is made by LaunchBar. Reason to skip: only its makers can add Zonu; Q-27 gives them the way in. |
| Q-27b | Raycast extension | None. Reason to skip: it isn't Cultured Code's. A Zonu extension can be built once URLs (chunk 18) and AppleScript (chunk 19) exist. |
| A-04 | Link Builder | No such page. Belongs on the website, not in the app; documentation with examples does the same job. |
| A-98 | `add-json` command | Nothing. Skip: kept only for old links of the reference app. |
| A-99 | Things JSON Coder | Nothing. Skip: a library for other apps; a documented format is enough. |
| A-106 | `contact` class | Nothing. Skip: the reference app retires it and advises tags with names. |
| S-33 | Import from OmniFocus | Nothing. Skip: few people, a paid edition, and once Zonu has AppleScript (chunk 19) a script outside the app can do it. |
| S-34 | Migration from version 2 of the reference app | Skip: concerns only that app's own older data. |
| S-37 | Retired importers: Wunderlist, Outlook, Toodledo | Nothing. Skip: Wunderlist closed in 2020 and the reference app dropped all three. |
| S-27 | Plus Button → Increase Spacing | Skip: works around an iPadOS bug. |
| M-12 | Apple Pencil: Scribble | Skip for now: tied to iPad and Pencil. The Mac's system text input is unaffected. |
| M-27 | Foldable iPhone layout (also L-68) | Skip: one foldable device, and no iPhone app yet. |
| M-16 | Watch faces and Smart Stack (also A-157) | Skip: tied to hardware Zonu does not target. |
| M-17 | Vision Pro app (also L-64) | Skip: hardware Zonu does not target. Slim Mode and several windows on the Mac are chunks 26 and 27. |
| M-28 | Touchscreen Macs (also Q-23, L-69) | Skip as touch work: only the newest MacBook Pros have it. The swipes themselves are M-01 and M-02 for the trackpad. |

## Interface direction

The aim is the interaction model and the clarity of Things, drawn by Zonu. What follows says what to take over, how Zonu
does it, and what stays different. The principles and their sources are those of reviews and of Cultured Code's own
pages; none of this proposes to copy a picture, an icon, a measurement or a name.

### What to take over

| Principle | How it shows in Things | How Zonu does it |
| --- | --- | --- |
| **The list is a page, not a table.** Rows carry a title and little else; everything optional stays out of sight until the to-do is opened | Closed rows show the title and small marks; tags, checklist, dates live inside the opened to-do ([features](https://culturedcode.com/things/features/), [review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/)) | Rows lose their separate cards and sit on one calm page of a warm neutral colour, with the list's name as a real title above them (today the page has no title: `view/page.blood`). Zonu's own tick box, its own marks. [Chunk 24](#the-chunks) |
| **A to-do opens where it is** | The row grows into a sheet of paper inside the list, with notes and checklist on it; the rest of the list steps back ([features](https://culturedcode.com/things/features/)) | The same behaviour with Zonu's parts: title, note, subtasks, tags, When and Deadline, then files and comments, which only Zonu has. Return opens, ⌘Return closes. The panel at the right goes. [Chunk 13](#the-chunks) |
| **Space instead of lines.** Grouping comes from distance and alignment before boxes and rules | Wide margins, relaxed rows; reviewers compare it to a sheet of paper ([review](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/)) | One scale of distances and one of type sizes in `view/look.blood`, used by every view. Today sizes are constants spread over the view files and `core/` |
| **Type carries the order.** Area, project, heading and to-do differ by size and weight, not by colour | Bold areas, lighter projects, plain titles; formatting only in notes ([notes](https://culturedcode.com/things/support/articles/4438545/)) | The Mac's own font, four steps: page title, heading, row, small. A text size setting scales the steps together (Things has one: [3.18](https://culturedcode.com/things/blog/2023/09/things-big-and-small/)) |
| **Colour is scarce and means something** | A neutral ground; a few fixed marks for Today, evening, deadlines ([default lists](https://culturedcode.com/things/support/articles/4001304/)) | Warm neutral grounds. One accent for what acts and for what Zonu understood. Red only for a deadline that has passed. Each of Zonu's sidebar symbols keeps a colour of its own, chosen anew |
| **Plans are not alarms.** A day that slipped isn't an error | Unfinished to-dos stay in Today without a red mark; only a Deadline counts down ([default lists](https://culturedcode.com/things/support/articles/4001304/)) | When and Deadline apart ([chunk 06](#the-chunks)). Today's red "overdue" stays for deadlines only |
| **One place to say when** | One popover: Today, This Evening, a calendar, Someday, a field that reads typed dates, a reminder ([scheduling](https://culturedcode.com/things/support/articles/2803579/)) | One popover for a row, a pick of several, the opened to-do and Quick Add, opened by ⌘S, built from Zonu's calendar and its date reader (`view/when.blood`, `core/quick.blood`) |
| **Headings, not trees** | A project is divided by headings that move with their to-dos and can be put away when done ([headings](https://culturedcode.com/things/support/articles/2803577/)) | Headings as rows of their own kind in the page; Zonu's dark pills for group titles give way to typographic headings. [Chunks 04 and 10](#the-chunks) |
| **A project reads like a document** and shows how far it is | Title, notes, headings, to-dos; a small pie fills as to-dos are done ([features](https://culturedcode.com/things/features/)) | A header on the page with title, note, tags, dates and a progress mark that Zonu draws itself (a ring or a filling shape, not their pie). [Chunk 09](#the-chunks) |
| **Two tiers in the sidebar** | Fixed lists by time on top, the person's own areas and projects below ([features](https://culturedcode.com/things/features/)) | The same two tiers. Zonu's sidebar already has them as smart lists and folders (`view/sidebar.blood:28`) |
| **Capture without leaving** | A panel from any app that takes everything a to-do can have, with the keys of the main window; a second key fills in the page or mail in front ([Quick Entry](https://culturedcode.com/things/support/articles/2249437/)) | Quick Add grows the same fields and keys and keeps its second mode, search. [Chunk 15](#the-chunks) |
| **Type to go** | Typing anywhere jumps to a list, a tag or a to-do ([Quick Find](https://culturedcode.com/things/support/articles/2803584/)) | The same, under a name of Zonu's own. [Chunk 16](#the-chunks) |
| **Put it exactly there** | A plus that is dragged to the place where the new to-do, heading or project should be ([gestures](https://culturedcode.com/things/support/articles/2803582/)) | A new to-do appears below the picked one (Space), and Zonu's add button can be dragged into the list or onto the sidebar. [Chunk 13](#the-chunks) |
| **Motion explains.** Things move as objects, quickly, so that one sees where they went | Rows lift when dragged, several gather under the pointer, completing has a clear end ([features](https://culturedcode.com/things/features/)) | The same moments get motion: completing, opening, lifting, landing, inserting. Zonu's two springs and its limit of 200 ms stay. [Chunk 25](#the-chunks) |
| **A calm start of the day** | What became due overnight is marked as new in Today; events of the calendar stand above ([default lists](https://culturedcode.com/things/support/articles/4001304/)) | A mark of Zonu's own for "new today", and calendar events as quiet rows. [Chunks 06 and 22](#the-chunks) |
| **Learn by doing** | A first project of real to-dos that explains the app, available again from Help → Create Tutorial Project ([tutorial](https://culturedcode.com/things/support/articles/2803553/)) | Zonu already starts with example to-dos (`core/words.blood:531`). They become a first project with headings, written for Zonu |
| **The same keys everywhere** | One long, stable list of shortcuts, also in Quick Entry ([shortcuts](https://culturedcode.com/things/support/articles/2785159/)) | The key set of Things as the default, in one table. [Chunk 01](#the-chunks) |

### What stays Zonu's own

- **The wallpapers.** They are the first thing that says Zonu. They stay as an accent and stop carrying the list: the
  picture shows around and above the page (and through the title area), the to-dos stand on the calm page. Graphite and
  Linen already are quiet grounds. How much picture shows is a setting, down to none.
- **The Dock icons and the symbols**, painted by Zonu's code (`art/`, `view/symbols.blood`). Every new symbol (evening,
  someday, logbook, trash, progress, deadline) is drawn new, in the same hand.
- **The bell.** Completing a to-do rings (`core/sounds.blood`). Things is silent on the Mac.
- **Nothing moves for longer than 200 ms, and going somewhere else is instant.** Where an animation of Things is
  longer, Zonu's is shorter.
- **Typing dates into the title**, in two languages.
- **Files, comments, the star, sorting, search commands, the open file and its backups** ([Where Zonu has more](#where-zonu-has-more)).
- **The yellow note** can stay as the note of a to-do in its opened state, if it still fits the calmer page. This is a
  question for the design work in chunk 24, not decided here.
- **System parts follow the Mac**, as today: menus, sheets, settings, switches, the title bar.

### What not to take over

- Any artwork, icon, illustration, sound or screenshot; exact sizes, colours or layouts; the names in decision 10.
- The limits reviews name: no dates in the title, no attachments, a calendar that can only be read, no custom views
  ([review](https://thesweetsetup.com/apps/best-personal-gtd-app-suite/), [PCMag](https://au.pcmag.com/productivity/95231/things-3)).
  Zonu already has an answer to the first two.

## Build plan

The plan assigns 568 open rows to 29 chunks. Another 91 are [parked](#parked-waits-for-the-apple-developer-account)
and 23 are [candidates to leave out](#candidates-to-leave-out).

### Rules for every chunk

- One chunk, one branch, one worktree (`git worktree add ../zonu-NAME -b NAME origin/main`). Small commits, one review, then
  merge into `main` one change at a time. A large chunk is a series of pull requests, each of which leaves `main` working.
- New logic goes into **new files**. `App.update` in `core/app.blood` gets one nested case per chunk
  (as `Note { act }`, `Bar { act }` and `File { act }` do today) and a short arm.
- Logic that isn't about the Mac goes into `core/` and uses neither the toolkit nor points on the screen
  ([Keeping the core portable](#keeping-the-core-portable)).
- Every new saved field has a default, and `store_tests.blood` gets a file from before
  ([Additions to the saved file](#additions-to-the-saved-file)).
- Every text in English and German, every colour light and dark, nothing longer than 200 ms.
- Tests where to-dos could be lost or damaged (the model, trash, undo, repeats, import, the URL scheme, scripting), for
  security (anything that takes input from other apps) and for speed (lists with rows of several heights). Routine
  interface work needs none.
- A visible change of design is its own chunk (13, 24, 25) or its own pull request inside one, with pictures from
  `blood run --release zonu.shot.main -- DIR`.

### The chunks

Sizes: **S** up to about 300 changed lines, **M** up to about 1,000, **L** up to about 2,500, **XL** more, to be split
into a series. "Rows" is the number of rows in the tables above that name the chunk as the one that delivers them. The
foundations have few rows of their own: they are what the others stand on.

#### Foundations, merged one after another

| # | Chunk | What it delivers | Main files | Depends on | Size | Rows |
| --- | --- | --- | --- | --- | --- | --- |
| 01 | **Ground** | The shared lines that every later branch would fight over, written once: C symbols and empty native files in `package.blood`, the two lists of services in `main.blood`, keys per channel in `Info.plist` and `bundle.sh`, lists whose length is part of their type. One table of keys read by the window, the menu and the settings; the key set of Things for what Zonu already does; a second set with today's keys; changeable keys. A block in `core/words.blood` for each chunk. A test that keeps the toolkit out of new files in `core/` | `package.blood:7-8`, `main.blood:58,87`, `mac/Info.plist`, `mac/bundle.sh:109-139`, `mac/bundle_test.sh`, new `core/keys.blood`, `view/window.blood:39-71`, `core/menu.blood:42-97`, `view/settings.blood:197-205`, `core/settings.blood:11-15`, `core/words.blood`, `tools/shot.blood` | Decision 2. Keep the sync entries added in #66 | M | 21 |
| 02 | **Model** | Every new saved field in one branch, so that the file changes once: start date, evening, someday, canceled (also for a subtask), changed-at, tags, headings, the fields of a project (with its reminder) and an area, to-dos in no project that have left the Inbox, trash, the extended repeat rule, repeat templates that stand apart from their copies, new settings. Fields that this Zonu doesn't know are kept and written back (decision 9). Repair, backup checks, duplicate and undo know them. Tests with a 0.3.0 file, and for what 0.3.0 does with a new one | `core/model.blood`, `core/mend.blood`, new `core/keep.blood`, `store.blood`, `backups.blood:116-123`, `store_tests.blood`, `core/many.blood` (`Before`, `Removed`), `core/share.blood:138`, `docs/data-format.md` | Decisions 1, 4, 6, 9 | M | 1 |
| 03 | **Places** | One function that says which to-do belongs to which list, in place of the five copies of that rule. The new places as stubs: Upcoming, Anytime, Someday, Logbook, Trash, an area's page, and the lists reached by name (Tomorrow, Deadlines, Repeating, All Projects, Logged Projects). Keys ⌘1 to ⌘6 | new `core/places.blood`, `core/app.blood:6-13,388-530`, `core/pick.blood:53`, `core/share.blood:48,663`, `core/counts.blood`, `core/settings.blood:15-46`, `view/symbols.blood`, `view/sidebar.blood`, `core/menu.blood:73-78` | 02 | M | 3 |
| 04 | **Rows** | A list made of rows of several kinds and heights: to-do, heading, project, date, calendar event, "show more". A slot above the rows for a page header. Dragging, keyboard scrolling and VoiceOver work with it. Row height leaves `core/` | `view/rows.blood`, `view/page.blood:245-400`, `core/pick.blood:321-363`, `core/app.blood:381`, `view/access.blood` | 02. May run beside 03: 03 owns `core/app.blood`, 04 owns `view/rows.blood`, `view/page.blood` and the landing code in `core/pick.blood` | L | 1 |
| 05 | **Undo** | Undo and redo without a time limit, for every action: also a single completion, a date, a move, subtasks, lists | `core/many.blood`, `core/app.blood:68,541,797`, `core/pick.blood:283-298`, `core/steps.blood`, `core/arrange.blood`, `core/menu.blood` | 02. After 03, because both change `core/app.blood` | M | 1 |

#### Features, in parallel worktrees

| # | Chunk | What it delivers | Main files | Depends on | Size | Rows |
| --- | --- | --- | --- | --- | --- | --- |
| 06 | **When and Deadline** | Start date and deadline apart, everywhere. Today's rule, This Evening, to-dos that roll over without turning red, the mark for "new today". One When popover with typed dates, for rows, picks and the opened to-do; a Deadline popover; every date key; days left; a reminder that belongs to the start date | new `core/when.blood`, `view/when.blood`, `core/draft.blood`, `core/quick.blood`, `core/dates.blood`, `core/clock.blood`, `view/page.blood:411-441`, `main.blood:354` | 02, 03 | L | 51 |
| 07 | **Upcoming, Anytime, Someday** | The three lists with their grouping: days, then months; by area and project; later items folded away. Order by hand in Today and This Evening. The lists reached by name | new `core/upcoming.blood`, `core/anytime.blood`, `core/places.blood`, `view/page.blood` (sections) | 03, 04, 06 | L | 20 |
| 08 | **Logbook, Trash, canceled** | When completed to-dos leave their list (at once, daily, by hand) and the command that logs them. Canceled as a state of its own. Deleting goes to a Trash that can put things back and be emptied | new `core/logbook.blood`, new `core/trash.blood`, `core/many.blood:94-103`, `core/pick.blood:218`, `core/pop.blood:96-120` (the menu of a to-do), `view/look.blood` (tick box), `view/settings.blood` | 02, 03, 05. In `core/pop.blood` before 09 | M | 21 |
| 09 | **Areas and Projects** | Areas that hold projects and to-dos, with a page of their own. A project page with a header: title, note, tags, When, Deadline, progress, menu. Progress in the sidebar. Completing and canceling a project and what happens to its open to-dos. A Move popover with search. Duplicate. Convert a to-do to a project. Show in Project | `core/arrange.blood`, `view/sidebar.blood`, new `core/project.blood`, new `view/header.blood`, new `view/move.blood`, `core/counts.blood`, `view/symbols.blood`, `core/pop.blood` (the menus of lists and areas, then its lines in the menu of a to-do), `core/share.blood:138` | 02, 03, 04. Its pull request for `core/pop.blood` waits until 08 is merged | XL | 47 |
| 10 | **Headings** | Headings in a project: make, rename, drag with their to-dos, put away when done, turn into a project, move to another project; in copied and pasted text | new `core/headings.blood`, `view/page.blood`, `core/pick.blood:321-363`, `core/share.blood:282` | 04, 09 | M | 19 |
| 11 | **Tags** | Tags as data: a window to manage them, nesting, tags of a project or area counting for its to-dos, a popover to give them, a filter bar under the title with several tags and "no tag", a key per tag, tags in search. `#word` in a title gives a tag | `core/tags.blood`, new `view/tagbar.blood`, new `view/tags.blood`, `core/search.blood:97-114`, `view/hints.blood` | 02, 04 (the header slot) | L | 28 |
| 12 | **Repeats** | Every rule: fixed days of the week, the nth weekday, the last day, every n; after completion; reminders and deadlines that repeat along; end by date or count; pause; one exception or a changed rule; the next copy early; repeating projects; what is still to come, shown in Upcoming | new `core/repeat.blood`, `core/dates.blood:30-44`, `core/model.blood:224-279`, `core/quick.blood` (repeat words), new `view/repeat.blood`, `core/pick_tests.blood:426-746` | 02, 06 | L | 24 |
| 13 | **To-do in place** (visible design) | The to-do opens inside the list. A new to-do appears where the pick is. The add button can be dragged to a place in the list or onto the sidebar. Several pasted lines become subtasks. Find and replace in the opened to-do | new `view/card.blood`, `view/detail.blood` (cut into parts the card uses), `view/rows.blood`, `view/page.blood`, `core/steps.blood:24-31`, `core/model.blood:210`, `view/tools.blood` | 04. Decision 3 | L | 19 |
| 14 | **Markdown notes** | Markdown shown while typing, its shortcuts, lists that continue, links to the web, to mail and to items in Zonu | new `core/markdown.blood`, `core/note.blood`, `view/note.blood`, `view/note_access.blood`, `pen.blood` | 01 | L | 40 |
| 15 | **Quick Add, complete** | The panel takes a note, tags, subtasks, When, Deadline and a place, with the keys of the main window. A second shortcut adds a link to the frontmost item in the notes. Settings for both | `core/bar.blood`, `view/quick.blood`, `host.blood:27-37,117-134`, new `mac/front.m`, new `front.blood`, `core/build.blood:26-29` | 01. The fields after 06, 11 and 13, whose parts it shows. Filling in from other apps is `apple-later` | L | 15 |
| 16 | **Type to go and Quick Find** | Typing anywhere goes to a list, project, area, tag or to-do. Quick Find as a panel over the page, with lists and tags as results, recent places, and the search continued into the Logbook. A popover to go anywhere when the sidebar is hidden. Back, and into a project | new `core/travel.blood`, new `view/travel.blood`, `core/search.blood`, `view/window.blood:39-71`, `core/app.blood:575` | 03. Better after 09 and 11, whose things it finds | M | 32 |
| 17 | **Drag and drop, selection, moving** | Drops on every list of the sidebar, on areas, projects and days. Text, links, mail and files dragged in from other apps become to-dos. To-dos dragged out as text. Copy, paste and move of whole to-dos. Every selection and reorder key. Swipes on a row with the trackpad | `core/pick.blood`, `main.blood:5-38`, `drops.blood`, `mac/drop.m:65`, new `mac/drag.m`, `view/page.blood:365-401`, `view/sidebar.blood:328-420` | 09, 10, 13. In `core/pick.blood` after 10. In `view/page.blood` and `view/sidebar.blood` before the final pass of 24 | L | 26 |
| 18 | **URL scheme and links** | Zonu's own scheme with every command (add, add a project, update, show, search, version, JSON), a token for changes, answers to the caller, a link to any item, a switch in the settings. One layer of commands in `core/` that scripting and later interfaces share | `mac/link.m`, new `link.blood`, new `core/link.blood`, new `core/command.blood`, `mac/Info.plist`, `core/note.blood:70-90` | 01. Parameters for new things follow 06, 09, 10, 11 | L | 100 |
| 19 | **AppleScript** | A scripting dictionary: to-dos, projects, areas, tags, lists; make, change, move, schedule, complete, show, and the smaller commands | `mac/script.m`, new `mac/Zonu.sdef`, new `script.blood`, `core/command.blood`, `mac/bundle.sh` | 18 (the command layer). Before 29, which changes the same two shared files | L | 30 |
| 20 | **Services and sharing** | The picked to-dos offered to the Services menu as text. The Mac's share menu for to-dos and lists. And, as a stand-in until a share extension is possible, a Services entry in other apps that makes a to-do from the selected text | `mac/services.m`, `mac/share.m`, `handout.blood`, `core/share.blood:72-95` | 01 | S | 4 |
| 21 | **Reminders and notifications** | Reminders handed to macOS in advance, so that they come when Zonu isn't running. Complete and snooze in the notification; a click opens the to-do. What the Dock badge counts. New To-Do in the Dock menu | `mac/remind.m`, new `remind.blood`, `main.blood:205,354-360,409-415`, `core/clock.blood`, `core/model.blood:415`, `view/settings.blood:140` | 01. The tie to the start date after 06 | M | 7 |
| 22 | **Calendar events and import from Reminders** | Events of chosen calendars in Today and Upcoming. A list of Apple Reminders shown in the Inbox, to take over | `mac/events.m`, new `events.blood`, new `core/events.blood`, new `view/events.blood`, `view/settings.blood`, `mac/Info.plist` | 04, 07. `apple-later`. It doesn't change `view/page.blood`: it draws the calendar-event row that 04 leaves | M | 18 |
| 23 | **Import, export, print, settings** | Import from files and from other apps' exports. Export of everything. Print options. Every setting that no other chunk owns; light, dark or as the Mac; text size | new `core/import.blood`, new `core/export.blood`, `finder.blood`, `core/share.blood:580`, `mac/print.m`, `view/settings.blood`, `core/settings.blood` | 02 | M | 11 |
| 24 | **Look** (visible design) | The page as a calm document: title, type and distance scales, rows, sidebar, symbols, empty pages, the first project, the accent, how the wallpaper shows | `view/look.blood`, `view/page.blood`, `view/sidebar.blood`, `view/symbols.blood`, `art/`, `tools/shot.blood` | Decision 8. Two passes: the scales early, beside 04, in `view/look.blood` alone; the final pass after 09, 10, 13 and 17, when nobody else is in `view/page.blood` or `view/sidebar.blood` | L | 2 |
| 25 | **Motion** (visible design) | Completing, opening and closing in place, lifting and landing a drag, inserting, Quick Add appearing | `view/look.blood:57-64`, `view/page.blood:336-346`, `view/card.blood`, `view/quick.blood`, `core/pick.blood:235` | 13, 17, and the final pass of 24 | M | 1 |
| 26 | **Narrow window and window memory** | The sidebar hidden into a narrow window showing one list, its edge dragged to any width; the toolbar at the foot with what Things has in it, shown or hidden; the window's place and size remembered; full screen and split view below today's smallest width of 900 points | `view/window.blood:6-20`, `host.blood:93-125`, `core/model.blood:103`, `mac/title.m`, `view/tools.blood` | 13 | M | 9 |
| 27 | **Several windows** | A new window; a list or project in its own window; drags between windows | `host.blood:25`, `main.blood` (it names the one window about 30 times), `core/app.blood:88-220` (split into what belongs to the book and what to a window), `access.blood`, `pen.blood`, `drops.blood`, `turn.blood`, `mac/title.m`, `mac/menu.m` | Everything else in `view/`. Alone, never beside other interface work. A second window makes the toolkit poll every 16 ms today (`main.blood:196`): solve that first | XL | 13 |
| 28 | **Languages** | More languages for the interface and for typed dates | `core/lang.blood`, `core/words.blood`, `core/quick.blood`, `core/share.blood`, `view/fits_tests.blood` | The shape of the word table changes in 01; the words come last, when the texts are stable | L | 2 |
| 29 | **Assistant access** | A command-line tool and a local server for the Model Context Protocol, so that assistants on the same Mac can read and change to-dos when the person switches it on | new `zonu.cli` entry, `core/command.blood`, `mac/bundle.sh` | 18, and after 19 is merged | M | 2 |

### Order

```text
decisions 1–10: taken
      │
     01 Ground ─── 14 Markdown ‖ 20 Services ‖ 21 Notifications ‖ 18 URL scheme ── 19 AppleScript ── 29 Assistant access
      │
     02 Model ── 23 Import, export, settings
      │
  03 Places ‖ 04 Rows ‖ 24 Look (scales)
      │
     05 Undo
      │
  06 When ‖ 09 Areas and Projects ‖ 11 Tags ‖ 13 To-do in place ‖ 08 Logbook, Trash
      │
  07 Upcoming ‖ 12 Repeats ‖ 10 Headings ‖ 16 Type to go ‖ 15 Quick Add
      │
  17 Drag and drop ‖ 22 Calendar ‖ 26 Narrow window ‖ 28 Languages
      │
     24 Look (final pass)
      │
     25 Motion
      │
     27 Several windows
```

**Where the work stands on 31 December 2026:** 01, 02, 14, 18, and 20 with 21 in one branch, are in progress.

1. **First, one at a time:** 01, 02, then 03 beside 04, then 05. Until 02 is merged nobody else adds a saved field.
2. **From the day 01 is merged**, without waiting for the model: 14, 18, 20, 21, the scales of 24. Coordinate changes to
   `core/note.blood` (14 and 18) and `core/share.blood` (02 and 20).
3. **After the foundations, up to five at once:** 06, 08, 09, 11, 13. In `core/pop.blood` 08 goes before 09, and in
   `view/page.blood` 06 before 13.
4. **Then:** 07 and 12 (both need 06), 10 (needs 09), 15 and 16, 19 (needs 18) and after it 29, 23. In
   `view/page.blood` 07 goes before 10.
5. **Then:** 17, 22, 26, the remaining parameters of 18 and 19 for headings, tags and dates, 28.
6. **After 17:** the final pass of 24, and after that 25.
7. **Last interface change, alone:** 27. The window commands in 19 (A-108e) follow it.

Covering every P0 row requires the foundations and work in 06 through 11, 13 and 15 through 17. That includes
the tag picker (K-80), Quick Add (Q-02 to Q-03), Quick Find (Q-07 to Q-10) and acting on a selection (Q-15).

### Shared files, and how to stay out of each other's way

| File | Why it is crowded | Rule |
| --- | --- | --- |
| `core/app.blood` | `Msg` has 118 cases, `App.handle` is one match with 168 arms, and `Place` is matched in a dozen places, three of them with a catch-all that the compiler can't check (`sections`, `on_page`, `heading`) | One nested case and one arm per chunk. Only 03 changes `Place`. Replace the three catch-alls in 03, so that a forgotten place fails to compile |
| `core/model.blood` | Every saved type on 400 lines | Only 02 adds fields. A later chunk that needs one adds it in a pull request of its own, first |
| `core/words.blood` | Every text, English and German on one line | 01 gives each chunk a block. Append inside your block |
| `core/menu.blood`, `core/pop.blood` | Some commands appear in both. The menu bar has room for 62 numbered commands (one bit each in a `u64`, with 63 reserved for the Dock); the commands of Things come close to the limit | 01 moves the keys out. Widen the state to two words in 01, before the limit is hit. In `core/pop.blood` each menu is one function: 08 writes the menu of a to-do first, 09 follows with the menus of lists and areas and with its own lines for a to-do |
| `core/pick.blood` | Selection, acting on several, and the arithmetic of a drop | 04, then 10, then 17, never two at once |
| `view/page.blood`, `view/rows.blood` | Everything that is drawn in the list | One at a time, in this order: 04, 06, 13, 07, 10, 17, the final pass of 24, 25. Everyone else draws in a file of their own, into the header slot and the row kinds that 04 leaves: 09 in `view/header.blood`, 11 in `view/tagbar.blood`, 22 in `view/events.blood` |
| `view/sidebar.blood` | The places, areas with their progress, what can be dropped where, the look | 03, then 09, then 17, then the final pass of 24, as their dependencies already order them |
| `core/command.blood`, and `mac/bundle.sh` once 01 is merged | The commands that links, scripting and assistants share, and the script that puts files into the bundle | 18 owns `core/command.blood`. After it 19, then 29, then the later parameters of 18 and 19, never two at once. In `mac/bundle.sh` 19 adds the scripting dictionary, and 29 the command-line tool after it |
| `view/look.blood` | All colours and sizes | 24 owns it. Others add a named value at the end, never change one |
| `tools/shot.blood`, `view/fits_tests.blood` | 78 states drawn one after another, each built on the one before | Add states at the end only |
| `package.blood:7-8`, `main.blood:58,87`, `mac/Info.plist`, `mac/bundle.sh` | Two long lines and two lists that every native file must be added to | 01 reserves them, keeping the sync entries in `package.blood` |
| `CHANGELOG.md` | "Unreleased" is one spot | One line per chunk, written when it merges |
| Lists with their length in the type (`SMART: [Place; 5]`, `TABS: [Tab; 6]`, the 20 shown shortcuts, `COMMANDS: [Command; 8]`, the 78 scenes) | Two branches that add an entry always conflict | 01 turns them into lists that grow |

**Changes since the comparison.** The sync engine (#66 including #67) landed on `main` at `ba42dc9`, switched off
(`sync/flag.blood`). Chunk 02 needs to check the field mappings in `sync/observe.blood` and `sync/project.blood`.

**Other branches.** #60 touches `mac/icon.m`. The iPhone draft (#2) touches `core/app.blood`, `view/detail.blood`, `view/note.blood`,
`view/page.blood` and `view/window.blood`, is behind `main`, and should be rebased by whoever takes it up again, not waited
for.

### Additions to the saved file

What version 0.3.0 does with a newer `zonu.json` decides how new things are saved (`store.blood:154-181`,
`core/mend.blood`, `backups.blood:116-123`):

| In the file | Version 0.3.0 |
| --- | --- |
| A field it doesn't know, anywhere | Opens. The field is gone the next time it saves |
| A value it doesn't know in a field with fixed choices (a new kind of repeat, say) | Can't read the file and puts all of it aside as damaged |
| A to-do in a list it doesn't know | Moves the to-do to the Inbox |
| `version` other than 1 | Opens, but makes no more backups |

So the rules for chunk 02 are:

1. **Add fields, with defaults. Never change or remove one. `version` stays 1.**
2. **No new value in an existing set of choices** (`Every`, `Shown`). A new choice is a number, or a new field beside the
   old one.
3. **A project stays an entry in `lists`, an area an entry in `folders`,** each with new fields. Every to-do keeps a
   `list` that 0.3.0 knows. To-dos that belong to an area directly live in a list of that area which the sidebar hides;
   0.3.0 shows it as an ordinary list in the folder. Open to-dos in no project and no area that have left the Inbox live
   in one such list outside every folder.
4. **New fields of a to-do are left out of the file while empty.** A to-do that uses none of them is then written exactly
   as before, which keeps the fingerprint (`made`) of repeating to-dos valid (`core/model.blood:247`).
5. **Canceled is `done_at` plus a mark,** so that 0.3.0 shows a canceled to-do as completed and not as open. A canceled
   subtask is `done` plus a mark, for the same reason.
6. **Trash is a list of its own at the top level,** not a mark on a to-do, so that 0.3.0 doesn't show deleted to-dos as
   live ones.
7. **`Prefs` can't hold lists** (it is copied by value). Changed keys, chosen calendars and the order of Today live
   beside it.
8. **From chunk 02 on, Zonu keeps what it doesn't know** (decision 9). A field that a later version added stays with
   what it is on and is written back unchanged. 0.3.0 and older still drop it.

Proposed fields. `due` keeps its name and its meaning. Chunk 02 is in progress and settles the other names and their
shapes: once it is merged, [data-format.md](../data-format.md) is what holds, and this table is the list of what it had
to cover.

| Where | Field | Holds | Default | For chunk |
| --- | --- | --- | --- | --- |
| to-do | `when` | the start day, in days since 1970 like `due` | none | 06 |
| to-do | `evening` | this evening instead of today | none | 06 |
| to-do | `someday` | parked | none | 07 |
| to-do | `canceled` | canceled; `done_at` says when | none | 08 |
| to-do | `changed` | minute of the last change | none | 23, 19 |
| to-do | `tags` | ids of tags | empty | 11 |
| to-do | `heading` | id of its heading | none | 10 |
| to-do | `rule` | the repeat rule beyond `repeat`: days of the week as bits, nth weekday, after completion, end, pause, days of lead for a deadline. `repeat` keeps the nearest plain rule for 0.3.0 | none | 12 |
| subtask | `canceled` | a checklist item that was canceled; `done` is set as well, which is all 0.3.0 knows | none | 08, 18 |
| to-do | `fresh` | became due but wasn't looked at yet ("new today") | none | 06 |
| list (project) | `note`, `tags`, `when`, `evening`, `someday`, `due`, `created`, `changed`, `done_at`, `canceled`, `repeat`, `rule` | as for a to-do | empty or none | 09, 12 |
| list (project) | `remind`, `reminded` | a project's reminder, as in a to-do | none | 09, 21 |
| list | `loose` | this list holds the to-dos of its area and isn't shown in the sidebar | none | 09 |
| list | `loose`, with no folder | the one list for open to-dos in no project and no area that have left the Inbox: they show in Today, Upcoming, Anytime or Someday only. 0.3.0 shows it as an ordinary list | none | 03, 09 |
| folder (area) | `tags` | ids of tags | empty | 11 |
| top level | `tags` | `id`, `name`, `parent`, `key` | empty | 11 |
| top level | `headings` | `id`, `list`, `title`, `archived`; their order in a project is their order here | empty | 10 |
| top level | `templates` | repeating to-dos and projects as templates that stand apart from their copies: what to copy, its `repeat` and `rule`, and the day of the next copy. A copy is an ordinary to-do that names its template. Whether a copy still carries `repeat` for 0.3.0 is for chunk 02 to settle | empty | 12 |
| top level | `trash` | deleted to-dos and lists, each with the minute it was deleted | empty | 08 |
| top level | `today`, `tonight` | the order by hand of Today and This Evening, as ids | empty | 07 |
| top level | `keys` | changed shortcuts | empty | 01 |
| top level | `calendars` | the calendars to show | empty | 22 |
| `prefs` | `log` (0 at once, 1 daily, 2 by hand), `logged` (the minute up to which completed to-dos are logged), `group_today`, `badge`, `look` (0 as the Mac, 1 light, 2 dark), `text_size`, `week_start`, `links` (the URL scheme is on), `seen_day` | numbers and switches | today's behaviour | 08, 07, 21, 23, 18, 06 |

Each new list of things with an `id` also has to be known to `Book.mend`, `mend_ids`, `backups.checked`, `share.duplicate`
and undo. Forgetting one loses to-dos or stops backups, so 02 does all of them at once and tests each.

Sync, which is built separately and isn't part of this plan, gives every saved field a number that can never be reused
(`docs/sync.md`). Each field above needs one there before it can travel between devices. Decision 1 settles what `due`
means before either ships.

**What a person loses by going back to 0.3.0:** everything in the table above, at 0.3.0's next save, without a message.
The to-dos themselves stay. Backups made by the newer version still hold the new fields. Going back to any version from
chunk 02 on loses nothing (rule 8).

### Parked: waits for the Apple developer account

By default the bundle is signed ad hoc (`mac/bundle.sh:25,48`), without a team, entitlements, sandbox or notarisation.
The table groups planned work by expected signing and tooling needs. These assumptions have not been tested on a Mac.

| Planned with ad hoc signing | Permissions may need renewing after updates | Parked for signing or tooling |
| --- | --- | --- |
| Own URL scheme ([Apple](https://developer.apple.com/documentation/xcode/defining-a-custom-url-scheme-for-your-app)) | Calendar and Reminders through EventKit ([Apple](https://developer.apple.com/documentation/eventkit/accessing-the-event-store)) | Signing with a Developer ID and notarisation: the first start without a detour through System Settings |
| Being scripted with AppleScript ([Apple](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/ScriptableCocoaApplications/SApps_implement/SAppsImplement.html)) | Reading the link and title of the app in front through Apple Events ([Apple](https://developer.apple.com/documentation/bundleresources/information-property-list/nsappleeventsusagedescription)) | The updater, which is only built into Developer ID builds (`mac/bundle.sh:55-74`) |
| An entry in the Services menu ([Apple](https://developer.apple.com/documentation/bundleresources/information-property-list/nsservices)) | Reading selected text through Accessibility in apps that expose it, with user permission ([Apple](https://developer.apple.com/documentation/applicationservices/1459186-axisprocesstrustedwithoptions)) | Widgets: a sandboxed extension written in Swift, and a shared container that needs a team ([Apple](https://developer.apple.com/documentation/widgetkit/creating-a-widget-extension), [macOS 15 notes](https://developer.apple.com/documentation/macos-release-notes/macos-15-release-notes)) |
| The Mac's share menu, outward ([Apple](https://developer.apple.com/documentation/appkit/nssharingservicepicker)) | | Actions for the Shortcuts app, Siri, Focus filters: App Intents, which need Swift and the full Xcode ([Apple](https://developer.apple.com/documentation/appintents)). Zonu builds with the Command Line Tools alone today (`docs/building.md`) |
| Notifications scheduled ahead, with buttons ([Apple](https://developer.apple.com/documentation/usernotifications/scheduling-a-notification-locally-from-your-app)) | | A share extension, so that Zonu appears in other apps' share menus. The Services entry covers selected text and links until then |
| A global shortcut (in use) | | Handoff between platforms requires a shared developer team ID ([Apple](https://developer.apple.com/documentation/foundation/implementing-handoff-in-your-app)) |
| | | iCloud. The design of sync rules it out anyway (`docs/sync.md`) |

An ad hoc signature identifies a particular build. After the code changes, macOS may ask for permission again
([Apple, TN3127](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements)).
Check each permission across two builds in chunks 15 and 22.

**To try with a throwaway app before deciding** (an hour each, no account needed): whether Spotlight takes an index from
an ad hoc build, whether such a build can register itself to start at login, whether a widget runs on a second
Mac, and whether the permission for notifications survives a new build.

**To change when the account is there:** `releases/archive.sh:60-61` refuses every entitlement, so check the entitlements
needed for Apple Events and EventKit before shipping. Apple documents the calendar entitlement for
[sandboxed Mac apps](https://developer.apple.com/documentation/eventkit/accessing-the-event-store).
For 0.3.0, setting a signing identity also enables the updater and requires update keys (`mac/bundle.sh:55-74`).
A Developer ID build without the updater would need separate switches.

**Also parked:**

- **Sync** and what hangs on it: everything Things Cloud does, mail to an address that becomes a to-do (which also needs a
  server that can read the mail, and Zonu's sync is designed so that the server can't), the cloud side of assistant
  access. Rows with `sync` or `server` under Needs.
- **Other devices:** the rows for iPhone, iPad, Watch and Vision. Rows with `iOS`, `watch` or `vision` under Needs.

### Keeping the core portable

After parity on the Mac come Android, Linux, Windows and the web. Zonu is already built for that in one respect:
`core/` holds the to-dos, the dates, the parser and every action, and must not touch the disk, the clock, the speakers
or a window ([architecture.md](../architecture.md)). The chunks keep that line and move a few things back behind it.

**Rules for the chunks**

- A feature's rules live in `core/`: which list a to-do is in, how a repeat advances, how tags inherit, what a URL
  command means, how Markdown is read. `view/` draws and `mac/` talks to the system.
- New files in `core/` use nothing of the toolkit (`ui.`) and no points on the screen. A test added in 01 lists the
  files that do today and fails for a new one.
- What comes from outside arrives as plain data and one `extern service` per capability, named for what it does
  (notify, events, links, front app) and not for the Mac's interface. Another platform then writes the same service.
- The URL scheme, AppleScript, the command-line tool and whatever comes later call **one layer of commands**
  (`core/command.blood`, chunk 18): add, change, show, search, as data in and data out.
- Shortcuts are data in `core/keys.blood`; a platform maps them to its own modifier keys.

**Where today's code makes it hard**

| Place | What is in the way | Which chunk can ease it |
| --- | --- | --- |
| All files share the namespace `zonu`, and `blood map --deps` shows `core`, `view`, `tools` and the root in one cycle | The compiler doesn't stop `core/` from reaching into `view/` | 01, with the test above; a split into packages later |
| `core/app.blood`, `core/settings.blood`, `core/steps.blood`, `core/note.blood`, `core/sheet_focus.blood`, `core/pop.blood`, `core/bar.blood` use the toolkit (`ui.key` for the ids of views, 35 uses) | The state of the app knows the names of its views | 13 and 04 for the two largest; the rest as they are touched |
| Sizes in points in `core/`: `ROW_STEP` (`core/app.blood:381`), `STEP_H` (`core/steps.blood:5`), `LINE_H` (`core/arrange.blood:5`), `BAR_W` (`core/bar.blood:59`), and the landing of a drag worked out in points (`core/pick.blood:321`) | Another screen has other sizes | 04 moves the row height and the landing into `view/` |
| `core/menu.blood` and `core/pop.blood` describe the Mac's menu bar and its native context menus, with the limit of 62 items | Other platforms have other menus | 01 separates "which commands exist and when they apply" (core) from "how the Mac shows them" |
| `main.blood` is one function of about 500 lines with 152 branches that runs the loop and calls every service; `turn.blood` copies a part of the toolkit's runner | Nothing of it can be reused, and each new service makes it longer | Each chunk with a service gives it a file with a `turn` function, as `drops.blood` has |
| Times are minutes of the local clock without a zone (`core/model.blood:65-87`) | A to-do read on a device in another zone shifts | Leave as it is; sync has its own answer. Say so in `docs/data-format.md` |
| Files on a to-do are remembered by their path on this Mac (`core/files.blood`) | A path means nothing on another device | Out of scope here; to be solved with sync |
| `Lang.say(en, de)` takes exactly two texts (`core/lang.blood`) | A third language changes every line of `core/words.blood` | 01 changes the shape, 28 adds languages |
| The toolkit (`ui`, `ui.app`, `ui.desktop`) is read at the pinned version through its Mac shell | Whether it draws on other systems decides how much of `view/` travels | To find out before the first port. `core/` travels either way |

## Sources and method

**Things 3.** The feature list was collected in December 2026 from Cultured Code's pages: the
[support site](https://culturedcode.com/things/support/) and its articles, the
[features page](https://culturedcode.com/things/features/), the
[keyboard shortcuts for the Mac](https://culturedcode.com/things/support/articles/2785159/) and
[for iPhone and iPad](https://culturedcode.com/things/support/articles/2939808/), the
[URL scheme](https://culturedcode.com/things/support/articles/2803573/), the
[AppleScript guide](https://culturedcode.com/things/support/articles/2803572/), the
[release notes](https://culturedcode.com/things/support/articles/1100684/) and the
[blog](https://culturedcode.com/things/blog/); and from reviews, among them
[MacStories](https://www.macstories.net/reviews/things-3-beauty-and-delight-in-a-task-manager/),
[The Sweet Setup](https://thesweetsetup.com/apps/best-personal-gtd-app-suite/) and
[PCMag](https://au.pcmag.com/productivity/95231/things-3). The original survey yielded 835 rows. Each table records which were merged or dropped.
Review added Q-01d and M-58. A sample of the citations was fetched again and compared
with the rows, among them the whole list of Mac shortcuts. Nothing was taken from the app itself.

**Zonu.** Each row was checked against the code at the commit named at the top, by reading. The comparison records what the
code supports. It does not report an interactive test of either app.

**Apple.** What needs signing comes from Apple's developer documentation, linked where it is used. Nothing of it was
tried on a Mac.
