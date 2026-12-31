# Review: Zonu's five Dock icons on the home page (#45)

Reviewed `3434039` against its base `4544548` (#35) on 30 December 2026. Icons compared with #34 at `d7046ea`.

**Verdict: approve.** Nothing has to change in the pull request. Keep it a draft until the app version with the icons is out.

## Issues, most important first

1. **Release order (not a defect).** `site/deploy.sh` publishes `main`, so merging this before the app version with #34 is
   out would advertise something people can't do yet. Merge #34 and #35 first.
2. **The German block has to go in together with #20 (not a defect).** It exists only in the pull request's description.
   #20's own check catches it if forgotten: `zonu.twins_tests` fails 3 of 14 tests without the block and passes all 14 with it.
3. **`site/img/dock.svg` is a copy that nothing regenerates (minor).** `art/pictures.sh` makes the other icons, not this one.
   If the artwork in #34 still changes, the strip silently goes stale. Compare it once more before release.
4. **German icons are unevenly spaced on phones (cosmetic).** At 390 px the steps between icons are 84, 74, 68 and 68 px
   (English: 74 each), and "See bei Nacht" and "Alpenglühen" are 8 px apart. Both stay readable and nothing is cut off.
   Equal columns would make the two names touch at this size, so leaving it is reasonable.
5. **On wide screens the row ends about 16 px before the right edge** that the rule and the shortcuts above share
   (cosmetic). Each icon is centred in its column.

## What was checked

| Check | Result |
| --- | --- |
| Artwork | Drew all five with `zonu.icon.drawing` and compared pixels. Night lake and Paper are identical. At 1024 px no channel of the others is off by more than 4 of 255. At 184 px (92 px on a Retina display) only Graphite goes higher: 9 channel values differ by more than 8, at most 24. Not visible. |
| Layout | English and German at 12 widths from 320 to 1440 px: no sideways scrolling, no failed requests, no clipped names. One row from 370 px, three and two below that. |
| Light and dark | Checked at 390 and 1440 px in both languages. Text and "Default" use the site's own colours for each appearance. |
| Style | Same heading, text, rule and spacing as the shortcuts row above. One compact row: 174 px high on desktop, 209 px at 390 px. |
| Wording | Names and line match `core/words.blood` in #34. The German has no ß. |
| Accessibility | Images have an empty `alt`, and the visible names are the labels. A screen reader gets the heading, the line and a list of five, "Night lake Default" first. |
| Page weight | 2,811 bytes with Brotli for the unstamped files, which fits the reported 2,839 for the stamped ones. The strip is requested once for four icons. |
| Layout shift | The row has the same height before and after its images load. `width`, `height` and `aspect-ratio` are set. |
| Rest of the page | With the new row taken out, all 204 to 207 visible elements sit exactly where they do in #35, at 360, 390, 1100 and 1440 px, light and dark. No wallpaper file or script is touched. |
| Rebasing | Three files, own `.dock` rules, three shared selectors extended. Merges without conflicts into `main`, #20 and #34. |

GitHub's check on the pull request passed. All eight screenshots are there at the stated sizes; four were looked at closely.

## For #20 and #35, not this pull request

#20 merged with #35 alone already fails 4 of 14 `zonu.twins_tests`: the German home page lacks a labelled button that #35's
branch has, and the changelog and release pages differ too. The German pages need to catch up when the two meet.

## Not tested

- The stamped site and the 298 rehearsal checks. The numbers are the author's; the stamping rule does cover `/img/dock.svg`.
- `blood check`, `blood lint` and the full tests were not run again here; GitHub's run was relied on.
- A real iPhone, real Safari and VoiceOver. Safari's engine was looked at in German at 390 px, light only; the
  accessibility tree was read from Chromium.
- Firefox, and text enlarged by the reader.
