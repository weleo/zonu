# Light at the waterline

**Design review only · 14 procedural wallpapers for Zonu**

Start with [the six pairs](before-after.png) and [the eight additions](new-scenes.png). Then see [Lavaux with one task](windows/lavaux.png), [First snow with a longer list](windows/first-snow.png) and [Rain front in dark mode](windows/rain-front.png). The [window crops and picker](framing.png) use the same 1600 × 1000 wall as the app. Use the [pixel comparison](resolution.png) alongside the [6016 × 3760 print](night-lake-6k.png) for detail.

**Recommendation** — Keep Night lake as the default and offer all 14 after the performance and interaction checks below. Lead with Lavaux, Bernina and Rain front when showing the range. Linen and Graphite give people who prefer little visual movement two quiet options. At ca2220b the eight additions together accounted for about 52 KB of compressed code in the incremental builds. Keep the current wall budget. Leave website, icon and link-preview changes for a separate decision after approval.

## The prints

IDs 0–5 and stored preferences stay in place. The starter book still chooses 3. Open any English name for its 1920 × 1200 PNG.

| ID | English | Deutsch (CH) | Design |
|---|---|---|---|
| 0 | [Fernsehturm](scenes/scene-0.png) | Fernsehturm | The same slender tower rises from three streets of sunset haze, with a narrow observation deck and a few lit windows. |
| 1 | [Alpine dawn](scenes/scene-1.png) | Morgen in den Alpen | First light grazes the left summit. Cloud, three blue ridges and a ragged fir line recede below the pale sun. |
| 2 | [Pine mist](scenes/scene-2.png) | Tannennebel | Uneven stands of spruce emerge from pale green fog, with the deepest shadows near the lower edge. |
| 3 | [Night lake](scenes/scene-3.png) | See bei Nacht | A softly mottled moon, high wisps and a broken path of light sit over the familiar skyline, fir belt and shore. |
| 4 | [Dunes](scenes/scene-4.png) | Dünen | Dust catches the low sun. Wind ripples and narrow lit crests separate the four folds of warm sand. |
| 5 | [Workbench](scenes/scene-5.png) | Werkbank | Long fibres bend around two off-centre knots in the same six horizontal boards. |
| 6 | [Bernina](scenes/scene-6.png) | Bernina | Gold larches flank a turquoise Engadin lake beneath snow-dusted peaks. |
| 7 | [Lavaux](scenes/scene-7.png) | Lavaux | Terraced vines wrap around a sunlit shoulder above Lake Geneva, with the far Alps in mauve. |
| 8 | [Alpenglow](scenes/scene-8.png) | Alpenglühen | The last rose light stays on one snow face while the valley folds turn indigo. |
| 9 | [First snow](scenes/scene-9.png) | Erster Schnee | Snow weighs down the fir branches around an open clearing under a pewter sky. |
| 10 | [Rain front](scenes/scene-10.png) | Regenfront | Slanting rain crosses a slate lake. One opening in the squall lights the far shore. |
| 11 | [Spring blossom](scenes/scene-11.png) | Frühlingsblüte | Petals curl and open at different angles on two branches framing the blush and periwinkle hills. |
| 12 | [Linen](scenes/scene-12.png) | Leinen | Irregular strands of flax catch the light in short slubs over a warm, softly shaded ground. |
| 13 | [Graphite](scenes/scene-13.png) | Graphit | Fine mineral flecks and faint, broken planes of slate sit over a deep cloudy ground. |

## Surface revision

[Linen and Graphite at the app cap and enlarged](materials-detail.png) use one 1600 × 1000 wall. Linen lays individual threads at irregular intervals, each with its own lean, waviness, varying radius and bright slubs. Graphite layers rotated, warped noise at several scales with faint cleavage streaks and scattered mica. Neither material needs a separate scratch array.

I decoded the review JPEGs from `ca2220b` and inspected 400 × 300 crops at (700, 412) enlarged 2× with nearest-neighbour sampling. I repeated this on the new JPEGs. The grid was strongest in the old Graphite. Resampling the grain also left a 15 px rhythm. Both review singles now come from direct 1800 × 1125 renders encoded at quality 99. For the same pixels before compression see [Linen](crops/centre-12.png) and [Graphite](crops/centre-13.png).

| Strongest off-centre FFT magnitude / local median | Old JPEG | New JPEG | New lossless |
|---|---:|---:|---:|
| Linen, edge strength | 16.45× | 4.32× | 4.18× |
| Graphite, edge strength | 26.67× | 4.63× | 4.46× |
| Linen, luma | 4.97× | 4.99× | 5.78× |
| Graphite, luma | 5.02× | 4.63× | 5.43× |

Measured before enlargement. For the mesh, take absolute horizontal and vertical differences of sRGB luma separately, then report the larger peak. Opposite light and dark jumps can cancel in the luma spectrum. Subtract the mean, apply a separable Hann window and take the 2D FFT. Search frequencies ≥0.02 cycles/px and normalise each magnitude by the median in a centred 15 × 15 neighbourhood excluding the inner 5 × 5. The old edge maxima fell on the axes at four-pixel intervals. The new maxima are off-axis and close to the lossless controls. I saw no regular mesh in the new crops. JPEG remains lossy.

## What changes in the window

The lake uses the original mountain seeds, moon centre (65.625%, 22%), radius (4.2% of height) and waterline (72%). The sky blends in linear light with smooth transitions. Triangular dithering breaks up 8-bit steps. The bright stars fade to zero within their cells, a correction prompted by the 6K print. The brightest water strokes widen toward the viewer. Contrast and small detail concentrate at the edges and below most lists.

The view scales to cover without stretching. In a tall window it anchors horizontal overflow to the subject, including 60% for the tower and 65.625% for the moon. A wide window crops vertically around 31% for Night lake and 52% elsewhere. Opening a task leaves that framing alone. At 900 × 520 and 900 × 1050 pt the moon and water both survive. At 1750 × 620 the moon clears the Add bar but almost all the lake goes. For panoramas, extend the painted sides in scene coordinates within the same pixel budget. A full list will naturally cover part of the subject.

I checked the real headless window at 1180 × 760 pt, 2×, in both appearances with one open task and with eight open plus one completed task on each scene (56 captures). The sidebar and task surfaces stay separate from the painting. The inline Add hint now uses 79% white, up from 62%. Pale scenes get more black behind it and the small floating labels. Dusk is tuned per scene. The separate Quick Add panel has its own background.

Sampled light-mode Add contrast was about 8.0∶1 on Pine mist and 8.3∶1 on Dunes. The previous Linen revision measured 4.86∶1 in both short and long light-mode lists (previously 4.85∶1). These are spot checks of strong strokes on the rendered hint. For each column x=518…838 compare the brightest pixel at y=128…158 to the bar at y=119 in linearised sRGB, then take the 90th percentile. Anti-aliasing, other crops and custom list names vary. This is not an accessibility certification.

The 840 pt picker uses five columns, ceiling division and a guarded last row (5 + 5 + 4). The old integer division by three would have omitted two choices. A test clicks every tile at the 900 × 520 minimum. The sheet loads all visible tiles together on demand and releases their image handles on dismissal. The app labels remain English on this design branch. The review sheets include Swiss German for the localisation work.

## Release cost

Source counts are current. Executable, download and timing numbers below are historical measurements from `ca2220b`. The two new painters await release profiling.

Measured on Apple M5 Max with Blood 0.0.26. The baseline is the fetched main commit `7855174`. The arm64 release builds have the same output name, Zonu. Only code goes into the executable. All PNGs, JPEG parts and review tools stay out of the app.

| Bytes | Before | After | Change |
|---|---:|---:|---:|
| Painter sources including shared code | 14,085 | 112,774 | +98,689 |
| Release machine code, __text | 3,471,472 | 3,610,800 | +139,328 |
| Release executable | 4,386,161 | 4,535,217 | +149,056 |
| Executable compressed with gzip -9nc | 2,203,647 | 2,286,179 | +82,532 |
| Download, estimated from the 0.2.0 DMG | 2,636,599 | 2,719,131 | +82,532 (3.1%) |

The download estimate adds the gzip difference to the release manifest size. Actual disk image compression, signing and filesystem overhead can differ. No DMG was built. Of the painter sources, 4,812 bytes are shared. Host and view changes add 2,145 source bytes, giving +100,834 in production sources. Including tests and tools, the net Blood change is +107,817 bytes.

### Marginal cost by ID

Source is the dedicated file size. For the binary columns start with the new UI, catalogue and a flat fill (4,369,601 bytes, 2,194,641 compressed). Enable one paint arm at a time in ID order, rebuilding after each addition. The table shows successive differences. Shared helpers are charged to their first caller. Mach-O alignment can absorb several KB in an existing page, so read the machine-code column alongside the file delta. The last stage matches the complete release build byte for byte. The total above also accounts for removal of the previous painter.

Times are median milliseconds over seven passes of the release renderer, measured on a shared machine. Wall is 1600 × 1000, with the old time first where applicable. The last two columns time each new painter at 342 × 200 and at the actual 216 × 126 preview size. They exclude PNG compression, window setup and upload.

| ID and scene | Source B | __text Δ B | Binary Δ B | Est. DMG Δ B | Wall ms | 342 ms | 216 ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| 0 Fernsehturm | 8,251 | 15,104 | 16,560 | 13,728 | 40.0 → 84.2 | 3.56 | 1.43 |
| 1 Alpine dawn | 7,421 | 12,032 | 16,560 | 5,842 | 38.6 → 114.5 | 5.39 | 2.36 |
| 2 Pine mist | 7,371 | 10,304 | 16,560 | 7,571 | 39.3 → 88.6 | 6.31 | 2.39 |
| 3 Night lake | 9,994 | 10,880 | 64 | 8,520 | 55.6 → 69.9 | 3.05 | 1.27 |
| 4 Dunes | 6,019 | 6,208 | 16,512 | 1,498 | 37.6 → 66.1 | 2.14 | 0.93 |
| 5 Workbench | 3,943 | 4,224 | 32 | 2,391 | 83.7 → 108.9 | 5.17 | 2.11 |
| 6 Bernina | 11,724 | 16,320 | 16,576 | 10,047 | 105.5 | 5.00 | 2.22 |
| 7 Lavaux | 14,420 | 19,456 | 16,544 | 10,198 | 111.0 | 3.95 | 1.64 |
| 8 Alpenglow | 5,448 | 13,696 | 16,544 | 7,927 | 146.5 | 5.86 | 2.31 |
| 9 First snow | 11,993 | 17,216 | 16,560 | 12,153 | 56.1 | 3.11 | 1.35 |
| 10 Rain front | 6,557 | 8,064 | 16,544 | 2,772 | 81.8 | 3.19 | 1.29 |
| 11 Spring blossom | 10,580 | 11,008 | 32 | 6,733 | 63.2 | 3.27 | 1.52 |
| 12 Linen | 2,525 | 3,008 | 16,528 | 1,435 | 47.2 | 2.02 | 0.80 |
| 13 Graphite | 1,716 | 1,728 | 0 | 723 | 22.8 | 3.12 | 1.25 |
| All painters vs flat fill | 107,962 | 149,248 | 165,616 | 91,538 | 1,166.4 | 55.12 | 22.88 |

The last row sums medians. IDs 11–13 were remeasured after the surface and petal revisions. The other rows retain their original observations. Machine load varied across sessions, so small timing differences are inconclusive. Only the selected wall paints on the launch fork. Night lake took 69.9 ms versus 55.6 ms here. The extra detail costs time. The old six previews together cost 12.83 ms at launch. The new previews cost zero paint time at launch and about 23 ms when opening the sheet. Full-size selection still paints synchronously after launch. Alpenglow at 146.5 ms is the first candidate to move off the UI thread.

## Memory and sharpness

**Keep one 1600 × 1000 RGBA wall.** The former default held 6.104 MiB for the wall and 1.566 MiB for six always-loaded previews, about 7.67 MiB. This branch retains 6.104 MiB with the sheet closed and 7.557 MiB while choosing. It does no work and allocates no pixel storage for unselected scenes at launch. Changing appearance reuses the texture. Each unused painter contributes executable code and a small catalogue entry.

One preview at 216 × 126 costs 108,864 B. Fourteen total 1,524,096 B (1.453 MiB) while the picker is visible. Keeping 342 × 200 for all 14 would use 3,830,400 B (3.653 MiB). The trade is 1.44 pixels per point on a 150 × 88 pt tile. Paint one at a time, with at most another 0.104 MiB of CPU output plus 0.031 MiB of column data during preview generation.

All figures below are MiB of pixel or scratch payload. A wall requires 4 × width × height bytes regardless of scene. The CPU paints one such buffer, with additional scratch shown for the default and the largest painter. The retained wall column is also the CPU output size. The last column budgets a live old wall, a new CPU output, maximum scratch and all open previews during a change.

| Resolution | One wall | Lake scratch | Max scratch | Wall + picker | Change with picker |
|---|---:|---:|---:|---:|---:|
| 1600 × 1000 current cap | 6.104 | 0.037 | 0.232 | 7.557 | 13.892 |
| 2560 × 1600 Retina | 15.625 | 0.059 | 0.371 | 17.078 | 33.075 |
| 3200 × 2000 higher cap | 24.414 | 0.073 | 0.464 | 25.868 | 50.745 |
| 5120 × 2880 native 5K | 56.250 | 0.117 | 0.742 | 57.703 | 114.696 |
| 6016 × 3384 native 6K | 77.660 | 0.138 | 0.872 | 79.114 | 157.646 |
| 6016 × 3760 full 16∶10 proof | 86.289 | 0.138 | 0.872 | 87.743 | 174.904 |

Scratch in ID order at 1600 px wide, in bytes, is 147,200 / 44,800 / 8,976 / 38,400 / 243,200 / 0 / 38,400 / 128,000 / 44,800 / 25,600 / 35,248 / 32,000 / 0 / 0. These are additional variable-size arrays derived from their element widths and capacities. Dunes uses 152 bytes per column. Pine mist reuses the colour buffer for the density field. The lake samples its own finished shore for reflections. Neither needs a second canvas.

This models explicit buffers, excluding stack variables, allocation rounding, code pages, the window backing store and driver caches. During upload, old and new textures could overlap the CPU output, adding up to one further wall to the change allowance. Image release may be deferred by the compositor. The reported ~83 MB app footprint is the target supplied for this review. Whole-process memory and cold launch still need measurement in a live production build.

### Options

- **Fixed cap, as implemented.** Sample the existing texture directly into the window. Use high-quality filtering in the compositor without allocating an upscaled intermediate. At full screen, 5K magnifies the source about 3.20× and 6K about 3.76× horizontally. The broad sky, depth and moonlight survive. At 1∶1 the moon rim is softer, nearby fir twigs merge and the finest grain disappears. The [comparison](resolution.png) uses Core Graphics high-quality interpolation at matching 6K coordinates as a proxy for filtering. The native proof has finer edges and no obvious stepped sky bands. It is for inspection only.
- **Visible pixel size up to 1.6 million pixels.** A 1200 × 800 visible area needs 3.66 MiB and a 1680 × 945 wide crop 6.06 MiB. Painting only the visible part in the same world coordinates could save work in small windows. Debounce repainting after resize and keep the previous image during the drag. A 2560-wide cap adds 9.52 MiB over today's wall and 3200 adds 18.31 MiB. Neither fits the default budget.
- **GPU compression.** For scale, a hypothetical 16-byte block per 6 × 6 pixels would take 8.63 MiB at native 6K, before encoding scratch. The current upload path accepts RGBA and painting the native source still costs 77.66 MiB. No dependency-free runtime encoder or compressed upload was verified here. Avoid that complexity and potential damage to dark gradients.

## Before shipping

1. Measure process footprint, first usable frame and repeated picker open/close cycles on a quiet Mac against the same starter book. Confirm texture retirement through the dismissal fade.
2. If selecting a scene stalls a frame, run one cancellable paint at a time, retain only the latest choice and upload on the window thread. Spread preview work across frames if needed. Avoid a hidden cache of full walls.
3. Test extreme panoramas, keyboard focus and longer German labels in the localisation branch. Check light Linen with other font settings and under real display scaling. Review the icon and site separately with Leonard.

## Reproduction and provenance

All scenes are deterministic Blood under `art/`. The originals are from Zonu `7855174` under the repository MIT licence. The lake starts from Astra's `art/wallpapers-direction/lake.blood` at `81662f6`. Neon's `2115269` informed sky, cloud, moon and lighting treatments. The original lake profile remains. The new scenes are original procedural interpretations of the places and materials. No stock imagery, photographic textures, imported models, generated raster assets or new app dependencies are used. Review labels and crop layouts were assembled offline with macOS drawing tools.

From the package root, use empty scratch folders and wait for any speed run to finish before building.

```sh
tmp=$(mktemp -d)
export ZONU_HOME="$tmp/stable" ZONU_NIGHTLY_HOME="$tmp/nightly"
mkdir -p "$ZONU_HOME" "$ZONU_NIGHTLY_HOME" "$tmp/picker" "$tmp/base"
blood run --release zonu.plates.main -- "$tmp/materials" materials
blood run --release zonu.plates.main -- "$tmp/scenes"
blood run --release zonu.plates.main -- "$tmp/sizes" sizes
blood run --release zonu.plates.main -- measure
blood run --release zonu.proofs.main -- "$tmp/windows"
blood run --release zonu.proofs.main -- "$tmp/frames" sizes
blood run --release zonu.shot.main -- "$tmp/picker" scenes
git archive 7855174 | tar -xf - -C "$tmp/base"
(cd "$tmp/base" && blood run --release zonu.artwork.main -- "$tmp/before")
```

The before singles are in [before/](before/), the revised set in [scenes/](scenes/). The selected window captures correspond to 7-light-short, 9-light-long and 10-dark-long. For text-only transfer see [the manifest](b64/MANIFEST.txt). Join each JPEG's parts from 00 in order, then base64-decode once and compare the JPEG byte count and SHA-256. Copies are limited to 1800 px. The two material singles and detail sheet use quality 99. Both centre crops transfer losslessly as PNGs. Judge fine detail from the PNG originals.
