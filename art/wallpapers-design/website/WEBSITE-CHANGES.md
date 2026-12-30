# Night lake on zo.nu

The base is `356243c` on `t3/zonu-wallpapers-full-design-set-astra`. The two commits on `t3/zonu-website-wallpapers` have disjoint file lists. Nothing was published.

## (a) Decorative backgrounds · e332e97

This commit can go first. To take just the website backdrop change, pick this commit alone, without merging the design branch. The rendered files are checked in. Regenerating them needs the refreshed painter.

- `site/img/night-lake-{1280,2080,tall}.webp` supply Home, 404, Releases and Changelog. The wide cut places the moon 91% of the way across. The tall cut excludes it and keeps the small print above the ridge. Star highlights are limited against the surrounding sky.
- `site/pages.css` restores the shading behind the 404, Releases and Changelog headers. Chromium ignored the previous radial gradient.
- `tools/artwork.blood` adds a backdrop-only export. `art/backdrops.sh` renders Night lake at 3600 × 2250 and writes the three crops using the existing Pillow pipeline.

The first demo button restores the page backdrop, so its canvas also changes in (a). The original six buttons, thumbnails, other scenes, app windows and shared link card stay as they were until (b).

## (b) App pictures and demo · hold for the matching download

- `site/index.html` leads with Night lake (3), then Alpine dawn (1), Pine mist (2), Dunes (4), Linen (12), Graphite (13) and Dusk (14). The existing `site/zonu.js` reads the buttons’ `data-src` values and restores the responsive picture on the first button. It needs no second list or code change. The lower Quick Add demo shares scene 4.
- `site/style.css` serves both the home backdrop and the interactive demo, so all changes to it travel in (b). It restores the home gradient, extends the shade behind the handwritten hint on lighter scenes and wraps the picker on very narrow screens.
- `site/img/scene-{0,1,2,4,5,12,13,14}.webp` and `site/img/thumb-{0,1,2,3,4,5,12,13,14}.jpg` include four compatibility copies. Scene and thumb 0 serve Night lake, and 5 serves Dunes. No button uses those IDs. The rules in `releases/old-address/vercel.json` stay unchanged. All 35 forwarded image-folder destinations returned the expected files locally in one request each, including the four old names.
- `site/img/detail.webp`, `site/img/week.webp` and their `-800`, `-1200` and `-1600` variants also supply the generated changelog and screenshot metadata. `site/img/preview.jpg` combines the decorative sky with an app window, so the whole link preview waits for (b). No film or video was found in the checkout.
- `docs/zonu.png`, `docs/zonu-dark.png` and `README.md` update the README windows, remove the fixed count and describe regeneration. `art/pictures.sh` uses the site shots from `zonu.shot.main` and the exported scenes from `zonu.artwork.main`. Its optional `CHROME` path allowed a cached browser with a scratch profile. No new dependency or external artwork.
- This report and `art/wallpapers-design/website-b64/` are review material outside the site.

**Dusk is provisional.** ID 14 is in `art/scenes.blood` and `view/sheets.blood` builds the picker from those IDs. If Leonard removes it before release, drop the Dusk button and the scene-14 and thumb-14 files. The exporter follows the app catalogue but does not delete old files. Refresh the picker captures and page weights then. Nothing in (a), the app shots, Dunes demo or link card depends on Dusk.

## Inventory left unchanged

- `docs/history/ding-0.1.0.md` line 29 embeds `docs/history/ding-0.1.0-detail.webp`. It shows the original Fernsehturm skyline, with the tower behind the detail panel. Line 24 embeds `ding-0.1.0-week.webp`, which shows the old Night lake. No historical Workbench screenshot or other retained screenshot of either retired scene was found.
- PR #20 was inspected at `origin/t3/zonu-german-website` (`cb523aa`) in a temporary export. In `site/de/index.html`, line 138 offers **Fernsehturm** through `scene-0.webp` and `thumb-0.jpg`. Line 142 offers **Werkbank** through `scene-5.webp` and `thumb-5.jpg`. Both thumbnails appear beneath the list and both full scenes can replace the header through the shared script. The English counterpart on that branch still has those choices at lines 137 and 141. Update both sets of labels and IDs when integrating that branch, or they will label the compatibility copies incorrectly.
- The German home page also shares the old Night lake, detail, Week and Dunes assets. The separate `site/img/preview-de.jpg` shows the original Night lake twice, behind the German title and inside the window. Regenerate it for the matching release. All three German templates reference it at lines 21 and 29.
- Visually checked the generated German pages at both widths. `site/de/releases/index.html` shows the old night sky and no visible app screenshot. `site/de/changelog/index.html` shows that sky and, in the generated 0.2.0 entry, the old Night lake Week and detail shots. Neither page nor the German preview depicts the retired pair. Historical release copy is unchanged.

## Checks

Chromium, 1440 × 900 desktop and 390 × 844 touch, one image pixel per CSS pixel. The local copies were filled with `zonu.pages.main` using the repository release list. No deployment, download, performance suite or full test run. Blood check and lint passed with zero findings. Targeted Blood tests covered the 13 page cases, one old-address case and one painter case.

The four pages have no horizontal overflow. At 390 px, the tall 1120 × 1400 source fills the header with the moon out of frame. Seven 44 × 44 px targets fit on one row, 6.23 px apart with about 22 px on either side. At 320 px they wrap four plus three with 10 px gaps. At 1280 px the smaller wide source loads. Taps at 320 and 390 and keyboard selection at 1280 and 1440 switched through every scene and restored the responsive Night lake. The enlarged phone windows pan horizontally by design. Both Quick Add states show the refreshed dunes.

### Text contrast

Minimum relative-luminance ratios across glyphs in each group, shown as desktop / phone, each relative to 1. The background was captured losslessly with text fill and shadows removed. Black and white text renders locate glyph pixels with at least 35/255 coverage. The ratios compare the computed foreground to those background pixels, including gradients and translucent surfaces. These are samples at the specified sizes. The targets are 4.5 for ordinary text and 3 for large text.

| Page or selected scene | Brand, navigation and sound | Heading including gold | Body copy | Small print | Handwritten hint | Today |
|---|---:|---:|---:|---:|---:|---:|
| Home, (a) alone | 6.28 / 10.34 | 4.15 / 4.03 | 8.26 / 7.77 | 5.59 / 5.76 | 5.75 / 5.70 | 7.59 / 8.06 |
| Home, Night lake | 9.65 / 14.35 | 7.05 / 6.85 | 11.67 / 10.84 | 8.46 / 6.97 | 5.75 / 5.80 | 7.84 / 8.07 |
| Alpine dawn | 10.71 / 13.09 | 6.36 / 6.75 | 7.49 / 8.04 | 6.75 / 6.78 | 6.40 / 6.63 | 7.42 / 7.43 |
| Pine mist | 9.48 / 11.19 | 5.93 / 5.66 | 6.87 / 6.98 | 6.30 / 6.41 | 6.20 / 6.54 | 7.33 / 7.25 |
| Dunes | 10.56 / 12.40 | 6.94 / 6.64 | 7.46 / 7.76 | 6.44 / 6.49 | 6.30 / 6.30 | 7.00 / 6.78 |
| Linen | 7.36 / 8.56 | 5.27 / 5.23 | 7.02 / 7.03 | 6.40 / 6.39 | 6.03 / 6.31 | 6.93 / 6.63 |
| Graphite | 14.91 / 17.64 | 12.03 / 11.92 | 17.34 / 17.34 | 17.34 / 17.34 | 17.19 / 17.19 | 10.27 / 10.13 |
| Dusk | 13.82 / 16.57 | 10.05 / 9.92 | 12.20 / 12.04 | 9.02 / 9.19 | 8.18 / 8.24 | 7.51 / 7.18 |
| 404 | 10.16 / 16.00 | 9.36 / 10.20 | 9.45 / 9.58 | — | — | — |
| Releases | 9.34 / 8.69 | 9.35 / 11.34 | 11.56 / 12.29 | 9.82 / 9.10 | — | — |
| Changelog | 8.90 / 8.99 | 10.41 / 10.70 | 11.56 / 10.47 | 9.84 / 6.63 | — | — |

The button labels measure 11.23 / 11.15 on Home, 11.23 / 11.07 on Releases and 11.23 / 11.23 on 404. The stable badge is 10.16 on both. Quick Add’s hint is 11.23 / 11.54 and Inbox is 5.57 / 7.10. In the 1200 × 630 preview template, the minimum is 4.72 on the gold headline before JPEG compression.

### Page weight in bytes

Each row counts each requested local path once, including filled HTML, CSS, JS, fonts, all inline and lazy images and the automatic phone sound preload. The figures use file bytes before HTTP compression or cache stamping, with no pointer movement, zoom, picker interaction, manual scrolling, browser chrome or disk image. Lazy images were explicitly loaded. On both widths Chromium selected 800 px app shots. The larger variants and unused scene choices are outside the default totals.

| Page | Images before | Images after | Total before | Total (a) | Total (a) + (b) | Change |
|---|---:|---:|---:|---:|---:|---:|
| Home desktop | 131552 | 170146 | 227465 | 240619 | 266407 | +38942 |
| Home phone | 119062 | 149934 | 225343 | 230775 | 256563 | +31220 |
| 404 desktop | 34807 | 47961 | 90592 | 103795 | 103994 | +13402 |
| 404 phone | 22317 | 27749 | 78102 | 83583 | 83782 | +5680 |
| Releases desktop | 34807 | 47961 | 98887 | 112090 | 112289 | +13402 |
| Releases phone | 22317 | 27749 | 86397 | 91878 | 92077 | +5680 |
| Changelog desktop | 83339 | 101813 | 144327 | 157530 | 163049 | +18722 |
| Changelog phone | 70849 | 81601 | 131837 | 137318 | 142837 | +11000 |

### Changed images in bytes

Paths are under `site/img/` unless otherwise shown. A dash marks a new file. The site subtotal includes the legacy copies, the social card and all resolutions. Pine mist is the largest optional scene and loads only on intent.

| Image | Before | After | Change |
|---|---:|---:|---:|
| `detail-1200.webp` | 43118 | 48906 | +5788 |
| `detail-1600.webp` | 60628 | 69082 | +8454 |
| `detail-800.webp` | 24842 | 27976 | +3134 |
| `detail.webp` | 111998 | 131818 | +19820 |
| `night-lake-1280.webp` | 18038 | 22940 | +4902 |
| `night-lake-2080.webp` | 32028 | 45182 | +13154 |
| `night-lake-tall.webp` | 19538 | 24970 | +5432 |
| `preview.jpg` | 88913 | 95036 | +6123 |
| `scene-0.webp` | 24398 | 45182 | +20784 |
| `scene-1.webp` | 30442 | 55232 | +24790 |
| `scene-12.webp` | — | 41504 | +41504 |
| `scene-13.webp` | — | 10764 | +10764 |
| `scene-14.webp` | — | 76062 | +76062 |
| `scene-2.webp` | 47216 | 155880 | +108664 |
| `scene-4.webp` | 17608 | 41036 | +23428 |
| `scene-5.webp` | 25840 | 41036 | +15196 |
| `thumb-0.jpg` | 3808 | 2874 | -934 |
| `thumb-1.jpg` | 3585 | 3407 | -178 |
| `thumb-12.jpg` | — | 801 | +801 |
| `thumb-13.jpg` | — | 618 | +618 |
| `thumb-14.jpg` | — | 3574 | +3574 |
| `thumb-2.jpg` | 4365 | 3854 | -511 |
| `thumb-3.jpg` | 3140 | 2874 | -266 |
| `thumb-4.jpg` | 2790 | 2707 | -83 |
| `thumb-5.jpg` | 3455 | 2707 | -748 |
| `week-1200.webp` | 40004 | 45690 | +5686 |
| `week-1600.webp` | 56822 | 64986 | +8164 |
| `week-800.webp` | 23690 | 25876 | +2186 |
| `week.webp` | 102366 | 121126 | +18760 |
| **Site subtotal** | **788632** | **1213700** | **+425068** |
| `docs/zonu.png` | 609155 | 792326 | +183171 |
| `docs/zonu-dark.png` | 619007 | 801013 | +182006 |

## Review copies

[MANIFEST.txt](../website-b64/MANIFEST.txt) lists the decoded bytes, SHA-256, part count and dimensions for 68 JPEGs. All 921 parts were decoded and checked against the originals. Concatenate a JPEG’s `.b64.part00` onward in filename order before decoding. Each part has at most 15000 characters.

- Full pages use `{home,404,releases,changelog}-{desktop,phone}-{before,after}.jpg`. The two additional `home-*-a.jpg` captures isolate (a).
- The top demo uses `picker-{ID}-{desktop,phone}-{before,after}.jpg`. Before IDs are 3, 0, 1, 2, 4, 5. After IDs are 3, 1, 2, 4, 12, 13, 14. The two additional `picker-3-*-a.jpg` captures show the interim hero.
- Enlargements and the lower demo use `{detail,week,dunes,quick-add}-{desktop,phone}-{before,after}.jpg`. The last two show the keys and the open field.
- The card and README use `{preview,zonu,zonu-dark}-{before,after}.jpg`.
