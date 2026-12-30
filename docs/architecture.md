# Architecture

Zonu is one program for the Mac, written in [Blood](https://blood-lang.org), with a little Objective-C where macOS offers no other
way. There is no account or background service. [Update-capable builds](updates.md) also use a Swift library for Apple’s frameworks. The [table in the README](../README.md#where-things-are) says what is in which folder;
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

Zonu changes, draws and saves the book on the main thread. Workers paint the first wallpaper, make previews,
check and write backups, and play sounds. In builds with automatic updates, a separate worker checks the feed
and prepares the next version. On quit, Zonu saves any pending changes and joins the backup worker before
releasing the book lock. Only then can it replace the app.

## Rules

These are in [AGENTS.md](../AGENTS.md), for people and for coding agents alike:

- Blood first. Objective-C only where macOS offers no other way, as little as possible.
- Every colour has a light and a dark value.
- Nothing moves for longer than 200 ms, and going somewhere else is instant.
- What belongs to the system follows the macOS Zonu runs on. [parity.md](parity.md) records the design of the rest.
- An older `zonu.json` must always open: new saved fields need a default.
- New logic goes in a new file, with only short arms in `App.update`.
- Before every commit: `blood check`, `blood lint` with 0 findings, `blood test`. See [testing.md](testing.md).
