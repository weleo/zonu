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
check and write backups, and play sounds. In builds with automatic updates, a separate worker checks the feed
and prepares the next version. On quit, Zonu saves any pending changes and joins the backup worker before
releasing the book lock. Only then can it replace the app.

The selected wallpaper goes to one shared 1600 × 1000 Metal texture in 32-row strips, painted on up to eight cores
and copied one at a time. The strips share the landscape's profiles, worked out once. Night lake paints its shore
first and keeps the rows that its water mirrors, about 3 MB, until the water is done. Graphite stays on one core,
because each pixel follows from the one above it. The Scene picker loads its 300 × 176 previews when it opens and
releases them when it closes.

## Languages

Zonu speaks English and German, and macOS picks one: `zonu_language` in `mac/appearance.m` asks once at the start, before the to-dos are read.
Whoever prefers neither gets English. It takes the preferences AppKit reads anyway, so it costs a fraction of a millisecond, and the texts are
compiled in: no file is opened. `mac/Info.plist` names both languages, so that the system's own dialogs follow.

- `core/words.blood` has every text once, as a function with the English and the German on one line. One without the other doesn't compile.
- `core/lang.blood` has the rest of a language: numbers, plurals, months, weekdays. What says something takes the language, `l` or `a.lang`.
- `core/words_tests.blood` finds texts that stand outside of the table, values that are in one language only, "ß" and wrong quotes.
- `view/fits_tests.blood` draws every state in English, in German and in a made-up language with longer words, measured in the Mac's own font, and
  fails when a text is cut.
- What is typed is understood in both languages, whichever Zonu speaks: dates in `core/quick.blood`, commands in `core/search.blood`, pasted lists in
  `core/share.blood`.

## Keyboard and VoiceOver

The toolbar, rows, fields and sheets share a Metal view. Their Blood ids also identify their AppKit elements. The
Mac still owns the menu bar, context menus and window controls. Keyboard focus gets a border outside the control
on the existing Metal layer. It uses the window's system focus colour at full opacity, with a contrasting inner
edge. Changes to the appearance or accent refresh the ring in place. Search has its own border and Quick Add
opens with a caret. No extra full-window view is needed.

Blood 0.0.26 normally builds a semantic tree on the first frame. `turn.blood` follows `ui.app.Runner.next` so it can
defer that step **before** the first draw and publish a finished frame **before** waiting for input. Compare it with
the runner when updating Blood. Each window gets a non-drawing NSAccessibilityElement. A request for its children,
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
only looks, or something Zonu does by itself, so a new `Msg` doesn't compile until it is sorted there. After a step, `core/undo.blood`
compares the book with a copy of how the last step left it, and keeps what differs. Nobody writes down how to take an action back, and
nothing else may do so. While someone types, only that title, note, subtask or reminder is compared with what it was, so typing
something and erasing it again is no step. The whole book is compared when the visit ends, and what changed beside it is a step of its own.

- Taking back and bringing back change only what the step changed. Settings, open folders, reminders that went off and the marks of what came into
  Today by itself stay as they are by now. Saying yes to such a mark is a step.
- What is called looking leaves the book alone. `tell` in `core/app_tests.blood` checks that for every message a test sends. So composing a title is
  typing: its word is written when the card closes, without another message about it.
- Nothing tidies the book between undo and redo. A new to-do that is empty because of undo stays until redo or a person changes that.
- If the book isn't what the last step left, it stays as it is and the history ends. A to-do is never guessed at.
- It keeps up to 5,000 steps or 16 MB, undo and redo together. The oldest go first, and the latest step always stays.
- A snooze is kept outside the book. It ends in the same step as its to-do or reminder, so it comes back with them.
- The history isn't saved. It ends when another book takes the place of this one, as when a backup is restored.
- What changes the book without a message goes through `install` in `core/link.blood`: each `zonu:///` and each AppleScript command is one step.
- An import is one step. What was put into an imported list since goes back first, each to where it was, so no to-do is left without a list.
- Sync isn't connected yet (`sync/flag.blood`). Whoever connects it has to tell the history first: what another device changed must cut it,
  or else it would go into the next step and ⌘Z would take it back.
- Moving, cutting, deleting or pasting several subtasks is one step. So is pasting several lines into a title, which puts all but the first into the note,
  and pasting a single line that also ticks its subtask.
- Choosing a start, a deadline or both for several to-dos is one step (`App.dates`). Opening the picker, moving and typing in it is looking, and so is
  the question it may ask. What is chosen for the add bar isn't in the book yet.
- Find and Replace is one step, in the note and all subtasks together.
- The add bar, a title, a subtask, a note and the comment pass ⌘Z on while nothing was typed there since the caret came or since such a paste or
  replacement. Leaving one ends what the field itself can take back. Every other line of text keeps ⌘Z for its own words.
- A comment that wasn't sent is kept by the number of its to-do, also while undo has taken that away.
- An empty new to-do is in the book only while a message is handled (`core/card.blood`), and the history looks before and after that. So opening and closing
  one is no step. What is first put into it is the step that adds it, with the hidden list it may need. Emptied again before that step ends, it leaves
  neither the list nor a gap in the numbers. ⌘Z closes one that is still empty.
- Undo always gives back a whole book as it once was. So no to-do comes back into a list that is gone, and nothing has to look for another place for it.
- `core/random_tests.blood` makes up books and has every action. `Book.same` there says what undo promises. A new action belongs into `edits`: a test compares
  them with the messages in `App.deed`.

## Rules

These are in [AGENTS.md](../AGENTS.md), for people and for coding agents alike:

- Blood first. Objective-C only where macOS offers no other way, as little as possible.
- Every colour has a light and a dark value.
- Nothing moves for longer than 200 ms, and going somewhere else is instant.
- What belongs to the system follows the macOS Zonu runs on. [parity.md](parity.md) records the design of the rest.
- An older `zonu.json` must always open: new saved fields need a default.
- New logic goes in a new file, with only short arms in `App.update`.
- Run `blood check`, `blood lint` with 0 findings and the tests that cover the change. Get one review before merging. See [How much to test](../AGENTS.md#how-much-to-test).
