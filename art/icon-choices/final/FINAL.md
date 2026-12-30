# Zonu · Eight bookmarks

[Large sheet](contact-large.png) · [Light and dark Docks](contact-small.png) · [Greyscale](contact-grey.png)

**I recommend these eight, in this order, with Night lake still the default.** Sail is the strongest daylight alternative. Its ivory cloth stands out even at 16 px. For someone who wants less detail, Paper keeps the familiar red and Graphite keeps the landscape.

| No. | English | Deutsch (CH) | Idea and origin |
|---|---|---|---|
| 01 | [Night lake](01-night-lake-512.png) | See bei Nacht | Both proposals. The original stable drawing, byte for byte, with the two tips touching the lake. |
| 02 | [Alpenglow](02-alpenglow-512.png) | Alpenglühen | B’s snow and reflected sunlight with A’s periwinkle dawn. A lighter violet ribbon and a sun on the right separate it from the default. |
| 03 | [Pines](03-pines-512.png) | Föhren | B’s birds and tiered firs with the pale valley from A’s Pine Mist. More mist at the foot and a brighter green ribbon. |
| 04 | [Sail](04-sail-512.png) | Segel | B’s little red sail in a softer blue sky. The navy tick keeps its contrast against the ivory canvas. |
| 05 | [Belfry](05-belfry-512.png) | Glockenturm | A’s brass and B’s warm evening colours. The bell hangs in a lit tower beside the tick. Its reflection replaces the sound waves. |
| 06 | [Fireflies](06-fireflies-512.png) | Glühwürmchen | A’s Spark and B’s Starred. The glints hover over reeds and water, leaving the tick alone on the pink ribbon. |
| 07 | [Paper](07-paper-512.png) | Papier | A’s cream paper with B’s unstitched edge. Blank paper, a firmer rim and the original red. |
| 08 | [Graphite](08-graphite-512.png) | Graphit | A’s slate lake with a lighter pewter bookmark. A new saddle, two stands of firs and shorter reflections keep the shoreline legible. |

The warm choice and the bell share one scene. This keeps the light of Dunes without relying on tiny footprints. Paper fills the material slot, so Workbench can stay a wallpaper. The landscape drawings follow the snow faces, mist and broken reflections in the wallpaper studies at `81662f6` and `2115269`. The two icon proposals were Neon A at `7154af9` and Astra B at `42641a9`.

## Reading the small drawings

Every icon uses the stable 824 × 824 tile on the 1024 canvas, the same swallowtail and the same tick. Sail alone reverses the tick’s colour. The pointed bookmark and crescent stay exclusive to Zonu Nightly.

The 64 and 32 px drawings keep five columns of scenery per side on a 32-unit grid. At 16 px only two columns remain on each side. Belfry becomes a lit tower at that size. The bell is visible in the arch at larger sizes. The tiny tick has the same twelve ink pixels in all eight drawings.

View the small sheets at 100%. The grey sheet is a luminance check for tinting. It does not simulate the native macOS compositor. Night lake and Graphite are closest in greyscale at 16 px, so keep the names visible in the picker. The tests check both tips against the notch in greyscale and check the tiny tick mask. The proof script checks for stray pixels beyond the default tile at all seven iconset sizes.

## Size of the seven alternates

| Representation | Measured bytes | Decimal KB |
|---|---:|---:|
| Shared Blood drawing source, compressed | 6,463 | 6.463 |
| All 21 SVG drawings, compressed together | 9,391 | 9.391 |
| Seven complete static ICNS files | 2,271,092 | 2,271.092 |

**Keep the default ICNS and render the chosen alternate on demand.** I’d use the compressed SVG set with the existing renderer. It includes the 16 px, 32/64 px and full cuts for each alternate. A single zlib level 9 stream shares repeated geometry, with a four-byte length before each drawing. The source figure uses the same compression on the 18,831-byte drawing file. These are alternative measurements. The compiled code and final DMG delta depend on integration.

The static figure sums files made with `iconutil -c icns` using the ten slots through 1024 px from [mac/bundle.sh](../../../mac/bundle.sh). It excludes the existing 347,210-byte default. No picker or alternate resources have been added to the app.

## Regenerate

Run `uv run art/icon-choices/proofs.py` from the repository root on a Mac with Blood and iconutil. [The drawing source](../../icon_choices.blood) shares the stable plan with [the original icon](../../icon.blood). [The Blood renderer](../render.blood) makes the drawings in a temporary directory. [The proof script](../proofs.py) measures both formats and writes the three sheets and 40 PNGs here, five per design at 512, 128, 64, 32 and 16 px.
