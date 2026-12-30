# Zonu wallpaper shortlist

Night lake remains the default. Dusk uses ID 14 and now paints the refined left-hand tree from B. The earlier A, B and C studies remain in the review folder only.

## Dusk / Abendrot · ID 14

[Refined B, 1920 × 1200](dusk/dusk.png) · [Original B](dusk/variants/variant-b.png)

The leaning oak has a flared foot and a broken spur. Each bough tapers through unequal forks. Fine twigs support small, irregular fans of leaves, with open sky between the sprays. A lighter wash separates the far hills. The middle keeps B’s open view into the valley.

| Real app window | Short list | Longer list |
|---|---|---|
| Light, 1180 × 760 pt | [One task](dusk/window-light-short.png) | [Eight open, one completed](dusk/window-light-long.png) |
| Dark, 1180 × 760 pt | [One task](dusk/window-dark-short.png) | [Eight open, one completed](dusk/window-dark-long.png) |

[Smallest, 900 × 520 pt](dusk/window-minimum.png) · [Wide, 1750 × 620 pt](dusk/window-wide.png)

I checked all six headless captures with the same 1600 × 1000 wall and scratch book. Both size checks have two tasks. The wide crop leaves a gap between the top of the tree and the second row. On a long list the upper crown goes behind the rows while the fork and lower branches remain visible.

The palette comes from the refreshed city print in `02472f3`. Sample colours include #2d2c57 at the top, #713d60, #a1506c and #be6f77 in the mid sky, #fdd599 in the glow and #281935 near the foot. The new painting uses linear-light sky blends, thin clouds, successively darker hills and an irregular fringe of grass. The main limbs are placed by hand. Unequal forks split into finer twigs and broken sprays of leaves.

See [Dusk review copies](dusk/b64/MANIFEST.txt) and the [website inventory](dusk/DROPPED-WEBSITE.md). No website changes.

## Retained prints

| ID | English | Deutsch (CH) | Design |
|---|---|---|---|
| 1 | [Alpine dawn](scenes/scene-1.png) | Morgen in den Alpen | First light grazes the left summit. Cloud, three blue ridges and a ragged fir line recede below the pale sun. |
| 2 | [Pine mist](scenes/scene-2.png) | Tannennebel | Uneven stands of spruce emerge from pale green fog, with the deepest shadows near the lower edge. |
| 3 | [Night lake](scenes/scene-3.png) | See bei Nacht | A softly mottled moon, high wisps and a broken path of light sit over the familiar skyline, fir belt and shore. |
| 4 | [Dunes](scenes/scene-4.png) | Dünen | Dust catches the low sun. Wind ripples and narrow lit crests separate the four folds of warm sand. |
| 12 | [Linen](scenes/scene-12.png) | Leinen | Irregular strands of flax catch the light in short slubs over a warm, softly shaded ground. |
| 13 | [Graphite](scenes/scene-13.png) | Graphit | Fine mineral grain sits over a soft, cloudy slate ground. |

The four earlier prints remain in [before](before/). Retired IDs 0 and 5, prototype IDs 6–11 and unknown numbers resolve to Night lake (3) when a book opens, when a choice arrives or when a painter is called directly. Both channels use the same book repair. The 680 pt picker shows four tiles above three. The thumbnail array uses dense positions, while the selected value, exports and paint calls use saved IDs. The review names include Swiss German. This checkout’s picker uses English.

## Surface checks

[Enlarged Linen](crops/centre-12-2x.png) · [Enlarged Graphite](crops/centre-13-2x.png) · [Linen window](windows/linen.png)

Linen keeps the accepted short, angled fibres, each with its own length, direction, bend, width and slub. The full and review renders match the previous PNGs byte for byte.

Graphite now uses only noise over a soft light gradient. Three independent white-noise streams pass through horizontal and vertical exponential filters with lengths of about 125, 24 and 5 pixels at 1000 px height. Two further independent samples supply triangular grain. The painter has no cell centres, texture tiles or stamped marks. Three floats per column hold its state.

### Graphite measurements

I inspected the old and new lossless 400 × 300 centre crops at 2× nearest neighbour, including a contrast-amplified view. The [source crop](crops/centre-13.png) begins at (760, 450) on the 1920 × 1200 print. The [enlargement](crops/centre-13-2x.png) copies each pixel into a 2 × 2 square. I also inspected the crop from the direct 1800 × 1125 review render. I see soft cloud and fine grain without a staggered diamond pattern.

| 400 × 300 lossless crop, before enlargement | Previous Graphite (6dc7d28) | Refined |
|---|---:|---:|
| Largest normalised autocorrelation outside the origin | 0.6056 at (1, 0) | 0.2657 at (0, −1) |
| Largest separate local maximum outside the origin | 0.2853 at (31, 0) | 0.2370 at (0, −7) |
| Largest nonzero correlation after removing the lighting slope | 0.4534 | 0.0754 |
| Largest separate local maximum after removing the slope | 0.1077 at (22, −14) | 0.0620 at (5, 0) |
| Strongest off-centre FFT magnitude relative to local background | 4.45× at (65, 9) | 4.34× at (17, −80) |

Autocorrelation uses mean-subtracted sRGB luma (0.2126 R + 0.7152 G + 0.0722 B). Invert the squared FFT magnitudes, divide by the zero-lag value and search all nonzero circular shifts. The first row includes neighbouring pixels in the central lobe. Separate peaks must also exceed or equal their eight neighbours. For the additional slope check, subtract the least-squares plane before computing correlation. The largest separate peak then falls from a diagonal lag to 0.062 at a short horizontal lag. I found no recurring family of diamond peaks. These statistics describe the sampled crops.

For the magnitude check use the same luma, subtract the mean, apply a separable Hann window and scan frequencies ≥ 0.02 cycles/pixel. Divide each magnitude by the median of its 15 × 15 neighbourhood excluding the inner 5 × 5. The separate 1800 px review PNGs give 4.73× → 4.41× for Graphite.

High-quality JPEGs are available for [Linen](review/scene-12.jpg) and [Graphite](review/scene-13.jpg). Both use quality 100 at 1800 × 1125. Use the lossless PNGs for texture judgement. The Graphite JPEG still shows a weak eight-pixel signal in its vertical edge spectrum.

The Linen light-mode bar uses a darker backing, leaving the wallpaper untouched. Its Add hint measured **8.12∶1**, previously 4.86∶1. For each x from 518 through 838, compare the brightest stroke at y=128…158 with the bar at y=119 using linearised sRGB relative luminance and a 0.05 offset. Take the 90th percentile. This estimates strong strokes in this capture. Antialiasing and font choices affect individual pixels.

## Estimate against main at `f6361e1`

Budget roughly **30–40 kB more compressed** and **50 kB more executable** than main. These are estimates from the paired comparison below. The merged branch has had no new release build, packaging or performance trial.

The app keeps #22’s single shared Metal wall and 32-row uploads. Counting RGBA textures, main holds 7.67 MiB for the wall and six permanent previews. This branch holds **6.10 MiB** with the picker closed and **6.83 MiB** while it is open. The saving at rest is 1,641,600 bytes. Physical process memory varies with the allocator and compositor.

During painting the native path uses a 204,800-byte strip. Night lake recreates the reflected rows needed by the current strip after those rows have left for Metal. At 1600 × 1000 its largest source interval spans 178 rows, or 1,139,200 bytes. Including 38,400 bytes of contours and the output strip, temporary pixel and profile storage peaks near **1.32 MiB**. There is no second full CPU wallpaper on this path. A scene change may briefly keep both old and new textures.

## Earlier release comparison

Historical arm64 release comparison from `6dc7d28`, before refining B and replacing Graphite. No release profiling was repeated. The main checkout at that point (`72c12c9`) contained backup work absent from the design build at that point. The common base (`7855174`) is the better measure of wallpaper cost alone.

| Bytes | Common base, earlier reading | Main then | Design then |
|---|---:|---:|---:|
| Release executable | 4,386,161 | 4,518,993 | 4,435,889 |
| gzip -9nc | 2,203,647 | 2,277,301 | 2,235,125 |
| Estimated compressed download | 2,636,599 | 2,710,253 | 2,668,077 |

Against its own base, that design added 49,728 executable bytes and 31,478 compressed bytes. The estimate adds compressed executable differences to the 0.2.0 manifest’s DMG size. Packaging and signing may change it. No DMG was made. Only the Blood painters ship. The review images stay outside the app.

One sample of macOS physical footprint per scratch launch, 2.5 seconds after starting each release executable on its default window, gave 90,178,568 bytes (86.00 MiB) on main and 87,639,072 bytes (83.58 MiB) here. This is a single observation on different code bases. The predictable saving is the 1.566 MiB of previously permanent previews.

## Memory and framing

Keep one 1600 × 1000 wall, painted on the launch fork. Only the selected scene paints at launch. Opening the picker adds seven 216 × 126 RGBA previews of 108,864 bytes each, totalling 0.727 MiB. Dismissal releases all seven. Only one preview is painted at a time. Linen uses no separate scratch array. Graphite uses 19,200 bytes at width 1600. At width 1600 the tree uses 32,000 bytes of hill profiles, Night lake 38,400 bytes and Dunes up to 243,200 bytes.

The sizing table below models the full-frame fallback and offscreen proofs, in MiB. The native Metal path uses the strip budget above.

| Resolution | Wall MiB | Lake scratch | Max scratch | Wall + picker | Change with picker |
|---|---:|---:|---:|---:|---:|
| 1600 × 1000 current cap | 6.104 | 0.037 | 0.232 | 6.830 | 13.166 |
| 2560 × 1600 Retina | 15.625 | 0.059 | 0.371 | 16.352 | 32.348 |
| 3200 × 2000 higher cap | 24.414 | 0.073 | 0.464 | 25.141 | 50.019 |
| 5120 × 2880 native 5K | 56.250 | 0.117 | 0.742 | 56.977 | 113.969 |
| 6016 × 3384 native 6K | 77.660 | 0.138 | 0.872 | 78.387 | 156.919 |
| 6016 × 3760 proof | 86.289 | 0.138 | 0.872 | 87.016 | 174.177 |

The last column includes the old texture, new CPU output, maximum scratch and previews. A driver may retain the old texture through upload and add a further wall temporarily. The table excludes compositor caches, backing stores and allocator overhead. The image covers the page around the subject. Tall views anchor the lake at 65.625% and Dusk at 33%. Wide views crop the lake vertically around 31%, Dusk around 59% and other scenes around 52%.

### Options

- **Fixed cap, as implemented.** Sample the existing texture directly into the window. Use high-quality filtering in the compositor without allocating an upscaled intermediate. At full screen, 5K magnifies the source about 3.20× and 6K about 3.76× horizontally. The broad sky, depth and moonlight survive. At 1∶1 the moon rim is softer, nearby fir twigs merge and the finest grain disappears. The [comparison](resolution.png) uses Core Graphics high-quality interpolation at matching 6K coordinates as a proxy for filtering. The native proof has finer edges and no obvious stepped sky bands. It is for inspection only.
- **Visible pixel size up to 1.6 million pixels.** A 1200 × 800 visible area needs 3.66 MiB and a 1680 × 945 wide crop 6.06 MiB. Painting only the visible part in the same world coordinates could save work in small windows. Debounce repainting after resize and keep the previous image during the drag. A 2560-wide cap adds 9.52 MiB over today's wall and 3200 adds 18.31 MiB. Neither fits the default budget.
- **GPU compression.** For scale, a hypothetical 16-byte block per 6 × 6 pixels would take 8.63 MiB at native 6K, before encoding scratch. The current upload path accepts RGBA and painting the native source still costs 77.66 MiB. No dependency-free runtime encoder or compressed upload was verified here. Avoid that complexity and potential damage to dark gradients.

## Next decision

Leonard can judge the refined Dusk and the two materials in this review. Website work, localisation and release checks remain separate.

## Reproduction and provenance

The original four landscapes come from Zonu at `7855174`. The lake builds on Astra’s `81662f6` and incorporates lighting ideas from Neon’s `2115269`. The Dusk and material painters are original Blood drawings. No stock assets, external dependencies or photographs are used.

```sh
tmp=$(mktemp -d)
export ZONU_HOME="$tmp/stable" ZONU_NIGHTLY_HOME="$tmp/nightly"
mkdir -p "$ZONU_HOME" "$ZONU_NIGHTLY_HOME"
blood run --release zonu.proofs.main -- "$tmp/dusk" dusk
blood run --release zonu.proofs.main -- "$tmp/windows" linen
blood run --release zonu.plates.main -- "$tmp/materials" materials
```

See the [main manifest](b64/MANIFEST.txt) and [Dusk manifest](dusk/b64/MANIFEST.txt). Join matching parts in filename order, decode base64 once and compare byte count and SHA-256. The two full material review PNGs are rendered directly at 1800 × 1125. The PNG and JPEG material singles start at part 000. All other files start at 00.
