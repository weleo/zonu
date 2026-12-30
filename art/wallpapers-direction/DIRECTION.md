# Zonu · Light at the waterline

**A set of small landscape prints.** Let the picture read from across the room in three or four shapes. Up close, let the light catch something particular to that place. A shelf of snow, a needle on a branch, a broken line on still water. Keep the broadest stretch of quiet behind the work.

[Original](before.png) · [New proof](after.png) · [Short list in daylight](window-light.png) · [Longer list at night](window-dark.png) · [Eight colour studies](studies.png)

![Night lake, second drawing](after.png)

## Night lake

Keep the same cream disc at 65.625% across, 22% down, radius 4.2% of height. Keep the blue hour, the saddle and summit from seeds 51 and 62, dark fir belt and waterline at 72%. Those are the things that should agree with the icon, website and link card at a glance.

The old lake reflected the stars but gave almost no hint of the moon. The new one has a gap in the trees directly below it. A few short strokes of ivory skip across the water there. When a long list hides the sky, the eye can still find the light. The distance comes from small changes in scale and atmosphere. The air washes out faint stars. Side-lit cuts break the high ridge, mist separates two foothills, and the nearest trees have asymmetrical tiers. The reflection samples the painted land, with shorter contrast, increasing displacement and horizontal glints. It needs no second image. Everything stands still.

![The original, for comparison](before.png)

### At the desk

![One to-do in the light appearance](window-light.png)
![A fuller list in the dark appearance](window-dark.png)

Both are Zonu's headless window at 1180 × 760 points and 2×, with an invented book, the regular 1600 × 1000 upload, and the existing dark overlay. The system traffic lights and outer mask are absent. The second view exposes a remaining problem. The disc peeks through two 2 pt gaps. In production, put a subtle continuous shade behind the occupied row stack so isolated bright fragments recede. Keep the open sky and the 2 pt rhythm. Never move the moon as the list grows.

## Inventory · 419feb2

Measured on Apple M5 Max, Blood 0.0.26, release builds. Times in milliseconds for painting RGBA, excluding PNG encoding, upload and presentation. The first time column is one run of `zonu.pace.main`. The next two are medians of seven interleaved runs of the painters in [print.blood](print.blood). Other work was running on the Mac. Treat these as local comparisons, not launch benchmarks.

| ID · English / German | Construction in [scenes.blood](../scenes.blood) | Tint | Wall, pace | Wall, median | Thumb, median |
|---|---|---|---:|---:|---:|
| 0 · Fernsehturm / Fernsehturm | Sunset glow, tapered shaft, sphere and deck between two roof rows, two low hills | #2F2A4A | 35.44 | 30.58 | 1.35 |
| 1 · Alpine dawn / Alpenglühen | Sun disc, three folded six-octave ridges, foreground firs | #3D4A73 | 31.85 | 30.15 | 1.26 |
| 2 · Pine mist / Tannennebel | Diffuse white glow, four overlapping sloped fir profiles with level haze | #1F3D3C | 32.92 | 30.30 | 1.38 |
| 3 · Night lake / See bei Nacht | Seeded star cells, moon, two ridges, firs, resampled reflection with two noise fields | #0D1A33 | 46.63 | 50.70 | 2.13 |
| 4 · Dunes / Dünen | Low disc, blue to apricot sky, four two-octave swells | #7A3F2A | 34.33 | 29.02 | 1.33 |
| 5 · Workbench / Werkbank | Six boards, bent rings and fibre noise, seam shading and vignette | #4A2C17 | 74.92 | 68.28 | 2.81 |
| Proof · Night lake | Original ridge plans plus [lake.blood](lake.blood) | unchanged | — | **38.38** | **1.80** |

The stock six thumbs together took 10.76 ms in pace. The seven-run median of their sums was 10.46 ms. The original and revised lake wall ranges were 46.86–52.93 and 35.40–46.32 ms. A single 6016 × 3760 proof painted in 689 ms. No claim about launch time follows from these numbers.

**How the wall gets there.** [main.blood](../../main.blood) forks the chosen painting while the window starts. On first hang [host.blood](../../host.blood) paints and uploads all six 342 × 200 thumbs inline, then the window joins the early job. A changed selection paints synchronously into a replacement image. [page.blood](../../view/page.blood) clips the wall below the title bar and to the right of the sidebar. It covers the page, including the area under an open detail card, at `max(pageWidth / 1600, pageHeight / 1000)` in points. The upper left stays fixed. The right or bottom falls away. In dark mode black covers 15% of Night lake and 50% of every other scene. The tint is also the ground under a missing picture.

**Pixels and bytes.** One RGBA8 wall is 6,400,000 B (6.10 MiB). A thumb is 273,600 B, six are 1,641,600 B (1.57 MiB). Total 8,041,600 B (7.67 MiB) for one copy of each. This excludes staging copies, row padding, driver caches and the rest of the window. The proof adds a temporary table of six floats per column, about 38 KB at 1600. A 1920 × 1200 export is 8.79 MiB decoded.

**What ships.** The recorded 0.2.0 DMG is 2,636,599 B. The wallpaper images contribute **zero bundled image bytes**. [bundle.sh](../../mac/bundle.sh) generates art but copies the icon, not the scene PNGs. The shared source is 14,085 B. In a disposable copy I built the release executable three ways, keeping the names, tints, overlays and window machinery. The control replaced only the paint body with a flat buffer of the same length. The trial routed ID 3 to the proof at the app's supported sizes. These are deltas for the set and the trial, including linker alignment. Shared code makes a per-scene byte split misleading.

| Build | Executable B | Mach-O __text B | gzip -n B |
|---|---:|---:|---:|
| Flat buffer | 4,369,602 | 3,461,104 | 2,199,748 |
| Current six | 4,386,161 | 3,471,472 | 2,209,296 |
| Six with trial lake | 4,402,736 | 3,486,128 | 2,216,154 |

That puts the existing painters at about **16,559 B** extra on disk and the trial at **16,575 B** more (+6,858 B compressed). Gzip gives a scale for comparison only. No new DMG was built. The review images in this folder add about 7 MB to the checkout and stay outside the app.

**Sources and rights.** The repository records its own procedural art in [parity.md](../../docs/parity.md) and the [MIT licence](../../LICENSE). The painters read no photos or external artwork. This proof reuses those plans and adds original Blood drawing and hand-drawn SVG paths under the same project licence. No stock assets, font files, external generators, brands, people or new dependencies. The UI proofs show Zonu's own chrome. [artwork.blood](../../tools/artwork.blood) writes all six 1920 × 1200 PNGs. [pictures.sh](../pictures.sh) calls it and assembles site and README imagery. It does not regenerate the separate gallery and hero crops. The site has five numbered full WebPs (0, 1, 2, 4, 5), six 160 × 100 JPEGs, and Night lake at 1280 × 800, 2080 × 1300 and 1120 × 1400 from a separate 3600 × 2250 master. Check both website crops, including the moonless tall one, before changing any brand asset.

## The six edits

All six originals were rendered at 1920 × 1200 and reviewed behind two to-dos in both appearances. All already add one shared random fraction to RGB before 8-bit truncation. I saw no broad contour bands in the native prints. Where patterns repeat, stronger noise would obscure the cause.

| Scene | What to keep and what to redraw |
|---|---|
| Fernsehturm | The void around the sphere and the low apricot light identify Berlin. Equal roof widths make the two distances read as toy blocks. Stagger ridges, party walls, chimneys and aerials against a warmer distant wash. Give only the left edge of the sphere a thin sunset reflection. Keep the sky clear under Add. |
| Alpine dawn | The three blue values recede well. The isolated pyramid and sawtooth trees lack scale and the sun lights no face. Cut a few snow ledges facing the right-hand sun. Lose the lowest ones in rose valley haze, group the near trees and darken the top blue slightly. |
| Pine mist | Strong atmospheric perspective, but four ranks of equally sharp triangles fill every gap. Let one pale valley open, vary the crowns and veil whole groups at their feet. Keep the light diffuse. The bright sage sky needs the most protection under the hint. |
| Night lake | The cream moon, saddle and navy base carry the identity. Uniform stars, geometric firs and a near-perfect dark mirror flatten it. Thin the stars near the light, overlap distinct banks and put the moon back into the water as broken glints. |
| Dunes | The apricot negative space is generous. Four horizontal ribbons and a hovering sun give little sense of wind or slope. Let two crests cross. Carry a narrow bright left lip into a cool lee face, with a few wind marks only on the nearest edge. Protect pale sky behind Add. |
| Workbench | The warm close view is a useful change of scale. Equal black seams compete with rows and the fibres look motion-blurred. Vary widths and cut, bend fine grain around one off-centre knot, feather a satin highlight from upper left and soften the joints. Keep the centre knot-free. |

## Eight additions

Read left to right, one pair per row. These are composition and colour studies, deliberately simpler than the finished lake. [Editable paths](studies.svg) · [Rendered board](studies.png)

![Eight proposed colour studies](studies.png)

| English | Deutsch (CH) | Light and composition |
|---|---|---|
| Bernina | Bernina | Cold winter morning. A red hut just above a snow fold, blue shadows and a single curving track. |
| Lavaux | Lavaux | October afternoon. Lake Geneva through saffron vine terraces. Narrow cypresses interrupt the diagonals. |
| Squall | Regenfront | Dark Atlantic headland. A pale beam cuts rain over a strip of green sea. Keep the whitecaps low. |
| Salt flats | Salzsee | Last pink light on a flooded salt pan. A low disc and almost level rose reflections afford a long rest. |
| Lemon grove | Zitronenhain | Midsummer shade. Close leaves frame warm reflected light. Two yellow fruits sit well outside the centre. |
| Arcade | Laubengang | An evening courtyard in plum shadow. Three receding arches cast long terracotta shapes across the floor. |
| Chalk | Kreide | Warm, almost plain paper. Two low-contrast curves catch indirect light at the edge. |
| Graphite | Graphit | Near-solid charcoal, just cooler at the top. No horizon, pattern or bright point. |

## How to keep the collection small and readable

1. **Draw for the visible rectangle.** At 900 × 520 the page is 666 × 480 with the 40 pt test title bar. At 1180 × 760 it is 946 × 720. Both lose the right edge. I also rendered 900 × 1050, which loses the moon and glints, and 1750 × 620, which loses the lake entirely. For a tall page, slide the crop to put the moon at about 70% of the visible width. For a wide page, keep the waterline at 72% of visible height and extend the ridges and sky sideways. Use height units for the round disc, give new terrain a bounded amplitude and place its focus relative to page width. Let the picture continue behind detail. Never stretch a circle or pan when a task opens.
2. **Protect the text.** The sidebar and active cards have their own surfaces. Nominal title contrast is 13.49∶1 light and 11.50∶1 dark. Completed cards fade to 75%. Quick Add has its own opaque window. The vulnerable part is the inline Add hint (62% white on 54% black). In the 2× light screenshots, approximate strong-stroke contrasts were 9.9, 5.5, **2.8**, 12.8, **3.9**, 7.2∶1 in ID order, and 12.8∶1 on the proof in both modes. I compared the brightest hint pixel per column in x 518–812, y 132–157 to the bar at y 121, then took the 90th percentile of the ratios using sRGB relative luminance. This estimates solid strokes, not a worst-case certification. Target at least 4.5∶1 for ordinary text. Increase the hint's glass density over pale art, soften the top tenth, and test pills, completed rows and stars on the lightest crop. Give each new scene a dusk value judged in the window. Keep dark graphite dark without crushing it further.
3. **Spend pixels only on the chosen scene.** Resizing the current texture cannot restore detail. At 6016 px across it enlarges 3.76×. Keep a fast first paint. On a worker, after resizing settles, repaint for visible backing pixels including display scale. Use the current wall until replacement, cancel stale jobs, then discard old buffers. Precompute horizons by column. Quantise with deterministic one-level dither at final resolution and use pixel coverage on edges. Suppress subpixel needles and glints in thumbnails. Inspect at 1× and 2× for stepping, repeated seams and moiré. No continuous animation.
4. **Budget for large displays explicitly.** A full RGBA8 texture at 5120 × 2880 costs 56.25 MiB, at 6016 × 3384 it costs 77.66 MiB. A full 16∶10 master at 6016 wide costs 86.29 MiB before upload. I inspected that native master and a 1∶1 forest crop. The app still uses the old fixed texture. For production test a lower-resolution continuous-tone sky and fog under native-resolution ridges, star and tree masks, plus water strips. Tile the upload to bound temporary memory. Tiling alone does not reduce resident pixel count. Compare peak memory and frame time with one native visible texture before choosing. A 2560 × 1600 colour base alone is 15.63 MiB.
5. **Pay nothing at launch for unused pictures.** Append IDs 6–13, preserve IDs 0–5 and the old saved default. [sheets.blood](../../view/sheets.blood) uses integer `COUNT / 3` and 150 × 88 pt previews. Round the row count up, guard the last cell, scroll at minimum height and retain keyboard selection. Queue only visible previews on opening the picker, reuse a small set of slots and release them on close. Eagerly adding eight would reserve another 2.09 MiB plus painting time. Zero extra unused pixel buffers and no measurable launch regression are acceptance criteria to verify with repeated cold and warm launches.
6. **Keep code as the master.** Share sky, terrain, masks, grain and reflected-light routines. Budget under 100 KB additional compressed code for the whole collection, measured again on a packaged build before release. There is no visual case here for shipping several MB of bitmaps. Keep PNGs, SVG studies and site derivatives out of the bundle.

## Reprint locally

Run at the repo root with Blood 0.0.26. Everything below is offscreen. The first command writes the two 1920 × 1200 plates and the studies. The second writes both window proofs. The optional outputs stay in a scratch directory. In the timings, ID 6 denotes the trial lake only.

```sh
review=$(mktemp -d)
export ZONU_HOME="$review/stable" ZONU_NIGHTLY_HOME="$review/nightly"
out=art/wallpapers-direction
blood run --release zonu.print_lake.main -- "$out"
blood run --release zonu.proofs.main -- "$out"
blood run --release zonu.proofs.main -- "$review/originals" originals
blood run --release zonu.proofs.main -- "$review/frames" sizes
blood run --release zonu.print_lake.main -- "$review/native" sizes
blood run --release zonu.print_lake.main -- measure
blood run --release zonu.pace.main
```

This is a review branch. The shipped painter, window layout, saved preferences, website and release assets are unchanged.
