This is a Blood package (`package.blood` + `.blood` files).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.

# Working on Zonu

- Zonu is written in Blood. Objective-C only where macOS offers no other way, in `mac/*.m`, as little as possible.
- Read `README.md` for the layout of the code and `docs/parity.md` for what we are building towards.
- Colours, sizes and motion live in `view/look.blood`. Every colour has a light and a dark value. Nothing moves for
  longer than 200 ms, and going somewhere else is instant.
- What belongs to the system (title bar, menus, sheets, settings, controls) follows the macOS Zonu runs on. Wunderlist's own
  design stays as `docs/parity.md` has it.
- Look at what you draw: `blood run --release zonu.shot.main -- DIR` writes pictures without opening a window.
- Run the app only with `ZONU_HOME` set to a scratch folder, and Zonu Nightly with `ZONU_NIGHTLY_HOME`. The real to-dos
  are in `~/Library/Application Support/Zonu`.
- An older `zonu.json` must always open: new saved fields need a default.
- Zonu's speed is a goal. Each release is measured with `./tools/speed.sh` (`docs/speed.md`). While that runs, build and test nothing on that Mac.

## How much to test

- Run `blood check`, `blood lint` (0 findings) and the tests that cover the change. Get one review, then merge.
- GitHub runs `blood check`, `blood lint` and `blood test`. Stable publishing runs the bundle and release trials on the Mac.
  Run speed, memory and stress tests once before a stable release.
- Write and run targeted tests for performance, security (including updates and signing) and anything that could lose or
  damage to-dos. Reviewers should only ask for new tests in these areas.
- Routine UI changes, wording and small fixes need no new tests. Ship and fix problems promptly as they turn up.
- Keep quick tests. Remove a test if it becomes slow or flaky or just repeats the implementation.

## Several people or agents at once

- `main` always works. Each feature gets its own branch and its own worktree; nobody works in another one's checkout:
  `git worktree add ../zonu-NAME -b NAME origin/main`.
- `docs/parity.md` says what is done and what is missing. Stay in your files. If you need a change elsewhere, keep it to
  a few lines and say so when you hand over.
- Put new logic in a new file and add only short arms to `App.update` in `core/app.blood`. That is where branches meet.
- Small commits. Push your branch, never `main`. Merge into `main` one change at a time.
- Pushing never publishes the website. Only `./site/deploy.sh` does, from `main`.
- A new version goes online only with `./releases/release.sh`, when Leonard says so.
