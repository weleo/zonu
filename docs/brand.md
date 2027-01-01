# Ding Brand Identity

*Ding* is German for "thing", and it's the sound of getting one done.

Ding is a native Mac to-do list built around quiet, tactile craft: warm wood and cream paper, a stitched
crimson bookmark ribbon, a struck brass desk bell, atmospheric landscapes, and crisp native Mac software.
Nothing in Ding feels rented or loud — its icon, wallpapers, and bell chimes are generated straight from
Blood code, and its website pairs that physical warmth with expressive editorial energy.

---

## 1. Brand Essence

- **Core idea:** *Done sounds good.* Ticking off a to-do should feel physical, immediate, and quietly
  rewarding — like tapping a brass service bell on a wooden desk.
- **Personality:** Tactile, warm, crisp, unhurried, honest.
- **Visual bridge:** Classic Mac stationery warmth (wood frame, ruled paper, stitched red ribbon, brass bell)
  meets calm dusk atmospheres (*Alpenglow* and six procedural landscapes) and disciplined modern utility.
- **What Ding is not:** Corporate productivity theatre, neon gamification, or a bloated "workspace OS".

---

## 2. Marks & Lockups

The app icon is defined procedurally in [art/icon.blood](../art/icon.blood) across three optical sizes;
in-app emblems live in [art/brand.blood](../art/brand.blood).

### Primary App Icon (`ding.icon.draw`)
A warm walnut-wood frame enclosing cream ruled paper, draped with a stitched crimson bookmark ribbon that
carries the brass Ding bell with a recessed crimson checkmark and ivory plate. Drawn on Apple's `1024 × 1024`
icon grid in **three distinct optical cuts** so edges always land on whole pixels:

| Cut | Rendered size | Details |
| --- | --- | --- |
| **Full** (`.Full`) | `128 px` and up | Full woodgrain lines, inner rim highlight, ruled paper shadow & lines, stitched ribbon seam, four brass chime rays, soft bell drop shadow |
| **Small** (`.Small`) | `32 px` – `64 px` | Grid-snapped on a `32` grid; omits woodgrain, paper rules, stitches, and rays; bold brass bell + crimson checkmark |
| **Tiny** (`.Tiny`) | `16 px` | Expanded frame (`64`–`960`) and simplified bell silhouette with no checkmark so it stays legible at menu/favicon scale |

### Standalone Bell Mark
The brass desk bell on its own (dome, plunger button, four chime rays, ivory base, recessed checkmark), used
directly over dark dusk/indigo or petrol surfaces — such as the website navigation bar beside the wordmark —
where the full wood-and-paper icon tile would compete with the scene.

### Monochrome / Template Mark
For single-ink contexts (macOS menu bar, print, stamps, monochrome badges), render the standalone bell in one
solid ink with the checkmark knocked out as negative space. Preserve the four chime rays and the ivory base
bar gap so the silhouette stays unmistakable at `16 pt`.

### Wordmark & Lockups
- **Wordmark:** `Ding` in sentence case (never `DING` or `ding`).
  - **In-app:** SF Pro Bold (`19 pt`, `-0.02em`), paired with the `34 × 34 pt` Small icon (`9 pt` gap).
  - **Website / Editorial:** **Figtree** ExtraBold (`830`, `-0.038em`), paired with the standalone brass bell
    mark (`10 px` gap).
- **Clearspace:** Keep at least `0.25×` the mark height clear on all sides.
- **Minimum size:** App icon `16 × 16 px` (using `.Tiny`); standalone bell `18 px` wide; lockup `20 px` tall.

### Companion Emblem: Starred Ribbon (`RIBBON`)
A vertical crimson swallowtail ribbon (`22 × 34`, `#db4c3f`) with a centered white five-point star. Mirrors
the app icon's stitched bookmark motif inside the list itself; reserved exclusively for starred to-dos.

### Do / Don't
- **Do** use the optical cut that matches the render size (`icon.svg` for `≥128 px`, `icon-small.svg` for
  `32–64 px` favicons/headers/footers).
- **Do** keep the bell upright with all four rays intact at large sizes.
- **Don't** scale the `1024 px` Full icon down to `16 px`, recolour the ribbon or bell dome to arbitrary
  hues, stretch the tile, or place the yellow brass bell directly on pale cream/yellow surfaces.

---

## 3. Colour System

Ding's palette has three coordinated layers: **Tactile Brand Materials** (from the icon), **Editorial / Web
Atmosphere** (from the website redesign), and **Adaptive Mac Chrome** (from [view/look.blood](../view/look.blood)).

### Layer A — Tactile Brand Materials (`art/icon.blood`)

| Role | Token / Gradient | Hex | Use |
| --- | --- | --- | --- |
| Ribbon Red | `red` gradient | `#ee6048` → `#bd2f20` | App icon ribbon; `#db4c3f` / `#e6473e` in-app & web star ribbons |
| Ribbon Stitch | `seam` | `#ffd9c2` (80%) | Tactile thread stitch accent on ribbon |
| Brass Bell | `brass` gradient | `#ffe08a` → `#f0a93a` | Bell dome, plunger, chime rays (`#ffd98a` rays, `#d98a1f` stem) |
| Engraved Crimson | bell tick | `#a32718` | Checkmark recessed into the brass dome on the red ribbon |
| Bell Ivory | plate | `#fff3da` | Base rim grounding the bell |
| Walnut Frame | `wood` gradient | `#d9a066` → `#94552a` | App icon frame (`#5b2e12` woodgrain) |
| Ruled Paper | `paper` gradient | `#fffaf0` → `#f5e6cb` | App icon notepad (`#e4cfae` horizontal rules) |

### Layer B — Editorial & Web Palette (Website Visual Refresh)

| Role | Light | Dark | Use |
| --- | --- | --- | --- |
| Alpenglow Indigo | `#102362` | `#0b1232` | Hero backdrop, dusk sky ground, dark-mode web canvas |
| Deep Indigo Band | `#101f54` | `#101f54` | Install section backdrop |
| Editorial Ink | `#121e41` | `#fbfbff` | Headlines and body copy on the site |
| Editorial Soft | `#4e5b74` | `#c2cbe5` | Secondary descriptions & captions |
| Cool Paper | `#fbfbff` | `#0b1232` | Clean page surface below the hero |
| Cobalt Blue | `#225caf` | `#8fbdff` | Links, calendar accents, due times on the site |
| Brass Pill CTA | `#ffdb6e` → `#ffc341` | `#ffdb6e` → `#ffc341` | Primary download button (`#181c30` ink, `#d89022` bevel, `#ffcf55` focus) |

### Layer C — Adaptive App UI (`view/look.blood`)

Every UI token carries both a Light and Dark value so Ding tracks macOS appearance automatically.

| Role | Token | Light | Dark | Use |
| --- | --- | --- | --- | --- |
| Brand / Fill | `PETROL` / `Colors.brand` / `Colors.fill` | `#17616b` | `#6cc7d2` (ink) / `#217580` (fill) | Sidebar wordmark, primary in-app buttons, chips, switches |
| Sky Blue | `Colors.blue` | `#2b88d9` | `#62b1f6` | Due dates, Inbox, "Create list", interactive links |
| Ribbon Red | `Colors.red` | `#db4c3f` | `#ff7b6e` | Starred ribbon & symbol, overdue dates |
| Today Green | Sidebar Today | `#5aa845` | `#5aa845` | Today smart-list sun |
| Week Amber | Sidebar Week | `#e8912d` | `#e8912d` | Week smart-list calendar |
| Warm Note | `Colors.note` | `#fffbea` | `#2f2d22` | To-do yellow note pad |
| Drop Target | `Colors.target` | `#ffe2a0` | `#6a5422` | Drag-and-drop insertion guide |
| Ink / Soft / Faint | `ink` / `soft` / `faint` | `#2b2f33` / `#6d7378` / `#a3a9ae` | `#e8eaec` / `#a7aeb4` / `#868e95` | Text hierarchy |
| Surfaces | `foot` / `side` / `panel` / `card` | `#eceff1` / `#f4f6f7` / `#f6f7f8` / `#ffffff` | `#191c1e` / `#1c1f22` / `#202326` / `#292d31` | Window elevation stack |
| Selection | `chosen` / `picked` | `#cfe4f5` / `#dcecf9` | `#27455e` / `#2b4054` | Active list & selected to-dos |

**Contrast discipline:** Brass buttons (`#ffcf55` / `#ffc94d`) always carry dark ink (`#181c30` or
`#2a2109`, >11:1), never white. White text sits on Petrol (`#17616b`, 6.9:1), Ribbon Red (`#bd2f20`, 6.2:1),
or Deep Indigo (`#101f54`, 14.8:1).

---

## 4. Typography

Ding uses a deliberate **two-register typographic system**: native system clarity inside the Mac app, paired
with warm editorial personality on the website and marketing materials.

### Editorial / Web Register
- **Primary face — Figtree** (OFL, weights `300–900`): Geometric yet friendly sans-serif for headlines, UI
  demos, and copy.
  - Hero Display (`h1`): `clamp(56px, 7.8vw, 122px)`, weight `800`, tracking `-0.027em`, line-height `1.04`.
    Signature treatment: highlight the payoff word (*"good."*) in Brass (`#ffcf55`) with three crisp chime
    rays and an organic underline flourish.
  - Section Headings (`h2`): `clamp(36px, 3.65vw, 52px)`, weight `790`, tracking `-0.032em`, line-height `1.06`.
  - Wordmark: `32 px`, weight `830`, tracking `-0.038em`.
  - Body: `18 px`, weight `500`, line-height `1.5`.
- **Annotation face — Caveat** (OFL, weights `400–700`): Handwritten script used **sparingly** for brief
  margin nudges (e.g. *"Try it!"* tilted `-10°` with a hand-drawn arrow pointing to the live checklist).
  Never use Caveat for body copy, headings, or UI labels.

### App Register
- **Primary face — SF Pro** (`-apple-system, BlinkMacSystemFont, system-ui, sans-serif`): Native macOS legibility
  and instant rendering.
  - Sidebar brand `19 pt` Bold (`-0.02em`), list title `22 pt` Bold, to-do row `14 pt` Regular, buttons &
    chips `13 pt` Semibold, dates & counts `12 pt` Regular/Medium.

---

## 5. Scenery & Illustration

Ding's lists float over calm worlds rather than sterile white voids.

- **Hero Illustrated World — Alpenglow** (website opening scene): A dusk alpine lake framed by pine trees,
  glowing cabin windows, golden sunset peaks, and an open starry indigo sky that leaves breathing room for
  the headline and interactive demo window.
- **Six Procedural App Scenes** ([art/scenes.blood](../art/scenes.blood)): Painted pixel-by-pixel in code
  with zero bundled photos, each supplying its own header tint and dark-mode dusk overlay (`0.5` black, or
  `0.15` for *Night lake*):
  0. **Fernsehturm** (`#2f2a4a`) — Berlin dusk skyline
  1. **Alpine dawn** (`#3d4a73`) — Cool first-light ridges
  2. **Pine mist** (`#1f3d3c`) — Layered fir slopes in fog
  3. **Night lake** (`#0d1a33`) — Still midnight peaks
  4. **Dunes** (`#7a3f2a`) — Warm terracotta swells
  5. **Workbench** (`#4a2c17`) — Grounded walnut woodgrain

---

## 6. Motion & Tactility

Motion tokens live in [view/look.blood](../view/look.blood) and are guarded by automated tests:

1. **The 200 ms ceiling:** Nothing moves for longer than a fifth of a second.
2. **Instant navigation:** Switching lists, smart lists, or search happens in `0 ms`.
3. **Named springs:**
   - `QUICK` — `130 ms` enter / `110 ms` exit, bounce `0.0` (panels, hover, layout settling).
   - `POP` — `150 ms` enter (bounce `0.25`) / `100 ms` exit (bounce `0.0`) for the checkbox checkmark.
4. **Celebratory micro-detail (web):** Completing a to-do pairs the `POP` checkmark with a `200 ms` radial
   brass spark burst (`#ffad18`), and the primary Brass Pill button depresses `2 px` on press like a physical
   key.
5. **Reduced motion:** Always honor `prefers-reduced-motion: reduce` by removing transitions and animations.

---

## 7. Sonic Identity

Sound is half of Ding's name. All chimes are synthesized in [art/chime.blood](../art/chime.blood) at
`44.1 kHz` using five slightly inharmonic bell partials (`1.0, 2.0, 2.76, 5.40, 8.93`), relative amplitudes
(`1.0, 0.42, 0.30, 0.14, 0.05`), staggered exponential decays (`3.4, 4.6, 6.5, 12.0, 22.0`), a `2 ms` strike
attack, and a click-free 10% tail fade.

- **Completion chime (`done`):** Single crisp strike at **E6 (`1318.5 Hz`)**, `1.1 s`. Rings immediately on
  check-off.
- **Reminder chime (`reminder`):** Rising two-note interval — **C6 (`1046.5 Hz`)** followed `220 ms` later by
  **E6 (`1318.5 Hz`)**, `1.6 s` — unmistakable from completing a to-do.

---

## 8. Voice & Copy

Ding sounds like a thoughtful craftsperson speaking plainly: short sentences, concrete everyday tasks, and
complete honesty.

- **Plain over clever:** Describe what actually happens (*"Tick something off and the bell rings."*).
- **Real tasks, not lorem ipsum:** *Call Grandma*, *Paint the hallway*, *Water the plants*, *Book a weekend
  getaway*, *Watch the sunset*.
- **Honest about boundaries:** *"No account needed. Your to-dos stay on your Mac."* / *"Apple silicon tested
  · Intel untested"*.
- **Sentence case** across UI labels, headings, and buttons.

| Write | Don't write |
| --- | --- |
| Done sounds good. | Supercharge your daily productivity workflow! |
| Just type "tomorrow". | AI-powered natural language task ingestion. |
| Your week in one place. | Unified multi-horizon task orchestration. |
| No account needed. Your to-dos stay on your Mac. | Zero-knowledge local-first privacy architecture. |
| Put Ding on your Mac | Get Started Today — Free Forever! |

---

## 9. Cross-Surface Alignment Notes

Because the icon redesign (`main`), website refresh (`t3/website-visual-refresh`), and app UI (`view/look.blood`)
evolved in parallel, keep these three seams synchronized when merging:

1. **Icon sync on the website:** Ensure the website's `site/img/icon.svg`, `site/img/icon-small.svg`, and
   `site/img/icon-180.png` pull from the new `art/icon.blood` red-ribbon-on-wood icon (using `icon-small.svg`
   for favicons and small badges, `icon.svg` for the `96 px` install mark).
2. **Primary accent harmony (open decision):** The app sidebar wordmark and primary controls currently use
   **Petrol** (`#17616b` / `#6cc7d2`, originally matched to the old petrol icon tile), while the new icon
   leads with **Ribbon Red** (`#db4c3f`) + **Brass** (`#ffd76a`) + **Walnut** and the website leads with
   **Alpenglow Indigo** (`#102362`) + **Cobalt** (`#225caf`) + **Brass**. Decide whether Petrol remains the
   app's quiet signature control colour or shifts toward Ribbon Red / Cobalt / Indigo so app, icon, and site
   share one unmistakable accent family.
3. **Alpenglow scene:** Consider whether *Alpenglow* stays website-exclusive or joins `art/scenes.blood` as a
   built-in scene option.
