# Zonu Wallpapers — Art Direction & Facelift Proposal

> **Status:** Design exploration & worked sample for Leonard's review (not merged, pushed to `main`, or published).  
> **Scope:** Inventory of the six current scenes, art-director critique, one cohesive visual & technical direction for facelifting all six originals plus adding eight new scenes (14 total), resolution/size plan for 5K/6K displays without bloating Zonu's 2.64 MB download, and a live procedural worked sample of **Night lake**.

---

## 1. Inventory (Measured on `origin/main` @ `419feb2`)

### How the six scenes are built
All six wallpapers live in a single procedural Blood module, `art/scenes.blood` (345 lines, 14,085 bytes), painted pixel-by-pixel on the CPU with zero bundled photos or external dependencies:

- **Scenes 0–4** (*Fernsehturm*, *Alpine dawn*, *Pine mist*, *Night lake*, *Dunes*) share one 1D-heightfield renderer (`paint`): a 3-stop piecewise-linear sRGB sky gradient (kinked at `y = 0.45`), an exponential sun/moon glow + hard-edged circle, an optional single-grid starfield (`46×46` cells), 3–4 precomputed 1D silhouettes (`Peaks`, `Hills`, `Firs`, `City`) each filled with a vertical linear gradient from `top` to `foot`, an analytic Fernsehturm mask for scene 0, and a rippled vertical mirror for `y > 0.72` in scene 3.
- **Scene 5** (*Workbench*) runs a dedicated pixel shader (`workbench`) stacking six horizontal planks using three 2D value-noise (`noise2`) evaluations per pixel, a dark seam groove, and a corner vignette.
- **Dithering:** Each RGB channel receives the same scalar uniform hash in `[0, 1)` before `u8` truncation (`push`).
- **Companion outputs:**
  - `tools/artwork.blood` renders `scene-0..5.png` at `1920×1200`.
  - `art/pictures.sh` builds README/website window shots (`docs/zonu*.png`, `site/img/detail*.webp`, `site/img/week*.webp`, `site/img/preview.jpg`).
  - `site/img/` stores `scene-{0,1,2,4,5}.webp` (17–46 KB each), `night-lake-{1280,2080,tall}.webp` (18–31 KB each), and `thumb-0..5.jpg` (2.7–4.3 KB each) — ~231 KB total for the website, **none of which ship inside `Zonu.app`**.

### Rights & provenance
- **100% original procedural code** written in Blood inside `art/scenes.blood`, MIT-licensed (`© 2026 Leonard Weise`). Zero third-party photographs, textures, stock assets, or external image-generation dependencies.

### Measured performance, binary footprint & texture memory
Measured on this Apple silicon Mac (`blood run --release zonu.pace.main` and `blood build --release --target macos-arm64`, full vs stubbed `art/scenes.blood`):

| Metric | Measured baseline (`origin/main`) | Notes |
| --- | ---: | --- |
| `art/scenes.blood` source | 345 lines / 14.1 KB | All 6 scenes + tints + names + `dusk()` |
| Release binary (`zonu`, arm64) | 4,386,166 B (4.18 MB) | Full app executable |
| Published DMG (`Zonu-0.2.0.dmg`) | 2,636,599 B (2.64 MB) | UDZO compressed |
| **Binary bytes added by `zonu.scenes`** | **16,560 B (16.2 KB)** | 0.38% of executable |
| **Compressed bytes added (gzip -9 ≈ UDZO)** | **9,517 B (9.3 KB)** | 0.36% of DMG |
| Active wallpaper RGBA texture (`1600×1000×4`) | **6,400,000 B (6.10 MiB)** | Only 1 wallpaper kept decoded at a time (`replace_image`) |
| 6 thumbnail RGBA textures (`6 × 342×200×4`) | **1,641,600 B (1.57 MiB)** | All 6 painted & uploaded at launch in `hang_pictures()` |
| **Total decoded wallpaper RAM/VRAM** | **8,041,600 B (7.67 MiB)** | Constant while app runs |
| Render: `0 Fernsehturm` (`1600×1000`) | 29.6 ms | 29,552 µs |
| Render: `1 Alpine dawn` (`1600×1000`) | 37.2 ms | 37,184 µs |
| Render: `2 Pine mist` (`1600×1000`) | 28.0 ms | 27,957 µs |
| Render: `3 Night lake` (`1600×1000`) | 46.6 ms | 46,642 µs |
| Render: `4 Dunes` (`1600×1000`) | 27.2 ms | 27,220 µs |
| Render: `5 Workbench` (`1600×1000`) | 82.9 ms | 82,901 µs (3× `noise2` per pixel) |
| Render: all 6 thumbnails (`342×200`) | 11.5 ms | 11,515 µs (on main thread during `hang_pictures()`) |

### How the app draws, scales & darkens wallpapers
1. **Launch painting (`main.blood:95-97`, `host.blood:73-74`):** The active scene is painted once at fixed `WALL_W = 1600, WALL_H = 1000` on a background `fork` while macOS creates the window, then uploaded via `replace_image`. All six thumbnails (`342×200`) are painted synchronously on the main thread during `hang_pictures()`.
2. **Aspect-ratio cover & top-left crop bug (`view/page.blood:23-27`):**
   - `let k = max(width / 1600.0, height / 1000.0)` scales the texture to cover the list+detail canvas (`width × height` in points) inside a `clip_children: true` stack.
   - Because `v.stack` defaults to **top-left alignment**, any window narrower than `16:10` crops exclusively off the **right edge**. At Zonu's default `1180×760` window (page canvas `946×720` pt, aspect `1.31:1`), the image renders at `1152×720` pt and **crops off the right 206 pt (17.9%)**. When the 340 pt Detail card opens, the visible list strip is only `592` pt wide, placing both Night lake's moon (`x = 756 pt`) and Fernsehturm's tower (`x = 691 pt`) completely behind the detail panel.
3. **Retina & 5K/6K scaling:** At the default `1180×760` window on a 2× Retina MacBook, the wallpaper spans `1892×1440` physical pixels — so `1600×1000` is **already upscaled 1.44×** out of the box. Maximized on a 5K Studio Display (`5120×2880`) or 6K Pro Display XDR (`6016×3384`), `1600×1000` is upscaled **3.2×–3.8×**, softening stars, ridges, and horizon edges.
4. **Dark-mode overlay (`view/page.blood:30-33`, `art/scenes.blood:24`):** Dark mode draws a flat `black(dusk(scene))` rectangle over the wallpaper (`0.15` for Night lake, `0.50` for the other five). Because the UI engine blends in **linear light**, `black(0.50)` only reduces perceived sRGB luminance to `0.5^(1/2.2) ≈ 73%` — leaving pale scenes like *Pine mist* (`#e8ece0`) looking washed-out grey-green behind dark `#292d31` cards, while muddying warm dusk hues in *Fernsehturm*.

---

## 2. Art-Director Critique of the Six Current Scenes

Every scene was rendered at `1920×1200` and inspected directly alongside live app-window renders (`site-detail`, `site-detail-dark`, `drag`, `detail-dark`, `scenes`, `scenes-dark`).

### 0 · Fernsehturm
- **Atmospheric perspective:** Two hazy city bands separate reasonably, but the TV tower itself (`0x4a3358`) is a flat un-hazed cutout with no distance softening toward its base.
- **Value structure:** Good dark upper indigo sky anchoring the add bar, transitioning cleanly to peach horizon, though the two rolling dark foreground hills sit awkwardly heavy at the foot.
- **Layered parallax-like depth:** Moderate — two rooftop planes + tower + two foreground hills, but Berlin has no moorland hills in front of Alexanderplatz; the foreground breaks spatial believability.
- **Light source consistency:** Weak — a bright warm sunset sits at `(0.52, 0.70)`, yet the TV tower at `x = 0.96` has zero sun-facing warm rim light and no metallic specular glint on its stainless-steel sphere.
- **Colour grading:** Pleasant retro twilight purple-to-peach, slightly dulled by sRGB linear blending and a visible slope kink at `y = 0.45`.
- **Dithering against banding:** Rectangular 1-LSB scalar hash hides hard steps, though fine grain is visible in the mid-rose sky.
- **Focal point & negative space:** Strong negative space in the upper half behind to-dos; tower sits cleanly at right-of-center when detail is closed, though top-left cropping pushes it behind the detail card.
- **Text legibility & contrast:** Strong in light mode (dark indigo top holds white cards & dark glass add bar well); in dark mode, `dusk = 0.50` leaves the lower-middle peach glow slightly murky behind the toolbar.
- **Primary craft issue:** `Shape.City` builds identical repeating Monopoly-house triangles (`hash > 0.7`) rather than Berlin's Altbau blocks, domes, spires, and warm dusk windows.

### 1 · Alpine dawn
- **Atmospheric perspective:** The strongest haze progression of the six — four cool-to-warm blue-violet planes recede smoothly.
- **Value structure:** Slightly washed out in the upper-left/mid-right lavender expanse, then drops abruptly to stark dark navy spikes along the bottom edge.
- **Layered parallax-like depth:** Good 4-plane separation, undermined by flat vertical gradients inside each ridge (zero interior mountain relief).
- **Light source consistency:** Broken — a bright cream sun disc sits at `(1.12, 0.40)`, yet none of the mountain faces catch directional sunrise light or cast cool shadows; the sun looks pasted onto a flat backdrop.
- **Colour grading:** Gentle pastel dawn, slightly chalky where cool blue (`#4a6fa5`) mixes with peach (`#ffd9b8`) in sRGB.
- **Dithering against banding:** Smooth enough at 100%, with a faint horizontal crease at `y = 0.45`.
- **Focal point & negative space:** The lone conical triangle peak on the left reads like a paper cutout; the high-frequency dark sawtooth fir border creates noisy chatter directly behind the floating toolbar.
- **Text legibility & contrast:** Good in light mode; in dark mode, the pale pastel sky remains too bright under `dusk = 0.50`.

### 2 · Pine mist
- **Atmospheric perspective:** Reads more as four stacked flat tint layers than real drifting valley mist; there are no fog banks floating *between* tree layers.
- **Value structure:** Top-heavy brightness (`#9fb9b4` → `#e8ece0` near white) compresses contrast at the top while cramming dense dark green teeth into the bottom half.
- **Layered parallax-like depth:** Weakened because all four layers use the exact same oversized geometric triangle formula (`size` up to `0.31` of frame height!), creating a repetitive flat wallpaper pattern.
- **Light source consistency:** Diffuse overcast glow at upper-left (`0.4, 0.25`) is plausible, though trees show no soft backlit crown haze.
- **Colour grading:** Calming sage-teal palette — worth keeping — just pushed too pale in the sky.
- **Dithering against banding:** Acceptable, though the jagged `fract(away * 5.0)` bough stair-steps create visual aliasing along every triangle edge.
- **Focal point & negative space:** No compositional breathing room or sweep — a uniform horizontal wall of shark-tooth triangles from edge to edge.
- **Text legibility & contrast:** **Weakest of all six.** In light mode, `#ffffff` to-do cards nearly melt into the `#e8ece0` sky; in dark mode, linear `dusk = 0.50` leaves a pale grey-green wash behind dark cards.

### 3 · Night lake *(Hero & Brand Default)*
- **Atmospheric perspective:** Good basic twilight-to-midnight progression, but ridges lack atmospheric mist banks and interior mountain form.
- **Value structure:** **Best value structure of the six** — deep velvet top, calm mid-blue mountains, grounded dark treeline and lake mirror.
- **Layered parallax-like depth:** Three clean silhouette planes plus water mirror, making it the strongest compositional foundation in the app (and directly echoed in `art/icon.blood`).
- **Light source consistency:** Major physical miss — a bright full moon shines at `(1.05, 0.22)`, yet casts **zero moonlight** onto the peaks and **zero shimmer path** on the lake (its reflection falls off the bottom due to `1.35×` vertical stretch!).
- **Colour grading:** Iconic midnight indigo + ivory moon palette; keep its soul intact.
- **Dithering against banding:** Dark blue gradients are the hardest test for 8-bit colour; uniform white-noise hash adds faint pepper grain, and `y = 0.45` shows a subtle tonal shoulder.
- **Focal point & negative space:** Excellent calm upper half for to-dos and iconic upper-right moon; however, uniform `46×46` grid stars feel mechanical, the shoreline firs are an unbroken picket fence of identical triangles, and sheared reflected stars create dusty horizontal white specks in the lower lake.
- **Text legibility & contrast:** Outstanding in both light and dark modes.

### 4 · Dunes
- **Atmospheric perspective:** Soft warm haze works across four distances, but without crisp sunlit crests vs shadowed slip faces, the dunes read as four flat orange paper ribbons.
- **Value structure:** Calm and low-contrast, though the middle-upper sky sits right in an uninspiring neutral mid-value.
- **Layered parallax-like depth:** Flat 2-octave `Hills` swells lack the dramatic sweeping S-curves and ridge breaks that give desert dunes scale and depth.
- **Light source consistency:** Missing — a low sun sits at `(0.55, 0.42)`, yet every dune is uniformly shaded top-to-bottom with zero sunlit windward highlight or cool violet-terracotta shadow face.
- **Colour grading:** **Notable sRGB flaw** — interpolating `#6d8fb5` blue to `#e9b48c` peach in sRGB creates a dead, chalky grey band right behind the upper to-do rows.
- **Dithering against banding:** Smooth, with the usual `y = 0.45` kink.
- **Focal point & negative space:** Very calm behind to-dos, but aesthetically sparse and under-detailed by 2026 macOS standards.
- **Text legibility & contrast:** Acceptable in light mode (white cards pop mildly against the warm beige sky), slightly muddy in dark mode under `dusk = 0.50`.

### 5 · Workbench
- **Atmospheric perspective:** N/A (macro material surface).
- **Value structure:** Darkened heavily around the bottom and side edges by a murky vignette (`0.35 * (light_x^2 * 2 + y * 0.6)`), making the lower corners look scorched rather than warmly lit.
- **Layered parallax-like depth:** Flat — planks have symmetric blurry dark bands (`edge / 0.020`) with zero chamfered bevel highlight catching overhead light and zero staggered butt joints.
- **Light source consistency:** Unclear — a vague top-center brightness falls off unevenly without realistic directional wood sheen or groove shadows.
- **Colour grading:** Rich warm walnut/oak tones that honor Wunderlist's wood heritage, slightly monotonous plank-to-plank.
- **Dithering against banding:** No banding, but the `noise2` fibre stretched `420×` vertically looks like smeared bilinear blur rather than crisp wood grain — while taking **82.9 ms** (almost 3× slower than the landscapes).
- **Focal point & negative space:** Completely uniform and calm behind to-dos — great functional backdrop once the grain and joinery feel genuinely tactile.
- **Text legibility & contrast:** Very good in both light and dark modes.

---

## 3. Unified Art Direction: *"Alpine Woodblock & Atmospheric Gouache"*

Rather than chasing noisy stock photography or glossy AI realism, Zonu's wallpapers should speak one unmistakable, timeless graphic language rooted in **Swiss Alpine poster art (*Plakatkunst*)**, **Japanese *shin-hanga* atmospheric woodblock prints**, and **modern macOS landscape restraint** — rendered 100% in Blood code.

### The Seven Craft Pillars

1. **Linear-Light Continuous Skies & Real Atmospheric Scattering**
   - Blend all gradients and lighting in **linear RGB** (exact IEC sRGB LUT at output), eliminating chalky grey sRGB midpoints (*Dunes*, *Alpine dawn*) and the `y = 0.45` kink.
   - Replace pasted circular discs with **two-lobe atmospheric scattering** (broad cool/warm Rayleigh scatter + tight Mie inner aureole) and delicate, rotated high-altitude cirrus/mist wisps that never disturb the calm to-do zone.
2. **Chiseled 2.5D Lit Terrain & True Light Consistency**
   - Every landscape has one coherent light direction. Mountains gain **planar sculptural arêtes and diagonal snow/rock couloirs** (lit faces catching moon/sunrise light; shadow faces sinking into cool atmospheric indigo/violet — never blobby 2D noise spots).
   - Inter-layer **valley mist veils** drift horizontally *between* depth planes so foreground ridges emerge crisply out of luminous air.
3. **Organic Silhouettes (No Picket Fences, No Monopoly Roofs)**
   - Conifer forests become **layered Norway-spruce shorelines** grounded on real terrain banks, with natural headlands/coves, sentinel heights, and asymmetric drooping whorl boughs.
   - Urban silhouettes (*Fernsehturm*) gain authentic architectural rhythm: flat-roofed Altbau cornices, mansards, a distant dome/spire, subtle warm twilight window pinpoints, and atmospheric base haze.
4. **Physical Mirror Water & Specular Shimmer Paths**
   - Water uses perspective-foreshortened multi-scale horizontal ripples, a **Fresnel grazing curve** (glassy mirror near shore, deep translucent ink toward the bottom edge), clean reflections free of sheared star-speck artefacts, a whisper-thin shoreline sheen, and a broken horizontal **light shimmer path (*Mondspur* / sun path)** directly beneath the moon or sun.
5. **Banding-Free 10-Bit-Ready Dithering**
   - Replace monochrome white-noise hash with **triangular-PDF Interleaved Gradient Noise (IGN)** (`±0.75` LSB in sRGB after LUT conversion). IGN distributes quantization noise into high-frequency blue-noise-like patterns that are invisible even on 6K Pro Display XDR panels while eliminating Mach banding in deep twilight skies.
6. **App-First Calm Zone, Centered Framing & Calibrated Dark Mode**
   - Keep the **top 45–55%** low-frequency and calm so to-do rows, the dark-glass Add bar (`black(0.54)` linear), section pills, and yellow notes read effortlessly.
   - Keep light-scene upper skies below **~84% luminance** (gently tinted) so `#ffffff` cards maintain crisp figure-ground pop.
   - **Recommended UI updates (implementation phase):**
     - **Center-crop cover** in `view/page.blood` (offsetting the oversized cover image by `-(img_w - width) / 2` and `-(img_h - height) / 2`) so narrower windows and open detail panels frame the scene's heart instead of amputating the right 18–35%.
     - **Per-scene calibrated `dusk(scene)`** in linear light: `0.10–0.18` for night/dark scenes, `0.45–0.62` for dusk/mid scenes, `0.72–0.80` for bright daylight/snow/mist scenes (or subtle dark-mode palette toning inside `paint(scene, w, h, dark)` at zero extra asset bytes!).
7. **Resolution-Independent 5K/6K Crispness Without Bloat**
   - Keep every scene **100% procedural in Blood**, sharing one fast linear-light rendering kernel (`art/canvas.blood`).
   - **Runtime 5K/6K strategy (implementation phase):**
     - Paint at the display's actual physical pixel bucket (`1600×1000` on 1× screens, `2560×1600` on Retina MacBooks, up to `3840×2400` / native backing pixels when maximized on 5K/6K), repainting asynchronously on a background `fork` (debounced ~150 ms) only when the window grows past the current texture.
     - **Lazy thumbnails:** Paint scene-picker thumbnails (`342×200`) on demand on a background thread the first time the Scene sheet opens — guaranteeing **zero launch-time or idle RAM cost** for scenes not in use.
     - **Row-striped parallelism:** Because scanlines are independent once 1D profiles are precomputed, splitting `paint()` across 4–6 tasks on Apple silicon cuts a `1600×1000` render to ~30–40 ms and a `2560×1600` Retina render to ~75–90 ms.

---

## 4. Facelift Plan for the Six Existing Scenes

Every original remains immediately recognizable by its name, silhouette, and mood:

| # | English | Deutsch (CH) | Mood / Mode | Key Facelift Upgrades |
| - | --- | --- | --- | --- |
| 0 | **Fernsehturm** | **Fernsehturm** | Sunset · Mid/Dark | Authentic Berlin Altbau blocks, mansards, Berliner Dom & subtle warm lit windows; calm Spree/rooftop foreground replacing hills; metallic sun-glint on the TV tower sphere + subtle red aviation beacons + atmospheric base haze; linear Rayleigh sunset sky with backlit cirrus wisps. |
| 1 | **Alpine dawn** | **Alpenmorgen** | Dawn · Light/Mid | Sculpted faceted Alpine peaks catching warm apricot-rose sunrise on east faces with cool periwinkle shadows; golden-rose valley mist veils between ridges; organic clustered spruce foreground replacing sawtooth spikes; natural Mie sunrise glow. |
| 2 | **Pine mist** | **Tannennebel** | Morning fog · Light | Multi-scale soft-edged Norway-spruce clusters replacing giant geometric triangles; horizontal drifting valley fog banks tucked between depth layers; slightly deeper sage-mist sky (~80% luma) so white to-do cards pop crisply; calibrated `dusk = 0.76` for dark mode. |
| 3 | **Night lake** | **Nachtsee** | Night · Dark *(Hero)* | **Worked sample below.** Textured lunar maria + dual-lobe corona; 3-layer Kelvin-tinted starfield + subtle Milky Way; rotated wispy moonlit clouds; chiseled moonlit Alpine massif with planar arêtes; two-layer organic spruce shoreline + bay mist; Fresnel mirror lake with sleek horizontal *Mondspur* shimmer ribbons and zero star-speck artefacts. |
| 4 | **Dunes** | **Dünen** | Late afternoon · Light/Mid | Sweeping S-curve dune crests with crisp sunlit ochre windward faces vs cool mauve-terracotta slip-face shadows; fine wind-rippled sand micro-texture; smooth linear zenith-to-peach sky removing the chalky grey sRGB band. |
| 5 | **Workbench** | **Werkbank** | Tactile · Dark/Warm | Crisp multi-scale walnut/oak grain with subtle cathedral arches and fine pores; staggered plank butt joints; chamfered bevel highlights (warm top lip + crisp recessed seam); soft warm overhead window light replacing the murky corner vignette; faster noise kernel. |

---

## 5. Proposed New Scenes (8 New → 14 Total)

All Swiss-German names strictly avoid `ß` (Swiss spelling throughout). Together with the 6 facelifted originals, the 14 scenes balance **light (5), mid/dusk (3), and dark (6)**, spanning **all four seasons, distinct weather, Swiss & European places, and two ultra-quiet minimal tactile surfaces**.

*(Scene sheet note: today `view/sheets.blood` lays out `COUNT / 3` rows of 3 tiles. With 14 scenes, switching to a clean 4-column grid—or trimming 2 optional scenes if Leonard prefers a strict 4×3 = 12 non-scrolling sheet—keeps the picker compact and scannable.)*

| # | English | Deutsch (CH) | Tone | Time / Season / Weather / Place | Visual Concept & UI Legibility |
| - | --- | --- | --- | --- | --- |
| 6 | **Engadin** | **Engadin** | Light/Mid | Crisp late morning · Autumn · Clear · Switzerland | Sunlit golden larch slopes (*Lärchenwald*) framing a calm turquoise Upper Engadin glacial lake beneath sharp snow-dusted Bernina-style peaks and a clear Swiss October sky. Calm mid-cerulean upper sky keeps white to-do cards crisp. |
| 7 | **Alpenglow** | **Alpenglühen** | Dark/Mid | Blue hour · Clear · Switzerland | An iconic jagged Swiss horn peak catching the last rose-coral *Alpenglühen* high on its sunlit face while deep valleys and foreground ridges settle into velvet cobalt twilight and first evening stars. Rich dark upper sky works effortlessly in both light and dark modes. |
| 8 | **First snow** | **Erster Schnee** | Mid/Light | Winter afternoon · Gentle snowfall · Alps | Quiet snow-draped Alpine pasture and dark snow-weighted spruces receding into a soft pewter-slate winter sky, with delicate layered soft-focus snowflakes drifting through open negative space. Slate sky keeps `#ffffff` cards clearly separated. |
| 9 | **Rainy glass** | **Regenfenster** | Dark | Evening · Rain · Cozy interior | Moody rain-beaded window glass looking out onto softly blurred warm amber streetlamp bokeh and cool blue-slate dusk — quiet, atmospheric, and deeply soothing for late-night focus. |
| 10 | **Nordic fjord** | **Nordfjord** | Mid/Dark | Overcast break · Summer · Northern coast | Steep dark basalt cliffs framing a mirror-still slate-emerald fjord beneath layered silver-grey clouds with a single calm shaft of northern light across the water. |
| 11 | **Sakura dawn** | **Kirschblüte** | Light | Soft morning · Spring · Calm mist | Gentle misty spring hills in warm periwinkle and blush morning air, with delicate out-of-focus blossom branch silhouettes tucked softly into the far outer corners so the entire middle stays open and quiet. |
| 12 | **Linen** | **Leinen** | Light | Minimal · Tactile abstract | Ultra-quiet warm unbleached archival linen / cotton paper (`#dfd9ce`–`#ece7de`) with fine cross-hatch weave, subtle organic fibre variation, and soft directional daylight falloff. Zero horizon, zero distraction. |
| 13 | **Slate** | **Schiefer** | Dark | Minimal · Tactile abstract (Swiss Alps) | Ultra-quiet deep matte Alpine slate (`#141a22`–`#212934`) with whisper-subtle mineral cleavage planes, fine stone micro-grain, and velvety tonal depth. Effortless calm for dark mode and minimalists. |

---

## 6. Size, Memory & Speed Trade-Off Plan

Zonu's 2.64 MB DMG and instant launch are non-negotiable brand hallmarks. Comparing pure procedural Blood against bundled compressed rasters for 14 scenes:

| Approach (14 scenes) | DMG Size Delta | 5K / 6K Crispness | Launch / Unused Scene Cost | Editable in `art/` |
| --- | ---: | --- | --- | --- |
| **Pure Procedural Blood (Recommended)** | **+30–45 KB** (+1.5%, DMG ~2.68 MB) | **Native 5K/6K** (infinite resolution) | **0 ms / 0 B** for unused scenes (lazy thumbs) | 100% source code |
| Bundled `1920×1200` WebP (~110 KB avg) | +1.54 MB (+58%, DMG ~4.18 MB) | Blurs 2.6×–3.1× on 5K/6K | Decode ~15–25 ms; 0 B unused RAM | Needs build pipeline |
| Bundled `3840×2400` WebP/HEIF (~420 KB avg) | +5.88 MB (+223%, DMG ~8.52 MB) | Crisp on 5K, slight upscale on 6K | Decode ~55–90 ms; 36.9 MB active RGBA | Needs build pipeline |

### Concrete measurement from the worked sample
- Adding the full standalone `art/night_lake.blood` (594 lines, including the reusable linear-light sRGB LUT, ridged/fBm noise, 3-layer starfield, rotated clouds, planar Alpine facets, Norway-spruce shoreline, Fresnel water + *Mondspur* shimmer, and IGN dither):
  - Executable delta: **+33,089 B (+32.3 KB)** raw (`4,386,166 B → 4,419,255 B`).
  - Compressed delta (`gzip -9 ≈ UDZO`): **+14,861 B (+14.5 KB)** (`2,203,659 B → 2,218,520 B`).
- Once those shared primitives live in a common `art/canvas.blood`, each additional scene adds only its composition parameters and bespoke layer helpers (~3–6 KB raw / ~1.5–3 KB compressed), keeping **all 14 scenes well under +45 KB compressed** in the final DMG.
- **Render speed:** The worked Night lake renders in **130.6 ms** single-threaded at `1600×1000` (already hidden behind macOS window setup on the launch `fork`), and all 6 thumbnails render in **14.1 ms** (+2.5 ms vs baseline 11.5 ms). With 4-thread row-stripe parallelism on Apple silicon, `1600×1000` drops to ~35 ms and `2560×1600` Retina to ~80 ms.
- **Active texture memory:** Single active texture (`replace_image`), scaling only with actual display need: 6.1 MiB at `1600×1000`, 15.6 MiB at `2560×1600` Retina, or 35.2 MiB only when maximized on a 5K/6K screen. Unused scenes consume **0 bytes** once thumbnails are painted lazily on Scene-sheet open.

---

## 7. Worked Sample: Night lake (Before & After)

Implemented live in `art/night_lake.blood` (wired via a 1-line dispatch in `art/scenes.blood`), keeping `blood check`, `blood lint` (0 findings), and `blood test` passing.

### Visual upgrades demonstrated in the sample
- **Sky & Atmosphere:** 5-stop smooth linear-light midnight-to-horizon gradient (no `y = 0.45` crease), moonward horizon airglow, whisper-subtle diagonal Milky Way dust band, and rotated wispy moonlit cirrus veils.
- **Moon & Stars:** Textured lunar maria with gentle limb darkening, two-lobe cool/warm atmospheric corona, and a 3-layer multi-magnitude Kelvin-tinted starfield that naturally attenuates near the moon's glare and horizon mist.
- **Chiseled Swiss Alpine Massif:** Planar moonlit vs shadowed arêtes aligned consistently to the moon at `(1.05, 0.22)` — moon-facing snow-ribbed flanks on both the right summit and left massif, crisp crest rim-light, and two drifting valley mist veils separating the far range, forested foothills, and shoreline.
- **Organic Spruce Shoreline:** Grounded wooded headland bank with two overlapping depths of slender Norway spruces featuring varied sentinel heights and asymmetric drooping whorl boughs (zero picket-fence repetition).
- **Fresnel Mirror Lake & *Mondspur*:** Perspective-foreshortened multi-scale horizontal ripples, grazing-angle mirror-to-deep-indigo Fresnel falloff, sleek horizontal moonlight shimmer ribbons under the moon, gentle shoreline mist sheen, calm bottom margin for the floating toolbar, and zero sheared star-speck artefacts.

### Rendered artefacts in `art/wallpapers-direction/`
- `night-lake-before.png` — original Night lake (`1920×1200`, 1.1 MB)
- `night-lake-after.png` — facelifted Night lake (`1920×1200`, 853 KB — even smaller PNG due to cleaner IGN dithering)
- `night-lake-app-light.png` — real Zonu window (light mode, Week view) showing full moon, massif, lake shimmer, to-dos, pills, ribbon, and toolbar
- `night-lake-app-week-dark.png` — real Zonu window (dark mode, Week view)
- `night-lake-app-detail-light.png` — real Zonu window (light mode, open Detail card)
- `night-lake-app-detail-dark.png` — real Zonu window (dark mode, open Detail card)
- `scenes-picker.png` — real Scene picker sheet showing the facelifted Night lake thumbnail right beside the five current scenes
