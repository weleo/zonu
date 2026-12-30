# From Ding to Zonu

What is prepared for the rename, which happens in one pull request after #9, #7 and #8 have merged. Until then nothing in the app or on the
website uses any of it.

| | |
| --- | --- |
| [copy.md](copy.md) | Every text, from the headline to the About page |
| [rename.md](rename.md) | The steps, each with a check that shows it worked |
| [inventory.tsv](inventory.tsv), `inventory.sh` | Every place with the old name, and the script that finds them |
| `art/zonu/mark.blood` | Both app icons, in all their sizes |
| `art/zonu/wordmark.html`, `art/zonu/preview.html` | The name, the address, and the picture that a link shows |
| `./art/zonu/sheet.sh WINDOW` | Draws all of these into `build/zonu` |

## The look

- **Icon.** A red bookmark over Night lake, with a white tick inside it. Its ends touch the water, and rings spread from there: the calm around
  one thing, and the bell. The rings, stars, seam and firs are only on pictures of 128 px and up.
- **Zonu Nightly.** Cobalt, one point instead of two, a darker night and a crescent from 128 px up. A test holds that the two also differ
  without colour, at every size.
- **Name.** Plain Figtree, weight 830, spacing −0.038 em. No dot and no drawn letters, so it can be typed anywhere.
- **Address.** zo.nu in the same type, spacing −0.03 em. The dot is `#c6372c` on paper and `#ffcf55` over the lake. Ink on paper is `#12234c`.

## Putting it in place

1. `art/zonu/mark.blood` becomes `art/icon.blood` and its tests `art/icon_tests.blood`: namespace `ding.mark` to `zonu.icon`, and its own
   `Channel` goes in favour of the one in `core/build.blood`. `cut(px)`, the five cuts and `draw(cut, channel)` are as in #9; there the channel can
   be left out, so give it the same default. #9's test with checksums of the old drawing goes, and so does its test that both have the same bell.
2. `art/zonu/preview.html` becomes `art/preview.html`, with paths one folder shorter. `art/preview.sh` hands it the icons and the window.
3. The window in it is `detail` from `ding.shot.main`, with Night lake: that scene needs `.Scene { scene: 3 }`. The picture on the preview branch
   was made that way in a copy, with the new name and icon.
4. `tools/artwork.blood` draws the icons for the bundle and the website. `?v=` of the icons in `site/index.html` goes up, or browsers keep the
   old ones for a year. The website has no icon of its own for Nightly yet; the release page can use one.
5. `art/zonu/` and this folder are then empty of use. Keep `sheet.html` only if somebody will look at it again.
