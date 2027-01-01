# Changelog

What changes in Zonu for the people who use it, newest first. A date is the day a version was finished; the website shows
the one on which it could be downloaded.

The format follows [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning 2.0.0](https://semver.org/spec/v2.0.0.html).

Zonu was called Ding until 0.1.0. What that version had is in
[docs/history/ding-0.1.0.md](docs/history/ding-0.1.0.md). Zonu starts afresh and doesn’t open its to-dos.

## [Unreleased]

## [0.4.1] - 2027-01-01

### Added

- Headings divide a project: ⇧⌘N adds one below the selected to-do, as does the button in the toolbar, and ⌥⇧⌘N
  puts the selected to-dos under it. Return or a double-click renames a heading.
- Drag a heading, or press ⌘↑ and ⌘↓, and all its to-dos come along. Drop it on another project in the sidebar, or press
  ⇧⌘M, to move it there. Above loose to-dos, it takes them over. Headings and to-dos can be selected, moved, copied and
  deleted together.
- Right-click a heading to duplicate it, make a project of it, archive it or delete it. Zonu asks what becomes of to-dos
  that are still open.
- Copy a heading and paste it into another project: its to-dos come along. With a heading selected, pasted lines go under it.
- Search results and the Trash can be filtered by tag, too. In an open to-do, click a tag to choose it, press Delete to take it
  away, or double-click it to open the picker.
- AppleScript can delete a tag that is in use, with the tags under it. ⌘Z brings them back everywhere.
- Open links in to-do titles and subtasks as well as notes and comments. ⌘-click opens an external link in the background.
  Press ⌥⌘Return to open the link at the cursor or all complete links in a selection.
- Repeats have a dialog of their own (⇧⌘R): on several weekdays, on dates, the last day or the third Tuesday of a month,
  regularly or counted from when you were done, with an end, a deadline, a reminder and the next dates to check. Or type it:
  “Back up the Mac every month on the last Friday at 9am”.
- A repeating to-do now comes on its day, whether or not you did the last one. View → Repeating shows them all, to pause,
  resume, stop, move or make the next one early. Whole lists can repeat too. Repeats you already have go on as before until
  you change them in the new dialog.
- A repeating reminder that the Mac slept through rings once when it wakes and says that it is late. Of several that were
  missed only the latest rings.
- AppleScript can filter to-dos with `whose` and change several at once. If one change fails, none of them are saved.
  In Alfred, type `+` to add a to-do with the Zonu workflow.
- Tick off a to-do or a checklist item and you’ll feel a tap on a Force Touch trackpad. New to-dos slide into place,
  completed ones make way for the next, and Quick Add fades in. With Reduce Motion on, these changes are instant.
- Zonu now speaks French, Italian, Spanish, Russian, Japanese, and Simplified and Traditional Chinese, besides English and
  German. It follows your Mac’s language, or the one you choose for Zonu in System Settings → General → Language & Region.
- Type dates in your language, in titles and in the date pickers: “Appeler mamie demain”, “Pagar el alquiler cada mes”,
  “明日おばあちゃんに電話”. English dates are always understood too.
- Use ⌘Z and ⇧⌘Z in an untouched search field, or undo Replace All right from the Find bar.
- Zonu links from other apps can do more: say when, set a reminder, tag, cancel, add to an area or under a heading, fill in
  all of Quick Add and open a page with a tag filter. Edit → Copy as JSON copies to-dos and projects in the format those links read.
- On a project page with no to-do selected, press ⌘K to complete the project or ⌥⌘K to cancel it. Press ⇧⌘F to
  search the project’s note.
- Select several projects and press ⌘D to duplicate them together. The Move arrow in the toolbar opens the same
  list of destinations as ⇧⌘M.
- In the Logbook, click a finished project to select it, then press Return or double-click to open it.
- Press ⌃⌥Space to add a link from more apps, including Orion, MailMate and DEVONthink. Quick Add also includes
  selected text when the app shares it. For Firefox, Zonu needs Accessibility access in System Settings.
- VoiceOver finds the links in a note, opens them and lists them in the rotor. It can also change the text size in Settings.
- Swipe with two fingers over a to-do: to the right for When, to the left to select it or take it out of the selection.
- Check spelling and grammar in to-do titles, notes, subtasks and comment drafts. Control-click an underlined word
  for suggestions, press ⌘; for the next mistake or open the spelling panel with ⌘:.
- The Edit menu lets you switch smart quotes, dashes and text replacements on or off, change case and read text aloud.
- On Macs with Apple Intelligence and macOS 15.2 or later, select text in a to-do note and Control-click to use Writing Tools.
- AppleScript shows when a to-do or project was last edited. Set a to-do’s name, notes, project or area to `""` to clear it.
- Right-click a repeating to-do and choose Note and Checklist or Tags to change what its next copies come with. Copies that
  are already there keep what they have.
- Upcoming shows each repeating to-do and project once, on the day of its next copy.
- In a yearly repeat every month can have its own days, such as 4 March, 9 May and the last day of December.
- Drop to-dos on any list in the sidebar: Today, Someday, an area, the Trash and all the others. Projects go there too, and
  what is in the Trash comes back out that way.
- Hold to-dos over a list in the sidebar for half a second to open it. Drop them between two rows in a project, or press
  Escape to go back.
- Use ⌘-click or ⇧-click to select several projects and areas in the sidebar. Drag them together, or right-click to see
  what you can do with the selection.
- To-dos planned for later can be dragged into order too, by themselves or together with others.
- Drop text, web links or mail on an open to-do to add them to the note. Drop them on the checklist to add steps instead.
- Drag to-dos or a project from the sidebar into another app to copy them as plain text.
- ⌥↑ and ⌥↓ go to the first and last to-do, ⌥⌘↑ and ⌥⌘↓ move to-dos to the top or bottom, and ⌘A picks the section before
  the whole page.
- ⌥⌘V moves copied to-dos here instead of pasting a second copy.

### Fixed

- A new to-do that is still empty, or whose first word is still being composed with an input method, no longer closes when a
  link, a script or the assistant changes something at that moment.
- ⌘V works in the note of a project.
- A click just above an open to-do closes it again. Only the words of a page’s title open Go To, not the empty space beside
  them.
- What you type in the note of a project is one step to undo as soon as you close the note.
- The button that marks a project’s to-dos as canceled fits in a narrow window in German, French and Russian.
- Where the sidebar has little room, the deadline of the chosen project puts day and month in the order of your language.

### Changed

- The red count in the Inbox includes every to-do with a deadline, even if it’s due in the future.
- Click a reminder to open its to-do in Today, even when a tag filter would hide it.
- Quick Add has its own page in Settings with the destination for new to-dos and the keyboard shortcuts.
  Advanced has the list ordering options and a button to show your to-dos and backups in Finder.
- Zonu rests when nothing happens, also while Settings, Tags or Quick Add are open. Before, a second window kept the Mac waking about 70 times a second.
- Lists are calmer: tick boxes, headings and the name of the page stand on one line, to-dos sit a little closer together, and
  the outline of the star shows when you point at a to-do or reach it with the keyboard.
- The days in Upcoming, Logbook and Deadlines are written as headings, such as “Tomorrow, 11 December”, and no longer in
  purple capitals.
- An empty page says on the page itself what belongs there, with the symbol of the place.
- The chosen line in the sidebar has round corners and keeps clear of the edges. An open to-do has fewer frames and lines.

## [0.4.0] - 2027-01-01

The biggest update so far. Say when you want to start a to-do and when it has to be done, open it right in its list, give it
tags, and go anywhere by typing. Folders are now areas, and lists are projects. Many shortcuts are new, too. If you’d rather
keep the old ones, choose Classic in Settings → Shortcuts.

### Added

- Plan to-dos in Today, Upcoming, Anytime or Someday, and use ⌘1 to ⌘6 to jump from Inbox through Logbook.
- A to-do can have two dates: the day you want to start (⌘S) and its deadline (⇧⌘D). Pick a day in the calendar or type
  one, such as “wed” or “17d”. The list shows how many days are left, and a deadline turns red on its day.
- Plan from the keyboard: ⌘T for today, ⌘E for this evening, ⌘R for anytime and ⌘O for someday. What you plan for this
  evening comes last in Today. Zonu asks first if that would drop a reminder.
- Edit → Convert Deadlines to Start Dates turns the dates of your to-dos into days to start, if that’s how you used them.
- Upcoming shows each of the next seven days, then weeks, then months. Someday to-dos have a dashed box, and those of
  your projects stand together at the end of Someday, where you can fold them away.
- What you planned for later folds up at the end of a list. Click “Show later items” or press ⇧⌘E to see it.
- See only the next steps of each project in Anytime: View → Next Action Steps.
- Today can be one list in an order of your own, or grouped by project and area. Choose in Settings → General.
- ⌘D duplicates the selected to-dos right below the originals. A copy starts open, without the repeat.
- ⌘L shows the selected to-do in its project or area.
- An area has a page with its projects and its own to-dos, and what is for later stays folded at its foot. Every page has
  its name on top.
- A project has a start, a deadline, tags and a note on top of its page, and a ring that fills as you complete what’s in it.
  Click the ring to finish the project. If something is still open, Zonu asks what should happen to it.
- ⇧⌘M moves to-dos to a project, an area or a heading, and projects to an area. Type to find the place, or to make a new project.
- The sidebar shows the deadlines of projects, in red once they are due, and Later Projects has those that wait. Go to All
  Projects for everything, also what is finished.
- New projects and areas get their names right where they appear. Click a name on top of a page to change it. Hold ⌘ while
  you click the triangle of an area to open or close all of them, or ⌥⌘ to open only that one.
- Deleting an area says first how many projects and to-dos go to the Trash with it.
- Copy a project and paste it into another: its headings come along with their to-dos.
- Just start typing to go somewhere: Quick Search opens over the page and finds projects, areas, headings, tags and to-dos by
  name, forgives a slip, and takes you there with Return. Before you type it shows where you were last. ⌘F, the search box
  and pulling a list down with the trackpad open it too.
- ⇧⌘O shows all lists to go to, ⌘← goes back to where you were, with the tags you had filtered by, and ⌃⌥⌘↑ and ⌃⌥⌘↓ go to
  the list above or below. Page Up, Page Down, Home and End scroll the list.
- Make the window as narrow as one list. The sidebar steps aside by itself and comes back when there is room. Drag its edge to
  any width, double-click it for the usual one, or swipe with two fingers to hide and show it. Settings → General says
  whether the window keeps its width.
- Zonu opens where you left it: the same place on the screen, the same size and the same page.
- The toolbar has New To-Do, When, Move and Quick Search, and what doesn’t fit is under More, with Scene and Print. Rest the
  pointer on a button to see its shortcut. ⌥⌘T hides the toolbar.
- Continue Search also finds finished projects. Press Return or ⌘→ to open one with everything in it.
- Reminders come even when Zonu isn’t running. Zonu hands the next 64 to macOS ahead of time.
- A reminder’s notification has buttons: complete the to-do, or be reminded again in 15 minutes, in one or three hours, or tomorrow.
- Select text in another app and choose Services → Add to Zonu. It becomes a to-do in your Inbox, with a link to where it’s
  from if that app gives one, as Safari does.
- Drop text, links, messages and files from other apps between two to-dos, on a list or, for files, on Zonu in the Dock.
  They become new to-dos. A file dropped on a to-do is still added to it.
- Copied to-dos keep everything when you paste them in Zonu: dates, tags, stars, notes, comments and files.
- Share to-dos with other apps through the Mac’s share menu: right-click them, or choose File → Share….
- Control-click Zonu in the Dock for Quick Add, a new to-do, and Today, Inbox and Upcoming.
- Choose what the number on the Dock icon counts in Settings → Notifications: Today, overdue, Today and Inbox, or nothing.
- Let assistants on your Mac read and change to-dos: Settings → Automation, off by default. It also brings a tool for the terminal.
- AppleScript can create, schedule, complete and restore to-dos and projects, organise areas and tags, and show items.
- Quick Add takes everything at once: press the down arrow for a note, ⇧⌘C for a checklist and ⌘S to say when. ⌘Return
  saves. It suggests your tags, can be dragged by its upper edge, and starts in the Inbox or in Today, as you set it in
  Settings → General.
- In Quick Add, ⌘S and ⇧⌘D open a calendar for the start or the deadline, or you type “fri 5pm”, which also sets a
  reminder. The panel grows smoothly unless your Mac is set to reduce motion.
- ⇧⌘M in Quick Add says where the to-do goes: type to find a project, an area or a heading, or to make a new project, which
  is saved together with the to-do.
- ⇧⌘T in Quick Add finds, makes and removes tags for the new to-do. Quick Add also has the text size you chose in
  Settings → Appearance.
- Press ⌃⌥Space in another app to open Quick Add with a link to the web page, email or file you are looking at. macOS asks
  for permission the first time. Change or clear the keys in Settings → Shortcuts.
- Copy Link, in the Edit menu and in the menu of a to-do or project, gives you a link that opens it again from a note or
  another app.
- Other apps can search, add and change to-dos through `zonu:///` links once you turn that on in Settings → Automation.
  Changes need the token shown there.
- Cancel a to-do or subtask with ⌥⌘K or by holding Option while you click its box, and complete selected subtasks with
  ⌘K. The Logbook shows what you finished by month, and Settings → General says when it goes there: at once, daily, or
  when you choose Log Completed. What you delete now goes to the Trash. Look at it there, put it back, or empty the
  Trash.
- Notes show Markdown as you type: headings, bold, italic, strikethrough, highlights, quotes, lists, tasks, code, links
  and dividers. The text stays as you wrote it. Edit → Markdown has every format with its shortcut, and so does a
  right-click in the note. Change the keys in Settings → Shortcuts.
- In a list, Return starts the next item and ends the list on an empty one. Click the box of a task in a note to tick it.
- Select several subtasks with ⌘ or ⇧ to move, cut or delete them together. Paste several lines into a subtask, and each
  becomes one of its own.
- Notes and comments also recognise email, phone, Things and Obsidian links. A file is only shown in the Finder.
- Undo with ⌘Z and redo with ⇧⌘Z thousands of steps back, for everything you do to to-dos and lists, until you quit Zonu.
  That includes imports and what scripts and Zonu links change. The Edit menu says what comes next.
- File → Import… brings in to-dos from Zonu exports, JSON written for Things, Todoist and other CSV files, and text or
  Markdown files. File → Export… writes everything to a Zonu file or as text. Before printing you choose which to-dos and
  how much of their notes; pages have numbers. Automatic backups now cover the last ten days with changes.
- Settings → Appearance: keep Zonu light or dark whatever your Mac does, choose from 14 text sizes, and say on which day
  weeks start. Without a choice Zonu follows your Mac, whose first weekday now also counts in calendars and for “next week”.
- Tags of their own: press ⇧⌘T, or choose Tags… in the menu of a to-do, project or area, to find, create, add and remove
  tags for everything you selected. Rows show the tags of a to-do. What’s in a tagged project or area is found by that tag, too.
- Type `#home` in a title and it becomes the tag “home” when you’re done, no longer part of the title. Older titles stay as
  they are until you edit them. Searching for `#home` finds both, and works together with words and commands such as `/today`.
- ⌘N opens a new to-do right in the list, and Space puts one under those you selected. Or drag New To-Do from the toolbar to where the
  to-do belongs: between two others, onto an empty day of Upcoming, or onto a project in the sidebar.
- Find words in the note and the subtasks of the open to-do with ⇧⌘F, and replace them with ⌥⇧⌘F. ⌘G goes to the next match.
- Over the to-dos of a page stand the tags they have. Click one to see only what has it, ⌘-click for several, or No Tag for
  the rest. ⌃Escape shows everything again.
- The results for a tag also name the projects that have it, even with nothing to do in them. Quick Search finds a tag that
  is only a `#word` in older titles by its name, and a right-click on the name of an area or project opens its menu, with Tags….
- Window → Tags (⌃⌘T) shows all tags as a tree. Rename, move, nest and delete them there; to-dos keep up with every change.
- Give a tag a letter or digit in Window → Tags: right-click it and choose Set key…. ⌃ with that key gives the tag to
  what you selected or takes it away, and ⌃⌥ with it shows only what has the tag.
- AppleScript renames tags as the Tags window does, also where Trash or a repeating to-do has them.
- ⌘↑ and ⌘↓ move what you selected up or down in Today, Anytime, Someday, areas and starred to-dos too, each to-do within
  its own project.
- Shortcuts suit your keyboard: where no key types a character such as [ or /, the key in its place does the job. Settings →
  Shortcuts shows the ones you have and now lists ⇧↑, ⇧↓, ⇧F10 and ⌃Escape as well.
- Quick Add can have a shortcut with Option alone, such as ⌥Space.
- Settings → Calendar: show the events of the calendars you choose above your to-dos in Today, Tomorrow and the next seven
  days of Upcoming, and offer a list from Reminders in the Inbox, where Import copies an entry to Zonu. File → Import from
  Reminders… copies everything at once. The originals stay in Reminders.
- After an update Zonu tells you once and links to what is new. Help → What’s New opens it any time.
- Type “settings” in Quick Search and press Return to open Settings.
- A new Zonu opens on a project of nine to-dos that show you around. Help → Create Introduction makes it again.

### Changed

- Folders are now areas, and lists are projects. Everything in them is where it was.
- A to-do opens right in its list and no longer in a panel on the right. Press Return or double-click to open it, and
  Escape or a click beside it to close it. Zonu keeps what you wrote. What a to-do doesn’t have yet waits as a small button
  at its foot.
- Upcoming, Anytime and Logbook take the place of Week, All and Completed. A to-do leaves the Inbox once you give it a
  project or a day to start.
- Many shortcuts are new. ⌃Space opens Quick Add, ⌘K completes a to-do and ⌥⌘N makes a new project. Settings → Shortcuts
  lists them all and lets you change them, and Classic there brings back the old ones.
- The page stays as it is while you search. Choose Continue Search for all results, now with sections for the Logbook and
  the Trash. In Today, Anytime and other lists, a click on the name of a project goes there.
- To-dos now show checklist progress, notes and reminders at a glance, with a separate flag for deadlines.
- A click on a link in a note opens it. To place the text cursor in a link, hold Option while you click, or use the arrow keys.
- A calmer, warmer look: paper-like greys instead of cold ones, rounder cards, and purple for what you chose and what Zonu
  understood, such as dates, tags and links. Buttons and switches keep the accent colour of your Mac.
- Titles stand out more: lighter tick boxes, smaller dates and details, finer lines and a paler note. What you completed
  is easier to read by day.

## [0.3.0] - 2026-12-31

### Added

- Three new wallpapers, Linen, Graphite and Dusk.
- Zonu speaks German: menus, settings, messages and the first to-dos. It follows your Mac’s language, or the one you
  choose for Zonu in System Settings → General → Language & Region.
- Dates in German may also come first, and repeats have more words: “Morgen Grosi anrufen”, “Jeden Montag Pflanzen
  giessen”, “Am Montag Zahnarzt um 17 Uhr”.
- Zonu keeps backups on your Mac. Choose File → Restore from Backup… to bring back your lists and settings.
  It keeps a copy of what you have now, so you can go back.
- If your to-do file is damaged, Zonu keeps it aside and offers the latest good automatic backup.
- VoiceOver can read lists and to-dos, change checkboxes and stars, and tell you when you add, complete or delete a to-do.
  Use the rotor to jump between lists or text fields.
- A visible keyboard focus. Tab moves between controls, F6 between areas, and Shift takes you back. Control-Return opens
  the menu for a to-do, list or folder.
- Choose from five Dock icons in Settings → Dock Icon. Your choice shows while Zonu is running, and the Finder keeps
  the original icon.
- Zonu follows Reduce Motion, Increase Contrast and Reduce Transparency as you change them on the Mac.

### Changed

- Alpine dawn, Pine mist, Night lake and Dunes have more detail. The picture stays centred on its subject as you resize the window.
- Switching to another wallpaper is much faster.
- Zonu is easier on the battery. After you close Quick Add, it rests until there is something to do, instead of waking up
  many times a second.
- Printing long lists is much faster, and so is completing, moving or undoing thousands of to-dos at once.
- Typing and searching take less work when you have a lot of to-dos.
- Zonu needs less memory, above all with many to-dos and after you close the settings.

### Removed

- Fernsehturm and Workbench. If you used either wallpaper, Zonu opens on Night lake.

### Fixed

- A reminder in another year shows its time again. The line was too long and lost its end.
- Unticking a completed repeating to-do no longer removes the next one if you have changed that in the meantime. ⌘Z right
  after it takes the unticking back.
- Monthly repeats return to their usual day after a shorter month. One on the 31st could get stuck on the 28th after
  February.
- “Choir every week next Tuesday at 7pm”, typed on a Tuesday, starts a week later and no longer the same day.
- Pasted reminders such as “Oven in 2 hours” now account for clock changes just like typed reminders.
- A reminder you move to today late in the evening stays on today. It could end up at midnight or early the next morning.
- After you switch lists or change the search, ⇧-click starts afresh. It could select to-dos you didn’t mean.
- Copying and pasting a list keeps titles like “Report (due 3 Jan)” intact.
- Long messages at the bottom of the window go on over more lines instead of being cut off, also in a narrow window.
- “Call Mum - tomorrow” no longer colours the dash in Quick Add, only the date.
- “Zahnarzt um 5 am nächsten Dienstag” means the afternoon, and “Zahnarzt Dienstag 9.00 Uhr” keeps its Tuesday.
- Long lists with headings, such as Completed, scroll smoothly down to the last to-do.
- If your to-dos can’t be saved, Zonu tells you and asks before quitting would lose them:
  “If you quit now, your latest changes will be lost.” The warning could be missing, and quitting didn’t ask.
- After a failed save, Zonu tries again within a few seconds, even if you do nothing in the meantime.
- A damaged to-do file that uses the same internal number twice opens safely and keeps every to-do.
- Undoing the deletion of a list puts it back where it was, even if you have added another one meanwhile.
- A star set for a new to-do no longer comes along when you go to another list before adding it.
- A note with a very long run of spaces no longer slows Zonu down.

## [0.2.0] - 2026-12-30

The first version of Zonu. It needs a Mac with Apple silicon, so an M1 or later.

### Added

- To-dos in lists, lists in folders, and an Inbox for whatever has no list yet. Drag them into the order you like.
- Quick Add: press ⌃⌥W in any app to add or find a to-do, then carry on where you were.
- Dates you simply type along, in English or German: “Buy bread tomorrow”, “Water the plants every 2 weeks”, “Call Anna
  Monday at 5pm”, “Milch kaufen morgen”.
- Today, Week, Starred, All and Completed gather to-dos from every list. Each can be shown, hidden, or there only while
  something is in it.
  ![Zonu’s Week view in dark mode, with to-dos grouped by day, from Overdue to next Monday.](site/img/week-1200.webp)
- Due dates, repeats and reminders, picked from a calendar.
- Subtasks, a note, files and comments on each to-do. Drop a file on it from the Finder, and pictures show a preview.
  ![The Zonu window with a list called New flat. Paint the hallway is open beside it, with its due date, reminder, subtasks, note and comment.](site/img/detail-1200.webp)
- Hashtags. Put a #word in a title and click it to see every to-do that has it.
- Search through titles, notes, subtasks, comments and file names. It doesn’t mind missing accents, and it knows /today,
  /tomorrow, /week, /overdue, /completed, /starred, /notes and /files.
- Pick several to-dos with ⌘ or ⇧, then tick off, star, move, date or delete them together.
- Starring a to-do slides out a red ribbon and moves it to the top of its list. You can switch the moving off.
- Copy a list, paste lines of text as to-dos, print a list, mail it or duplicate it.
- Undo with ⌘Z, also for something you deleted.
- A bell for everything you get done, a sound with each reminder, and softer sounds for the rest. Each of the three has
  its own switch.
- Six wallpapers to choose from, with a lake at night to begin with.
- Light or dark along with your Mac, in its accent colour.
- Keyboard shortcuts for most things, listed in the settings, and the number of to-dos due on the Dock icon.
- Your to-dos stay on your Mac. Attached files stay where they are. There is no account.
