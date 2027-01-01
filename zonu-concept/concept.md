# Zonu (`zo.nu`) — Brand Concept & Rebrand Plan

*Prepared independently for renaming the Mac to-do app **Ding** to **Zonu**.*  
*Scope: Brand strategy, verbal/visual/sonic identity, finished copy, visual sketches (SVG + PNG), and technical migration guardrails. No app or website code changed.*

---

## 1. Positioning & Brand Idea

### One-Sentence Brand Idea
> **Zonu is a free, open-source Mac to-do list written in Blood that opens and responds in milliseconds—giving you the calm, tactile craft of a classic Mac list app without a single wasted beat.**

### Positioning Statement & Brand Essence
- **Target audience:** People on Apple silicon Macs who miss the clarity and warmth of classic native list apps (in the spirit of Wunderlist 3), dislike subscription bloat and Electron lag, and want their to-dos kept privately on their own machine.
- **Category frame:** Native, local-only Mac to-do list (free, MIT open source, built for the love of craft).
- **Point of difference (the brand hallmark):** **Measured speed, shown visually.** Tiny binary, millisecond launch and input response measured by an external display-capture harness, zero animations over 200 ms, and instant view switching—paired with the atmospheric calm of *Night lake* and the quiet satisfaction of a struck brass chime.
- **Brand essence:** *Swift quietude* — speed that gets out of your way so your list feels calm.

### Why "Zonu" Is the Right Name (Not Just a New Label)
"Ding" was charming, but it anchored the entire brand on a single novelty pun (*Ding* = German "thing" + the sound of a bell). That pun worked when the bell was the headline; it fights for oxygen once **measured speed** becomes the hallmark of the product.

**Zonu (`zo.nu`)** earns its place for three concrete reasons—without inventing a fake corporate origin myth:

1. **Honest indie provenance, turned into an asset:** Leonard already owns `zo.nu`, and Zonu is free, open-source software built for the love of doing it. Owning a crisp 4-letter `.nu` domain hack is genuinely scarce, memorable, and unpretentious—no rented SaaS suffix, no vanity domain spend.
2. **Genuine linguistic resonance with speed (*im Nu* / *nu*):**
   - In German, ***im Nu*** means *"in no time / in an instant"* (literally "in a single *Nu*"; verified in [DWDS — *im Nu*](https://www.dwds.de/wb/im%20Nu), [DWDS — *Nu*](https://www.dwds.de/wb/Nu), and [Duden — *Nu*](https://www.duden.de/rechtschreibung/Nu)). It descends from Middle/Old High German *nû* ("now") and Proto-Indo-European *\*nu*, sibling of Latin *nunc*.
   - In Dutch, Swedish, and Danish, ***nu*** directly means **"now"** ([Wiktionary — *nu*](https://en.wiktionary.org/wiki/nu)), which is why `.nu` has long been a trusted "now" domain across Northern Europe.
   - Visually, `zo.nu` splits right on the syllable boundary (`zo` · `nu`), foregrounding *nu* ("now / in no time") without needing a lecture.
3. **Sound symbolism (phonesthetics) and visual silhouette:**
   - **`Z` (`/z/`):** Voiced alveolar fricative—kinetic, crisp, electric, fast (the acoustic velocity cue).
   - **`O` (`/oʊ/` / `/oː/`):** Open back rounded vowel—spacious, warm, resonant (counterbalances the crisp `Z` with calm).
   - **`N` (`/n/`):** Smooth alveolar nasal—frictionless, grounding glide (no harsh plosive stop).
   - **`U` (`/uː/`):** Close back rounded vowel—compact, focused landing that anchors *Nu*.
   - **Word shape:** Four letters, trochaic two-syllable rhythm (`DUM-da`), **zero descenders**, and three uniform x-height forms (`o-n-u`) following a crisp `Z`. It sits cleanly in the macOS menu bar, window title bar, Dock, CLI, and favicon-adjacent headers.

### Plain-Spoken Weaknesses of the Name — and How to Handle Them

| Weakness / Risk | Honest Assessment & Verified Facts *(no legal conclusions drawn)* | How the Brand Handles It |
| --- | --- | --- |
| **1. Zero category clue (abstract coined name)** | Unlike *Things*, *Reminders*, or *Ding* ("bell/thing"), a stranger hearing "Zonu" has no idea it is a to-do list. | Never let `Zonu` stand unexplained in first-contact contexts (HTML `<title>`, OG card, GitHub description, hero). Always pair it with the plain strapline *"A tiny, fast to-do list for the Mac"* and let the live interactive checklist + speed bar prove what it is in two seconds. |
| **2. German pronunciation split (`/ˈzoːnu/` vs. `/ˈtsoːnu/`)** | German spelling maps initial `Z` to `/t͡s/` (*Zoo*, *Zalando*), while borrowed tech names (*Zoom*) use `/z/`. German readers seeing *Zonu* in print will often say *TSOH-nu*. | Recommend `/ˈzoː.nu/` (matching English `/ˈzoʊ.nuː/`), explicitly accept `/ˈtsoː.nu/` in German, and never scold users. Both are short, clean, and easy to say. |
| **3. Close phonetic & spelling neighbors in productivity / macOS** | **Exact name (different verticals):** [Zonu Brazil](https://zonu.com.br/) (real estate CRM SaaS/Android); [Optical Zonu Corporation](https://www.opticalzonu.com/) (US fiber-optic telecom hardware; two earlier US "ZONU" applications by Zonu, Inc. in class 9 from 2000/2001 were abandoned in 2002 — see [Trademarkia / Zonu, Inc.](https://www.trademarkia.com/owners/zonu-inc) and verify status directly on [USPTO TSDR](https://tsdr.uspto.gov/)); [`zonu.org`](https://zonu.org/) (free dynamic DNS); [`zonu.me`](https://zonu.me/) / [`github.com/zonuexe`](https://github.com/zonuexe) (Japanese OSS developer).<br>**Close neighbors in productivity / Mac:** [**Zunou** / **Zunou Today**](https://zunou.ai/apps/) ([Apple App Store](https://apps.apple.com/us/app/zunou-today/id6816889085)) — AI workspace & task suite with macOS/iOS apps; [**Zuno: App Developer Workspace**](https://apps.apple.com/us/app/zuno-app-developer-workspace/id6738032731) (macOS/iOS); [**Zuno: Daily Planner & To Do**](https://play.google.com/store/apps/details?id=com.englishbd.zuno) (Android); [**Zono: World Clock Time Zone**](https://apps.apple.com/us/app/zono-world-clock-time-zone/id6477969324) (Mac App Store). | Differentiate sharply in positioning ("tiny, native, offline, free open source, no AI, no account"). Distribute directly via `zo.nu` and GitHub rather than competing in App Store search against *Zunou*, *Zuno*, and *Zono*. Use the visual crimson-ribbon bookmark mark + `zo.nu` domain signature for instant separation. Before any formal trademark reliance, run manual searches in [Swissreg](https://www.swissreg.ch/), [EUIPO eSearch](https://euipo.europa.eu/eSearch/), [TMview](https://www.tmdn.org/tmview/), [WIPO](https://branddb.wipo.int/), and [USPTO](https://www.uspto.gov/trademarks/search) *(factual note only, not legal advice)*. |
| **4. Cross-linguistic flags & near-homophones** | **Russian / Ukrainian:** `зону` (*zonu*) is the exact accusative singular of `зона` (*zona*, colloquial prison camp; *в зону* = "to prison", [Wiktionary — зона](https://en.wiktionary.org/wiki/%D0%B7%D0%BE%D0%BD%D0%B0)).<br>**Japanese:** `ぞぬ` (*zonu*) is a classic ~2000 2channel ASCII-art dog meme (parallel to *nuko*; katakana `ゾヌ` is neutral).<br>**French:** Near-homophone *zoner* means "to loiter / hang around aimlessly" ([CNRTL](https://www.cnrtl.fr/)).<br>**Brazilian Portuguese:** Near-homophone *zona* means "mess / chaos" (colloquially also red-light district), though `zonu.com.br` operates commercially in Brazil.<br>**English:** Echoes "zone" (*in the zone* vs. *zone out*).<br>**German:** Echoes historical *Zone* (*Ostzone*), weak among younger speakers. | None of these block a free English/German Mac utility, **provided we avoid two traps**: (a) **never use a standalone letter `Z` as the app icon or logomark** (given European/international political associations since 2022, compounded by the Russian `зону` link), and (b) **never build copy around "zone" puns** ("Get in the zone" is both a startup cliché and invites "zone out" / French *zoner* irony). Anchor meaning in *im Nu* (speed/now), not "zone". |
| **5. `.nu` ccTLD governance & email quirks** | `.nu` is the ccTLD for Niue ([Wikipedia — .nu](https://en.wikipedia.org/wiki/.nu)), technically operated by Sweden's [Internetstiftelsen](https://internetstiftelsen.se/), with a longstanding governance dispute involving the Government of Niue ([nic.gov.nu](https://nic.gov.nu/)). Google treats `.nu` as a generic TLD, and it is well trusted in SE/NL/BE, though unfamiliar outside Europe. | Keep GitHub as the public source/release mirror so the project never depends on one TLD alone. Enable DNSSEC on `zo.nu`, and if email is ever sent from `@zo.nu`, configure strict SPF, DKIM, and DMARC from day one. |

---

## 2. Verbal Identity

### Pronunciation
- **English:** **`/ˈzoʊ.nuː/`** — *ZOH-noo* (two syllables, stress on the first).
- **German:** **`/ˈzoː.nu/`** — *SOH-nu* (preferred, matching English and *Zoom*), with **`/ˈtsoː.nu/`** (*TSOH-nu*, following German orthography like *Zoo* / *Zalando*) equally natural and accepted. Never prescribe pronunciation aggressively; if mentioned in an FAQ or README footnote, keep it one warm line: *"Pronounced ZOH-noo (or TSOH-nu in German—either is fine)."*

### Capitalisation
- **Product name in prose and UI:** Always sentence/title case **`Zonu`** (never `ZONU`, never `zonu` in running text).
- **Domain and graphic URL lockup:** Always lowercase **`zo.nu`** (never `Zo.nu` or `ZO.NU`).
- **Nightly channel:** **`Zonu Nightly`** (both words capitalised as a proper application name in macOS menus, Dock, and `/Applications`).
- **Code, CLI, and paths:** Lowercase `zonu` (e.g., executable `zonu`, `zonu-nightly`, `zonu.json`, `ZONU_HOME` for env vars).

### How `Zonu` and `zo.nu` Work Together
Treat `Zonu` as the **name** and `zo.nu` as the **address and compact graphic signature**—never mash them into one hybrid spelling.

| Context | Use | Example |
| --- | --- | --- |
| Running copy, app UI, menus, About, docs, releases | **`Zonu`** | *"Put Zonu on your Mac."* / *"Reminders arrive while Zonu is running."* |
| Website address, README links, footer, share sheets, terminal/docs | **`zo.nu`** | *"Download at zo.nu"* / `https://zo.nu/releases/` |
| Editorial / OG / sticker / footer graphic lockup | **`zo.nu`** (dot highlighted in brass `#ffcf55` on dark or crimson `#db4c3f` on light) | Visual wink that exposes the `zo` · `nu` rhythm without cluttering prose |
| Never do | ~~`Zo.nu`~~ in prose | Breaks screen readers ("zo dot nu") and reads like a 2012 startup domain hack |

### Tone of Voice
Zonu inherits Ding's quiet, unhurried craftsperson voice—**plain, concrete, warm, and radically honest**—sharpened by scientific rigor whenever speed is discussed (following the exact editorial discipline established in PR #8's `docs/speed.md`).

- **Plain over clever:** Say what happens, in everyday words. Short sentences. Real errands (*Paint the hallway*, *Call Grandma*, *Water the plants*, *Pick up the parcel*), never corporate jargon.
- **Show, don't boast:** Measure speed carefully, show the chart, state the Mac and macOS version, and let the reader decide. **Never** use *"instant"*, *"blazingly fast"*, *"fastest"*, *"zero latency"*, *"input-to-photon"*, or competitor comparisons.
- **Honest about boundaries:** State plainly that Zonu needs Apple silicon, isn't notarised yet, has no sync or phone app, and doesn't accept external code PRs yet. Honesty builds more trust than any badge.
- **Sentence case** across all headings, UI labels, buttons, and menus.

#### Tone of Voice: Do / Don't

| Do (Zonu) | Don't (Startup / Hype) |
| --- | --- |
| Opens in `{launch.ready}` ms. Here is how we measured it. | Blazingly fast! Instant launch with zero latency! |
| A tiny, fast to-do list for the Mac. | A next-generation native productivity OS for macOS. |
| Just type "tomorrow". | AI-powered natural language task ingestion. |
| No account needed. Your to-dos stay on your Mac. | Local-first, zero-knowledge privacy architecture. |
| Free and open source, built for the love of it. | Free Forever — Join Our Open-Source Community Today! |
| Not faster than X — we only measure Zonu against earlier versions of Zonu. | 10× faster than Electron to-do apps! |
| Tick a box and a quiet brass bell rings. | Delightful micro-interactions that supercharge completion! |
| Zonu isn't registered with Apple yet, so macOS asks once. | Seamless one-click onboarding! |

### Brand Architecture: Stable & Nightly Channels
Following PR #9's side-by-side macOS architecture, Zonu uses an **endorsed channel architecture** with zero cutesy codenames:

- **Stable channel:** **`Zonu`** (`Zonu.app`, `Zonu.dmg`, bundle ID `nu.zo.app`, data folder `~/Library/Application Support/Zonu`, Quick Add `⌃⌥W`).
- **Nightly channel:** **`Zonu Nightly`** (`Zonu Nightly.app`, `Zonu-Nightly.dmg`, bundle ID `nu.zo.app.nightly`, data folder `~/Library/Application Support/Zonu Nightly`, Quick Add `⌃⌥⇧W`).

**Why `Zonu Nightly` (and not *Zonu Moon*, *Zonu Dusk*, or *Zonu Lab*):**
1. Users immediately know what a nightly build is—untested work from `main` that may break—matching respected open-source conventions (*Firefox Nightly*, *WebKit Nightly*).
2. It pairs effortlessly with the *Night lake* visual theme without disguising stability risk behind a poetic name.
3. Both apps can sit side by side in `/Applications` and the Dock, with `Zonu Nightly` clearly separated by its cobalt-blue starry icon and hard-barred in code (`store.blood` `barred()`) from ever opening Stable's to-do folder.

### Product Vocabulary: To-Dos & Finishing One
- **What we call items:** **to-dos** (hyphenated, lowercase in prose; *New to-do* in menus; *a to-do* / *your to-dos*). Never *"tasks"* (except occasionally as a natural synonym in long prose), never *"items"* in marketing copy, and **never** *"zonus"*.
- **Structural nouns:** **Inbox**, **lists**, **folders**, **subtasks**, **notes**, **comments**, **files**, **reminders**, **starred**, **Quick Add** — preserving `docs/parity.md` clarity.
- **Finishing one:** **tick off** / **check off** in warm prose (*"Tick something off and a brass bell rings."*), **Complete** (`⌘D`) in UI menus and shortcuts, and **Completed** for the smart list. **Never** coin a brand verb like *"Zonu it"*.

### Tagline vs. Strapline & Three Tagline Routes

- **Strapline** *(functional descriptor paired with the logo/title so strangers immediately know what Zonu is)*:  
  **"A tiny, fast to-do list for the Mac."** *(German: „Eine kleine, schnelle To-do-Liste für den Mac.“)*
- **Tagline** *(enduring brand promise / hero idea that gives Zonu emotional memory)*:

| Route | Tagline (EN / DE) | Hero Headline (EN / DE) | Strategic Territory & Trade-offs |
| --- | --- | --- | --- |
| **Route 1 (Recommended): The *im Nu* Speed Route** | **EN:** Your to-dos, in no time.<br>**DE:** Deine To-dos, im Nu. | **EN:** Open in *no time.*<br>**DE:** Im *Nu* offen. | **Why it wins:** Directly unlocks the `nu` / *im Nu* linguistic anchor without lecturing; puts measured launch & input speed front and center; echoes the 4-word cadence of *"Done sounds good."* while obeying PR #8's ban on claiming "instant" or "fastest". Speaks honestly about what the *app* does (opening and responding in milliseconds), not how fast your chores are. |
| **Route 2: Calm Speed / Craft Route** | **EN:** Fast feels calm.<br>**DE:** Schnell fühlt sich ruhig an. | **EN:** Fast feels *calm.*<br>**DE:** Schnell fühlt sich *ruhig* an. | **Strength:** Bridges millisecond Blood engineering and *Night lake* serenity beautifully. **Trade-off:** Slightly more philosophical/abstract; loses the direct *im Nu* tie to `zo.nu`. |
| **Route 3: Honest Indie / Ownership Route** | **EN:** Small, fast, and yours.<br>**DE:** Klein, schnell und deins. | **EN:** Just your list, *fast.*<br>**DE:** Einfach deine Liste. *Schnell.* | **Strength:** Hits binary size (~2.6 MB), speed, and local-only/open-source ownership in four words. **Trade-off:** More functional than memorable; reads closer to a feature summary than a distinctive brand signature. |

**Recommendation:** Adopt **Route 1** (*Hero:* **"Open in no time."** / *Tagline:* **"Your to-dos, in no time."** / *Strapline:* **"A tiny, fast to-do list for the Mac."**), and weave Route 2 & Route 3's truths into the supporting messaging hierarchy below.

---

## 3. Messaging Hierarchy & Finished Copy

### Messaging Hierarchy
1. **Level 1 — Immediate recognition & promise (Hero):** *Open in no time.* + strapline (*A tiny, fast to-do list for the Mac. Written in Blood, free, no account, and your to-dos stay on your Mac.*) + one concrete measured proof (`Opens in {launch.ready} ms`).
2. **Level 2 — Felt proof (Interactive Demo + Visual Speed Summary):** Let visitors tick off a to-do right on the page (hearing the quiet brass bell) and *see* `{launch.ready} ms` plotted on a 1-second scale bar alongside typing, searching 5,000 to-dos, and opening with 5,000 to-dos.
3. **Level 3 — Everyday craft (Features & Shortcuts):** Natural-language dates, Today/Week/folders/hashtags/dark mode, Quick Add (`⌃⌥W`) from any app, keyboard control, and the 200 ms motion rule.
4. **Level 4 — Radical transparency (Install, Limits, Open Source & Origin):** Clear Gatekeeper steps, SHA-256 verification, honest limits (Apple silicon only, no sync, no auto-updates), MIT source, and the honest Ding → Zonu story.

> **Benchmark Placeholder Convention:** No numbers are invented below. Every metric token maps directly to PR #8's `docs/speed.json` and `site/stamp.sh` placeholders:
> - `{launch.ready}` = `launch.ready` median at 100 to-dos (ms) *(stamped as `{ready}`)*
> - `{launch.first}` = `launch.first` median at 100 to-dos (ms) *(stamped as `{first}`)*
> - `{input.letter}` = `input.letter` median at 100 to-dos (ms) *(stamped as `{letter}`)*
> - `{input.search}` = `input.search` median at 5,000 to-dos (ms) *(stamped as `{search}`)*
> - `{launch.ready_5000}` = `launch.ready` median at 5,000 to-dos (ms) *(stamped as `{slow}`)*
> - `{share}` = `launch.ready(100).p50 / 10` (% of a 1-second bar)
> - `{n}`, `{version}`, `{mac}`, `{macos}`, `{date}`, `{progress}` = run metadata from `docs/speed.json`
> - `{dmg_size}` = current `Zonu.dmg` size from `releases/releases.json` (e.g., `2.6 MB` as of 0.1.0; stamped at release time)

---

### A. Page Title, Meta Description & Social Metadata (`zo.nu`)
- **HTML `<title>`:** `Zonu — A tiny, fast to-do list for the Mac`
- **Meta description:** `Zonu is a free, open-source to-do list for the Mac written in Blood. Opens in {launch.ready} ms, rings a quiet brass bell when you finish, and keeps your to-dos on your Mac.` *(Fallback when `docs/speed.json` is not yet stamped: `Zonu is a free, open-source to-do list for the Mac written in Blood. Tiny, fast, no account, and your to-dos stay on your Mac.`)*
- **`og:site_name` / `og:title`:** `Zonu`
- **`og:description`:** `A tiny, fast to-do list for the Mac. Free, open source, no account, and your to-dos stay on your Mac.`
- **`og:image:alt`:** `Open in no time. The Zonu window for Mac with a to-do list, and the due date, reminder and subtasks of Paint the hallway.`

---

### B. Landing Page Copy (`https://zo.nu/`) — Headline to Footer

#### Navigation Bar
`[Zonu icon] Zonu` · `Features` · `Speed` · `Releases` · `Install` · `[Sound on/off]`

#### Hero
- **Headline (`<h1>`):** Open in *no time.*
- **Subheadline:** A tiny, fast to-do list for the Mac. Written in Blood, free, no account—and your to-dos stay on your Mac.
- **Primary CTA:** `Download for Mac` *(mobile: `Send the link to your Mac`)*
- **Fine print line 1:** `Free · Open source · M1 or later, not Intel · macOS 15 or later`
- **Fine print line 2 (speed proof, stamped from `docs/speed.json`):** `Opens in {launch.ready} ms. ` [`How we measured`](/speed/)
- **Fine print line 3 (Gatekeeper honesty):** `The first time, macOS wants one extra step. ` [`See how`](#steps)
- **Mobile fallback note:** `Zonu only runs on a Mac. Download anyway`

#### Interactive Hero Demo (`Today`)
- **Margin nudge (Caveat):** `Try it!` *(touch: `Tap a box!`)*
- **Demo to-dos:**
  1. `Tick this box and listen` *(starred)*
  2. `Water the plants` *(recurring)*
  3. `Call Grandma` *(reminder `17:00`)*
  4. `Watch the sunset`
- **Scene picker label:** `Change the scenery` *(Night lake, Fernsehturm, Alpine dawn, Pine mist, Dunes, Workbench)*

#### Feature 1 — Natural-Language Dates & Detail
- **Heading:** `Just type “tomorrow”`
- **Body:** Type “Book the dentist tomorrow” and Zonu adds the date. Try “Clean the windows every 2 weeks” and it comes back on its own.
- **Body 2:** Open a to-do to add a reminder or files, break it into subtasks, or leave yourself a note or comment.

#### Feature 2 — Smart Lists, Folders & Dark Mode
- **Heading:** `Your week in one place`
- **Body:** Today and Week gather what’s due across your lists. Star a to-do to keep it close, or put a #hashtag in it and click that to see all the others that have it.
- **Body 2:** Group lists into folders. Drag a to-do to move it between lists or reorder it within one. And when your Mac goes dark, so does Zonu.

#### Feature 3 — Quick Add
- **Heading:** `Quick Add, from any app`
- **Body:** Press `⌃ ⌥ W` wherever you are, type a to-do and hit Return. Then carry on where you left off. Quick Add finds to-dos, too.
- **Demo input placeholder:** `Bake a cake tomorrow at 15:00`
- **Margin tip (Caveat):** `Press them, or click!` *(touch: `Tap to try it!`)*

#### Keyboard Shortcuts Band
- **Heading:** `Quick on the keys`
- **Body:** Add, find and tick off to-dos without the mouse. No animation keeps you waiting longer than 200 milliseconds, and switching lists happens in zero.
- **Keycaps:** `⌘ N` New to-do · `⌘ L` New list · `⌘ F` Search · `⌘ D` Complete

#### Speed Summary Section (`#speed` — Visual-First Proof on Landing Page)
- **Eyebrow:** `Measured speed`
- **Heading:** `Open in {launch.ready} milliseconds`
- **Optional version progress line (`{progress}`):** `In version {prev_version} it took {prev_ready} ms in the same test.`
- **Visual centerpiece (no raw-number wall):** A full-width **1-second (`0 ms` → `1000 ms`) horizontal scale bar** showing `{launch.first} ms` (first frame visible) and `{launch.ready} ms` (window completely drawn, `--at: {share}%`) as a crisp brass marker against a Night Lake indigo track, with faint tick marks at `60 ms`, `100 ms`, and `400 ms` so the eye sees how small the slice actually is before reading a single digit.
- **Three concrete measured callouts (each with a tiny proportional bar, not bare digits):**
  - **`{input.letter} ms`** — from pressing a key to the letter on screen (`100` to-dos)
  - **`{input.search} ms`** — to search `5,000` to-dos as you type
  - **`{launch.ready_5000} ms`** — to open with `5,000` to-dos in your book
- **Honest method footnote + deep-dive link:** Medians of `{n}` warm launches of Zonu `{version}` on `{mac}`, macOS `{macos}`, measured `{date}` from outside the app with ScreenCaptureKit. No hand-picked runs, no competitor charts—just Zonu measured against itself. [`See every chart, frame replay and raw data →`](/speed/)

#### Install & First-Launch Section (`#install`)
- **Heading:** `Put Zonu on your Mac`
- **Primary CTA:** `Download Zonu.dmg`
- **Meta line:** `Free · Version {version} · {dmg_size} · macOS 15 or later` · [`All releases & Zonu Nightly`](/releases/)
- **Hardware note:** `Zonu needs a Mac with Apple silicon, so an M1 or later. Intel Macs aren’t supported. Not sure? Choose About This Mac in the Apple menu: if it lists a Chip, Zonu runs. If it lists a Processor, it doesn’t.`
- **Checksum toggle:** `Check the download (SHA-256)` *(stamped by `site/stamp.sh`)*
- **Maker credit:** `Zonu is made by Leonard Weise in Lucerne, Switzerland.`
- **First-start steps (`#steps`):**
  1. **Drag it over:** Open `Zonu.dmg` and drag Zonu into the Applications folder.
  2. **Open it once:** macOS stops it and says Apple could not verify that Zonu is free of malware. That’s because Zonu isn’t registered with Apple yet. Click **Done**, not Move to Trash.
  3. **Allow it:** In System Settings, open **Privacy & Security**, scroll down and click **Open Anyway**. macOS warns you once more, then asks for your password or Touch ID. After that, Zonu opens like any other app. *(The button goes away after about an hour. If it’s gone, open Zonu again. [Apple’s own instructions](https://support.apple.com/guide/mac-help/mh40616/mac))*
- **Honest limits (3 columns):**
  - **Only on your Mac:** Your to-dos are kept in one plain JSON file on your Mac. No sync, no sharing, and no app for your phone.
  - **Keep it running:** Reminders and Quick Add work while Zonu is running. You can close its window, but `⌘ Q` ends them, too.
  - **No updates by itself:** Zonu doesn’t phone home or check for updates. When there is a new version, you’ll find it on [Releases](/releases/) or in the [Atom feed](/changelog.xml).

#### Footer
- `Made by Leonard Weise` · `Written in Blood` · `MIT Open Source` · `Speed` · `Releases` · `Changelog` · `GitHub` · `zo.nu`

---

### C. Speed Deep-Dive Page Intro (`/speed/` — Visual-First for Nerds)
- **Heading:** `How fast Zonu is—and where every millisecond goes`
- **Intro:** Speed is easy to claim and easy to fake. Every chart on this page comes from a real `Zonu.dmg` unpacked like a user’s copy and filmed from outside the window with ScreenCaptureKit—no internal stopwatch pretending the screen has updated before the pixels arrive. We measure Zonu only against earlier versions of Zonu, never against other apps.
- **Visual guide (what appears immediately below the intro):**
  1. **Frame-by-frame launch replay (`1×` and `10×` slower):** Watch the actual captured window go from click to `{launch.first} ms` (first frame) to `{launch.ready} ms` (resting frame).
  2. **Human-perception scale (`#scale`):** Where `{launch.ready} ms` lands beside three published reference landmarks—`60 ms` (mouse delay threshold), `100 ms` (Nielsen’s immediacy rule of thumb), and `400 ms` (Apple’s WWDC 2019 iPhone first-frame landmark).
  3. **Phase breakdown waterfall (`#phases`):** Stacked timeline from process start (`mark.process`) through reading your JSON book (`mark.book`), AppKit setup (`mark.appkit`), wallpaper painting (`mark.wall`), and final Metal presentation (`ready`).
  4. **Every single launch (`#launches`):** Full dot-plot distributions with medians, IQR, and 95% bootstrap confidence intervals for `100` and `5,000` to-dos—plus input latency (`input.letter`, `input.add`, `input.tick`, `input.search`), scrolling hitches (`scroll.hitch`), 30-second idle memory trace (`memory.idle` / `memory.peak`), observer overhead, and raw JSON/CSV downloads.

---

### D. Release Page Intro (`/releases/`)
- **Heading:** `Releases`
- **Intro:** Download the latest stable Zonu, browse earlier versions with their SHA-256 checksums, or try **Zonu Nightly** if you want to test what landed on `main` overnight. Every stable release also appears in the [Changelog](/changelog/) and its [Atom feed](/changelog.xml).
- **Nightly channel card copy:**
  - **Heading:** `Zonu Nightly`
  - **Body:** Built automatically from the latest code on `main`. It installs alongside Zonu as its own app (`Zonu Nightly`), uses its own shortcut (`⌃⌥⇧W`), and keeps its own to-do folder—it will never touch your real to-dos in Zonu. Expect rough edges.

---

### E. README Opening (`README.md`)
```markdown
<img src="site/img/icon.svg" width="96" alt="">

# Zonu

A tiny, fast to-do list for the Mac. Written in [Blood](https://blood-lang.org).

*Zonu* lives at [zo.nu](https://zo.nu) — short, snappy, and echoing German *im Nu* ("in no time").
Tick something off and a quiet brass bell rings.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/zonu-dark.png">
  <img src="docs/zonu.png" alt="Zonu with a to-do open">
</picture>

Lists and folders, an Inbox, and smart lists for Starred, Today, Week, All and Completed. To-dos have a
due date, repeats, a reminder, subtasks, a note, files and comments. Type "Call Grandma tomorrow" or
"Clean the windows every 2 weeks" and the date is understood. Press `⌃⌥W` in any app to add or find a
to-do without leaving it. Six procedural wallpapers drawn in code, with Night lake as its signature look.
Zonu follows light and dark mode on your Mac automatically.

Zonu is inspired by Wunderlist 3. It isn’t affiliated with Microsoft or Wunderlist and uses none of
their code, pictures, sounds or logos. [docs/parity.md](docs/parity.md) records the design measurements
we work from.

## Speed

Zonu opens in `{launch.ready}` ms (median of `{n}` warm launches with 100 to-dos on `{mac}`, macOS
`{macos}`). No animation lasts longer than 200 ms, and switching views takes 0 ms. Full visual charts,
methodology, and raw data live at [zo.nu/speed](https://zo.nu/speed/).

## Open source

Zonu is free and licensed under the [MIT License](LICENSE) (Copyright Leonard Weise), built for the love
of making small, fast Mac software. Bug reports and ideas are very welcome through GitHub Issues;
outside pull requests aren’t accepted yet, though you are welcome to fork the code under the MIT terms.
```

---

### F. GitHub Repository Description & Topics
- **Description (127 chars):** `A tiny, fast, open-source Mac to-do list written in Blood. Local-only, no account, measured in milliseconds. https://zo.nu`
- **Website URL:** `https://zo.nu`
- **Topics:** `macos`, `todo`, `todo-list`, `blood-lang`, `native-app`, `local-first`, `open-source`, `performance`

---

### G. First-Launch Text (`store.blood` `starter()` Starter Book)
Zonu has no modal onboarding wizard; like Ding, it teaches itself through five starter to-dos in **Inbox** that feel good to check off:

1. `Tick this box and listen` *(not starred — introduces the quiet brass bell on the very first click)*
2. `Click a to-do to add a date, subtasks or a note` *(due today)*
3. `Type “Call Grandma tomorrow” in the bar above` *(starred — demonstrates the red bookmark ribbon and date parser)*
4. `Drag a to-do onto a list on the left to move it`
5. `Pick another picture with the Scene button`

*(Starter lists remain concrete and warm: **Groceries** — Bread, Coffee beans, Apples; **Movies to watch** — Paddington 2, Good Bye, Lenin!; **Work** — Plan the week.)*

---

### H. About Pane Text (`view/settings.blood` → About)
```text
[96×96 Zonu app icon]

Zonu
Version {version} · Stable · {sha7}
(Nightly: Version {version} · Nightly · {sha7})

A tiny, fast to-do list for the Mac, written in Blood.
Your to-dos stay on this Mac, in this folder:
~/Library/Application Support/Zonu

[ Show in Finder ]   [ zo.nu ]

Made by Leonard Weise · MIT License
```

---

### I. Short Origin Story (Honest Explanation of the Rename)
> **Why Ding became Zonu**
>
> This app started life as **Ding**—German for *thing*, and the sound of the brass bell when you tick one off. As it grew from a weekend experiment in Blood into a real, open-source Mac app, two things happened: measured speed became its defining trait, and I already had a short, unused domain sitting on Vercel—**zo.nu**.
>
> Zonu is free and open source, built for the love of making small, fast Mac software. I didn’t want to hunt down a startup name or buy another domain when `zo.nu` was already there—short, snappy, and echoing German *im Nu* ("in no time"). So Ding became **Zonu**. The quiet brass bell stayed (a finished to-do still deserves a sound), every existing `ding.json` opens without a hitch, and the work goes on at **zo.nu**.

---

### J. German Equivalents (Headline & Tagline)
- **Recommended (Route 1 — *im Nu*):**
  - Hero headline: **Im *Nu* offen.**
  - Tagline: **Deine To-dos, im Nu.**
  - Strapline: **Eine kleine, schnelle To-do-Liste für den Mac.**
  - Subheadline: *In Blood geschrieben, kostenlos, Open Source, ohne Konto – und deine To-dos bleiben auf deinem Mac.*
- **Alternative Route 2 (Calm Speed):** Hero: **Schnell fühlt sich *ruhig* an.** · Tagline: **Schnell fühlt sich ruhig an.**
- **Alternative Route 3 (Honest Indie):** Hero: **Einfach deine Liste. *Schnell.*** · Tagline: **Klein, schnell und deins.**

---

## 4. Visual Identity

### Design Strategy: Solving the Ding Split Personality
The earlier brand notes flagged a real visual tension inside Ding: a **walnut-wood-and-paper desk bell icon**, a **Night lake midnight-indigo website**, and a **Wunderlist 3.2 cool-grey/sky-blue/red-ribbon Mac app**. Rebranding to Zonu is the clean moment to unify all three surfaces without losing tactile warmth:

1. **Night lake becomes the unifying brand ground:** The outer app-icon frame shifts from 2010s walnut wood to **Night Lake Indigo** (`#204286` → `#0b1a42`) with a subtle moonlit rim and pinpoint twilight stars—locking the icon directly to the `zo.nu` hero wallpaper (`art/scenes.blood` scene 3) and dark chrome.
2. **The red bookmark ribbon stays—and bridges icon and app:** The stitched crimson swallowtail ribbon (`#ef5a46` → `#ba261c`) draped over warm ruled cream paper (`#fffbf2` → `#f3e6cf`) preserves the tactile stationery craft and directly echoes the in-app starred ribbon (`#e22c24` in `art/brand.blood`), while remaining clearly distinct from Wunderlist's white-star-on-wood logo.
3. **The desk bell retires from the *icon* (not the *sound*):** Keeping a hotel service bell on an app no longer called *Ding* creates an instant name-symbol mismatch. Replacing it with a **sculpted brass checkmark breaking out of an inlaid brass resonance ring with three kinetic chime sparks** keeps the warm brass material and subtle acoustic echo while centering **fast, clean completion**.
4. **Explicitly NO standalone `Z` logomark:** A bold geometric `Z` icon would invite serious unintended geopolitical associations across Europe (especially alongside the Russian `зону` finding) and look like a sleep ("Zzz") utility. The logomark carries zero letters.

### Wordmark & Domain Signature
- **Primary wordmark:** **`Zonu`** set in **Figtree ExtraBold (`830`)**, `-0.038em` tracking, sentence case. Because `Zonu` has zero descenders and uniform x-height letters (`o-n-u`) after the `Z`, it aligns tightly with the icon tile (`10 px` gap in nav, `0.25×` icon-height clearspace).
- **In-app wordmark:** **SF Pro Bold** (`19 pt`, `-0.02em`), native macOS rendering.
- **Domain mark (`zo.nu`):** Lowercase Figtree `830`, with the dot `.` rendered in **Brass (`#ffcf55`)** on dark *Night lake* surfaces and **Ribbon Red (`#db4c3f`)** on light Cool Paper (ensuring ≥4.5:1 contrast). The coloured dot visually marks the `zo · nu` syllable break.
- **Monochrome / Template mark:** A single-ink swallowtail bookmark ribbon with the checkmark knocked out in negative space—unmistakable at `16 pt` in the macOS menu bar, print headers, or monochrome badges.

![Zonu wordmark, zo.nu domain signature, and monochrome template mark on Dark Night Lake and Light Cool Paper](png/wordmark-lockup.png)

### App Icon, Optical Cuts & 16 px Favicon Legibility
Like `art/icon.blood`, the Zonu icon is designed to be drawn **100% procedurally in Blood** across three pixel-snapped optical cuts (plus `.Touch` / `.Mask` for web/mobile):

| Cut | Rendered Size | SVG Source | Optical Rules |
| --- | --- | --- | --- |
| **`.Full`** | `128 px`, `512 px`, `1024 px` | [`svg/icon-full.svg`](svg/icon-full.svg) | Night Lake indigo frame (`100..924`, `rx 186`) with twilight stars and rim highlight; ruled cream paper with recessed shadow; stitched crimson ribbon; inlaid brass resonance ring + sculpted checkmark + three chime/speed spark ticks—all tucked comfortably inside the `x=706` stitch seam. |
| **`.Small`** | `32 px`, `64 px` | [`svg/icon-small.svg`](svg/icon-small.svg) | Snapped to a `32`-unit grid (`96..928`). Omits stars, paper rules, stitches, spark ticks, and the thin resonance ring; enlarges the bold brass checkmark (`stroke-width 88`) with a crisp recessed shadow. |
| **`.Tiny`** | `16 px` (browser favicon, title bar) | [`svg/icon-tiny.svg`](svg/icon-tiny.svg) | Snapped to a `64`-unit grid (`64..960` = `14×14 px` inside `16×16`). `1 px` indigo frame, `2 px` cream paper flanks, `8 px` crimson ribbon, pure high-contrast brass checkmark (`stroke-width 112`). Zero thin strokes. |

![Zonu Stable 512 px app icon](png/icon-512.png)

#### Nightly Icon (`Zonu Nightly`)
Rather than stamping an illegible `"DEV"` or `"NIGHTLY"` text pill onto the icon, **`Zonu Nightly`** shifts the palette and sky cues while keeping the exact same bookmark silhouette:
- **Ground:** Deep midnight indigo frame (`#28427a` → `#0b1533`) over dark starry *Night lake* blueprint-ruled paper (`#0f214f` → `#0c193d`) with a crisp crescent moon in the upper-right corner.
- **Ribbon:** Stitched **Cobalt Blue** (`#4ba0f7` → `#1952ad`) instead of Crimson—immediately distinguishable from Stable's red ribbon in the Dock, `/Applications`, and browser tabs, even at `16–32 px`.
- **Emblem:** Pale moonlight checkmark (`#ffffff` → `#e5e9d4`) with a 4-point North-star glint at its tip (replacing Stable's three brass chime sparks).

![Zonu Nightly 512 px app icon](png/icon-nightly-512.png)

#### Real-Size Inspection & Optical Critique (16, 32, 64, 128, 512 px)
We rendered all SVGs to actual-size PNGs (`16`, `32`, `64`, `128`, `512` px) and inspected them directly at `1×`, `4×`, and `6×` pixelated zoom on both light (`#fbfbff`) and dark (`#1c1f22`) macOS surfaces:

![Real-size scale inspection sheet on light and dark macOS surfaces](png/icon-scale-sheet.png)

**Honest findings from inspecting the actual renders (including four fixes applied after Draft 1):**
1. **16 px favicon legibility (Pass — strong):** At `16×16` (and simulated inside light/dark browser tabs), the `1 px` indigo rim, `2 px` ivory flanks, `8 px` crimson ribbon, and heavy `#ffe378` checkmark land on crisp pixels with zero muddiness. It reads immediately as a checklist/bookmark icon—markedly sharper than the old tiny desk-bell silhouette.
2. **32 px arc blur caught & fixed:** In Draft 1, keeping the semi-transparent resonance arc in `.Small` (`32 px`) caused orange-red anti-aliasing haze around the tick at `32 px @ 4× zoom`. Removing the arc from `.Small` and enlarging the checkmark to `stroke-width 88` snapped `32 px` and `64 px` into razor clarity.
3. **Seam clearance & ring opacity caught & fixed at 512 px:** In Draft 1, the rightmost spark ray touched the ribbon's right dashed seam (`x=706`) and the `52%`-opacity ring looked muddy salmon-orange against crimson. Tightening the ring radius (`134`), lifting ring opacity to `88%` (`#ffe599`), and tucking all three sparks inside `x=678` restored crisp gold inlay contrast.
4. **Dark-mode edge separation caught & fixed:** In Draft 1, the `#081330` bottom frame edge nearly vanished against dark `#1c1f22` surfaces. Lifting the bottom frame stop to `#0b1a42` (`.Full`) / `#0d1f4c` (`.Small`) and adding a subtle blue-silver outer rim keeps the squircle boundary crisp on dark docks and browser tabs.

### Colour System
Zonu keeps every colour paired for light and dark mode (`view/look.blood`) and resolves the accent mismatch between icon, site, and app:

| Layer | Role | Light / Primary | Dark | Use |
| --- | --- | --- | --- | --- |
| **Brand / Night Lake** | Night Lake Indigo | `#13295e` (`#204286` → `#0b1a42`) | `#08122e` | App icon frame, hero backdrop, dark web canvas, `theme-color` (`#0b1d63`) |
| **Brand / Stationery** | Warm Cream Paper | `#fffbf2` → `#f3e6cf` | — | App icon notepad, tactile warmth |
| **Brand / Signature** | Ribbon Crimson | `#dd3d2e` (`#e22c24` in-app) | `#ff7b6e` | Icon ribbon, in-app starred ribbon (`art/brand.blood`), light-mode `zo.nu` dot, overdue cues |
| **Brand / Acoustic & Speed** | Struck Brass | `#ffcf55` (`#ffdb6e` → `#ffc341`) | `#ffcf55` | Icon checkmark, primary web CTAs (dark ink `#181c30`, >11:1 contrast), speed-bar marker, dark-mode `zo.nu` dot, hero highlight word |
| **Brand / Nightly** | Nightly Cobalt | `#2b7be0` (`#4ba0f7` → `#1952ad`) | `#62b1f6` | `Zonu Nightly` icon ribbon, links, dates, Inbox accent |
| **Web Editorial** | Cool Paper / Ink / Soft | `#fbfbff` / `#121e41` / `#4e5b74` | `#0b1232` / `#fbfbff` / `#c2cbe5` | Editorial sections, `/speed/` charts, `/releases/`, `/changelog/` |
| **App UI (`view/look.blood`)** | System + Wunderlist 3.2 | Sidebar `#f0f0f0`, Chosen `#5caee6`, Note `#fbf9e4`, macOS dynamic `accent` | Sidebar `#1c1f22`, Chosen `#2f7cb5`, Note `#37352b`, macOS dynamic `accent` | Unchanged parity with `docs/parity.md` and native macOS controls |

### Typography & Motion
- **Website (`zo.nu`):** **Figtree** (OFL, `300–900`) for display, body, and speed charts (`tabular-nums` for every millisecond value); **Caveat** (OFL, `650`) strictly for brief hand-drawn margin nudges (*"Try it!"*, *"Press them, or click!"*). Note: `site/fonts/caveat.woff2` is subsetted to the exact characters used in hints—any new Caveat wording requires re-subsetting.
- **Mac app:** **SF Pro** (`-apple-system`), native kerning and crisp system legibility.
- **Motion:** Keep the ironclad rules from `view/look.blood`: nothing moves longer than **200 ms** (`QUICK` 130/110 ms, `POP` 150/100 ms), view switches take **0 ms**, and `prefers-reduced-motion: reduce` disables transitions.

---

## 5. Sonic Identity

### Does the Completion Bell Stay? **Yes — Emphatically.**
Keep the synthesized brass completion bell (`art/chime.blood`, E6 `1318.5 Hz` with five slightly inharmonic partials `[1.0, 2.0, 2.76, 5.40, 8.93]` and a `2 ms` strike attack) and the entire 10-sound procedural family in `core/sounds.blood` (`Done`, `Reminder`, `Step`, `Reopened`, `Added`, `Starred`, `Unstarred`, `Placed`, `Removed`, `Undone`).

### Why the Bell Still Makes Complete Sense Without the Name "Ding"
1. **A bell doesn't need to be named "Bell" to work:** Wunderlist itself had one of the most beloved completion chimes in software history without ever calling itself *Ding*. The reward is psychological and physical, not a wordplay joke.
2. **Speed + chime is a stronger sensory pairing than pun + chime:** When software responds in milliseconds (`{input.tick} ms` from click to tick), the interface gets out of the way so fast that the *sound* becomes the tactile seal—the audible punctuation mark confirming that a real-world task is finished. Visually, the icon's subtle inlaid brass resonance ring and three spark ticks still whisper that acoustic craft without turning the whole brand into a hotel desk bell.
3. **Zero asset debt and already brand-agnostic in code:** `art/chime.blood` synthesizes every sound in pure Blood code at 44.1 kHz (zero external files, zero licensing risk), and `core/sounds.blood` doesn't even contain the word "ding" in its enum (`Ring.Done`, `Ring.Reminder`, `Ring.Step`, etc.).
4. **What changes in sonic framing:**
   - **Keep:** The exact E6 completion chime, the C6→E6 reminder interval, the subtle damped wooden/brass micro-sounds, the Preferences toggle (*"Ring the bell when a to-do is completed"*), the website's `Sound on/off` pill, and the live hero demo chime.
   - **Drop:** Copy that defines the *brand name* as the bell (*"the to-do list that rings when you're done"* as the primary identity, or *"Ding is German for thing"*). Frame the bell instead as one signature piece of craft: *"Tick something off and a quiet brass bell rings."*
   - **Housekeeping (low priority):** Rename `site/img/ding.m4a` → `site/img/done.m4a` alongside `added.m4a`, `starred.m4a`, etc., when updating `site/`.

---

## 6. What Must Not Be Renamed or Lost — and the Biggest Risks

### A. What Must NOT Be Renamed or Lost

| Asset / Contract | Why It Must Survive Untouched (or Migrate Safely) |
| --- | --- |
| **1. Existing user to-dos (`~/Library/Application Support/Ding/ding.json`)** | `AGENTS.md` law: *"An older `ding.json` must always open: new saved fields need a default."* Crucially, **zero JSON field names in `core/model.blood` (`Book`, `Todo`, `List`, `Folder`, `Prefs`) contain the word `ding`**—the schema is already 100% brand-agnostic. On first launch of `Zonu`, if `~/Library/Application Support/Zonu/zonu.json` does not exist yet and `~/Library/Application Support/Ding/ding.json` does, migrate it safely (or offer/perform an atomic one-time move/import with a clear backup) so no existing user ever wakes up to an empty starter book. |
| **2. `DING_HOME` fallback & Nightly's `barred()` safety lock** | Keep `ZONU_HOME` as the primary override and fall back to `DING_HOME` during transition so existing developer scripts and CI runs never accidentally touch real to-dos. Update PR #9's `store.blood` `barred()` check so `Zonu Nightly` hard-refuses **both** `~/Library/Application Support/Zonu` **and** legacy `~/Library/Application Support/Ding` (including symlinks and inode checks). |
| **3. Live URL continuity (`ding-gules.vercel.app`)** | Already-shipped `Ding 0.1.0` binaries hardcode `SITE = "https://ding-gules.vercel.app"` in Settings → About → Website and Help → Website. Keep a permanent HTTP `301` redirect from `ding-gules.vercel.app/*` → `https://zo.nu/*` (and `/Ding.dmg` → `/Zonu.dmg` or `/releases/`) so existing installs and shared links never 404. |
| **4. Wunderlist 3 parity spec & legal boundary** | Preserve `docs/parity.md` as the engineering measurement record alongside PR #6's explicit non-affiliation disclaimer (*"inspired by Wunderlist 3; not affiliated with Microsoft or Wunderlist; uses none of their code, pictures, sounds or logos"*). |
| **5. Synthesized brass chime & 200 ms motion budget** | Preserve `art/chime.blood`, `core/sounds.blood`, the 200 ms animation cap, and 0 ms navigation—these are core product soul, not disposable Ding artifacts. |
| **6. PR #8 benchmark discipline & metric IDs** | Preserve the strict no-competitors / no-"instant" / no-"fastest" editorial rules, external ScreenCaptureKit measurement, and exact `docs/speed.json` metric keys (`launch.ready`, `launch.first`, `input.letter`, `input.search`, etc.) so `site/stamp.sh` and `/speed/speed.js` stay wired without silent breakage. |
| **7. Atom feed `<id>` permanence (PR #7)** | PR #7 currently mints `tag:leowe.com,2026-12-30:ding`. Because PR #7 is not yet published, mint it as `tag:zo.nu,<publish-date>:changelog` **before** first public release—and once published, never change it again (or feed readers will duplicate every entry). |
| **8. MIT License & `THIRD_PARTY_NOTICES.md` (PR #6)** | Keep `Copyright (c) 2026 Leonard Weise`, Blood/Unicode/Figtree/Caveat notices, and bundle `LICENSE` + `THIRD_PARTY_NOTICES.md` inside `Zonu.app` / `Zonu.dmg` as noted in PR #6's checklist. |

### B. Separating User-Facing Rebrand from Internal Code Rename
A full inventory of the repository (`86` `.blood` files, `mac/*.m`, `site/*`, and PRs #6–#9) reveals a critical architectural boundary:

- **Phase 1 — User-Facing Brand Cutover (Ship for `zo.nu` launch):**
  - App identity: `CFBundleName` / `CFBundleDisplayName` (`Zonu` / `Zonu Nightly`), `CFBundleIdentifier` (`nu.zo.app` / `nu.zo.app.nightly`), `CFBundleExecutable` (`zonu` / `zonu-nightly`), `CFBundleIconFile` (`Zonu`), custom plist keys (`ZonuChannel`, `ZonuVersion`, `ZonuCommit`), DMG names (`Zonu.dmg`, `Zonu-Nightly.dmg`), LaunchAgent (`local.zonu.nightly.plist`).
  - UI strings: `core/build.blood`, `core/menu.blood` (including currently hardcoded `"Ding Website"`), `view/window.blood`, `view/settings.blood` (including currently hardcoded Notifications hint `"Ding"`), `core/share.blood`, `core/settings.blood` (`SITE = "https://zo.nu"`), `main.blood`.
  - Visuals & Website: `art/icon.blood` (new Night Lake + ribbon + brass checkmark cuts), `site/*`, `art/preview.html`, regenerated screenshots (`docs/zonu*.png`, `site/img/detail*.webp`, `site/img/week*.webp`, `site/img/preview.jpg`), `README.md`, `docs/*`, `CHANGELOG.md`, `releases/releases.json`, and `site/vercel.json` redirects.
- **Phase 2 — Internal Code Identifiers (Defer until PRs #6–#9 are merged—or leave internal):**
  - `package.blood` (`name: "ding"`), `namespace ding` / `ding.*` across 86 `.blood` files, C FFI symbols (`ding_is_dark`, `ding_slim_title`, etc.), ObjC classes (`DingAppearance`, `DingMenu`, etc.), and `Popup.Ding`.
  - Users never see `namespace ding`. Doing this rename *before* PRs #6, #7, #8, and #9 land will trigger massive merge conflicts across every open branch for zero user benefit. Either merge PRs #6–#9 first and run one clean, mechanical refactor PR, or treat internal `ding` identifiers as harmless historical codenames (just like `NS*` in macOS).

### C. Top 5 Risks (Ranked by Impact)

1. **PR Merge-Conflict Explosion & Hardcoded C/ObjC Runtime Coupling (PRs #6–#9)**
   - **Risk:** All four open PRs touch `README.md`, `site/index.html`, `site/stamp.sh`, `mac/bundle.sh`, `store.blood`, and `tools/*`. Worse, several runtime scripts hardcode `"Ding"` or `"local.ding.app"` directly: `mac/title.m` (`@"Ding"`, fixed in PR #9), `mac/speed_open.m` (`@"local.ding.app"`, process name `"ding"`), `mac/speed_watch.m` (`@"Ding"`, `"/ding.json"`), `tools/releases.blood` (`Ding-` filename validation), and `site/deploy.sh` (`stable:Ding nightly:Ding-Nightly`). Missing any one silently breaks window titlebar geometry, benchmark capture, or release verification.
   - **Mitigation:** Merge PRs #6–#9 in order (or land PR #9's parameterized `Channel` first), keep Phase 1 user-facing only, and run an automated grep gate for `local.ding`, `@"Ding"`, `/ding.json`, and `ding-gules` before shipping.

2. **Dual-App Collision & Permission Reset on Existing `Ding 0.1.0` Macs**
   - **Risk:** Changing `Ding.app` (`local.ding.app`) → `Zonu.app` (`nu.zo.app`) makes macOS treat Zonu as a brand-new app. Dragging `Zonu.app` into `/Applications` will **not** overwrite `Ding.app`, leaving both installed; macOS Notification permissions and Gatekeeper "Open Anyway" approval reset; pinned Dock icons break; and if data directories diverge without migration, users think their to-dos disappeared.
   - **Mitigation:** Ship an explicit, atomic one-time migration path from `~/Library/Application Support/Ding/ding.json` → `~/Library/Application Support/Zonu/zonu.json` (while preserving a read-only backup or notice), include a short "Upgrading from Ding 0.1.0" note on `/releases/` telling users to delete old `Ding.app` and re-allow Notifications, and make `Zonu Nightly`'s `barred()` block both folders.

3. **Open-Source Provenance Blocker (`art/alpenglow.webp` in Git History)**
   - **Risk:** As PR #6 flagged, `art/alpenglow.webp` (unknown provenance, zero metadata, not painted by `art/scenes.blood`) still exists on `main` and in git history (`11ef7a0`, `t3/website-visual-refresh`, PR #3 screenshots). Publishing the repository publicly under Zonu without clearing or purging it risks shipping an unattributed third-party image under MIT.
   - **Mitigation:** Resolve before making the Zonu repo public—either confirm its provenance/license, or rewrite/squash history onto a clean public branch using only Night lake and procedural scenes.

4. **Category Ambiguity & Phonetic Neighbor Confusion (*Zunou* / *Zuno* / *Zono* / *Zonu Brazil*)**
   - **Risk:** Because *Zonu* is coined, users searching loosely for a "Zonu to-do app" could stumble onto *Zunou Today* (macOS/iOS AI workspace), *Zuno* (macOS dev workspace / Android planner), *Zono* (Mac clock), or *Zonu* (Brazil CRM).
   - **Mitigation:** Pair `Zonu` with `"Mac to-do list"` and `zo.nu` across `<title>`, JSON-LD `SoftwareApplication`, GitHub metadata, and README; lean visually on the unmistakable Night Lake + crimson bookmark icon; avoid App Store naming collisions by staying direct-download (`zo.nu`).

5. **Stale Screenshots, Legacy Subsets & Unverified Domain Cutover**
   - **Risk:** Every current screenshot (`docs/ding.png`, `docs/ding-dark.png`, `site/img/detail*.webp`, `site/img/week*.webp`, `site/img/preview.jpg`) displays `"Ding"` in the macOS window title bar. In addition, `site/fonts/caveat.woff2` is character-subsetted (new margin-hint words will render missing glyphs if not re-subsetted), and `zo.nu` currently returns Vercel `DEPLOYMENT_NOT_FOUND`.
   - **Mitigation:** Treat screenshot regeneration (`ding.shot.main` + `art/preview.sh`), `caveat.woff2` glyph audit, `robots.txt`/`sitemap.xml`/`manifest.webmanifest` updates, and `ding-gules.vercel.app` → `zo.nu` 301 redirect verification as mandatory release-day checklist items.

---

## Deliverables Index

- **Brand concept:** `zonu-concept/concept.md`
- **SVG sketches:**
  - `zonu-concept/svg/icon-full.svg` (`.Full` optical cut — 128 px / 512 px / 1024 px)
  - `zonu-concept/svg/icon-small.svg` (`.Small` optical cut — 32 px / 64 px)
  - `zonu-concept/svg/icon-tiny.svg` (`.Tiny` optical cut — 16 px favicon & title bar)
  - `zonu-concept/svg/icon-nightly.svg` (`Zonu Nightly` `.Full` optical cut)
  - `zonu-concept/svg/icon-nightly-small.svg` (`Zonu Nightly` `.Small` optical cut)
  - `zonu-concept/svg/wordmark-lockup.svg` (Primary lockup, `zo.nu` domain mark, monochrome template mark — Dark & Light)
- **PNG renders (inspected at real sizes):**
  - `zonu-concept/png/icon-512.png` (512 × 512)
  - `zonu-concept/png/icon-128.png` (128 × 128)
  - `zonu-concept/png/icon-64.png` (64 × 64)
  - `zonu-concept/png/icon-32.png` (32 × 32)
  - `zonu-concept/png/icon-16.png` (16 × 16)
  - `zonu-concept/png/icon-nightly-512.png` (512 × 512)
  - `zonu-concept/png/icon-nightly-32.png` (32 × 32)
  - `zonu-concept/png/wordmark-lockup.png` (1200 × 640)
  - `zonu-concept/png/icon-scale-sheet.png` (1100 × 680 — real-size + 4×/6× pixel zoom + browser tab simulation)
