# Choosing a Dock icon in Zonu

**Offer “Dock icon while running” and show the same picture in About.** Keep one permanent, signed app icon. Save an
ID in Zonu’s existing preferences and ask AppKit to show the selected image after the window is ready. This needs
no installer, helper, permission, new framework or extra launch read. A user looking for a different icon in Finder
or a permanently changed pinned tile would be disappointed. Do not offer a system-wide “Change app icon” setting.

Tested 30 December 2026 on Apple M5 Max, macOS 27.3 (26C62), SDK 27.3, with release builds of Zonu at
`419feb2` plus the [isolated patch](icon-lab/prototype.patch). The two existing drawings stand in for choices.
Keep Nightly’s identity distinct in the finished set. Neither macOS 15 nor 26 was run here.

| Default | Blue | Reset to Default | Settings → About with Blue |
| --- | --- | --- | --- |
| ![Red, badge 1](icon-lab/first.png) | ![Blue, badge 1](icon-lab/chosen.png) | ![Red again, badge 1](icon-lab/last.png) | ![Blue in About](icon-lab/about.png) |

These are crops of the running scratch app and its actual Dock tile. The badge stayed at 1. No Dock preference changed.

## What people will see

“Default” below means the icon macOS would normally display for this installation, including any user customisation
macOS already honours. Closing Zonu’s window keeps the process alive.

| Surface | While running, after choosing Blue | Before launch and after ⌘Q | Evidence and limits |
| --- | --- | --- | --- |
| Dock | Blue, including when the window is closed. On relaunch the default can appear briefly first. | Expect default if pinned or kept in Recents, otherwise no tile. | Live change and reset observed. Apple describes the override as temporary. Did not pin a copy or change Recents. A cached tile may lag. |
| ⌘Tab | May follow the live Dock image. Do not guarantee it or depend on it for identification. | No running entry. | [EFL reports it follows](https://www.mail-archive.com/enlightenment-devel%40lists.sourceforge.net/msg115005.html). Apple promises only the Dock. Event posting was unavailable, so no direct switcher observation. The public process icon stayed red, which does not establish what the switcher draws. |
| Finder .app and aliases | Default. Alias retains its arrow or own custom icon. | Same. | Read the .app and a real bookmark-file alias through [NSWorkspace](https://developer.apple.com/documentation/appkit/nsworkspace/icon%28forfile%3A%29) in a separate process. Both unchanged. No Finder window automation. |
| Spotlight app result | Expect the indexed default. | Same, subject to indexing and caches. | No file or registration change. The scratch location did not yield a bundle ID in `mdls`. Search UI unverified. |
| macOS reminder banner and Notification Centre | Expect the system’s app identity. No supported way here to request the chosen tile. | Existing notices remain system-owned. This Zonu sends no new reminders while quit. | `main.blood` sends title and body via Blood’s UNUserNotificationCenter bridge. [Apple’s notification guidance](https://developer.apple.com/design/human-interface-guidelines/notifications/) distinguishes ordinary notices from communication avatars. No permission prompt or banner test. |
| About | Blue, by explicitly using the chosen image in Zonu’s own Settings → About. | No panel. Next open reads the saved choice. | Observed. This is a Blood view, independent of the Dock setter. No reason to change the small in-window brand mark. |

The file and [NSRunningApplication.icon](https://developer.apple.com/documentation/appkit/nsrunningapplication/icon)
rendered to the same red 128 px PNG (SHA-256 prefix `c09b561687e3`). The alias with its arrow gave
`e1e8d78eaea2`. File and alias matched before launch, at Default, Blue, About and reset, and after exit. The
running-process sample was taken at each of the four live stages. Treat these as API measurements, not screenshots
of every consumer.

## Which macOS mechanism

- **Use [NSApplication.applicationIconImage](https://developer.apple.com/documentation/appkit/nsapplication/applicationiconimage).**
  AppKit scales an NSImage for the running app. Set it on the main thread only when the choice changes. Set it to
  `nil` to reset. Leave [dockTile.badgeLabel](https://developer.apple.com/documentation/appkit/nsdocktile/badgelabel)
  with the existing due-count code. Default at launch requires no setter.
- **[NSDockTile](https://developer.apple.com/documentation/appkit/nsdocktile)** can instead draw a custom content
  view followed by `display`. Useful for live content, extra drawing and invalidation work for a static picture.
  It gives no file icon or persistence. **[NSDockTilePlugIn](https://developer.apple.com/documentation/appkit/nsdocktileplugin)**
  is the public way to customise a tile while the app is absent. A prepackaged, separately signed plug-in named
  in Info.plist loads into a system process at login or when added to the Dock. It would need its own safe, small
  channel-specific preference, change coordination, and update/reload testing. Never give such a process the
  to-do book. It solves only the offline Dock case. No plug-in installed or tested.
- **Reject [NSWorkspace.setIcon](https://developer.apple.com/documentation/appkit/nsworkspace/seticon%28_%3Aforfile%3Aoptions%3A%29)**
  on Zonu. It needs a writable target. On an empty scratch directory the call succeeded, set the FinderInfo
  custom-icon bit (`04 00` at offset 8), and created an invisible `Icon\r` file with zero data bytes, 32 bytes
  of FinderInfo and a 54,174-byte resource fork. That is a write inside the target directory. A bundle is a
  directory. We never called this on a signed app. Hand-writing these files or attributes has the same problems.
  A separate alias can have its own icon but cannot change the app, existing aliases or all search results.
  Even a customisation tolerated by a particular verifier belongs to the old directory and can vanish on replacement.
  Apple DTS [warns about this fragility](https://developer.apple.com/forums/thread/811273).
- **Asset catalogs and Icon Composer** can supply artwork and system appearance variants. They do not give AppKit
  a runtime alternate-icon selector. Apple's [alternate-icon sample](https://developer.apple.com/documentation/xcode/configuring-your-app-to-use-alternate-app-icons)
  sets alternate asset names at build time, then calls [UIApplication.setAlternateIconName](https://developer.apple.com/documentation/uikit/uiapplication/setalternateiconname%28_%3Acompletionhandler%3A%29).
  Apple’s platform metadata lists Mac Catalyst for the UIKit method. It omits native macOS for that method,
  [CFBundleIcons](https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundleicons)
  and [CFBundleAlternateIcons](https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundleicons/cfbundlealternateicons).
  The 27.3 AppKit headers also have no alternate-icon setter. Keep `CFBundleIconFile = Zonu` and `Zonu.icns`.

### Appearance and caches

For **macOS 15**, retain the traditional multi-size ICNS with the existing small-size drawings and transparent
margins. Dark window appearance alone is no reason to change the chosen design. **macOS 26** introduced
[icon and widget styles](https://support.apple.com/guide/mac-help/change-appearance-settings-mchlp1225/26/mac/26)
independent of window appearance. Default, Dark, Clear and Tinted can change how an app is rendered. The
[system icon pipeline](https://developer.apple.com/design/human-interface-guidelines/app-icons/) supports masking,
layering and generated variants. [Icon Composer](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer)
lets a designer tune default, dark and mono and compare 26 with 27. A temporary flattened NSImage supplies
none of those layers. Do not promise matching tint, material or corner treatment. Use a finished transparent
tile at the same optical size, check for double margins, and let `nil` restore the system rendition.

[Apple DTS notes extensive caching](https://developer.apple.com/forums/thread/783646). A
[Tahoe implementation report](https://jobs.granola.so/blog/so-you-think-its-easy-to-change-an-app-icon)
describes a stale Dock fallback after mixing a Finder override and reset. There is no documented per-version cache
invalidation deadline. This probe saw live reset without intervention on 27.3. Never rewrite appearance preferences,
restart the Dock, touch Launch Services registrations, invalidate shared caches or assume every surface refreshes together.

## Persistence, signing and updates

1. Add `dock_icon: u64 = 0` to `Prefs` in `core/model.blood`. Use permanent IDs from a fixed table, never an
   array index that can be reassigned, a translated name or a path from JSON. Existing `zonu.json` files with no
   field open with Default. Unknown IDs display Default. A missing or undecodable resource falls back to `nil`.
   In production update the picker and About to reflect any load failure. Preserve the stored ID on a transient error.
2. Change the field with a short `DockIcon` arm and the normal dirty/save path. Use the existing per-channel home,
   separate for `nu.zo.app` and `nu.zo.app.nightly`. Moving the app, reinstalling with the same book, or replacing
   the app keeps the choice. A new book starts at Default. A restored book restores its choice. Reset saves 0,
   invalidates pending work and passes `nil`. Never clear someone’s Finder customisation.
3. Put read-only resources in Contents/Resources **before** `mac/bundle.sh` signs. No runtime edits to Info.plist,
   ICNS, assets, extended attributes or signature. [TN2206](https://developer.apple.com/library/archive/technotes/tn2206/_index.html)
   covers sealed resources and nested code. [QA1940](https://developer.apple.com/library/archive/qa/qa1940/_index.html)
   explains signing failures from resource forks and Finder information. It does not establish that every post-sign
   Finder change fails every check.
4. Fetched and read `origin/t3/zonu-updater-app` at
   [ee1b7dd](https://github.com/weleo/zonu/tree/ee1b7ddf4c8606cf64b15a9ae04edbddb62e1812).
   [updates.blood](https://github.com/weleo/zonu/blob/ee1b7ddf4c8606cf64b15a9ae04edbddb62e1812/updates.blood#L157-L196)
   locks, verifies installed and staged copies, exchanges directories with `Fs.exchange`, rechecks identities and the
   new app, and can reverse on failure. [mac/update.swift](https://github.com/weleo/zonu/blob/ee1b7ddf4c8606cf64b15a9ae04edbddb62e1812/mac/update.swift#L226-L248)
   checks strict validity, nested code, Developer ID, team, notarisation, identifiers and build. Archive extraction
   discards xattrs. The book is outside both directories and separate from updater settings. No updater changes needed.

**Tested boundary.** Two hardened ad hoc bundles with one random scratch identifier and different build numbers
passed `codesign --verify --deep --strict`. Blue survived saving, a new process, moving to a subdirectory and a
same-volume `renamex_np(RENAME_SWAP)` with `ready-2`. The file paths and SHA-256 hashes inside each bundle matched
the originals at the exchanged locations. Strict verification passed again. Reset wrote 0. This exercises the swap
primitive, not the updater’s trust checks. The ad hoc copy was rejected by `spctl --assess` as expected.
No Developer ID, notarisation submission or Gatekeeper exception was used. For release, test an actual quarantined,
[notarised](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution)
pair before and after a real update in disposable 15 and 26 environments. Also inspect pinned and Recent tiles,
⌘Tab, Spotlight, a permitted notification, VoiceOver speech, appearance variants and rollback there.

## Launch cost

**Defer restoration until after the first window and its pictures.** In `main.blood` the first turn uploads the
pictures and invalidates Main. The next completed turn queues work only for a non-default ID. The prototype
delays that work by 120 ms, decodes a single 256 px PNG on a utility queue with ImageIO, then sets the NSImage on
the main queue. A generation counter discards stale completions, including after reset. Picker changes skip the
delay. Default needs no timer. The trade-off is a brief glimpse of the normal icon on launch.

| Warm median in ms | Field absent | Blue saved |
| --- | ---: | ---: |
| Spawn to visible main window | 200.20 | 202.13 |
| Spawn through next turn and scheduling | 210.73 | 214.57 |
| Scheduling alone | no work | 0.0026 |
| Main-thread image creation and setter, later | no work | 5.23 |
| Spawn through setter return | — | 346.64 |

[Raw timings](icon-lab/times.csv) from 30 launches per case, same release binary and starter book, four warm-ups
discarded, 15 blocks of absent / Blue / Blue / absent, 250 ms between processes. Direct executable spawn, Quick Add
registration disabled in both. A parent sampled on-screen windows for that PID every ~3 ms, requiring width >400
and height >300 pt. Both clocks used Darwin CLOCK_UPTIME_RAW. This measures window discovery, not first photon
or a cold Finder launch. Setter return is not a Dock paint timestamp.

A [clean reproduction](icon-lab/repeat.csv) with the optional AX hook present, under `nice -n 12`, ran another
30 per case. The window medians were 275.15 ms absent and 270.76 ms Blue. The difference reversed sign.
The later main-thread setter took 7.52 ms. Do not pool runs with different scheduling priorities.

The first run’s 1.93 ms difference in window medians is small compared with the spread (middle halves 182–217 and 186–235 ms).
Resampling the 15 whole blocks with replacement 10,000 times (Python Random seed 1, percentile interval for
Blue median minus Default median) gives roughly −10 to +23 ms. **No launch penalty resolved here.** This cannot
prove a zero cost or exclude small regressions. Scheduling and the later setter are measurable. Retest on a quiet
machine with the final assets. A [first attempt](icon-lab/direct.csv) loading a 512 px PNG synchronously at the
same turn cost 24.57 ms median on the main thread (20 per case, no window sampler). Avoid that path. These are
engineering measurements for this branch only.

## Settings and artwork budget

<img src="icon-lab/picker.png" width="520" alt="General settings showing two live icon choices, with Blue checked">

The scratch General page has room for two choices. The updater branch uses that space. For six to eight, give
**Settings → Icon** its own tab with an accessible label. The 480 × 240 pt content area fits two rows of four
equal buttons, each with a live preview, name and independent focus ring. Use a check and outline for the current
choice. Keep the default first. A sketch with provisional names follows.

```text
Dock icon while running                 Dock-Symbol bei laufender App

[✓ Default] [ Blue ] [ Lake ] [ Pine ]  [✓ Standard] [ Blau ] [ See ] [ Wald ]
[  Sun    ] [ Moon ] [ Snow ] [ Ink  ]  [  Sonne   ] [ Mond ] [ Schnee ] [ Tinte ]
```

Keep the ID, resource and both names together. All new picker text in the patch lives in
`view/icon_picker.blood` in `WORDS`, with a compile-time language switch for this probe only. Connect the final
table to the parallel localisation work. No design proposals are implied. Use `view/look.blood` for production
metrics and colours. Only upload previews on opening Settings. Reuse the selected picture in `view/settings.blood`
for About, which currently takes just one upload from `host.hang_icon`.

Use Tab and Shift-Tab in reading order, Return or Space to select, and Escape to close. Group the choices and
announce name and selected state, with decorative images. Keep focus on selection. The Blood test drove Tab to
Blue, Return to choose, pointer reset, absent field and an unknown ID. All ten settings tests passed. An in-process
AppKit probe found both AX buttons with their titles and selected flags, successfully invoked
`accessibilityPerformPress` on Default and saw selection reverse and 0 saved. We did not activate VoiceOver or listen to speech. Check spoken output, Space and reverse navigation on the full grid and keep the visual tick out of speech.

**Size estimate** uses the actual Stable and Nightly drawings from `zonu.artwork.main`. Counts assume the default
is one of the six to eight, so five to seven additions. Decimal KB and MB, artwork only.

| Per extra design | Measured bytes each | Added for five to seven |
| --- | ---: | ---: |
| 256 px PNG, recommended first | 21,464–21,902 | 107–153 KB |
| 512 px PNG if detail demands | 47,921–48,186 | 240–337 KB |
| Full iconutil ICNS | 336,207–347,210 | 1.68–2.43 MB before compression |
| SVG source, deflated separately | 2,188–2,298 | 11–16 KB plus rendering code/time |

A 256 px PNG scarcely shrank under deflate. Budget about 4–6% over 2.6 MB, roughly **2.71–2.75 MB** before new
code, signing and disk-image overhead. For six to eight *additional* designs count 129–175 KB. Reuse the same art
for preview, About and Dock. Avoid duplicate PNG sizes, palettes baked into entire ICNS families and full catalogs
per design. If the final drawings share Blood geometry, measure rendering only the selected design off the launch
path using the existing renderer. That could be smaller. Compare finished compressed images and inspect magnified
Dock edges before committing to it.

## Repeat the proof

Run `bash docs/icon-lab/reproduce.sh` in this branch on a logged-in Apple silicon test Mac when the speed suite
is idle. It creates a fresh ignored directory under `build`, extracts the pinned source, applies only the lab patch,
sets both scratch homes, signs local copies, and leaves CSV and icon samples there. It repeatedly opens and closes
scratch windows. It never installs or pins a copy. The shell, Python, C sampler and AppKit observer are test tools
only. The first timed build preceded the optional AX inspection hook. The script includes that hook, which runs separately.
For a manual picker test in that new directory, run
`ZONU_HOME="$PWD/home" ZONU_NIGHTLY_HOME="$PWD/night" ./IconLab.app/Contents/MacOS/probe` and open Settings with Command–Comma.
The automatic tour expects Default at the start. The script does not capture the desktop or change system settings.
