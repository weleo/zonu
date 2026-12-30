# Review: choosing a Dock icon in Zonu

**The approach is right. Build it, with four changes.** `NSApplication.applicationIconImage` is the correct call, and
“Dock icon while running” is an honest name for what it does. Before the build:

1. Draw the alternates from Blood SVG at 256 px, not from PNG files.
2. Drop the worker thread and the fixed 120 ms wait.
3. Decide what Zonu Nightly offers.
4. Correct two claims: the one on launch cost and the one on signatures.

Reviewed on 30 December 2026: `origin/t3/zonu-icon-choice-tech` at `16584b5`, against `origin/main` at `7855174` and
the updater branch at `ee1b7dd`. Measured on an 18-core Apple silicon Mac with macOS 27.3 (26C62) and other work
running. **I didn't run macOS 15 or 26 either**, so nothing here closes that gap.

## Issues, most important first

### 1. PNG files are the wrong source for the pictures

Zonu already links Blood's SVG renderer and draws its own icon with it at launch. I timed all 16 proposed drawings
through `zonu.brand.pixels`, 25 runs each, and built the app with each set linked in.

| For seven alternates | Added to a compressed disk image | To make one 256 px picture |
| --- | ---: | ---: |
| Blood SVG, Astra's set | **27.8 KB** (1.1% of 2.6 MB) | 0.23–0.33 ms |
| Blood SVG, Neon's set | **72.3 KB** (2.8%) | 0.28–0.69 ms |
| 256 px PNGs of Neon's set | about 134 KB (5%) | 0.5–0.6 ms warm, 7–10 ms the first time in a process |
| Full ICNS files | 1.9 MB (Neon's measurement) | not measured |

SVG wins on size and time. It also adds no file to the bundle, so nothing can be missing if somebody moves or
replaces the app while it runs.

The estimates on the design branches are too low. Astra's 7.5 KB counts compressed drawings only, and Neon's 15–25 KB
is a guess from source size. The compiled drawing code is what costs. Expect **about 30 to 75 KB**, depending on the
set. The technical proof's 11–16 KB for SVG has the same flaw, though it does say “plus rendering code”.

### 2. The setter is the cost, and it grows with the pixels

The proof blames its 24.57 ms on loading a 512 px PNG on the main thread. Most of that is AppKit's setter. In a small
test program I handed it ready-made pixels, with no file and no decoding, in eight processes per size:

| Picture | First call | Second call | `nil` |
| --- | ---: | ---: | ---: |
| 256 px | 11.2–12.7 ms | 5.2–5.8 ms | 0.1 ms |
| 512 px | 23.4–26.4 ms | 17.5–20.0 ms | 0.1 ms |

The setter has to run on the main thread, so a worker can't take this away. It only helps with a PNG's first decode,
and SVG doesn't have one. **Fix the size at 256 px.**
That covers a 128 pt tile on a Retina display. The “512 px if detail demands” row should go. Even at 256 px, the
setter can cost a frame, so it must never run before the first window is up.

### 3. The launch claim is stronger than the evidence

I recomputed every median from the CSV files and they are correct. The conclusion needs rewording:

- **The window timing can't show the cost.** The icon work starts after the window is visible, so a difference there
  would be noise. What needs measuring is the time just after it: first key, first click, dropped frames.
- **It isn't 120 comparable launches.** It is 60 with Default and 60 with Blue, in two runs that the document itself
  says not to pool.
- **The test is weak.** By block averages, the quieter run has Blue 8.0 ms slower, with a standard error of 4.6 ms.
  The other run has 1.1 ms, with 8.3 ms. The quieter run would reliably catch only about 14 ms or more.
- **There is no comparison with unmodified Zonu.** Both cases used the same patched program.

A fair wording: “The icon is set after the window appears, so it doesn't delay the window. Setting it then takes
about 5 to 12 ms on the main thread.”

### 4. Deferring is right, the 120 ms timer isn't needed

Setting the icon after the window is the right order. A [report from macOS 27.2.1](https://github.com/anomalyco/rune/issues/3049)
describes bare executables losing an icon set before launch had finished; bundled apps weren't affected.

The default icon stayed for 125–158 ms after the window in the first run and 143–312 ms in the second, on top of the
roughly 200–275 ms before the window. Most of the part after the window is the timer. With SVG, do this instead:

- On the first turn after the window's pictures are up, draw the chosen icon and call the setter, all on the main thread.
- No timer, worker, generation counter or decode error path. That also means less Objective-C.
- Do nothing at all for Default.

The glimpse gets shorter but can't disappear, because the Dock shows the bundle's icon as soon as the app starts.
Check the result with the speed tools before settling on it.

### 5. Nightly has no decision

The proof says to keep Nightly distinct but not how, and its “Blue” is Nightly's own drawing. That one must not ship as
a choice. If Nightly offered the stable alternates, the two apps could look the same in the Dock. **Leave the picker
out of Nightly at first**, and have Nightly ignore a saved choice, for example from a copied book. The two folders
already keep the saved choices apart.

### 6. `NSWorkspace.setIcon`: right to reject, partly for the wrong reason

The proof never tried it on a signed app. I did, on scratch copies of an ad hoc signed bundle and of a notarised
open-source app that I never launched. Results on 27.3:

| Check | After `setIcon` |
| --- | --- |
| `codesign --verify --strict` | **Fails**: “resource fork, Finder information, or similar detritus not allowed” |
| Gatekeeper (`spctl`), also with a quarantine flag | Accepted, “Notarized Developer ID” |
| Stapled ticket | Valid |
| The updater's own signature flags | Valid |
| All of these after removing the icon | Valid |

It doesn't invalidate the notarisation here. The better reasons against it: it writes into the installed app, needs
write access, fails strict verification, and disappears with every update because the updater swaps the whole bundle.

This also answers a question the proof leaves open. **Somebody who pastes their own icon in Finder's Get Info doesn't
block Zonu's updates**, but loses that icon at the next one. That belongs in the help text or release notes.

### 7. Smaller gaps

- **Launchpad is missing from the table.** It would keep the default icon on macOS 15. macOS 26 replaced it with the
  Apps view, where the same is expected. Neither was tested.
- **Dark, Clear and Tinted.** The chosen picture is flat, so on macOS 26 and 27 it won't follow those styles. The proof
  says so. It belongs in the acceptance test, since a full-colour tile may stand out in a tinted Dock.
  [VLC removed its own icon setter](https://mailman.videolan.org/pipermail/vlc-commits/2025-September/071934.html)
  on Tahoe because of visual glitches. Leaving Default alone, as planned, avoids that for most people.
- **Going back to an older version loses the choice.** An older Zonu opens the file and drops the field when it saves.
  I tested this with the settings type. It is harmless, but not in the write-up.
- **“No extra launch read”** isn't true with PNGs, which are read after the window. It is with SVG.

## Is there a supported way to change the Finder icon?

**No, not without touching the installed app.** I found no alternate-icon call in the macOS 27.3 AppKit headers. Apple
lists `setAlternateIconName` for iOS, iPadOS, Mac Catalyst, tvOS and visionOS, not for native Mac apps. The only other
route is a separately signed and notarised build per icon, which isn't worth it.

One supported extension exists: [NSDockTilePlugIn](https://developer.apple.com/documentation/appkit/nsdocktileplugin)
keeps a pinned Dock tile changed after quitting. Ghostty ships one, and
[Iris reportedly does too](https://daringfireball.net/linked/2026/07/08/escape-from-squircle-jail). It changes only
the Dock. It would add nested signed code that a system process loads. Ghostty's history notes that its plug-in is
sandboxed, so it probably couldn't read `zonu.json`. The proof is right to leave it out. Reconsider only if people
complain that a pinned icon changes back after ⌘Q.

## Signing and updates

I found nothing in the recommended design that threatens the signature, notarisation, Gatekeeper or the updater:

- Nothing in the bundle changes while Zonu runs.
- The choice is in the book, outside both bundles, and is saved before the swap on quitting.
- No updater change is needed. After an update the default icon appears briefly, as at any launch.

This comes from reading the updater code. The proof tested the swap call with ad hoc bundles, not a real signed update.
Test that once with a notarised pair.

## The settings picker

A page of its own with two rows of four works, and a sixth symbol fits the title bar. For the build:

- **Previews:** drawing all eight at 256 px takes about 2.4 to 3.2 ms in total, before upload. Draw them when the page
  first opens.
- **VoiceOver:** use `describe_radio`, as Zonu's other either-or choices do, not the prototype's selectable button.
  Say “Dock icon while running” once for the group, not in front of all eight names.
- **Keyboard:** Tab and Return are tested. Space, Shift-Tab and actual VoiceOver speech are not.
- **Names:** both sets have short English and German names without ß. For the heading I'd use **“Dock-Symbol, solange
  Zonu läuft”**. It reads more naturally than “bei laufender App” and matches the German app's reminder text.
- **Say the limit on the page:** “Finder and Spotlight keep the original icon.” / “Finder und Spotlight behalten das
  ursprüngliche Symbol.”
- **Saving and reset:** fixed IDs, default 0, unknown IDs shown as Default but kept. All sound.
- **Merging:** the German, accessibility and updater branches all change `view/settings.blood`. Build the picker after
  those, in its own file.

## Before release

Neither the proof nor this review covers these:

- macOS 15 and 26, including a pinned tile after quitting
- ⌘Tab, Spotlight and a real notification
- Dark, Clear and Tinted on 26 and 27
- VoiceOver speech and the full keyboard path
- one real update between two notarised builds
- launch with an alternate chosen, measured to the first key press

## How I measured

- **Size:** release builds of `419feb2`, the base of both design branches, with and without each set linked in. Each
  program was stripped, ad hoc signed and packed as a UDZO image. The base image was 2,317,783 bytes, Astra's 2,345,565
  and Neon's 2,390,114. These hold the program only, without the picker.
- **Setter:** an unbundled AppKit program, 400 ms after start. It is not Zonu, so treat the numbers as a guide.
- **Not read:** Apple's forum threads refused automated access, and the AppKit release notes for 26 and 27 weren't at
  the addresses I tried. The API answer rests on the 27.3 headers and Apple's reference pages.
