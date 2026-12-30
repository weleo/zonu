# Testing

    blood check      # types and effects
    blood lint       # style and likely mistakes: 0 findings before a commit
    blood test       # all tests, without opening a window

`blood test core/dates.blood` runs the tests around one file, `blood test -k repeat` those with a word in their name. Tests are in files
ending in `_tests.blood`, beside what they test. `blood guide testing` explains the rest.

Once the repository is public, the same commands and `./mac/bundle.sh` run on GitHub for every change:
[check.yml](../.github/workflows/check.yml).

`./mac/bundle_test.sh` and `./releases/release_test.sh` try the scripts that build and publish, with stand-ins for everything real. Run them after
changing one of those: they take a few seconds and about half a minute.
`./tools/speed_test.sh` does the same for the parts of the speed test that aren't written in Blood, in a few seconds.

## A scratch folder

Ding keeps its to-dos in `~/Library/Application Support/Ding`. **While working on Ding, always start it with another folder**, or you test on your own to-dos:

    export DING_HOME="$(mktemp -d)"
    blood run --release

An empty folder starts with a few example to-dos. The app you have installed goes on running beside it.

## Look at it

These draw pictures without opening a window. The to-dos in them are made up. Each takes the folder to write to, which has to exist:

| Command | What it writes |
| --- | --- |
| `blood run --release ding.shot.main -- DIR` | The window in every state, light and dark, as PNG |
| `blood run --release ding.shot.main -- DIR detail` | Only the pictures whose name starts with `detail` |
| `blood run --release ding.quick_shot.main -- DIR` | Quick Add |
| `blood run --release ding.paper.main -- DIR` | A printed list, as PDF |
| `blood run --release ding.artwork.main -- DIR` | The icon, the wallpapers and the sounds |

To see what a change does to the look, write the pictures before and after it into two folders and compare them: `diff -rq before after`.

`blood run --release ding.pace.main` times the slow parts of the code, for comparing two states of it on one Mac. Published numbers are
another matter: [benchmarks.md](benchmarks.md).

## By hand

Tests don't reach what belongs to macOS: menus, the print dialog, dropping files, notifications, input methods, sound. After a change to
`mac/` or to one of the files in the root, try it in the app. Notifications only work from `Ding.app`, so build it with `./mac/bundle.sh` first and start it with

    build/Ding.app/Contents/MacOS/ding

from a Terminal in which `DING_HOME` is set, or `DING_NIGHTLY_HOME` for Ding Nightly. Opened from the Finder, it wouldn't know about `DING_HOME`.
