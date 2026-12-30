# The website in German

<https://zo.nu> is in English, and <https://zo.nu/de/> says the same in German as it is written in Switzerland: ss and never ß, « », informal *du*.
Every page is there twice, as plain HTML. People choose by the link at the top. Nobody is sent anywhere by country or browser.

| English | German |
| --- | --- |
| `site/index.html` | `site/de/index.html` |
| `site/releases/`, `site/changelog/` | `site/de/releases/`, `site/de/changelog/` |
| what `tools/pages.blood` writes: `s.lang.say("…", "…")` | the second of the two |
| the list and Quick Add to try: `site/zonu.js`, `site/quick.js` | their words and dates: `site/deutsch.js`, which only `/de/` loads |
| `site/fonts/caveat.woff2`, `site/img/preview.jpg` | `caveat-de.woff2`, `preview-de.jpg`, from `art/letters.sh` and `art/pictures.sh` |

There is one page for addresses that don't exist, because Vercel can only show one. It says so in both languages.

The German is written afresh, not translated word by word. All of it is in [copy.md](zonu/copy.md#the-website-in-german).

## Changing a page

Change both. `./site/stamp.sh` compares the finished pages (`tools/twins.blood`) and publishes nothing if

- a page is missing in one language, or the two have different headings, pictures, buttons or lists
- something on the German page is still the English text, also in an `alt` or `aria-label`, or has a ß or “ ”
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
- **The pictures of the window**, because the app looks like that. Their `alt` says so.
- **The app itself**, up to 0.2.0. Until a German version is the current one, `/de/` has the note "Vorerst auf Englisch" and `/de/releases/` a line about it.

## Once the app speaks German

1. `GERMAN_SINCE` in `tools/languages.blood` becomes the first stable version with German menus, such as `"0.3.0"`. The two notes then go by themselves,
   on the day that version is the current one, and come back if it is withdrawn.
2. Draw the window in German, use those pictures on `/de/` and take "noch auf Englisch" out of their `alt`.
3. Compare the words with the app's: Eingang, Heute, Woche, Schnelleingabe, Schritte, Stern, and the names of the pictures.
