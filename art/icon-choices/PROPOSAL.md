# Zonu App Icon Choices — Proposal A

Eight candidate app icons for Zonu (including the unchanged current default), drawn in Blood as SVG in [`art/icon_choices.blood`](../icon_choices.blood). [`art/icon.blood`](../icon.blood) is untouched and its output remains byte-identical.

- **Large sheet (256 px, phone-readable):** [`out/contact-large.png`](out/contact-large.png)
- **Small-size & Dock sheet (64, 32, 16 px + 4× pixel grid in Light and Dark Dock):** [`out/contact-small.png`](out/contact-small.png)

## The eight choices

1. **Night Lake** (*Nachtsee*) — The current default icon, unchanged (`zonu.icon.draw(.Stable)`): red swallowtail bookmark with white tick over a still midnight lake, fir shore, stars and water rings.
2. **Alpine Dawn** (*Morgensee*) — First light at the mountain lake: periwinkle-to-apricot sunrise sky, rising sun with vertical water shimmer, jagged alpine peaks and a deep rose-berry swallowtail bookmark.
3. **Pine Mist** (*Tannennebel*) — Echoes the *Pine mist* wallpaper: four receding layers of misty sage-green Norway spruces rising out of valley fog behind a deep forest-pine swallowtail bookmark.
4. **The Bell** (*Glocke*) — Celebrates Zonu's chime (*"I kept the bell"*): burnished brass swallowtail bookmark carrying a sculpted geometric ivory bell, surrounded by resonant concentric acoustic rings on deep warm plum-charcoal.
5. **Paper** (*Papier*) — The very plain choice: clean archival cream ruled notebook sheet with a fine vertical margin rule and Zonu's vermilion-red swallowtail bookmark.
6. **Workbench** (*Werkbank*) — Echoes the *Workbench* wallpaper: five oiled walnut planks with chamfered seams and subtle grain, flipping figure-ground polarity with a cream linen swallowtail bookmark, terracotta stitching and vermilion-red tick.
7. **Spark** (*Funke*) — The playful choice (*"Done sounds good"*): warm sunlit marigold burst with subtle geometric sunbeams, crisp four-point glints and a bright poppy-coral swallowtail bookmark.
8. **Graphite** (*Graphit*) — Quiet monochrome for understated Docks: matte charcoal-slate tonal mountain lake without stars, brushed silver-pewter swallowtail bookmark and chalk-white tick.

## How the family holds together

- **Shared macOS grid & silhouette:** Every candidate uses Apple's 1024 px grid with the exact 824 × 824 squircle tile (`100..924`, `r = 186`), matching rim stroke, and the hanging swallowtail bookmark (`296..728`, `side = 824`, `mid = 728`) with top fold highlight, stitched seam and soft layered drop shadow.
- **One world with Zonu's wallpapers:** *Night Lake*, *Alpine Dawn*, *Pine Mist* and *Workbench* tie directly to Zonu's existing and refreshed wallpapers (`art/scenes.blood` and the parallel wallpaper directions); *Paper* and *Graphite* echo Zonu's yellow-cream note surface and the proposed minimal light/dark (*Linen*/*Chalk* and *Slate*/*Graphite*) backdrops; *The Bell* and *Spark* speak to the chime and the joy of ticking something off.
- **Unmistakable separation from Zonu Nightly:** Nightly's icon is never offered here. Every stable choice keeps the two-point swallowtail (never Nightly's single downward point), avoids cobalt/royal blue ribbons, and omits the crescent moon.
- **Colour-blind & appearance resilience:** Candidates differ by luminance polarity, horizon geometry and motif rather than hue alone — e.g. bright ground vs dark ground (*Paper*/*Spark*/*Pine Mist* vs *Night Lake*/*The Bell*/*Graphite*), light ribbon with red tick (*Workbench*), bell emblem instead of tick (*The Bell*), horizontal planks (*Workbench*), ruled lines (*Paper*), concentric circles (*The Bell*), radial beams (*Spark*) and layered conifers (*Pine Mist*). Every tile carries a calibrated edge rim so light tiles hold crisp edges on a Light Dock and dark tiles stay clear of a Dark Dock (`#1c1f22`, luminance > 60 verified by test).

## Small-size craft (64, 32 and 16 px)

Following `art/icon.blood`, every candidate has dedicated `Small` (32/64 px, on a 32-unit grid) and `Tiny` (16 px, on a 16-unit grid) drawings:

- **Whole-pixel outer edges:** Verified by automated test (`small sizes of every choice have outer edges on whole pixels`) with zero alpha bleed outside the standard squircle (`no choice bleeds outside the standard squircle mask`). Because Blood's SVG renderer does not apply `<clipPath>`, all planks, ruled lines, conifer ridges, acoustic circles and sunbeams are clipped analytically in Blood math.
- **16 px legibility:** Every `Tiny` drawing uses stair-stepped whole-pixel swallowtail columns (`4..11`) and a 6-column pixel-aligned tick — except **The Bell**, which uses a custom symmetric 6 × 6 pixel bell silhouette (2 px crown, 4 × 3 px dome, 6 px flared sound bow, 2 px clapper) so it stays unmistakably a bell at 16 × 16 without blurring.
- **32 px simplification:** Fine seams, woodgrain and small stars drop away at `Small` while key signifiers remain (the rising sun in *Alpine Dawn*, layered firs in *Pine Mist*, two acoustic rings and a clear lip-to-clapper gap in *The Bell*, three ruled lines in *Paper*, two dark plank seams in *Workbench*, two corner glints in *Spark*, and lifted pewter contrast in *Graphite*).

## Added size budget (measured)

Zonu's current `Zonu.dmg` is ~2.6 MB. Below are exact measurements on this Mac for the **7 new icons** (since #1 *Night Lake* is already shipped):

| Packaging strategy | Measured / estimated | Added raw size (7 new icons) | Added `Zonu.dmg` (UDZO) | Notes |
| --- | --- | ---: | ---: | --- |
| **Runtime-rendered from Blood SVG (Recommended)** | Measured source/SVG; estimated binary delta | 37.9 KB source (`icon_choices.blood`) | **~15–25 KB** *(est. from 9.3 KB gzip-9 source / 24.3 KB gzip-9 SVGs)* | Reuses `svg.render` already linked in `zonu`; sets `NSApplication.applicationIconImage` at runtime (zero extra `.icns` files in the bundle). |
| Compact static `.icns` (16..512 px, omitting 1024 px `ic10`) | **Measured** (`iconutil` + `hdiutil -format UDZO`) | 1,204.9 KB (1,233,815 B) | **+1,018.9 KB** (+1,043,363 B) | Only needed if macOS `CFBundleAlternateIcons` static files are required in `Contents/Resources/`. |
| Full static `.icns` (16..1024 px, matching `Zonu.icns`) | **Measured** (`iconutil` + `hdiutil -format UDZO`) | 2,088.9 KB (2,139,065 B) | **+1,850.8 KB** (+1,895,204 B) | Nearly doubles the 2.6 MB DMG; avoid shipping 7 static 1024 px `.icns` files. |

Per-icon full `.icns` sizes (`iconutil -c icns`, 10 PNGs up to 1024 × 1024):

| # | Candidate | Full `.icns` |
| --- | --- | ---: |
| 1 | Night Lake *(already shipped)* | 339.1 KB (347,210 B) |
| 2 | Alpine Dawn | 346.8 KB (355,159 B) |
| 3 | Pine Mist | 318.5 KB (326,187 B) |
| 4 | The Bell | 325.2 KB (333,014 B) |
| 5 | Paper | 224.4 KB (229,778 B) |
| 6 | Workbench | 268.7 KB (275,139 B) |
| 7 | Spark | 293.1 KB (300,134 B) |
| 8 | Graphite | 312.2 KB (319,654 B) |

**Recommendation for implementation:** Keep `Zonu.icns` as the single static bundle icon (unchanged default), keep all alternate choices as Blood SVG code in `art/icon_choices.blood`, and render the user's chosen icon on demand at launch / selection via `svg.render` (~15–25 KB compressed in the DMG, < 1% of the 2.6 MB download).

## Files & how to regenerate

- **Blood SVG sources:** `art/icon_choices.blood`
- **Tests:** `art/icon_choices_tests.blood` (`blood test zonu.icon_choices_tests`)
- **Renderer CLI:** `tools/icon_choices.blood` (`blood run --release zonu.icon_choices_tool.main -- art/icon-choices/out`)
- **Contact sheet generator:** `art/icon-choices/sheets.sh`
- **Proposal notes:** `art/icon-choices/PROPOSAL.md`
- **Rendered PNGs & SVGs:** `art/icon-choices/out/<nn>-<slug>/<nn>-<slug>-{1024,512,256,128,64,32,16}.png` and `{full,small,tiny}.svg`
- **Contact sheets:** `art/icon-choices/out/contact-large.png`, `art/icon-choices/out/contact-small.png`
