# 28 · Languages

Use the 2 IDs below to look up the Source column in [the comparison](../things3.md#languages)
(`S-56`, macOS per-app language override, is already `present` once localizations are declared).
Zonu’s Swiss-style German (`De`), CJK tokenization strategy, extended title-date parsing and
automated layout-fit tests below are Zonu’s.

## Build order and split

Runs **late**, once earlier chunks’ English and German copy in `core/words.blood` has settled.
Depends on 01 (already reshaped `Lang.say` to take `more: Vec<(Lang, str)>`), 06 (When/Deadline
date parser), 12 (extended repeat phrases) and 16 (Quick Find special-list matching).

- **`core/` (portable).** Extend `core/lang.blood` (`Lang` enum, `Lang.of`, plural rules, number
  grouping, localized month/weekday/date order formats), `core/words.blood` (translations across all
  chunks + 28’s block), `core/quick.blood` (natural-language date/time/repeat parsing in 8
  languages), `core/dates.blood`, `core/ago.blood`, `core/clock.blood`, `core/search.blood`
  (multi-language `/` commands, `settings` keywords, folding), `core/share.blood` (localized due
  suffix read/write and print headings), `core/import_table.blood` (CSV headers/states) and
  `core/travel_find.blood` (special list names in 16). Keep all new logic free of `ui.` and screen points.
- **`view/`.** No structural UI rewrite; adjust any fixed-width labels that clip in longer languages
  (especially Russian, French, Spanish and German) or tight CJK headers, guided by
  `view/fits_tests.blood`. Update `view/ax_words.blood` for localized VoiceOver punctuation/joiners.
  Keep all text scaling (`text_size`) working across Latin, Cyrillic and CJK scripts.
- **`mac/` and bundle glue.** Update `zonu_language()` in `mac/appearance.m` and `Lang.of` to match all 9
  BCP-47 codes via `[NSBundle preferredLocalizationsFromArray:]`. Declare all 9 in
  `CFBundleLocalizations` in `mac/Info.plist`, and generate `<lang>.lproj/ServicesMenu.strings` and
  `InfoPlist.strings` (the permission texts of 15 and 22) beside the German ones in `mac/bundle.sh`, verified
  by `mac/bundle_test.sh`.
- **Saved fields & sync.** None. Language always follows macOS (system preference or System Settings
  → Language & Region → Applications per-app override, `S-56`), read at startup in `main.blood`.
  `Book.speak(lang)` updates `INBOX`’s display name on startup; user-created project, area, tag and
  to-do text is never rewritten. Nothing is parked for the Apple developer account.

## Interface in nine languages (S-55)

See [Changing Things’ Language](https://culturedcode.com/things/support/articles/2538669/) and the
[Mac App Store listing](https://apps.apple.com/us/app/things-3/id904280696?mt=12).

- **Supported set.** Expand `zonu.Lang` (`core/lang.blood`) to the nine languages of Things 3
  plus `.Long` for layout tests:

| Variant | BCP-47 | Locale notes |
| --- | --- | --- |
| `.En` | `en` | Default and fallback for any other macOS language |
| `.De` | `de` | Keeps Zonu’s Swiss-style German (`ss`, `« »`, `1’000`, informal *du*) |
| `.Fr` | `fr` | No-break space before `:`/`;`/`?`/`!` and inside `« »`, none before `…`; `0` takes singular in French (`0 élément`) |
| `.It` | `it` | Standard Italian; elided articles (`l’`, `dell’`) |
| `.Es` | `es` | Neutral Spanish; inverted `¿`/`¡` where questions/exclamations appear |
| `.Ru` | `ru` | Cyrillic; 3-way Slavic plural (`one`: `%10==1 && %100!=11`, `few`: `%10` in 2–4 and `%100` not in 12–14, `many`: other) |
| `.Ja` | `ja` | Invariant plurals; `YYYY年M月D日` / `M月D日` dates; full-width punctuation where natural |
| `.ZhHans` | `zh-Hans` | Simplified Chinese; invariant plurals; `YYYY年M月D日` / `M月D日` dates |
| `.ZhHant` | `zh-Hant` | Traditional Chinese (Taiwan/HK standard terms, e.g. `收件匣`, `今天`, `設定`); invariant plurals |

- **Generalize `core/lang.blood`.** Replace the 2-language `Lang.count(en, de)` with a plural-form
  helper (`Plural { one, few, many }`) so Russian, French (`n <= 1`), English/German/Italian/Spanish
  (`n == 1`) and CJK (invariant) all format counts grammatically. Replace hardcoded `DD[. ]Month` in
  `Lang.dated`, `core/dates.blood`, `core/ago.blood` and `core/clock.blood` with per-language date
  order (e.g. `3 Jan`, `3. Jan.`, `3 janv.`, `3 ene`, `3 янв.`, `1月3日`). Generalize `Lang.number`
  thousands grouping and `core/files.blood:size` decimal separators per language.
- **Remove 2-language assumptions across `core/`.** Iterate `ALL_LANGS` instead of `[.En, .De]` in:
  - `core/search.blood` (`command`, for `/today` etc.). Check that no length limit in bytes or letters
    in `core/travel_find.blood` keeps short CJK queries like `設定`/`设置` from their results.
  - `core/share.blood` (`suffix` and `due_read`, supporting CJK date/comma separators
    so copied lists round-trip in every language).
  - `core/words.blood` (`Lang.system_menus`, emitting `=selector\tTitle` overrides for all
    non-English languages, including `=closeAll:` and `Services`).
  - `core/travel_find.blood` (16, `Pile.places`, which takes the *other* of two languages today): match
    built-in and special lists (`Tomorrow`, `Deadlines`, `Repeating`, `All Projects`, `Logged Projects`)
    in both the active language **and** English.
- **Right-to-left & typography.** Like Things 3 (`S-58`), Zonu’s UI stays left-to-right, while
  printed/RTF lines in Arabic or Hebrew keep `core/share.blood:side` RTL paragraph alignment and
  Unicode bidi isolates (`\u{2068}…\u{2069}`). Ensure `view/` font fallback renders Cyrillic and CJK
  cleanly across all 4 type steps in `view/look.blood` without clipping line height.

## Natural-language date and repeat parsing in eight languages (T-64)

See [Natural Language Date Parser](https://culturedcode.com/things/support/articles/9780167/),
[3.1 blog](https://culturedcode.com/things/blog/2017/07/things-3-1-repeating-to-dos-date-parsing/)
and [URL scheme](https://culturedcode.com/things/support/articles/2803573/).

- **Eight parser languages.** Support English, German, French, Italian, Spanish, Russian, Chinese
  (Simplified + Traditional characters in one table) and Japanese in `core/quick.blood` (reused by
  06’s When/Deadline pickers, 12’s repeats, 15’s Quick Add, and Zonu’s title parser). Keep the
  **taken decision**: dates typed in a to-do title keep Zonu’s Deadline (`due`) behaviour, while
  dates typed in When/Deadline popovers set their respective field.
- **Active language + English always on.** Parse **English + the active UI language** (and German
  when `.De` or `.En` is active so existing bilingual `.En`/`.De` users lose nothing; exact Things 3
  multi-language simultaneous matching rules are [unverified]). Scoping non-English tables to the
  active language avoids false-positive collisions across Romance/Slavic words in titles (e.g.
  Italian `mar` vs English/Spanish titles).
- **Relative offsets & bare units (`T-64`).** In addition to `in N <unit>` (`in 15 Tagen`, `dans 15
  jours`, `tra 15 giorni`, `en 15 días`, `через 15 дней`, `15天后`/`15日後`), accept **bare
  `<N> <unit>`** (`15 days`, `15 Tage`, `15 jours`, `15 giorni`, `15 días`, `15 дней`, `15天`,
  `15日間`) and shorthand (`17d`, `3w`, `2mo`, `1y` from 06) inside the When/Deadline pickers; keep
  title parsing stricter (require preposition or unambiguous date phrase so “Buy 3 days supply”
  doesn’t misfire). `15日` alone is the 15th of the month, never an offset; `15日後` is. The 3.1 post
  shows `15 jours`, `15 días` and `15 Tage`; the forms for the other languages are ours.
- **Script-specific handling.**
  - **French / Italian / Spanish:** fold accents via `zonu.search.fold` before token matching so
    unaccented typing (`fevrier`, `miercoles`, `sabado`, `lundi prochain`) matches; handle contractions
    (`d’`, `l’`, `del`).
  - **Russian:** fold `ё`→`е` and include nominative + genitive/accusative forms for months,
    weekdays and units (`в среду`, `15 марта`, `через 2 дня / 5 дней`, `понедельник`).
  - **Chinese & Japanese:** add a CJK tokenizer pass beside whitespace splitting in
    `core/quick.blood:split` that recognizes full-width digits/colons (`５時３０分`, `１５日`),
    Kanji/Hanzi numerals (`一`–`三十一`, `半`), unspaced dates (`3月5日`, `明日`, `明後日`, `来週月曜`,
    `下周一`, `这周五`), times (`上午`/`下午`/`午前`/`午後`/`時`/`点`), and repeats (`毎日`/`毎週`/`每月`).
  - **Search folding (`core/search.blood:fold`):** normalize full-width ASCII (`U+FF01..U+FF5E`) and
    ideographic space (`U+3000`) to ASCII so CJK keyboard input searches smoothly.

## Acceptance checks

Extend `core/words_tests.blood` (`pairs` static parser) to verify every `Lang.say` entry has valid,
non-empty translations across all 9 languages with matching `$var` placeholders, plus Swiss German
style rules, Russian 3-way plural tests, French `0`/`1` plural tests and localized clipboard
round-trip tests. Extend `core/quick_tests.blood` to all 8 parser languages (bare units, accents,
Russian inflections, unspaced CJK, title false-positive guards, and title-date Deadline preservation).
Run `view/fits_tests.blood` for **all 9 languages + `.Long`** at `1180×760`, `900×520` and 26’s
narrow width to guarantee zero `ContentOverflow` or unexpected truncation, and lint every generated
`<lang>.lproj/ServicesMenu.strings` in `mac/bundle_test.sh`.
