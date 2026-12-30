# Zonu wallpaper shortlist

Six retained scenes and one open decision. Night lake remains the default. Dusk uses a new ID and temporarily shows A in the app so the candidate can be tried without moving any saved choice. Only one variant will stay if selected.

## Dusk / Abendrot · ID 14

| Print | In the app | Composition |
|---|---|---|
| [A](dusk/variants/variant-a.png) | [Window A](dusk/variants/window-variant-a.png) | Broad old oak on the right, with the last gold showing through the fork. |
| [B](dusk/variants/variant-b.png) | [Window B](dusk/variants/window-variant-b.png) | Left ridge, wind-bent trunk and crown leaning across a long valley. |
| [C](dusk/variants/variant-c.png) | [Window C](dusk/variants/window-variant-c.png) | Smaller, almost bare tree below a wide rose sky, with the sun touching a distant hill. |

The palette comes from the refreshed city print in `02472f3`. Sample colours include #2d2c57 at the top, #713d60, #a1506c and #be6f77 in the mid sky, #fdd599 in the glow and #281935 near the foot. The new painting uses linear-light sky blends, thin clouds, successively darker hills and an irregular fringe of grass. The main limbs are placed by hand. Unequal forks split into finer twigs and broken sprays of leaves.

The three 1920 × 1200 prints share the same 1180 × 760 pt headless window setup, two real task rows, light appearance and a 1600 × 1000 wallpaper. See [Dusk review copies](dusk/b64/MANIFEST.txt) and the [website inventory](dusk/DROPPED-WEBSITE.md). No website changes.

## Retained prints

| ID | English | Deutsch (CH) | Design |
|---|---|---|---|
| 1 | [Alpine dawn](scenes/scene-1.png) | Morgen in den Alpen | First light grazes the left summit. Cloud, three blue ridges and a ragged fir line recede below the pale sun. |
| 2 | [Pine mist](scenes/scene-2.png) | Tannennebel | Uneven stands of spruce emerge from pale green fog, with the deepest shadows near the lower edge. |
| 3 | [Night lake](scenes/scene-3.png) | See bei Nacht | A softly mottled moon, high wisps and a broken path of light sit over the familiar skyline, fir belt and shore. |
| 4 | [Dunes](scenes/scene-4.png) | Dünen | Dust catches the low sun. Wind ripples and narrow lit crests separate the four folds of warm sand. |
| 12 | [Linen](scenes/scene-12.png) | Leinen | Irregular strands of flax catch the light in short slubs over a warm, softly shaded ground. |
| 13 | [Graphite](scenes/scene-13.png) | Graphit | Fine mineral flecks and faint, broken planes of slate sit over a deep cloudy ground. |

The four earlier prints remain in [before](before/). Retired IDs 0 and 5, prototype IDs 6–11 and unknown numbers resolve to Night lake (3) when a book opens, when a choice arrives or when a painter is called directly. Both channels use the same book repair. The 680 pt picker shows four tiles above three. The thumbnail array uses dense positions, while the selected value, exports and paint calls use saved IDs. The review names include Swiss German. This checkout’s picker uses English.

## Surface checks

[Enlarged Linen](crops/centre-12-2x.png) · [Enlarged Graphite](crops/centre-13-2x.png) · [Linen window](windows/linen.png)

The painters now scatter independent marks in continuous space. Each fibre has its own centre, length, direction, bend, width, slub position and strength. Graphite builds cloudy stone from overlapping soft spots at different scales plus broken oblique seams. Both use a separate counter mixer for fine grain. The first byte of each output pixel accumulates tone before colouring, with no extra canvas. No repeating tile or grid of noise samples is involved.

I inspected both old and new lossless 400 × 300 centre crops at 2× nearest neighbour. The committed crops come directly from the 1920 × 1200 singles at (760, 450). The 800 × 600 versions copy each source pixel into a 2 × 2 square. I also inspected the 1800 × 1125 review renders. I see irregular short fibres and soft diagonal stone grain, with no regular mesh.

| Single, compared with 02472f3 | Strongest off-centre luma | Strongest axis luma | Strongest off-centre edge |
|---|---:|---:|---:|
| [Linen](crops/centre-12.png) | 5.08× → 4.15× | 4.08× → 3.44× | 5.13× → 4.37× |
| [Graphite](crops/centre-13.png) | 5.10× → 4.45× | 3.10× → 3.06× | 4.29× → 4.34× |

These are peak magnitudes relative to the local median. Use sRGB luma (0.2126 R + 0.7152 G + 0.0722 B) and separately its absolute x and y first differences. Subtract the mean, apply a separable Hann window, take the 2D FFT before enlargement and search frequencies ≥ 0.02 cycles/pixel. The reference is a 15 × 15 neighbourhood excluding its inner 5 × 5. The edge column gives the larger of the two edge maxima.

The old singles shared the strongest luma bin (84, 114). The new maxima at (56, −19) and (65, 9) are off-axis and do not coincide. No sharp common peak or series of grid harmonics stands out. The slight increase in Graphite’s edge maximum is off-axis. At the previous review size of 1800 px, the strongest lossless luma peaks fall from 5.78× to 4.24× and 5.43× to 4.73× respectively. JPEG quality 99 introduced axial edge peaks up to 8.00×, so the material reviews and crops use lossless PNG.

The Linen light-mode bar uses a darker backing, leaving the wallpaper untouched. Its Add hint measured **8.12∶1**, previously 4.86∶1. For each x from 518 through 838, compare the brightest stroke at y=128…158 with the bar at y=119 using linearised sRGB relative luminance and a 0.05 offset. Take the 90th percentile. This estimates strong strokes in this capture. Antialiasing and font choices affect individual pixels.

## Provisional release cost

One arm64 release comparison at the decision point. Current main (`72c12c9`) contains backup work absent from this branch. The common base (`7855174`) is the better measure of wallpaper cost alone.

| Bytes | Common base, earlier reading | Current main | Design branch |
|---|---:|---:|---:|
| Release executable | 4,386,161 | 4,518,993 | 4,435,889 |
| gzip -9nc | 2,203,647 | 2,277,301 | 2,235,125 |
| Estimated compressed download | 2,636,599 | 2,710,253 | 2,668,077 |

The design executable is 83,104 bytes smaller than current main and 49,728 bytes larger than its own base. The estimated download is 42,176 bytes below current main. Budget **+31,478 bytes** for the wallpapers on an otherwise equivalent build, or approximately **2,741,731 bytes** with current main’s other changes. The estimate adds compressed executable differences to the 0.2.0 manifest’s DMG size. Packaging and signing may change it. No DMG was made. Only the Blood painters ship. Their combined source including the catalogue is 47,475 bytes.

One sample of macOS physical footprint per scratch launch, 2.5 seconds after starting each release executable on its default window, gave 90,178,568 bytes (86.00 MiB) on main and 87,639,072 bytes (83.58 MiB) here. This is a single observation on different code bases. The predictable saving is the 1.566 MiB of previously permanent previews.

## Memory and framing

Keep one 1600 × 1000 wall, painted on the launch fork. Only the selected scene paints at launch. Opening the picker adds seven 216 × 126 RGBA previews of 108,864 bytes each, totalling 0.727 MiB. Dismissal releases all seven. Only one preview is painted at a time. The two materials use no separate scratch array. At width 1600 the tree uses 32,000 bytes of hill profiles, Night lake 38,400 bytes and Dunes up to 243,200 bytes.

| Resolution | Wall MiB | Lake scratch | Max scratch | Wall + picker | Change with picker |
|---|---:|---:|---:|---:|---:|
| 1600 × 1000 current cap | 6.104 | 0.037 | 0.232 | 6.830 | 13.166 |
| 2560 × 1600 Retina | 15.625 | 0.059 | 0.371 | 16.352 | 32.348 |
| 3200 × 2000 higher cap | 24.414 | 0.073 | 0.464 | 25.141 | 50.019 |
| 5120 × 2880 native 5K | 56.250 | 0.117 | 0.742 | 56.977 | 113.969 |
| 6016 × 3384 native 6K | 77.660 | 0.138 | 0.872 | 78.387 | 156.919 |
| 6016 × 3760 proof | 86.289 | 0.138 | 0.872 | 87.016 | 174.177 |

The last column includes the old texture, new CPU output, maximum scratch and previews. A driver may retain the old texture through upload and add a further wall temporarily. The table excludes compositor caches, backing stores and allocator overhead. The image covers the page around the subject. Tall views anchor the lake at 65.625% and provisional A at 69%. Wide views crop the lake vertically around 31% and other scenes around 52%.

### Options

- **Fixed cap, as implemented.** Sample the existing texture directly into the window. Use high-quality filtering in the compositor without allocating an upscaled intermediate. At full screen, 5K magnifies the source about 3.20× and 6K about 3.76× horizontally. The broad sky, depth and moonlight survive. At 1∶1 the moon rim is softer, nearby fir twigs merge and the finest grain disappears. The [comparison](resolution.png) uses Core Graphics high-quality interpolation at matching 6K coordinates as a proxy for filtering. The native proof has finer edges and no obvious stepped sky bands. It is for inspection only.
- **Visible pixel size up to 1.6 million pixels.** A 1200 × 800 visible area needs 3.66 MiB and a 1680 × 945 wide crop 6.06 MiB. Painting only the visible part in the same world coordinates could save work in small windows. Debounce repainting after resize and keep the previous image during the drag. A 2560-wide cap adds 9.52 MiB over today's wall and 3200 adds 18.31 MiB. Neither fits the default budget.
- **GPU compression.** For scale, a hypothetical 16-byte block per 6 × 6 pixels would take 8.63 MiB at native 6K, before encoding scratch. The current upload path accepts RGBA and painting the native source still costs 77.66 MiB. No dependency-free runtime encoder or compressed upload was verified here. Avoid that complexity and potential damage to dark gradients.

## Next decision

Choose A, B or C, or keep the six. Then refine the selected tree only, finalise the framing and picker, and remove unused variant paths. Website work, localisation and release checks remain separate.

## Reproduction and provenance

The original four landscapes come from Zonu at `7855174`. The lake builds on Astra’s `81662f6` and incorporates lighting ideas from Neon’s `2115269`. The Dusk and material painters are original Blood drawings. No stock assets, external dependencies or photographs are used.

```sh
tmp=$(mktemp -d)
export ZONU_HOME="$tmp/stable" ZONU_NIGHTLY_HOME="$tmp/nightly"
mkdir -p "$ZONU_HOME" "$ZONU_NIGHTLY_HOME"
blood run --release zonu.proofs.main -- "$tmp/variants" dusk
blood run --release zonu.proofs.main -- "$tmp/windows" linen
blood run --release zonu.plates.main -- "$tmp/materials" materials
```

See the [main manifest](b64/MANIFEST.txt) and [variant manifest](dusk/b64/MANIFEST.txt). Join matching parts in filename order, decode base64 once and compare byte count and SHA-256. The two full material review PNGs are rendered directly at 1800 × 1125. Their numbering starts at 000. Other files start at 00.
