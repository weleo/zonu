# From Ding to Zonu

How the app got its new name, kept until the last pull request that still says Ding is in and the first version is out. Then this folder can go.

| | |
| --- | --- |
| [copy.md](copy.md) | Every text, from the headline to the About page, and why it says what it says |
| [rename.md](rename.md) | The plan. Steps 1 to 7 and 9 to 11 are done; 8 waits for the measurements; part 6 waits for Leonard |
| `rename.sh` | Turns every Ding into Zonu. The commit "Rename Ding to Zonu by script" is its work and nobody else's |
| `bring.sh REF...` | Brings in what was written under the old names since, through the same script |
| [inventory.tsv](inventory.tsv), `inventory.sh` | Every place that had the old name. `inventory.sh --left` says whether one is left that shouldn't be |

## The look

- **Icon.** A red bookmark over Night lake, with a white tick inside it. Its ends touch the water, and rings spread from there: the calm around
  one thing, and the bell. The rings, stars, seam and firs are only on pictures of 128 px and up.
- **Zonu Nightly.** Cobalt, one point instead of two, a darker night and a crescent from 128 px up. A test holds that the two also differ
  without colour, at every size.
- **Name.** Plain Figtree, weight 830, spacing −0.038 em. No dot and no drawn letters, so it can be typed anywhere.
- **Address.** zo.nu in the same type, spacing −0.03 em. The dot is `#c6372c` on paper and `#ffcf55` over the lake. Ink on paper is `#12234c`.

## Where it is

`art/icon.blood` draws both icons in all their sizes, and `art/pictures.sh` every picture with the window or an icon in it, with
`art/window.html` and `art/preview.html`. `art/letters.sh` cuts the font for the notes in handwriting.
