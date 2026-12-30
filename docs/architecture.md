# Architecture

Zonu is one program for the Mac, written in [Blood](https://blood-lang.org), with a little Objective-C where macOS offers no other
way. No server, no account, no background service. The [table in the README](../README.md#where-things-are) says what is in which folder;
this page says how the parts work together and which rules hold.

## The parts

| Part | What it does | What it must not do |
| --- | --- | --- |
| `core/` | To-dos, lists, dates, the parser of the add bar, search, the state of the app and every action | Touch the disk, the clock, the speakers or a window |
| `view/` | Draws the state of `core/`. Colours, sizes and motion are in `view/look.blood` | Change to-dos by itself: it sends messages |
| `art/` | Paints the icon and the six wallpapers and makes the sounds, all in code | Load pictures or recordings |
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
5. `main.blood` works off the notes and saves.

So nearly everything can be tested without a window, a disk or a clock. [data-format.md](data-format.md) says how to-dos are saved.

The state is changed, drawn and saved on the main thread. Four things happen beside it, so that no window waits for them: painting the first
wallpaper while the window opens, making previews of pictures, checking and writing backups, and playing sounds, which `mac/sound.m` does in a queue of its own. macOS
may use more threads by itself.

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

## Rules

These are in [AGENTS.md](../AGENTS.md), for people and for coding agents alike:

- Blood first. Objective-C only where macOS offers no other way, as little as possible.
- Every colour has a light and a dark value.
- Nothing moves for longer than 200 ms, and going somewhere else is instant.
- What belongs to the system follows the macOS Zonu runs on. [parity.md](parity.md) records the design of the rest.
- An older `zonu.json` must always open: new saved fields need a default.
- New logic goes in a new file, with only short arms in `App.update`.
- Before every commit: `blood check`, `blood lint` with 0 findings, `blood test`. See [testing.md](testing.md).
