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

## Rules

These are in [AGENTS.md](../AGENTS.md), for people and for coding agents alike:

- Blood first. Objective-C only where macOS offers no other way, as little as possible.
- Every colour has a light and a dark value.
- Nothing moves for longer than 200 ms, and going somewhere else is instant.
- What belongs to the system follows the macOS Zonu runs on. [parity.md](parity.md) records the design of the rest.
- An older `zonu.json` must always open: new saved fields need a default.
- New logic goes in a new file, with only short arms in `App.update`.
- Run `blood check`, `blood lint` with 0 findings and the tests that cover the change. Get one review before merging. See [How much to test](../AGENTS.md#how-much-to-test).
