# Where the retired wallpapers appear

Inventory of this design checkout. The website and its redirects are untouched.

## Current website

| Picture | Home page selector | Full background | Thumbnail |
|---|---|---|---|
| Fernsehturm | `site/index.html:131`, second button, including its accessible name | `site/img/scene-0.webp` | `site/img/thumb-0.jpg` |
| Workbench | `site/index.html:135`, sixth button, including its accessible name | `site/img/scene-5.webp` | `site/img/thumb-5.jpg` |

The thumbnails appear under the demo. `site/zonu.js:98–128` fetches each button’s `data-src` on hover, focus or click, and installs that picture in the header on selection. The first button restores Night lake. The picker rules in `site/style.css` include the hover label, button sizing and phone spacing. Neither the JS nor CSS keeps a second list of names. The lower demo uses Dunes (`site/index.html:168`).

`releases/old-address/vercel.json:37,41,43,48` permanently forwards all four old asset URLs to zo.nu. Keep each old URL resolvable in one hop if the files go away. `tools/old_address_tests.blood` checks for existing destinations. `site/rehearse.sh` and `site/live.sh --old` also use these rules.

## Screenshots and metadata

- **Historical city image.** `docs/history/ding-0.1.0.md:29` embeds `docs/history/ding-0.1.0-detail.webp`. The task panel covers the tower but the original skyline is visible. Preserve it as release history. The adjacent week screenshot shows Night lake. No Workbench screenshot turned up.
- **README.** `README.md:7–10` uses `docs/zonu.png` and `docs/zonu-dark.png`. Both show Night lake. The “Six wallpapers” count on line 16, `docs/architecture.md:13` and `docs/zonu/copy.md:309` deserve a count check after the pick. `docs/data-format.md:33` uses a legacy ID 0 example. `docs/zonu/rename.md:170–176,482` describes historical defaults.
- **Other site assets.** Visually checked the full and 800, 1200 and 1600 px versions of `site/img/detail*.webp` and `site/img/week*.webp`. All show Night lake, including the copies linked from `CHANGELOG.md` and the generated release and changelog pages. The home and 404 backgrounds use `site/img/night-lake-{1280,2080,tall}.webp`.
- **Link previews.** `site/index.html`, `site/releases/index.html` and `site/changelog/index.html` point Open Graph and Twitter at `site/img/preview.jpg`, a Night lake composition. The alt text describes the lake. The manifest uses icons. `tools/pages.blood` uses detail and week for structured screenshot metadata. Neither retired scene appears there or in the icon art.

## Generation

- `tools/artwork.blood` previously exported both retired full-size PNGs in its catalogue loop. It now exports only current IDs. No checked-in converter for the picker’s WebP and JPEG pairs was found. Regenerate chosen pairs explicitly during the site update.
- `art/pictures.sh` calls `tools/shot.blood` in site mode, which selects ID 3, and runs the artwork tool. `art/window.html` frames the screenshots. `art/preview.html` combines the 2080-wide night sky, icon and detail shot. The script exports the README windows, website detail/week variants, icons and link preview. It does not replace the four picker files above.
- `site/stamp.sh` stages and versions the files and generates the release pages. The selectors and assets should change together when the website work is approved.
