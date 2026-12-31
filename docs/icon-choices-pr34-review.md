# Review of PR #34: five Dock icons in Settings

**Update: approved at `d7046ea`.** See [the recheck](#recheck-of-d7046ea) at the end. What follows is the first review.

**Needs changes: two small fixes in `mac/icon.m`.** The Dock shows the four new icons in the wrong colours, and every
switch to one of them leaks about 2.6 MB. Everything else works as agreed, so a check of those fixes is enough before merging.

Reviewed on 30 December 2026: `d2ea357`, based on `2579f27`. It merges cleanly into `main` at `d8bdee6`.

## Fix before merging

### 1. The four new icons are too light in the Dock

`mac/icon.m:13` labels the pixels `NSCalibratedRGBColorSpace`, which AppKit reads as “Generic RGB”. Blood's pixels are
sRGB, so AppKit converts colours that were already right. Settings and About show the correct ones, so the Dock doesn't
match the picture people pick.

| The same pixel at 256 px | Design | Given to the Dock | With the fix |
| --- | --- | --- | --- |
| Sail, water | `2d88b0` | `369bbe` | `2d88b0` |
| Alpenglow, ribbon | `8a6fbf` | `9c86cb` | not run |
| Graphite, mountains | `30363f` | `3f4750` | not run |

The difference is also visible in captures of the real Dock. Night lake is unaffected, because it uses the app's own icon.

Fix, after the `memcpy` in line 16:

```objc
rep = [rep bitmapImageRepByRetaggingWithColorSpace:NSColorSpace.sRGBColorSpace];
```

### 2. Every switch to a new icon leaks about 2.6 MB

`mac/icon.m:4-20` has no autorelease pool, and Blood's main loop doesn't release what AppKit leaves behind there.
`zonu_ax_attach` in `mac/access.m` already has a pool for the same reason. Each run below made 20 changes in Settings,
then closed it and waited about five seconds:

| Run | During the 20 changes | After closing Settings |
| --- | --- | ---: |
| This PR, switching icons | 281 → 336 MB, about 2.6 MB each time | 142.5 MB |
| Control: switching Settings pages | 281 → 286 MB | 91.9 MB |
| This PR with a pool, switching icons | 282 → 289 MB | 91.3 MB |

Fix: wrap the body of `zonu_dock_icon` in `@autoreleasepool { … }`.

A single saved icon costs about 3 MB when idle: 85 MB against 82–83 MB for Night lake. The pool doesn't change that,
and it seems a fair price. It applies only to people who choose another icon.

## Small things, not blocking

3. **Unused drawings ship in the app.** `art/icon_choices.blood:126-182` and the small branch from line 194 draw the
   16 and 32 px versions. The app only asks for `.Full` (`dock.blood:7`). Remove them; the design branch keeps them.
4. **`docs/parity.md:55` is out of date.** It lists the Settings pages without App icon.
5. **Capital letters.** The page is called “App icon” next to “Smart Lists” (`core/words.blood:336`). “App Icon” would
   match. If it changes, `CHANGELOG.md:28` should too.

## What I checked

**Dock icon**

- All five choices reached the real Dock, and the badge stayed. Night lake brings back the original.
- The choice survives closing Settings and a restart. Restoring a backup with Sail saved, over a book with Night lake,
  changed the Dock at once.
- The updater isn't touched. By reading: the choice is saved before the app restarts, and the new copy applies it like any
  other launch.

**Launch and memory**

- With Night lake, launch does no drawing and never calls AppKit's setter. By reading, another icon is set only after the
  window's pictures are up, without a timer or thread.
- Previews are released on leaving the page and go with the window when it closes. I didn't time the launch again.

**Nightly**

- With a book that has Sail saved, Nightly kept its blue icon, showed no App icon page and left the saved number alone.
- Its Settings arrows skip the page in both directions, covered by a test.

**Settings**

- AppKit reports one group, “Dock icon” or “Dock-Symbol”, holding five radio buttons with the right names and states.
  Pressing them through accessibility works.
- Tab, Shift-Tab, arrows, Space and Return are covered by a test. I didn't press real keys.
- The German is natural, has no ß and fits. “See bei Nacht” matches the wallpaper's name.
- About shows the chosen icon.

**Artwork**

- The five drawings match the final designs pixel for pixel at 16, 32, 64, 128 and 512 px.
- Pines, Belfry and Fireflies are gone.
- Everything `zonu.artwork.main` makes for the stable app, including its icon, is byte-identical to the base.

**Bundle**

- After switching icons, every file in the bundle was unchanged and the strict signature check passed. No new dependency.

**Repository checks**

- `blood check` passes, `blood lint` has 0 findings and all 642 tests pass. The changelog line is there.

## Not tested

- macOS 15 and 26, and tinted or clear Dock styles
- spoken VoiceOver output
- a real update between two notarised builds
- a pinned Dock tile after quitting
- launch time

## Also noticed, not from this PR

`tools/access.sh` doesn't build. It leaves out `tools/`, which `core/offer.blood:119` now needs. This PR changes neither.

## How I tested

I used release builds on macOS 27.3 with scratch folders and scratch bundle IDs. A probe added only to those copies pressed
the controls and read the icon back. Memory is the process's physical footprint, with other work running on the Mac. Some
launches read 97–264 MB instead of about 85 MB, whichever icon was saved, so I compared typical values.

## Recheck of `d7046ea`

**Approve.** Both fixes work and all three smaller points are done. I found nothing new.

- **Colours:** at three sampled points per icon, what the Dock receives now matches the design for all four new icons,
  give or take 1 of 255. Sail's water is `2d88b0`. Night lake still resets to the app's own icon.
- **Memory:** 20 switches no longer add up. In three of four runs the app settled at 89–91 MB after Settings closed, the
  same as switching pages (92 MB). The fourth still read 268 MB when it ended. That is the jump in graphics memory
  described above, and it stayed flat while switching too.
- **Unused drawings:** the 16 and 32 px versions are gone. The five icons still match the final designs pixel for pixel
  at 128 and 512 px.
- **Wording:** “Dock Icon” and “Dock-Symbol” with their two short sentences read well and fit. The accessibility group,
  names and states are right in both languages. The changelog and `docs/parity.md` match.
- **Bundle:** files and strict signature are unchanged after switching icons.
- **Checks:** `blood check` passes, `blood lint` has 0 findings, all 643 tests pass and GitHub's check is green.
- **Merge:** the branch already contains `main` at `d8bdee6`, so it merges cleanly.

I didn't repeat the Nightly and backup runs, because their code hasn't changed. The list under “Not tested” still stands.
