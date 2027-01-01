# Parity with Wunderlist 3 on the Mac

This is a design record. It says which parts of Wunderlist 3's design, as it was in March 2015 (version 3.2), Zonu follows, where it
differs on purpose, and what is still missing. The sizes, colours and times in it are our own measurements, taken from pictures,
videos and pages that anybody could see; the sources are at the end. Zonu has none of Wunderlist's code, pictures, sounds, texts, name
or logo: every wallpaper, symbol and sound was made for Zonu. Zonu isn't affiliated with Microsoft or Wunderlist, whose names belong to
their owners.

**What counts as parity is Wunderlist's own design**: the sidebar, the to-dos and their ribbon, the add bar, the pictures,
the detail, the note, the floating toolbar, Quick Add. What belongs to the system follows the macOS Zonu runs on, not the
one of 2015: window buttons, title bar, menus, the search field, sheets, popovers, the settings, switches, buttons and the
accent colour.

| Part of the system | How Zonu gets it |
| --- | --- |
| Window buttons, menus, print dialog, file dialog | macOS draws them |
| Height of the title bar, room for the buttons, colour of the window, accent colour, light and dark | asked of macOS while Zonu runs |
| Search field, sheets, popovers, switches, segmented controls, steppers, buttons, the look of the settings | drawn by Zonu after those of macOS 27, so they look the same on an older one |

## The window

Measured in the five App Store pictures of the Mac app from March 2015, good to about 1 point. Lines marked *web* were seen
only in the web client of 2015, whose sizes match the Mac wherever both are known.

| Part | Then |
| --- | --- |
| Title bar *(system, for reference)* | One 40 pt bar across the whole window. Window buttons, then the user's picture and name with a menu; on the right a search field of 200 × 20 pt, corners 3 pt, magnifier and "Search…" centred. `#e0e0dc` to `#c7c6c3`, or the desktop shining through |
| Sidebar | 234 pt wide, `#f0f0f0`. Rows of 34 pt; symbol at 9 pt, 13 pt text at 36 pt. Footer 38 pt with a thin grey plus in the middle |
| Chosen row | Solid `#5caee6` from edge to edge, white regular text. Count, a thin light line, then a cell of 33 pt with a pencil. Inbox and smart lists have no pencil |
| Symbols | Outlines. Inbox a tray `#2b8dec`, Starred a star `#ef5a54`, Today a calendar page with today's number `#67ae2b`, Week a calendar with bars `#887ead`, All an infinity sign `#b89476`, Completed a plain tick `#b3b3b3`, lists `#b9b9b9`, counts `#b0b0b0`. Late count bold `#d62822` on a pill of 10 % red |
| Folders | Blue folder, name, chevron at the right end: left when closed, down when open. An open folder and its lists sit on a slightly darker band `#eaeaea`, hairlines between folders, lists indented 14 pt, 7 pt of room under the last one. Folders and loose lists share one order (*web*) |
| Add bar | Directly on the picture, no page title. 36 pt high, 14 pt from every edge, black at 30 %, radius 3. No plus. "Add an item in “Inbox”…", then calendar and star, always there |
| To-dos | One every 38 pt: 36 pt high, 2 pt apart, radius 3. Box 16 pt, 10 pt in. 13 pt title at 34 pt. Bubble and paperclip in grey, date in blue, repeat arrow in blue after the date, star outline. Picked or open: the whole card `#e0f2fd` |
| Ribbon | 20 × 33 pt, 6 pt from the edge, hanging from the top of the card, `#e22c24`, small white star, shallow notch |
| Group headers | Dark pill in CAPITALS, letterspaced 11 pt, 22 pt high, 15 pt above and 6 pt below. Week: "TODAY, 20 JULY"; its rows show their list's name in blue instead of the date (*web*) |
| Hashtags | `#words` in a title are blue; clicking one lists every to-do that has it. In Zonu a word typed today becomes a tag under the title |
| Completed | The same pill, at the left, 16 pt under the list: "7 COMPLETED ITEMS". Finished rows at 60 %, struck through, with a small second line "a few seconds ago" (*web*) |
| Toolbar | A box of 220 × 44 pt in the middle of the list area, 20 pt from the bottom, `#fdfdfd`: symbol over a 10 pt label. Buttons that don't apply stay, faded. The list ends 72 pt above the bottom so nothing hides behind it. Menus grow upward out of the box |
| Detail | A card of its own: 340 pt wide, radius 4, with 14 pt of picture above, right and below; add bar and rows get narrower beside it. Header 59 pt with box, 16 pt bold title over up to two lines, star. Ground `#eaf0f3` |
| In the detail | White cards 9 pt in. One holds "Due Sat 7 March" (blue, with a cross) and "Remind me" (grey, alarm clock), 38 pt each; the next "Add a subtask" with the plus in a cell of its own; then the note, always `#fbf9e4`, ruled every 24 pt, at least 95 pt high, "Add a note…"; then files, pictures as previews of 321 × 140 pt with name and age in white |
| Comments | "COMMENTS" in small grey capitals between hairlines. Pinned at the bottom: a field of 32 pt with a paperclip inside, "Add a comment…", and a Send button. Footer: a boxed ">", "Created on 1 Oct 2014" in the middle, a bin |
| Calendar *(its frame and controls: system)* | A popover of 198 × 281 pt, `#f5f5f5`, with an arrow to its symbol. A switch "Due Date / Reminder" (`#39aef9`), "Mar 2015" with ◀ ● ▶ where ● goes back to today, weeks from Monday, days of other months grey, the chosen day `#1288f0`. A repeat menu, then Cancel and a blue Done. The calendar symbol then shows the chosen number |

## What it did

| Feature | Then | Zonu |
| --- | --- | --- |
| One click picks a to-do, a double click opens it; an open panel follows the pick; a click on the picture closes it | yes | yes, but it opens in its list and not in a panel |
| Picking several with ⌘ and ⇧, ⌘A, then acting on all of them | yes | yes |
| Calendar in the add bar: due date, reminder, repeat | yes | yes |
| Hashtags, suggested while typing | yes | yes |
| Floating toolbar with Sort and More; More also duplicates a list | yes | yes. New To-Do, When, Move and Quick Search come first; Scene and Print are in More |
| Folder made by dropping one list on another; lists and folders dragged into order | yes | yes |
| Each smart list Auto, Visible or Hidden | yes | Someday and Trash have no switch. Starred stays hidden while empty. |
| Settings with the pages General, Shortcuts, Smart Lists, Notifications, Dock Icon and About (Wunderlist had Account in place of About and no Dock Icon page) | yes | yes |
| Edit List as a sheet | yes | no: names are edited where they stand, the rest is in the header and the menus |
| Files on a to-do, dropped anywhere on the detail | yes | yes, on the open to-do |
| Yellow note; selecting text in it; a small arrow opens it large | yes | yes |
| Quick Add from any app with ⌃⌥W: plus and magnifier switch between adding and searching, understood dates turn blue while typing, a list picker | yes | yes, ⌃Space by default and ⌃⌥W in Classic. Zonu adds a note, a checklist, When with a reminder, a calendar, tags and a link to what is in front |
| `/today`, `/tomorrow`, `/overdue`, `/completed`, `/starred` in search | yes | yes |
| "Monday at 5pm" also sets a reminder | yes | yes |
| Copy, paste, print and mail a list or search results | yes | yes |
| Menus File, Edit, Window, Help (Zonu adds View and To-Do); number on the Dock icon | yes | yes, and Settings say what it counts |
| Reminders while the app is closed, with buttons in the notification; Services and share menus; Dock menu | partly | yes |
| Changeable shortcuts | yes | yes, in Settings → Shortcuts |
| Mini window and keeping date words in the title | yes | not yet |
| Sharing, assigning, publishing, chat between people, sync | yes | no: needs accounts and a server |

Shortcuts then: ⌘N to-do, ⌘L list, ⌘F search, ⌘D complete, ⌘⌫ delete, ⌘A pick all, ⌘E mail, ⌃⌥W Quick Add,
⌘1 normal view, ⌘2 without the sidebar, ⌘3 mini.

On purpose different: nothing moves longer than 200 ms (the web client took 300 to 400), and dark mode, which didn't exist.
Since the work towards [Things 3](parity/things3.md), the greys are warm, cards have corners of 8 pt, and what was blue is purple: the
chosen row, dates, tags and links. The scales of type, distances, heights and corners are at the top of `view/look.blood`. Box,
heading and the name of the page start 16 pt from the edge of the page, and a to-do comes every 36 pt. The outline of an empty star
shows only on the row under the pointer or the keyboard, and always with VoiceOver. Days are headings like any other, and the line
of an empty page (`view/empty.blood`) stands on the page.
Quick Add also says which list a to-do it found is in.

The window measurements above use Wunderlist’s original names. Zonu has Upcoming in place of Week, Anytime in place of All
and Logbook in place of Completed. Upcoming includes future starts and deadlines beyond the next week. The default shortcuts
⌘1 through ⌘6 open Inbox, Today, Upcoming, Anytime, Someday and Logbook in that order.

Zonu has two dates where Wunderlist had one. When (⌘S, `view/date_picker.blood`) says when to begin and stands below the title,
with a sun, a moon, a calendar or a leaf. The deadline (⇧⌘D) has a flag and the days left, red from the day itself on. So the
add bar has a calendar for the start and a flag for the deadline and the repeat. Both pickers read typed dates.

What is planned for later stands apart. Upcoming has the next seven days, then weeks up to the one four weeks from now, then
months (`core/upcoming.blood`). In a list or area it is behind “Show later items”, and in Someday what belongs to active
projects is behind a line of its own (`core/anytime.blood`, `view/folds.blood`). Only the page folds: counts, scripts and
search see everything. Today by project is a setting; as one list it has an order of its own (`core/today.blood`).

An open to-do has no panel either. It opens as a card in its list (`view/card.blood`), its neighbours stay around it, and the page
scrolls no further than it has to. Return or a double-click opens it with the caret in the title; Escape, ⌘Return, a click beside it or
the arrow keys close it and keep what was written. What it doesn't have yet waits as a small button at its foot. In the Trash a
sheet shows it to be read (`view/trash.blood`).

A new to-do starts as such a card, too: ⌘N where the add bar would put it, Space under the picked rows, and the Add button of the
toolbar wherever it is dragged, in the list or onto the sidebar (`view/adding.blood`). Nothing is saved before there is something in
it. In Classic ⌘N goes to the add bar, as in Wunderlist, and Space opens the row. ⇧⌘F finds in the note and the subtasks of the open
to-do, ⌥⇧⌘F replaces there (`view/find_bar.blood`).

The window goes down to 360 × 420 points (`core/window_state.blood`). Below 560 the sidebar steps aside by itself and comes back
above that; asking for it widens the window. Its edge can be dragged, two fingers sideways hide and show it, and the toolbar
(`core/toolbar.blood`) keeps only the buttons that fit. Zonu opens as it was left, on the page it showed last. A swipe that
begins over a to-do is about that one (`core/row_swipe.blood`): right opens When, left selects it or lets go of it.

Search differs from Wunderlist's on purpose. The box in the title bar opens Quick Search over the page (`core/travel.blood`,
`view/travel.blood`), as typing anywhere does, and the page changes only when something is chosen. All results, also from
notes, comments and files, are behind Continue Search. The `/` commands work in both.

Small things still missing: complete, star and delete for picked to-dos in the More menu (the keys and the right-click menu
have them), "every weekday" as a repeat, and keeping a heading from standing alone at the foot of a printed page.

Completed and canceled are two states. The Logbook shows Today and then months, each finished project as one row. Finished
items go there at once, daily or by hand, and wait in their lists until then. Deleted to-dos and projects stay in the Trash
until it is emptied, which can't be undone and also ends undo for everything before. Put Back, Log Completed, and finishing, canceling
or reopening a project can be undone like everything else ([this part](parity/specs/08-logbook-trash.md)).

Folders are areas and lists are projects, in what Zonu says and does; in the saved file they keep their old names. An area's own
to-dos are in a hidden list of that area (`core/loose.blood`). Every page begins with its name (`view/header.blood`), and the tags to
filter by stand under it. A project also has its area, ring, start, deadline, tags and note there. Its ring shows what part of it is
done, without what was canceled. In the sidebar the ring stands in place of Wunderlist's count, a deadline is red from its day on, and
finished projects are gone. What is asked before a project is finished, an area is deleted or dates are lost in the Inbox hangs on
`App.question` alone, and `view/move.blood` draws it whoever asks. A question and its answer are one step to undo
([specs](parity/specs/09-areas-projects.md)).

To-dos, projects and what is in the Trash can be dropped on every place in the sidebar that has a meaning for them. Text,
links, messages and files from other apps become new to-dos where they are let go, or in the Inbox when dropped on the Dock
icon. On an open to-do, words and links go at the end of the note or checklist, and files attach as on a closed row.
To-dos and a single project from the sidebar can be dragged into another app as text. Copied to-dos keep everything
when they are pasted, and Move Here moves them instead. Of
[this part](parity/specs/17-drag-and-drop.md), still missing are: opening a list by waiting over it during a drag, drops on a
day in Upcoming and between Today and This Evening, picking several lines in the sidebar, dropping to-dos on a tag and tags
on a to-do, and dragging headings out as text.

Today, Tomorrow and the seven days of Upcoming show up to 10,000 events across the eight days Zonu reads. The markers use calendar colours adjusted for
contrast. EventKit loads on demand. The book keeps calendar and Reminders list identifiers. Each Mac also keeps its own calendar
selection, so a synced identifier alone never turns on a calendar. Event contents stay in memory. A day with more than six events
shows five, first those that aren’t over yet, and a row for the rest.

In the Inbox, importing a reminder copies it, and the original stays in Reminders. Things deletes it. Zonu can, too, but
`DELETES` in `core/events.blood` keeps that off until it has been tried by hand on a real Mac. The to-do is then saved before
the original goes, and the first import warns of what EventKit can hide, such as pictures, subtasks, tags and flags. Repeats,
places, people and URLs rule out an import in the Inbox. File → Import from Reminders copies whole lists. A local record of
source identifiers (hashed) and to-do numbers keeps copied entries from being offered again and skips them in that import while
the to-do is in the book or Trash. Resetting local preferences or replacing identifiers in a full sync can defeat that check.
Of [this part](parity/specs/22-calendar.md), only deleting from Reminders is still switched off.

## Sources

Pictures: [MacUpdate](https://www.macupdate.com/app/mac/35862/wunderlist) ·
[iDownloadBlog, July 2014](https://www.idownloadblog.com/2014/07/31/wunderlist-3/) ·
[MakeUseOf on folders, March 2015](https://www.makeuseof.com/tag/use-new-wunderlist-folders-boost-list/) ·
[The Sweet Setup on smart lists](https://thesweetsetup.com/quick-tip-use-smart-lists-in-wunderlist/) ·
[The Next Web on Quick Add, August 2015](https://thenextweb.com/news/wunderlist-for-mac-now-lets-you-add-to-dos-and-reminders-without-switching-apps) ·
[Hybrid on Quick Add](https://hybrid.co.id/post/wunderlist-untuk-mac-kini-bisa-diakses-tanpa-harus-membuka-aplikasinya/) ·
[Alan Wright on the web client](https://alaniswright.com/blog/getting-things-done-with-wunderlist/)

Text: [Macworld, October 2014](https://www.macworld.com/article/224294/review-wunderlist-3-for-ios-and-os-x.html) ·
[iDownloadBlog, August 2014](https://www.idownloadblog.com/2014/08/28/latest-wunderlist-update-enhances-mobile-editing-of-your-to-dos-and-tasks/) ·
[Tuts+ guide](https://computers.tutsplus.com/make-wunderlist-into-the-ultimate-to-do-list--cms-20035t) ·
[GTD setup guide, 2016](https://gettingthingsdone.com/wp-content/uploads/2019/12/GTD_Wunderlist_SAMPLE_LTR.pdf) ·
[Shortcuts](https://defkey.com/wunderlist-shortcuts)
