# Zonu icon choices · B · Astra

This is the first round, preserved at `42641a9`. See the [final selection](final/FINAL.md) for the current drawings and regeneration instructions.

[Large sheet](out/contact-large.png) · [Light and dark Docks at actual size](out/contact-small.png)

I’d put **Sail** next to **Night lake** in the picker. You get the same lake in full daylight. The white sailcloth turns the tick dark, so even a tiny Dock icon feels different. **Graphite** is my pick for a quiet Dock.

| No. | English | Deutsch (CH) | Drawing | Extra ICNS bytes |
| --- | --- | --- | --- | ---: |
| 01 | Night lake | See bei Nacht | The original red bookmark touches the still water. Default, unchanged. | 0 |
| 02 | Alpenglow | Alpenglühen | The first light strikes the snow and breaks into a trail on the water beside an aubergine ribbon. | 341,900 |
| 03 | Pines | Föhren | Two birds above four banks of green, with the mist lifting between the trees. | 322,529 |
| 04 | Sail | Segel | A red sail passes a white canvas bookmark with a navy tick. | 319,350 |
| 05 | Dunes | Dünen | A line of footprints leads over the nearest dune to the notch in the red cloth. | 289,265 |
| 06 | Chime | Glockenklang | An Alpine bell swings on a golden bookmark. The three water rings turn into sound waves. | 320,106 |
| 07 | Starred | Mit Stern | The star from a favourite to-do takes the place of the tick under a violet sky. | 272,618 |
| 08 | Graphite | Graphit | A charcoal bookmark and white tick on warm paper, with the stitching left off. | 179,634 |

## One cut of cloth

Every drawing uses the stable bookmark plan in [art/icon.blood](../icon.blood). The 824 × 824 tile starts at (100, 100) on the 1024 grid. The cloth is 432 units wide. Its two tips reach 824 and its notch rises to 728. Only Zonu Nightly gets the single point, cobalt cloth and crescent. The first choice calls the existing stable drawing directly.

The landscapes keep the horizon low so the tick has room. The warm snow faces and broken reflection in Alpenglow echo the light in the wallpaper studies. Pines uses separate veils of mist between the firs. I reviewed the Night lake sample at `623903e` and the landscape studies at `f145b3e` on the two remote wallpaper branches. All alternate shapes are original Blood drawings. The sheets use Zonu’s own copy of Figtree.

## Dock sizes

At 128 px and above the seam and shadows follow the full drawing. At 64 and 32 the bookmark spans 14 of 32 grid columns, with just five columns on each bank inside the rim. The bell stands upright and loses two waves on either side. At 16 there are eight columns of cloth, two of scenery on each side and a six-column pixel drawing for each mark. Even the clapper has a clear pixel between it and the notch.

The light and dark sheets use the same pixels. View the small sheet at 100%. I checked greyscale as a proxy for tinting. The test checks that both tips differ from the middle by more than 20 levels out of 255 and that corners stay clear. Alpenglow, Pines and Dunes are closest at 16 px without colour. Keep the names beside the choices. These are Dock mockups, with no system appearance changes or native tinted-icon previews.

## Size and reproduction

Seven additional complete ICNS files total **2,045,402 bytes (2,045.402 KB)** before disk-image compression. Each was measured with the same ten iconset slots and `iconutil -c icns` as [mac/bundle.sh](../../mac/bundle.sh). The existing 347,210-byte default is excluded.

I’d keep the default ICNS and render a chosen alternate on demand. The 21 SVG drawings for the seven alternates together measure **7,458 bytes (7.458 KB)** with four-byte length prefixes and one zlib level 9 stream. The repeated geometry compresses together. That measures the art payload only. Runtime integration and its effect on the DMG remain unmeasured. This design branch adds no picker, resources to the app bundle or release changes.

At commit `42641a9`, from the repository root on a Mac with Blood, uv and iconutil, run `uv run art/icon-choices/proofs.py`. The script renders all seven pixel sizes in a temporary folder, measures the ICNS files and compressed drawings, then writes the review PNGs.

- [art/icon_choices.blood](../icon_choices.blood) draws the alternates.
- [art/icon-choices/render.blood](render.blood) renders with Blood’s SVG and PNG libraries. [proof_tests.blood](proof_tests.blood) checks the silhouettes.
- [art/icon-choices/proofs.py](proofs.py) assembles the sheets and measures the artwork.
- [art/icon-choices/out/](out/) contains `01-16.png` through `08-512.png`, each number at 16, 32, 64, 128 and 512 px, plus the two sheets linked above.
