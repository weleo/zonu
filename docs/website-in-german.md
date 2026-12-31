# The website in German

<https://zo.nu> is in English, and <https://zo.nu/de/> says the same in German as it is written in Switzerland: ss and never ß, « », informal *du*.
Every page is there twice, as plain HTML. People choose by the link at the top. Nobody is sent anywhere by country or browser.

| English | German |
| --- | --- |
| `site/index.html` | `site/de/index.html` |
| `site/releases/`, `site/changelog/` | `site/de/releases/`, `site/de/changelog/` |
| what `tools/pages.blood` writes: `s.lang.say("…", "…")` | the second of the two |
| the list and Quick Add to try: `site/zonu.js`, `site/quick.js` | their words and dates: `site/deutsch.js`, which only `/de/` loads. `tools/dates.mjs` compares both readers with the app's own tests |
| `site/fonts/caveat.woff2`, `site/img/preview.jpg` | `caveat-de.woff2`, `preview-de.jpg`, from `art/letters.sh` and `art/pictures.sh` |
| `site/img/detail*.webp`, `week*.webp` | `detail-de*.webp`, `week-de*.webp`, the window in German, from `art/pictures.sh` |
| `site/manifest.webmanifest` | `manifest-de.webmanifest`, so that a kept page starts at `/de/` |

There is one page for addresses that don't exist, because Vercel can only show one. It says so in both languages.

The German is written afresh, not translated word by word. All of it is in [copy.md](zonu/copy.md#the-website-in-german).

## Changing a page

Change both. `./site/stamp.sh` compares the finished pages (`tools/twins.blood`) and publishes nothing if

- a page is missing in one language, or the two are built from different tags, or one of them has no text, field content or label where the other one has some
- a headline or introduction isn't word for word what was decided, which is `SAID` in `tools/twins.blood`
- a page loads the words, the preview picture or the manifest of the other language
- a sentence of a draft is in any finished file, also in a script or a description. Five of its words in a row are enough. Drafts stand in `copy.md` between `<!-- draft -->` and `<!-- /draft -->`
- something on the German page is still the English text, also in an `alt`, an `aria-label` or the field to try, or has a ß or “ ”
- `lang`, `hreflang`, the canonical address, the preview's language or the link to the other language is missing or leads elsewhere
- another link leads out of the language
- a script, page or rule would choose the language for people

What only one language should have stands between `<!-- only here: the reason -->` and `<!-- /only here -->`. Text in another language gets its own
`lang`. A word that is the same in both goes into `SAME`, and a page that should stay English into `ALONE`, both in `tools/twins.blood`. Links to
such a page need nothing: `zonu.languages.Language.path` only knows the pages that are there twice, `PAGES`.

New titles and descriptions also go into `DECIDED` in `tools/seo.blood`.

## What is in English on purpose

- **The notes of each version**, and the feed. The frame of both pages is German, and says so before the notes begin. Each release would otherwise wait for
  a translation, and `CHANGELOG.md`, `releases.json` and the feed would need a second language that has to agree. In the HTML the notes have `lang="en"`.
- **What is said about speed**, once there are results: `/speed/`, and on the front page the section, its link and the line under the button. The
  German pages say nothing about it until somebody has written the words. `tools/speed_page.blood` marks the parts with `only here`.
- **The app itself**, up to 0.2.0. `/de/` has the note "Vorerst auf Englisch" for that, and `/de/releases/` a line.

## Once the app speaks German

The two notes go by themselves. The website says that the app is in English until the current version, or one before it, has "Zonu speaks German" in its
notes, and then "Deutsch und Englisch" beside the download. If that version is withdrawn, the notes are back. A test makes sure that `CHANGELOG.md` has
those words as soon as the app has `core/words.blood`.

If a word of the app changes, change it here too, and draw the pictures again. Eingang, Heute, Woche, Schnelleingabe, Schritt, Stern and the names of the
wallpapers and Dock icons are the same as in `core/words.blood`.
