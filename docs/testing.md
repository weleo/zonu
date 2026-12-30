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

## Keyboard and VoiceOver

    ./tools/access.sh

Run this with no other accessibility client inspecting the scratch app, so the probe can check the first request.
It builds a temporary copy with an AppKit probe and starts it with its own scratch folders. It opens real
windows, presses a star, opens a to-do, focuses Search and uses the menus to open Settings and Quick Add.
The main window starts with a hit test and Settings with a focus query. The probe reads Quick Add's children.
If the panel has already received a query, it also checks the first request for children on a fresh group.
It checks focus ring geometry and colour, selection, the list rotor and note ranges through the app's own NSAccessibility
methods. It reports whether it also got to check application focus in a key window. It needs no Accessibility
permission. The probe is never compiled into a normal build.

To inspect keyboard focus, pass an existing folder to `./tools/access.sh DIR`. It runs the probe in both appearances
and writes `focus-star-light.png` and `focus-star-dark.png`. These combine the window's Metal output with the actual
focus layer, which the headless screenshots omit.

For a listening test, use the scratch app above on a Mac set up for VoiceOver. Check the following by hand.

- Jump between lists and text fields with the rotor. Follow Tab, Shift-Tab, F6 and Shift-F6. Check the ring
  and spoken focus agree after closing a sheet, deleting a row and moving past the first screen of a long list.
- Use arrows in the sidebar, a list and a calendar. Try Option-Up and Option-Down to reorder, Command-Return
  to toggle a row in the selection and Control-Return or Shift-F10 to open its menu. Escape should return
  you to the app. In a detail, try Page Up and Page Down, edit the note and remove a subtask.
- Add, complete and delete a to-do. Listen for a single announcement for each change. Check typing in Search
  and Quick Add, including a name with accents or emoji, and switch pages in Settings.
- With the app running, check both appearances with Reduce Motion, Increase Contrast and Reduce Transparency.
  Check Full Keyboard Access separately. The automatic tests use simulated display options and leave the Mac's
  settings alone.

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

The headless tests don't reach what belongs to macOS: menus, the print dialog, dropping files, notifications, input methods, sound. After a change to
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
