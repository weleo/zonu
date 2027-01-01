# Architecture

Zonu is one program for the Mac, written in [Blood](https://blood-lang.org), with a little Objective-C where macOS offers no other
way. There is no account or background service. [Update-capable builds](updates.md) also use a Swift library for Apple’s frameworks. The [table in the README](../README.md#where-things-are) says what is in which folder;
this page says how the parts work together and which rules hold.

## The parts

| Part | What it does | What it must not do |
| --- | --- | --- |
| `core/` | To-dos, lists, dates, the parser of the add bar, search, the state of the app and every action | Touch the disk, the clock, the speakers or a window |
| `view/` | Draws the state of `core/`. Colours, sizes and motion are in `view/look.blood` | Change to-dos by itself: it sends messages |
| `art/` | Paints the icon and the wallpapers and makes the sounds, all in code | Load pictures or recordings |
| `mac/` | The app bundle, and Objective-C for what the toolkit can't do: light and dark, the title bar, menus, the print dialog, dropped files, small pictures, sounds | Grow. Each file says at the top why it exists |
| `*.blood` in the root | The edge to the Mac: `main` ties everything together, `store` saves, `finder`, `drops`, `previews`, `handout`, `pen` and `host` each talk to one part of the system | Decide what an action means. That is up to `core/` |
| `tools/` | Programs for working on Zonu: screenshots, a printed page as a PDF, timings, artwork | Be part of the app |
| `site/` | The website: plain HTML, CSS and a little JavaScript | Load anything from elsewhere |

## One turn

1. Something happens: a key, a click, a minute has passed.
2. It becomes a message, `Msg` in `core/app.blood`.
3. `App.update` changes the state. What has to happen outside is only noted there: `dirty` for saving, `rings` for sounds,
   `jobs` for the clipboard, printing and mail.
4. `view/` draws the new state.
5. `main.blood` works off the notes and saves. `trouble.blood` decides which problem is said first: to-dos that aren't
   being saved come before anything else.

So nearly everything can be tested without a window, a disk or a clock. [data-format.md](data-format.md) says how to-dos are saved.

Zonu changes, draws and saves the book on the main thread. Workers paint the first wallpaper, make previews,
check and write backups, play sounds, and wait for [assistants](assistant.md). That last one sleeps until
somebody connects, and hands one request at a time to the main thread, which checks, saves and answers it. In builds with automatic updates, a separate worker checks the feed
and prepares the next version. On quit, Zonu saves any pending changes and joins the backup worker before
releasing the book lock. Only then can it replace the app.

The selected wallpaper goes to one shared 1600 × 1000 Metal texture in 32-row strips, painted on up to eight cores
and copied one at a time. The strips share the landscape's profiles, worked out once. Night lake paints its shore
first and keeps the rows that its water mirrors, about 3 MB, until the water is done. Graphite stays on one core,
because each pixel follows from the one above it. The Scene picker loads its 300 × 176 previews when it opens and
releases them when it closes.

## Languages

Zonu speaks English, German, French, Italian, Spanish, Russian, Japanese, and Simplified and Traditional Chinese. macOS picks one:
`zonu_language` in `mac/appearance.m` asks once at the start, before the to-dos are read. Whoever prefers none of them gets English. There is
no setting for it in Zonu, because macOS has one for each app. The texts are compiled in: no file is opened. `mac/Info.plist` names all the
languages, so that the system's own dialogs follow, and `mac/lproj.sh` writes what macOS itself shows of Zonu, such as its services.

- `core/words.blood` has every text once, as a function. A text needs English and German to compile. The others stand behind them with their
  label, `fr:` to `hant:`. A text without them shows the English, so a feature can come first and its translations later. A text that has some of
  them has to have all.
- `core/lang.blood` has the languages and the way to a text, `core/lang_forms.blood` numbers, plurals (Russian has three forms), months and
  weekdays, `core/system_words.blood` the menus of macOS. What says something takes the language, `l` or `a.lang`.
- `core/words_tests.blood` finds texts that stand outside of the table, values that are in one language only, half translated texts, "ß", and
  quotes and spaces that are wrong for a language.
- `view/fits_tests.blood` draws every state in each language, in a usual window and in the smallest, and in a made-up language with longer words,
  measured in the Mac's own font. It fails when a text is cut or a word breaks in the middle.
- English dates are understood whatever Zonu speaks, German ones when it speaks English or German, and the others when Zonu speaks their
  language: `core/quick.blood` and `core/typed_date.blood` read English and German, `core/quick_more.blood` and `core/typed_more.blood` turn the
  phrases of `core/quick_words.blood` into English ones for them, and `core/quick_signs.blood` reads Japanese and Chinese, which have no
  spaces. Titles are strict and pickers lenient.
- Commands in `core/search.blood`, pasted lists in `core/share.blood` and the columns of a table in `core/import_table.blood` are read in all
  languages.
- The names of the first tags in `core/words.blood` are also how sync knows them. Never change one, only add.

## Keyboard and VoiceOver

The toolbar, rows, fields and sheets share a Metal view. Their Blood ids also identify their AppKit elements. The
Mac still owns the menu bar, context menus and window controls. Keyboard focus gets a border outside the control
on the existing Metal layer. It uses the window's system focus colour at full opacity, with a contrasting inner
edge. Changes to the appearance or accent refresh the ring in place. Search has its own border and Quick Add
opens with a caret. No extra full-window view is needed.

Blood 0.0.26 normally builds a semantic tree on the first frame. `turn.blood` follows `ui.app.Runner.next` so it can
defer that step **before** the first draw and publish a finished frame **before** waiting for input. Compare it with
the runner when updating Blood. Also [check how `mac/rest.m` extends the wait](speed.md#waking-up-at-rest) with several windows open.
Each window gets a non-drawing NSAccessibilityElement. A request for its children,
a hit test or a focus query wakes the loop. From then on, `access.blood` publishes snapshots for requested windows,
waiting for slides to settle while still following scrolling. `view/access.blood` keeps controls,
their states and useful groups, including only the active sheet when one is open. Long lists keep the nearby rows
that the view draws. Moving focus brings the next rows into reach.

`mac/access.m` keeps the same NSAccessibilityElement for a control until it disappears or a backup is restored. It posts notifications
after installing the snapshot, and queues focus, press and menu requests for the next turn. The app handles them
like keyboard input. AppKit sends hit tests and focus queries straight to the toolkit's Metal view. Before the first
draw, that instance gets a subclass with no extra storage that forwards those two methods and the child list.
When updating the toolkit, check the view class and node layout and run `./tools/access.sh` on a Mac.

`core/markdown.blood` reads the Markdown of a note and knows nothing about macOS or drawing. After a change it reads only
the lines that changed, and those after them while code blocks open or close. `core/markdown_edit.blood` holds the
formatting commands. Their keys in `core/keys.blood` are shared by both menus, the note and Settings. The saved note is always the plain
text. Which addresses may be opened is decided in `goes` alone.

For an open note, `view/note_access.blood` uses the editor's wrapping and character widths. It maps graphemes
to UTF-16 offsets for AppKit. `mac/access_text.m` answers queries about lines, ranges and screen positions from
that snapshot, including soft wraps and an empty line after a final newline.

Spoken words are in `core/words.blood` with all others, and `view/ax_words.blood` puts them together. Where possible
the controls use their existing captions and announcements use the same words as the undo message.

## Undo and redo

`App.update` is the one gate. `App.deed` in `core/deeds.blood` says of every message whether it is a step, typing, something that
only looks, something Zonu does by itself, or the end of the history, so a new `Msg` doesn't compile until it is sorted there. After a
step, `core/undo.blood` compares the book with a copy of how the last step left it, and keeps what differs. Nobody writes down how to
take an action back, and nothing else may do so.

**A message that changes the book is a step, or typing, or it ends the history.** There is no fourth kind: what can't be undone never sits
in the middle of the history and never passes behind it. Something that erases for good, or whose source is gone afterwards, is a
`Deed.Final`. It ends the history with `App.end_history`, which is the one call for that: steps in both directions, the copy of the book, what
is being typed, the offer in the toast, and comments kept for something that is gone. Code that changes the book for good without a message
calls it itself. Today only Empty Trash does this, if it erased something.

**Before each step the gate looks whether the book is still what the last step left.** If not, something changed it behind the history, and the
history ends there instead of taking that into the next step. With 10,000 to-dos this takes 0.3 to 0.4 ms for each step, and nothing for a letter, a
frame or a move of the pointer.

### Lines of text

These hold for every line of text and the note, in the card, the sidebar, on top of a page, in the Tags window and Quick Add. `core/fields.blood` and
`core/title.blood` keep them, and `view/fields_tests.blood` tries every line with every way to leave it. A new line belongs into `Line` there.

1. Coming to a line and leaving it without typing changes nothing in the book, to the byte, and redo is still there.
2. Leaving by any way saves what is in it as one step, also a word that is still being composed. What belongs to a draft (the add bar, a comment, Quick
   Add) stays in the draft. Two things give words up because a person asks for
   it: Escape in the middle of a word in a title or note gives up that word, and Escape in the name of a project or area gives up that name.
3. Every change is in exactly one history. While the caret is in the line, ⌘Z takes back what was typed there since it came. Once the line is
   left, that is one step of the app, and what ⌘Z had taken back in the line can't be brought back any more, as elsewhere on the Mac. A line in which nothing was typed yet passes ⌘Z on to the app.
4. Undo and redo never lose words somebody wrote. A comment that wasn't sent waits for its to-do, also while undo has taken that away, until the
   history ends, it is sent, or the last step that leads to its to-do is dropped for space. What was typed last is a step of its own before the to-do is deleted, so ⌘Z brings the to-do back with it.

While someone types, only that title, note, subtask or reminder is compared with what it was, so typing something and erasing it again is no
step. The whole book is compared when the visit ends. If anything beside it changed meanwhile, the history ends and that change stays.

The name of a project or an area (`core/naming.blood`) is in the book only when it is final. Whatever ends the typing, `App.update` makes the name a
step of its own first (`App.ends_name`). Until then ⌘Z belongs to the field. A new message that leads elsewhere while a name may be a field
belongs there. The note of a project, on the large paper, is typing like the note of a to-do, but about the project.

Not covered: what is being composed in a search or a date, which isn't saved anywhere.

### What is a step

- Taking back and bringing back change only what the step changed. Settings, open folders, reminders that went off and the marks of what came into
  Today by itself stay as they are by now. Saying yes to such a mark is a step.
- The step also dates what it changed (`changed`, `core/modified.blood`), so undo and redo bring back the date with the rest. Sorting, going to
  the Trash and coming back, Log Completed and what Zonu does by itself are no edits. A link, a script or an assistant dates its book before it is
  saved.
- Log Completed is a step, by hand or by a script. What the clock or the setting sends to the Logbook is none, and undo doesn't bring it back.
  The repeat that completing makes belongs to the completing.
- Saving the Repeat dialog, pausing, resuming, stopping, deleting a template and putting it back is one step each, with the copies that come or go
  at once. A repeat typed in a title belongs to the step of the title (`History.take_all`).
- Copies that a new day brings are no step and end nothing. They come before anything else is done on that day (`App.begin_repeats`), and the
  history keeps them beside the steps (`History.bring`). Undo of a step from before takes them out with it, and then those that belong to today come
  again, with the numbers they had (`App.bring_again`). So taking back that a copy was completed also takes back the one that came after it. What was
  done to such a copy is a later step, so that is taken back first and nothing of it is lost.
- What is called looking leaves the book alone. `tell` in `core/app_tests.blood` checks that for every message a test sends, except for words that
  were already being composed and `#words` that become tags: those must be steps. It doesn't check messages that are steps, the clock, or settings.
- Nothing tidies the book between undo and redo. A new to-do that is empty because of undo stays until redo or a person changes that.
- A new to-do goes when the last that was in it is erased. Before its field is left for the first time that leaves nothing. Later it is a step, called
  Delete, and taking it back brings the words back.
- A draft (the add bar, Quick Add, a new card with nothing in it) isn't in the book, and undo leaves it alone. But it never names something that is gone:
  `App.mend_drafts` in `core/draft.blood` drops tags and a list that aren't in the book any more, after undo and redo and before any draft is saved.
- Undo always gives back a whole book as it once was. So no to-do comes back into a list that is gone, and nothing has to look for another place for it.
- The one thing redo doesn't bring back as it was is the number of a deletion: deleting again is a new one (`Book.deleted_again` in `core/trash.blood`), because sync may
  have sent the last. Undoing Put Back does give back the last number.
- It keeps up to 5,000 steps or 16 MB, undo and redo together. The latest step always stays.
  Waiting comments share this budget (`core/kept_comments.blood`). The oldest steps make room for them.
  A comment goes only with the last step that leads to its to-do, and never while the to-do is there.
  The open comment field is separate.
- A snooze is kept outside the book. It ends in the same step as its to-do or reminder, so it comes back with them.
- The history isn't saved. It ends when another book takes the place of this one, as when a backup is restored.
- What changes the book without a message goes through `install` in `core/link.blood`: each `zonu:///`, each AppleScript command and
  each request of an assistant is one step, a batch as well.
- An import is one step. What was put into an imported list since goes back first, each to where it was, so no to-do is left without a list.
- Finishing, canceling, reopening, moving, duplicating or converting projects is one step, with everything in them, and so is deleting an area. While the
  question before it or the Move window is open, ⌘Z is off.
- A hidden list for to-dos without a project is made by the step that needs it and goes only when that is taken back, or with its area.
- Giving or taking a tag, and each change in the Tags window, is one step. `#words` in a title, and a date typed there, belong to the step of the title.
- Moving, cutting, deleting or pasting several subtasks is one step. So is pasting several lines into a title, which puts all but the first into the note,
  and pasting a single line that also ticks its subtask.
- Choosing a start or a deadline, for one to-do or many, is one step (`App.dates`). Opening the picker, moving and typing in it is looking, and so is
  the question it may ask. What is chosen for the add bar or in Quick Add isn't in the book yet, a new tag among it.
- Find and Replace is one step, in the note and all subtasks together. A replacement that changes something hands both fields back to the app's
  history until someone types there again. Quick Search passes both keys through until the first edit, even if it was opened by ⌘F.
  Taking a step closes Quick Search. Undoing a search word to empty keeps its redo in the field.
- Putting Today in order by hand is one step and changes only `Book.today`. A new to-do written between two rows there gets its place in the
  step that adds it.
- An empty new to-do is in the book only while a message is handled (`core/card.blood`), and the history looks before and after that. So opening and closing
  one is no step. What is first put into it is the step that adds it, with the hidden list it may need. Emptied again before that step ends, it leaves
  nothing in the book, but its number isn't given out again. ⌘Z closes one that is still empty.
- Sync isn't connected yet (`sync/flag.blood`). What another device changed ends the history at the next step, even without a word from whoever connects
  it. They should still call `App.end_history` when it arrives, so that the menu doesn't offer what ⌘Z would then refuse.

### Showing what changed

Undo, Redo and the Undo button in a message all go through `App.step_past` in `view/undo.blood`. After `App.walk_past` changes
the book, `core/undo_place.blood` reads the inverse step for the affected rows, skipping steps the clock made. A reorder keeps
the rows that were moved, since moving A past B has the same effect as moving B past A. A heading move can also leave the
keyboard on a neighbour in the source project, so it keeps both selections. The window selects the affected rows and
brings the first one into view, preferring the open card when it is among them. An untouched field passes both keys through.
A field with its own edits or a word being composed keeps them.

- Stay on the page in front if it shows the row, opening a fold if necessary. Otherwise try the step's place, then the row's
  current home. When the row is gone, return to the step's place with no selection. If that page is gone too, keep a valid
  page or fall back to the Inbox.
- For a move, an import or a change across lists, show just what is on the page where the step was made. A tag in the Tags
  window has its own selection. Changing a tag key leaves the page alone.
- Showing the result must leave the book exactly as the step left it. `App.change_page` resets the view without committing a
  field, clearing an add-bar draft or marking Today as seen. Folds saved in the book have a temporary override in the window.
  The view scrolls to the selection as it does for the arrow keys.

### Known limits

- A step remembers the page and open to-do. It recognizes the same search by a hash of its text and tag, so it can stay
  there even if the last result goes away. It cannot reopen a search or filter after the person has left it.
- Something other than a person may change the book while a line is being typed in, as sync or an assistant will. Everything it changes stays, except in
  what is being typed: the same title, note, subtask or reminder, or anything in a new to-do whose first field wasn't left yet. That can't be told from typing, so ⌘Z
  takes it back with the typing. Whoever writes from outside therefore goes through `App.take_over`, which makes it a step of its own, or calls
  `App.end_history` right after the change. Both end the typing first or with it, also in the middle of a word.
- What Zonu does by itself is no step. The history knows the cases there are: reminders that went off, the marks of a new day (`History.new_day`), copies of
  repeating to-dos (`History.bring`) and what goes to the Logbook by the clock or the setting (`History.sent`). Anything else ends the history at once, in
  `App.end_turn`. What a completion makes in the same message is part of that step and comes and goes with it.
- After ⌘Z on Log Completed the clock may log the same to-dos again, for example on a new day. Then there is nothing left to redo, and Redo goes.

### Adding an action after this

1. Add your message. `blood check` then stops in `App.deed` (`core/deeds.blood`). Say there what it is: `.Look` if it changes no to-do or list, or
   `.Do { what: .Star }` if it does. Everything it changes is one step. You never write how to take it back, and you add no undo of your own.
2. For a name of its own in the Edit menu, add it to `What` there and to `Lang.deed` in `core/words.blood`, in both languages:
   `.Star => l.say("Star", "Sternmarkierung")`. German is a noun, as it becomes "Sternmarkierung widerrufen".
3. Can't it be undone, because it erases something for good? Then it is `.Final`, and ⌘Z ends there. Without a message, call `a.end_history()` after it.
4. Add the message to `edits` in `core/random_tests.blood` and a new name to `WHATS` in `core/undo_tests.blood`. Both are then tried in
   made-up books. If you forget, "every action can be taken back and brought back" prints what is missing. If you called it `.Look` and it
   changes something, `tell` stops the test that sends it.
5. Does it let Zonu change to-dos later by itself, like a repeat or an import that polls? With a message, sort that as `.Own`. Without one, call
   `a.end_history()` right after the change. Both end the history, and the random tests accept that after a `.Tick`.
6. A test of your own: `tell(mut a, .Star { id: 2 })`, `tell(mut a, .Past { act: .Back })`, `assert a.book.same(before)`, and
   `assert a.past.next(true) == .Some(.Star)` for the name.

## Rules

These are in [AGENTS.md](../AGENTS.md), for people and for coding agents alike:

- Blood first. Objective-C only where macOS offers no other way, as little as possible.
- Every colour has a light and a dark value.
- Nothing moves for longer than 200 ms, and going somewhere else is instant.
- What belongs to the system follows the macOS Zonu runs on. [parity.md](parity.md) records the design of the rest.
- An older `zonu.json` must always open: new saved fields need a default.
- New logic goes in a new file, with only short arms in `App.update`.
- Run `blood check`, `blood lint` with 0 findings and the tests that cover the change. Get one review before merging. See [How much to test](../AGENTS.md#how-much-to-test).
