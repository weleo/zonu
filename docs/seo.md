# Being found

What search engines and link previews read of <https://zo.nu>, what holds it together, and what is left for a person to do. Nothing here
submits anything or changes a setting.

## Before every publication

`site/stamp.sh` ends with `zonu.final.main`, so `deploy.sh`, `release.sh` and every dry run pass through it. Beside the downloads it asks
`tools/seo.blood`, which reads the finished files and stops everything if one of these is missing, there twice, or untrue:

- title and description of each page, its canonical address, its Open Graph and X tags, and the size and kind of the preview picture
- the very words of the titles, descriptions and previews of the pages there are. They stand in `DECIDED` in `tools/seo.blood`, so new words go there too
- structured data: valid, the same app everywhere, version, size and day as in `releases/releases.json`, free, no ratings or reviews
- `sitemap.xml`, `robots.txt`, the feed, links, places on pages, and `alt`, `width` and `height` of pictures
- a page that asks not to be found, and rules in `vercel.json` that would hide zo.nu or let browsers keep what changes
- both languages: every page in English and German, each naming itself and the other one by `hreflang`, and nothing left untranslated
  ([website-in-german.md](website-in-german.md))

Lengths and the order of headings are only mentioned ("worth a look"): Google has no fixed limits. `tools/seo_tests.blood` breaks each of these once.

**A new page** is a folder with an `index.html`, such as `site/speed/`. It needs the same tags as the others and a German twin, `site/de/speed/`, or an entry in
`ALONE` in `tools/twins.blood`, and the check names whichever is missing. `sitemap.xml` is made from the finished pages by `tools/sitemap.blood`, so nothing has to be added there. Only pages about the
releases have a day in it, that of the newest one. The others have none, because nobody records when they changed.

`./site/rehearse.sh` then tries the rules in `vercel.json` and those of the old address on this Mac. Vercel's own program translates them, without a
sign-in, and `site/live.sh` asks for every address. Run it after changing one of the two files. It needs `vercel` and `node`.

`hreflang` stands in the pages only. The sitemap could say the same once more, and then there would be two places to keep right.

Two choices in `vercel.json`:

- `trailingSlash` is on and `cleanUrls` is not. With both, Vercel forwards `/index.html` to `//`, which leads nowhere; its own tests have a note
  about that. Two redirects do the same for `index.html` instead. All pages are folders, so nothing else ends in `.html` but `404.html`.
- `noindex` is only for `*.vercel.app`, by name. The other way round, "every address but zo.nu", one mistake would hide zo.nu itself.
  A staging address of our own would need its own `noindex` rule before anything goes there.

## On the day zo.nu goes online

1. Vercel, project `zonu`, Settings → Domains: add `zo.nu`, and `www.zo.nu` as a **308** redirect to `zo.nu`.
2. Publish as in [releases/README.md](../releases/README.md): `./releases/release.sh publish stable v0.2.0 --dry-run`, then `./site/rehearse.sh`,
   then the same command without `--dry-run`.
3. `./site/live.sh --other zonu.vercel.app`, with the name Vercel gave the project. It only reads.
4. Forward the old address: [releases/old-address](../releases/old-address/README.md). Then `./site/live.sh --old`.

## Search Console and Bing, by hand

- [Search Console](https://search.google.com/search-console): add `zo.nu` as a **domain** property, which wants one TXT record at the DNS provider. Submit
  `https://zo.nu/sitemap.xml`. Look at `/` with the URL inspection, and at Page indexing after a week.
- The tool "Change of Address" is only for domains one owns, so not for the old `vercel.app` address. The permanent redirects do that work. Keep them for a
  year at least.
- [Bing Webmaster Tools](https://www.bing.com/webmasters): "Import from Google Search Console", or the same sitemap by hand.
- [Rich Results Test](https://search.google.com/test/rich-results) for `/`. It may miss a rating. Zonu has none, and none is made up for it.

## When the repository is public

Not before, since until then nobody can follow the link or check the words. In a pull request of its own:

1. `REPOSITORY` in `tools/links.blood` becomes `"https://github.com/weleo/zonu"`. That alone puts "Source, under the MIT licence" at the foot of every page,
   and `sameAs`, `license` and a `SoftwareSourceCode` with `codeRepository` into the structured data. The check then allows links to that repository, and to no
   other, and the words "open source".
2. Say "open source" where [copy.md](zonu/copy.md) wants it.
3. Publish the website, then `./site/live.sh`.
