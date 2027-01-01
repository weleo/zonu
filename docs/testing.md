# Testing

    ./tools/check.sh             # check, lint and test side by side, before a commit
    ./tools/check.sh origin/NAME # the same for main with that branch merged into it, before a merge

It says one line for each part that is fine, and shows what Blood said about one that isn't. There is no log to open. It sets scratch folders
for the to-dos itself. The second one works in `build/check` and leaves your files alone. Run `git fetch` first.

One at a time, that is:

    blood check      # types and effects
    blood lint       # style and likely mistakes: 0 findings before a commit
    blood test

Blood remembers results for each folder on the disk. A new copy of Zonu, or a folder deleted and made again, starts from nothing: a check
of a merge took 40 to 53 s that way, and 20 s in a folder that was only emptied. To try several states, empty and refill one folder.

`blood test core/dates.blood` runs the tests around one file, `blood test -k repeat` those with a word in their name. Tests are in files
ending in `_tests.blood`, beside what they test. `blood guide testing` explains the rest.

Follow [How much to test](../AGENTS.md#how-much-to-test) locally. [GitHub's check](../.github/workflows/check.yml) runs
`blood check`, `blood lint` and `blood test`. To try one release scenario, run `./releases/release_test.sh NAME`.

[Stable publishing](releasing.md) runs `./mac/bundle_test.sh` and all of `./releases/release_test.sh` on the Mac.
Both use stand-ins for everything real. Nightlies and dry runs skip these two suites.
Run `./mac/menu_test.sh` after changing `mac/menu.m`. It takes a second and tries it on a made-up menu bar.
Run `./mac/front_test.sh` after changing `mac/front.m`. It takes two seconds, answers its own questions and asks no other app.
Run `./mac/remind_test.sh` after changing `mac/remind.m`. It takes a second, uses a stand-in for the Notification Center and asks nothing.
Run `./mac/events_test.sh` after changing `mac/events.m`. It takes a few seconds and reads and deletes only in a made-up Calendar and Reminders.
Run `./mac/script_test.sh` after changing `mac/script.m` or `mac/Zonu.sdef`. It takes a few seconds, checks the dictionary and tries malformed Apple events without sending any.
Run `./tools/check_test.sh` after changing `tools/check.sh`. It takes a few seconds and uses a stand-in for Blood.
Run `./tools/speed_test.sh` after changing `tools/speed.sh` or `mac/speed_*.m`. It takes a few seconds, opens no Zonu and times nothing.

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
windows, presses a star, opens a to-do, focuses Search and uses the menus to open Settings and Quick Add. In Settings it
turns the text size up and down. The global shortcuts of Quick Add are off meanwhile.
The main window starts with a hit test and Settings with a focus query. The probe reads Quick Add's children.
If the panel has already received a query, it also checks the first request for children on a fresh group.
It checks focus ring geometry and colour, selection, the list rotor and note ranges through the app's own NSAccessibility
methods. It reports whether it also got to check application focus in a key window. It needs no Accessibility
permission. At the end it makes the scratch folder read-only, changes a to-do and quits: Zonu has to ask, stay open
after Cancel, and save once it can. The probe is never compiled into a normal build.

To inspect keyboard focus, pass an existing folder to `./tools/access.sh DIR`. It runs the probe in both appearances
and writes `focus-star-light.png` and `focus-star-dark.png`. These combine the window's Metal output with the actual
focus layer, which the headless screenshots omit.

For a listening test, use the scratch app above on a Mac set up for VoiceOver. Check the following by hand.

- Jump between lists, text fields and links with the rotor. Open a link in a note and one in Quick Add, and listen for
  “link” while reading the line it is on.
- Turn the text size in Settings → Appearance up and down.
- Follow Tab, Shift-Tab, F6 and Shift-F6. Check the ring
  and spoken focus agree after closing a sheet, deleting a row and moving past the first screen of a long list.
- Use arrows in the sidebar, a list and a calendar. Try Command-Up and Command-Down to reorder, Command-Return
  to toggle a row in the selection and Control-Return or Shift-F10 to open its menu. Escape should return
  you to the app. In a detail, try Page Up and Page Down, edit the note and remove a subtask.
- Add, complete and delete a to-do. Listen for a single announcement for each change. Check typing in Search
  and Quick Add, including a name with accents or emoji, and switch pages in Settings.
- With the app running, check both appearances with Reduce Motion, Increase Contrast and Reduce Transparency.
  Check Full Keyboard Access separately. The automatic tests use simulated display options and leave the Mac's
  settings alone.

For Voice Control, turn it on in System Settings → Accessibility and start the scratch app. It works with the names and
actions made for VoiceOver, so it should need nothing of its own. This has not been tried yet. Check by hand:

- "Show names" puts a name on every button, checkbox, list and to-do. "Show numbers" helps with whatever has none.
- "Click Today", "Click Add", "Click Star" and "Click Paint the hallway" do what a click does. What is written on a
  control is what can be said, also in German.
- "Click Search" and then dictating fills the field, and so it goes in the add bar, a title and a note.
- In Settings → Appearance, "Click Dark" and "Increment Text size" work. "Click" and the words of a link in a note open it.

## Look at it

These draw pictures without opening a window. The to-dos in them are made up. Each takes the folder to write to, which has to exist:

| Command | What it writes |
| --- | --- |
| `blood run --release zonu.shot.main -- DIR` | The window in every state, light and dark, as PNG |
| `blood run --release zonu.shot.main -- DIR detail` | Only the pictures whose name starts with `detail` |
| `blood run --release zonu.shot.main -- DIR all de` | The same in German. `long` instead of `de` draws every text out by two fifths, to see what the next language would need |
| `blood run --release zonu.quick_shot.main -- DIR` | Quick Add. `de` and `long` after `DIR` work here, too |
| `blood run --release zonu.paper.main -- DIR` | A printed list, as PDF |
| `blood run --release zonu.artwork.main -- DIR` | The icon, the wallpapers and the sounds |

To see what a change does to the look, write the pictures before and after it into two folders and compare them: `diff -rq before after`.

Before a release, use `blood run --release zonu.pace.main` to compare two states on one Mac, and `zonu.note_pace.main` for a note of 10,000 lines. See [benchmarks.md](benchmarks.md) for published numbers.

## By hand

The headless tests don't reach what belongs to macOS: menus, the print dialog, dropping files, notifications, input methods, sound. When a change affects
one of these, try it in the app. Notifications only work from `Zonu.app`, and not in a temporary folder such as `/tmp`, so build it with `./mac/bundle.sh` first and start it with

    build/Zonu.app/Contents/MacOS/zonu

from a Terminal in which `ZONU_HOME` is set (for German, whatever the Mac speaks, add `-AppleLanguages "(de-CH)"`), or `ZONU_NIGHTLY_HOME` for Zonu Nightly. Opened from the Finder, it wouldn't know about `ZONU_HOME`.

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
