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

`./site/rehearse.sh` tries the rules of the website, `site/vercel.json` and `releases/old-address/vercel.json`, on this Mac: [seo.md](seo.md).

## A scratch folder

Zonu keeps its to-dos in `~/Library/Application Support/Zonu`. **While working on Zonu, always start it with another folder**, or you test on your own to-dos:

    export ZONU_HOME="$(mktemp -d)"
    blood run --release

An empty folder starts with a few example to-dos. The app you have installed goes on running beside it.

## Look at it

These draw pictures without opening a window. The to-dos in them are made up. Each takes the folder to write to, which has to exist:

| Command | What it writes |
| --- | --- |
| `blood run --release zonu.shot.main -- DIR` | The window in every state, light and dark, as PNG |
| `blood run --release zonu.shot.main -- DIR detail` | Only the pictures whose name starts with `detail` |
| `blood run --release zonu.quick_shot.main -- DIR` | Quick Add |
| `blood run --release zonu.paper.main -- DIR` | A printed list, as PDF |
| `blood run --release zonu.artwork.main -- DIR` | The icon, the wallpapers and the sounds |

To see what a change does to the look, write the pictures before and after it into two folders and compare them: `diff -rq before after`.

`blood run --release zonu.pace.main` times the slow parts of the code, for comparing two states of it on one Mac. Published numbers are
another matter: [benchmarks.md](benchmarks.md).

## By hand

Tests don't reach what belongs to macOS: menus, the print dialog, dropping files, notifications, input methods, sound. After a change to
`mac/` or to one of the files in the root, try it in the app. Notifications only work from `Zonu.app`, so build it with `./mac/bundle.sh` first and start it with

    build/Zonu.app/Contents/MacOS/zonu

from a Terminal in which `ZONU_HOME` is set, or `ZONU_NIGHTLY_HOME` for Zonu Nightly. Opened from the Finder, it wouldn't know about `ZONU_HOME`.

## A restore drill

With the scratch folder above, add a to-do called “Keep me”. Give Zonu a moment to make its first copy.
Change the title to “Second version”, then choose **File → Restore from Backup…**. Cancel once and check that
the title stays. Choose the first copy and restore it. “Keep me” should be back. Quit and reopen with the
same scratch folder. Pick the newest **Before restore** copy to return to “Second version”.

To try recovery, quit and put a broken file in that same scratch folder. Zonu should offer the latest good
copy on opening and keep the broken bytes under a new name. The automated drills in `backups_tests.blood`
also interrupt writes and simulate a disk that fills up partway through a copy.

The [updater proof](updates.md) pauses a backup on each channel after writing its temporary file.
It stages an update, asks Zonu to quit and holds the copy past the updater’s shutdown timeout.
The app must stay in place until the backup has finished and the book lock has been released.
The test checks the completed copy against the staged bytes and the original book.
