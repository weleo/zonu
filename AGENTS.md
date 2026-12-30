This is a Blood package (`package.blood` + `.blood` files).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).

# Working on Ding

- Ding is written in Blood. Objective-C only where macOS offers no other way, in `mac/*.m`, as little as possible.
- Read `README.md` for the layout of the code and `docs/parity.md` for what we are building towards.
- Colours, sizes and motion live in `view/look.blood`. Every colour has a light and a dark value. Nothing moves for
  longer than 200 ms, and going somewhere else is instant.
- What belongs to the system (title bar, menus, sheets, settings, controls) follows the macOS Ding runs on. Wunderlist's own
  design stays as `docs/parity.md` has it.
- Look at what you draw: `blood run --release ding.shot.main -- DIR` writes pictures without opening a window.
- Run the app only with `DING_HOME` set to a scratch folder, and Ding Nightly with `DING_NIGHTLY_HOME`. The real to-dos
  are in `~/Library/Application Support/Ding`.
- An older `ding.json` must always open: new saved fields need a default.
- Ding's speed is a goal. Each release is measured with `./tools/speed.sh` (`docs/speed.md`). While that runs, build and test nothing on that Mac.
- Before every commit: `blood check`, `blood lint` with 0 findings, `blood test`.

## Several people or agents at once

- `main` always works. Each feature gets its own branch and its own worktree; nobody works in another one's checkout:
  `git worktree add ../ding-NAME -b NAME origin/main`.
- `docs/parity.md` says what is done and what is missing. Stay in your files. If you need a change elsewhere, keep it to
  a few lines and say so when you hand over.
- Put new logic in a new file and add only short arms to `App.update` in `core/app.blood`. That is where branches meet.
- Small commits. Push your branch, never `main`. Merges into `main` happen one at a time, with all checks run after each.
- Pushing never publishes the website. Only `./site/deploy.sh` does, from `main`.
- A new version goes online only with `./releases/release.sh`, when Leonard says so.
