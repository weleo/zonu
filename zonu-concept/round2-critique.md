# Round Two Critique & Final Brand Recommendation: Zonu (`zo.nu`)

*Read-only review of the Astra concept (`/Users/leowe/.t3/worktrees/ding/t3-zonu-brand-concept-a-5fc4d1a13b6b749b/zonu-concept/`, including `concept.md`, `inventory.tsv`, SVGs, and PNG renders at 16, 32, 64, 128, and 512 px) against our Round 1 concept (`zonu-concept/concept.md`). Updated to reflect Leonard’s decisions: **Zonu is final** (no conflict/trademark research and no defensive naming or design choices—focus purely on making Zonu memorable), **clean fresh start** (no data migration, no legacy fallbacks or compatibility shims), and a code-verified **macOS permission prompt** inventory.*

---

## 1. What Is Stronger in Astra’s Concept Than in Ours — and Why

1. **A human-centred brand idea (*“Keep your place”*) that unifies Quick Add, speed, the red bookmark, and the bell.**  
   Astra anchors Zonu in a vivid everyday moment: *you are halfway through a sentence, you remember you need bread, you press `⌃⌥W`, type “Buy bread tomorrow”, hit Return, and your sentence is still there.* That gives speed a human purpose (protecting your train of thought) and gives the red bookmark ribbon a conceptual job (*it keeps your place*) rather than treating it only as a nod to Wunderlist 3. By comparison, our Round 1 positioning (*“opens and responds in milliseconds — swift quietude”*) was accurate and tasteful, but more product-centric than human-centric.

2. **The speed visualisation (`proof.png`): turning the Night lake horizon into a 1-second dot-plot ruler with the crimson bookmark marking the median.**  
   Plotting every warm launch as an individual dot—never clipping slow runs—and planting the notched crimson bookmark right at the median is both more statistically honest than a single summary bar and far more memorable as a brand signature. Astra also produced an actual layout proof (`proof.png`) showing how Night lake, the display typography, and the speed ruler sit together visually.

3. **Bringing *Night lake* directly inside the app icon tile (`icon-512.png`), plus shape-differentiating Nightly (`nightly-512.png`).**  
   Astra retired Ding’s outer frame and ruled cream notepad completely, bringing the Night lake atmosphere straight into the Dock. Equally sharp: Astra differentiated `Zonu Nightly` by **silhouette as well as colour** (a single pointed ribbon tail + crescent moon vs. Stable’s swallowtail notch + full moon), so Stable and Nightly stay unmistakable even in greyscale or for colour-blind users.

4. **Catching the default starter wallpaper (`Prefs.scene = 0`).**  
   Astra noticed that a fresh book currently opens on scene `0` (*Fernsehturm*) even though Zonu’s signature look is scene `3` (*Night lake*). Explicitly setting `starter()` to scene `3` while keeping all six scenes and their indices makes the first launch match `zo.nu` and the Dock icon seamlessly.

5. **Crisper, first-person Lucerne origin story and stricter benchmark copy discipline.**  
   Astra’s 62-word origin story (*“I called it Ding because… I kept the bell.”*) sounds like Leonard actually wrote it, whereas our Round 1 version felt longer and slightly explanatory. Astra also enforces clean publication hygiene: no placeholder ever reaches visitors if `docs/speed.json` is absent or mismatched, and the 200 ms animation ceiling is never blurred into a measured response claim.

6. **Deeper technical edge-case auditing (`inventory.tsv` + PR #7/#8/#9 catches + clean-start discipline).**  
   Astra’s five-snapshot `inventory.tsv` (separating real matches from incidental substrings like `landing`, `padding`, `Paddington`, `building.md`) and its concrete PR catches are genuinely strong:
   - Never silently serve `Zonu.dmg` behind `/Ding.dmg` (swapping bytes behind an old URL breaks SHA-256 trust).
   - `#7`’s agreement check fails if a historical `Ding 0.1.0` changelog entry has no matching active Zonu release; historical Ding notes belong in a frozen archival section outside the active catalogue, and no Zonu rollback may select Ding.
   - `#9`’s first-deploy fallback assumes a live disk image on the origin and needs an explicit first-publication check on empty `zo.nu`.
   - `#8` assumes a local build and warns against `#9`’s stamped executable, and carries unsupported “sooner” copy until a valid same-session comparison exists.

---

## 2. What We Would Steal From Astra (Concretely)

- **Speed visual:** The **Night lake horizon 1-second dot-plot ruler** — one dot per warm launch, unclipped slow runs, and the **notched crimson bookmark marking the median**, paired with `1×` / `0.1×` launch replay and raw CSV/JSON on `/speed/`.
- **Nightly silhouette cue:** Changing Nightly’s ribbon bottom from a **swallowtail notch** to a **single pointed end** (plus crescent moon vs. full moon) so Stable and Nightly differ in both shape and colour.
- **Icon world:** Retiring Ding’s outer frame and ruled cream paper so **Night lake itself** fills the macOS squircle (while fixing Astra’s off-centre ribbon and 16 px collisions — see Sections 3 and 5).
- **Copy & lines:**
  - **Quick Add section heading & vignette:** *“Jot it down. Carry on.”* + the mid-sentence bread story (*“You’re halfway through a sentence when you remember the bread. Press `⌃⌥W`, type ‘Buy bread tomorrow’ and hit Return. Back to your sentence.”*).
  - **Interactive list callback:** Keeping *“Done sounds good.”* right beside the working interactive checkbox list as a warm wink for anyone who knew Ding.
  - **First-person Lucerne origin voice:** Short, direct, personal, ending on *“I kept the bell.”*
  - **Spoken-aloud clarity:** *“Zonu, Z-O dot N-U”* when sharing the address aloud so listeners land straight on `zo.nu`.
- **Product & technical plan items:**
  - Explicitly setting `starter()`’s default `Prefs.scene` to **`3` (*Night lake*)**.
  - Using **`nu.zo.nightly`** as the LaunchAgent label (cleanly matching `nu.zo.app` / `nu.zo.app.nightly`).
  - Keeping historical `Ding 0.1.0` notes/bytes frozen outside the active Zonu release catalogue, never silently substituting `Zonu.dmg` behind `/Ding.dmg`, and fixing `#9`’s empty-origin deploy check and `#8`’s stamped-executable mismatch check.

---

## 3. What in Astra’s Concept Would Fail in Practice

### A. Visual & Small-Size Icon Failures (Inspected Directly in PNGs)
1. **`icon-16.png` and `nightly-16.png` lose clarity at 16 px.**
   - In Astra’s `icon-16.png`, the white checkmark **crosses off the right edge of the red ribbon into the dark navy sky**, breaking the diagonal into a jagged anti-aliased smear across the red/navy seam, while the `1.3 px` yellow moon (`cx="12.5" cy="3.5"`) reads like a **stray yellow `+` pixel / unread badge** in the top-right corner.
   - In `nightly-16.png`, both the checkmark and the crescent moon are bright white and sit immediately adjacent in the upper right, so **the tick tip and the crescent visually merge into one fuzzy white squiggle** at 16 px.
2. **`icon-32.png` and `nightly-32.png` feel cluttered on the right half.**  
   At 32 px, the two floating yellow/white reflection bars in the bottom-right water read like stray horizontal dashes (`=`) rather than lake ripples, competing with the mountain peak, moon, and overhanging checkmark tip.
3. **At 128 px and 512 px, the left-slammed ribbon + overhanging tick feel unanchored, and Nightly’s bright violet feels alien.**
   - Pushing the red bookmark hard left makes it look like a corner sash rather than a bookmark holding your place, and letting the checkmark hang halfway off the fabric into empty sky makes it look pasted over a landscape instead of crafted into it.
   - Painting `Zonu Nightly`’s ribbon **electric violet** introduces a hue that lives nowhere in *Night lake*, `view/look.blood`, or classic Mac UI. **Cobalt blue** already anchors Zonu’s interactive palette (`#2b88d9` / `#225caf`), harmonises with *Night lake*, and—paired with Astra’s pointed ribbon tail and silver crescent—separates Nightly with genuine craft instead of a neon skin.

### B. Wordmark Failures (`wordmark-512.png`, `wordmark-64.png`, `wordmark-16.png`)
1. **The trailing dot in `Zonu.` puts the dot in the wrong place and creates unnecessary friction.**  
   Drawing **`Zonu.`** with a big red/brass period at the end—then adding a rule that the period is “excluded from spelling, URLs and accessible names”—works against Zonu’s actual graphic superpower. The real visual wink is **`zo.nu`** (the dot sits *between* the two syllables, turning the live address into an emblem), whereas a trailing period (`Zonu.`) feels like generic 2018 fintech styling and invites people to mis-type the app name.
2. **The custom outlined SVG wordmark degrades at small sizes and won’t compose cleanly with “Nightly”.**  
   In `wordmark-16.png` (and even `wordmark-64.png`), the tiny bookmark notch cut into the top-left of the `Z` turns into a chipped serif blur. At 512 px, literally flipping `n` upside down for `u` looks slightly stiffer at the stem-bowl join than real **Figtree ExtraBold**, and a frozen 4-letter SVG cannot compose naturally into *“Zonu Nightly”* or *“Zonu Speed”*.

### C. Positioning, Hero & Copy Risks
1. **Over-betting the hero on Quick Add (`⌃⌥W`) sidelines measured speed and leans on a known rough edge.**  
   Leonard wants **measured speed benchmarks to be the hallmark of the brand**. Astra’s hero (`proof.png`) never mentions speed in the headline (*“Jot it down. Carry on.”*), subheadline, or hero metadata—putting the entire top-of-page bet on `⌃⌥W`. Yet `README.md` explicitly documents two real limits on `⌃⌥W`: it is pinned to the US-keyboard `W` position (not yet configurable) and stops working if the user quits with `⌘Q`. Worse, *“Jot it down. Carry on.”* reads like a **scratchpad / quick-notes utility** (Drafts or Tot) rather than a full Wunderlist-spirited to-do list, and German *“Im Nu notiert. Weiter geht’s.”* leans even further toward taking a quick note while losing punchy headline cadence.
2. **Burying the live interactive checklist & scene picker below the fold.**  
   The live Ding site’s most delightful moment above the fold is the working miniature Mac window where visitors tick a to-do, hear the brass bell, watch the red star ribbon slide down, and click through all 6 procedural wallpapers. Replacing that with a text-only mid-sentence prompt and pushing three inline checkboxes down to section 5 sacrifices immediate tactile magic.

### D. Minor Technical Gaps
1. **Missing the ad-hoc signing TCC re-prompt reality:** Because `mac/bundle.sh` signs ad-hoc (`codesign --force --sign -`), every release binary gets a fresh CDHash. Combined with raw POSIX paths stored in `zonu.json` (no security-scoped bookmarks), **TCC Files & Folders grants for attached Desktop/Documents/Downloads files do not persist across updates, and `NSOpenPanel` grants expire on relaunch.** The rename plan should state this explicitly.
2. **Single German pronunciation rule:** Listing only `/ˈtsoː.nuː/` misses that many German-speaking Mac users will naturally say `/ˈzoː.nu/` (like *Zoom*) alongside native `/ˈtsoː.nu/` (like *Zoo*). Both sound clean and effortless.
3. **Unflagged UI scope creep in About:** Adding a third `Licences` button in `view/settings.blood` is a thoughtful PR #6 touch, but should be flagged as a new UI action and layout check rather than a text-only edit.
4. **Holding the entire rename for PR #8’s final benchmark runs:** Landing `#6 → #9 → #7` plus `#8`’s code/no-data path makes complete sense, but the brand cutover to `zo.nu` doesn’t need to stall waiting for final quiet-Mac measurement runs if the speed block cleanly stays hidden until verified data arrives.

---

## 4. What in Our Own Round 1 Concept Now Looks Weaker

1. **Out-of-scope migration, legacy fallbacks, defensive noise, and a bad DMG redirect.**  
   Our Round 1 spent far too much ink on `Ding/ding.json` migration, `DING_HOME` fallback, deferring `namespace ding` to a vague Phase 2, defensive naming caveats, and redirecting `/Ding.dmg` → `/Zonu.dmg`. Dropping all migration/fallback machinery makes Zonu cleaner and simpler from day one, dropping defensive hedging lets Zonu speak with quiet confidence, and keeping `/Ding.dmg` out of any silent redirect preserves download checksum integrity.
2. **Too conservative on the app icon.**  
   Keeping Ding’s outer frame + ruled cream notebook paper + centered ribbon made our Round 1 icon feel like a dark-blue repaint of Ding instead of a fresh visual leap for Zonu. Astra’s `icon-512.png` proved that **putting Night lake directly inside the squircle** is dramatically more atmospheric and memorable—and adding a silhouette shift for Nightly makes the two-channel pair far smarter.
3. **Less iconic speed visual and less human framing.**  
   Our 1-second brass bar was clean, but Astra’s **Night lake horizon dot-plot with the red bookmark at the median** is far more distinctive and visually tied to the brand. Likewise, our Round 1 positioning felt slightly engineering-first before we wove in Astra’s *“keep your place”* human moment.
4. **Missed concrete product & engineering details.**  
   We missed `Prefs.scene = 0` (*Fernsehturm*) needing an explicit default flip to `3` (*Night lake*), the PR #7/#8/#9 first-deploy and manifest edge cases, and the full code-verified macOS permission-prompt table.

---

## 5. Making Zonu Unforgettable: Concrete Memorability Upgrades

With Zonu locked in and zero defensive energy wasted on neighbours, every brand touchpoint can pull in one unmistakable direction—**one visual world (*Night lake*), one physical thread (the crimson bookmark + brass mark), one sensory seal (the brass bell), and one verifiable obsession (measured milliseconds):**

1. **One seamless arrival from browser to Dock to open window.**  
   `zo.nu` opens on *Night lake*; the Dock icon *is* *Night lake* with the crimson bookmark; and `starter()` defaults to scene `3` (*Night lake*). The moment a user opens `Zonu.app` for the first time, it feels like the website came alive on their Mac.
2. **One physical motif doing three jobs across the whole brand.**  
   The **crimson swallowtail bookmark** isn’t decoration—it is Zonu’s signature object everywhere:
   - **In the Dock:** hanging centered over *Night lake*, holding a bold brass checkmark.
   - **Inside your list:** hanging from the top of every starred to-do (`art/brand.blood`).
   - **On the speed chart:** planted right on the 1-second *Night lake* horizon at the median launch millisecond (`proof.png` concept).
3. **Turn `zo.nu` itself into a signature typographic wink.**  
   Keep `Zonu` clean and unadorned in prose and macOS chrome; let lowercase **`zo.nu`**—with the dot glowing **brass `#ffcf55`** on *Night lake* or **crimson `#db4c3f`** on light paper—act as the graphic signature on the footer, About sheet, share card, and README. The dot splits `zo · nu` right on the syllable beat, turning Leonard’s real domain into a tiny piece of Swiss typographic wit.
4. **Make speed *felt* and *seen*, never bragged about.**  
   Pairing the **Night lake horizon dot-plot** (showing every warm launch, slow ones included) with the **`0.1×` slow-motion frame-by-frame launch replay** on `/speed/` turns engineering rigor into something genuinely charming and shareable. Add one proud, plain line about Zonu’s procedural craft: *“The icon, all six wallpapers, and the brass bell are generated straight from Blood code—zero bundled photos or sound files.”*
5. **Keep the delight above the fold and the Lucerne honesty everywhere.**  
   Keep the working miniature Mac checklist + 6-scene wallpaper picker right in the hero (with *“Done sounds good.”* beside the checkboxes!), pair it with *“Jot it down. Carry on.”* on the Quick Add vignette below, and keep starter lists feeling like a real Saturday (*Bread, Coffee beans, Apples; Paddington 2, Good Bye, Lenin!; Call Grandma tomorrow*).

---

## 6. Revised Final Recommendation

*No forced agreement: where our Round 1 choice still holds up better, we keep it and explain why; where Astra beat us, we adopt its stronger idea cleanly.*

### Positioning & Brand Essence
- **Positioning (Synthesised):**  
  > **For Mac users who want a to-do list that respects their attention, Zonu is a tiny, free, open-source app written in Blood that opens and responds in milliseconds—so you can capture a thought, keep your place, and carry on, backed by published measurements of every launch.**
- **Brand essence:** *In no time—keep your place.* (Measured speed in service of calm focus.)
- **Pronunciation:** English **`/ˈzoʊ.nuː/`** (*ZOH-noo*); German **`/ˈtsoː.nu/`** (*TSOH-nu*) or **`/ˈzoː.nu/`** (*SOH-nu*)—both effortless and welcome. Spoken aloud for spelling: *“Zonu, Z-O dot N-U.”*
- **Naming rules:** **`Zonu`** in prose, menus, and Dock; **`zo.nu`** lowercase as web address and graphic domain signature. Never `Zonu.`, `ZoNu`, or `ZO.NU`.

### Headlines, Taglines, Descriptions & Origin Story
- **Hero headline (Keep ours — hold ground over Astra):**  
  - **EN:** **Open in *no time.***  
  - **DE:** **Im *Nu* offen.**  
  - *Why we hold ground:* Puts **measured speed** (Leonard’s hallmark) immediately above the fold, unlocks the *im Nu* resonance inside `zo.nu` naturally, sets up the horizon speed ruler directly underneath, and sells the whole Mac to-do app rather than hinging the headline on `⌃⌥W` or sounding like a scratchpad.
- **Tagline (Keep ours):**  
  - **EN:** **Your to-dos, in no time.**  
  - **DE:** **Deine To-dos, im Nu.**
- **Strapline (Keep ours — speed stays in):**  
  - **EN:** **A tiny, fast to-do list for the Mac.**  
  - **DE:** **Eine kleine, schnelle To-do-Liste für den Mac.**
- **Section headlines (Adopt Astra’s two best copy moments where they shine):**
  - **Quick Add section:** **Jot it down. Carry on.** *(DE: **Kurz notiert. Weiter geht’s.**)* — paired with Astra’s mid-sentence bread story (*“You’re halfway through a sentence when you remember the bread…”*).
  - **Interactive checklist:** Keep the live miniature Mac window + 6-scene picker right in the hero, with **“Done sounds good.”** as a warm callback beside the interactive checkboxes.
- **Speed section (Adopt Astra’s horizon dot-plot + PR #8’s supporting callouts):**  
  - **Night lake horizon 1-second dot-plot ruler** — one dot per warm launch, unclipped slow runs, **notched crimson bookmark at the median** (`[median] ms`), plus three concise callouts (`input.letter`, `input.search` on 5,000 to-dos, `launch.ready` on 5,000 to-dos) and a link to `/speed/` (`1×` / `0.1×` frame replay, phase waterfall, distributions, raw CSV/JSON). Omit the measured block whenever verified matching `docs/speed.json` data is absent.
- **Short description (GitHub & Meta):**
  - **GitHub description:** `A tiny, fast, open-source Mac to-do list written in Blood. Local-only, Quick Add from any app, measured in milliseconds · zo.nu`
  - **HTML `<title>`:** `Zonu — A tiny, fast to-do list for the Mac`
  - **Meta description:** `A tiny, fast, open-source to-do list for Apple silicon Macs, written in Blood. Keep your lists on your Mac, add to-dos from any app, and see every launch we measured.`
- **Origin story (Adopt Astra’s first-person Lucerne rhythm, sharpened with Leonard’s own words):**  
  > I called it Ding because that’s what I wanted to hear when I ticked something off. As it grew into a tiny, fast Mac app in Blood, I realised I already had the right address sitting unused on Vercel: **zo.nu**. Take the dot out and you have the name—short, snappy, and here in Lucerne, *im Nu* means “in no time”. Since this is free, open-source software made for the love of doing it, I wasn’t going to buy another domain when the right one was already there. It gave me something to aim for, and a reason to publish how long Zonu actually takes to open. I kept the bell.

### Visual Identity: Icon, Wordmark, Bell & Nightly
- **Icon direction (Hybrid synthesis — Astra’s atmospheric world + our centered optical discipline):**
  - **Full *Night lake* inside the squircle (from Astra):** Retire Ding’s walnut frame and ruled cream notepad; fill the macOS squircle with deep *Night lake* indigo sky, quiet mountain ridges, calm reflected water, and a subtle rim highlight so dark-mode edges stay crisp. Set `starter()`’s default wallpaper to scene **`3` (*Night lake*)**.
  - **Centered crimson bookmark + contained brass checkmark (from ours):** Hang the stitched **crimson swallowtail bookmark** dead centre over *Night lake*, with a bold sculpted **brass/warm-ivory checkmark** cleanly inside the ribbon (with a fine inlaid brass resonance arc / chime gleam at 128–512 px only). Keeping the checkmark inside the fabric fixes Astra’s awkward overhang and preserves the calm symmetry of the in-app starred ribbon.
  - **Razor-sharp 16 px & 32 px cuts (fixing Astra’s small-size failure):**
    - **`16 px` (`.Tiny`):** Flat deep Night Lake indigo tile, centered `8 px`-wide crimson swallowtail ribbon, heavy bright brass checkmark—**no moon dot, no water dashes, no crossing edges**.
    - **`32–64 px` (`.Small`):** Clean Night lake gradient, centered ribbon, bold checkmark—stitches and water dashes omitted.
- **Nightly name & icon:**
  - **Name (Full agreement):** **`Zonu Nightly`** (`Zonu Nightly.app`, `nu.zo.app.nightly`, `~/Library/Application Support/Zonu Nightly/zonu.json`, `⌃⌥⇧W`, `/Zonu-Nightly.dmg`).
  - **Nightly icon (Hybrid):** **Cobalt-blue ribbon** (`#4ba0f7` → `#1952ad`, keeping ours over Astra’s alien neon violet) combined with **Astra’s single pointed ribbon tail** (instead of Stable’s swallowtail notch) and a pale **silver crescent** at ≥64 px (omitted at 16 px so it never collides with the tick). Colour *and* silhouette separate Stable from Nightly cleanly without any text badge.
- **Wordmark (Keep ours — hold ground over Astra’s `Zonu.`):**
  - Set **`Zonu`** in real **Figtree ExtraBold (`830`, `-0.038em`)**, sentence case, zero descenders, no trailing period and no chipped `Z` notch. It stays legible at every scale and composes cleanly into **`Zonu Nightly`**.
  - Reserve the coloured dot for the **`zo.nu`** domain signature (brass dot on dark *Night lake*, crimson dot on light paper)—putting the dot in the middle where it belongs.
  - Use native **SF Pro** inside macOS chrome, and a single-ink swallowtail ribbon with knocked-out checkmark as the monochrome template mark.
- **Bell (Full agreement):**
  - **Keep the synthesized E6 brass completion bell (`art/chime.blood`) and all 10 procedural sounds.** No launch jingle, no autoplay, no sound on the speed replay; keep the website sound toggle and let a deliberate tick earn the ring.

---

## 7. Clean-Start Technical Plan & macOS Permission Prompts

*Clean fresh start: **no data migration, no legacy fallbacks, no compatibility shims**.*

### Fresh Identities

| Item | Stable | Nightly |
| --- | --- | --- |
| **App bundle & executable** | `Zonu.app` / `zonu` | `Zonu Nightly.app` / `zonu-nightly` |
| **Bundle identifier** | `nu.zo.app` | `nu.zo.app.nightly` |
| **Data folder & file** | `~/Library/Application Support/Zonu/zonu.json` | `~/Library/Application Support/Zonu Nightly/zonu.json` |
| **Damaged backup** | `zonu-damaged-<minute>.json` | `zonu-damaged-<minute>.json` |
| **Custom `Info.plist` keys** | `ZonuChannel`, `ZonuVersion`, `ZonuCommit` | `ZonuChannel`, `ZonuVersion`, `ZonuCommit` |
| **Environment variables** | `ZONU_HOME`, `ZONU_VERSION`, `ZONU_COMMIT`, `ZONU_BUILD`, `ZONU_OUT`, `ZONU_RELEASES`, `ZONU_RELEASES_FILE`, `ZONU_MOVES`, `ZONU_SITE`, `ZONU_SPEED*` | Same `ZONU_*` prefix; **no `DING_HOME` fallback** |
| **Quick Add hotkey** | `⌃⌥W` | `⌃⌥⇧W` |
| **Latest / versioned DMGs** | `/Zonu.dmg`, `/downloads/Zonu-X.Y.Z.dmg` | `/Zonu-Nightly.dmg`, `/downloads/Zonu-Nightly-X.Y.Z-nightly.YYYYMMDD-SHA.dmg` |
| **LaunchAgent & release cache** | — | `nu.zo.nightly` (`~/.zonu-releases/`) |
| **Default starter wallpaper** | Scene `3` (*Night lake*) | Scene `3` (*Night lake*) |

- **Zero migration or legacy shims:** Do not import `~/Library/Application Support/Ding/ding.json`, do not read `DING_HOME`, do not keep `local.ding.app`, and drop the obsolete `done.wav` / `reminder.wav` cleanup. Keep `Zonu Nightly`’s `barred()` guard protecting `~/Library/Application Support/Zonu` (canonical path, symlinks, case variants, and inode `FileId`).
- **One clean coordinated rename branch (after `#6 → #9 → #7` and `#8`’s code/no-data path land):** Rename `package.blood` (`zonu` / `zonu.main`), all Blood namespaces, C FFI symbols (`ding_*` → `zonu_*`), ObjC classes (`Ding*` → `Zonu*`), Carbon HotKeyID (`'Zonu'`), `site/ding.js` → `site/zonu.js`, `site/img/ding.m4a` → `site/img/done.m4a`, and regenerate all screenshots (`docs/zonu*.png`, `site/img/detail*.webp`, `site/img/week*.webp`, `site/img/preview.jpg`) together.
- **Leftover Ding artifacts & web history:** Leave any existing `Ding.app` and `~/Library/Application Support/Ding/` on Leonard’s Mac untouched (optional manual cleanup only). On the web, redirect `ding-gules.vercel.app/` and `www.zo.nu/` to `https://zo.nu/`, keep historical `Ding 0.1.0` notes in a frozen archival section outside `#7`’s active Zonu manifest, **never** silently serve `Zonu.dmg` at `/Ding.dmg`, mint fresh `tag:zo.nu,...` Atom feed IDs before first publication, and resolve `art/alpenglow.webp` provenance in git history before going public.

### macOS Permission & Security Prompts Triggered by Zonu (Verified in Code)

Baseline from `mac/bundle.sh` and `mac/Info.plist`: Zonu is **ad-hoc signed** (`codesign --force --sign -`), **unnotarised**, **unsandboxed**, with **no Hardened Runtime** and **no `NS*UsageDescription` plist keys**. *(Substitute `Zonu Nightly` for the nightly channel.)*

| # | Prompt / Gate | Exact Trigger Moment | Code Basis | Practical Notes & Caveats |
| --- | --- | --- | --- | --- |
| **1** | **Gatekeeper Quarantine Block** (`“Zonu” Not Opened` — *Apple could not verify…* → **System Settings → Privacy & Security → Open Anyway** + password/Touch ID) | **First launch only** of a downloaded `.dmg`/`.app` carrying `com.apple.quarantine`. Does **not** fire on local `./mac/bundle.sh` builds. | `mac/bundle.sh` (`codesign --force --sign -`); `README.md`; `site/index.html` | Applies separately to `Zonu` and `Zonu Nightly` until Developer ID signed & notarised. |
| **2** | **Notifications Authorisation** (`“Zonu” Notifications` — Allow / Don’t Allow alerts, sounds, badges) | **Not on launch, not when setting a reminder, not when toggling Settings.** Fires **only when the very first reminder actually comes due** (polled every 10 s by `.Tick`) while running from a `.app` bundle with `book.prefs.notify == true` (default). | `core/model.blood` (`notify: bool = true`), `main.blood` (`.Tick` → `ui.desktop.notify`), `core/app.blood` (`take_reminders`), Blood `pkg/ui/desktop/mac/desktop_mac.m` (`requestAuthorizationWithOptions:`) | If denied, macOS does not re-prompt; in-window reminders keep working. Dock badge (`NSDockTile.badgeLabel`) does **not** trigger this prompt. |
| **3** | **TCC Files & Folders** (`“Zonu” would like to access files in your Desktop / Documents / Downloads / Removable Volume / Network Volume / iCloud Drive folder`) | **Not on launch** (`~/Library/Application Support/Zonu` is not TCC-protected). Fires **only when Zonu stats or reads an attached file inside a TCC-protected folder without an active Powerbox grant**:<br>1. **Dragging a file from Finder** onto Zonu (`drops.blood` → `realpath` + `stat`, plus `previews.blood` image read).<br>2. **After relaunch**, selecting a to-do with a previously attached file in a protected folder (`core/app.blood` `look_at_files` + `previews.blood`), because Zonu stores raw POSIX paths rather than security-scoped bookmarks.<br>3. Clicking **Open** or **Show in Finder** on a remembered protected file (`finder.blood` runs `stat` / `fileExistsAtPath:` first). | `store.blood`, `mac/drop.m`, `drops.blood`, `core/files.blood`, `finder.blood`, `previews.blood`, `mac/thumb.m`, Blood `desktop_mac.m` | Choosing a file via **Add a file** (`NSOpenPanel`) grants transient Powerbox access for that session without TCC—until relaunch. **Critical ad-hoc signing caveat:** because `--sign -` changes the binary’s CDHash on every build, TCC Files & Folders grants can **re-prompt after updating to a newer DMG** until Developer ID signing is added. |

**Verified non-prompts (will NOT fire in the shipped app):**
- **Quick Add (`⌃⌥W` / `⌃⌥⇧W`):** Uses Carbon HIToolbox `RegisterEventHotKey` (`mac/bar.m`, Blood `shell_mac.m`) — **no Accessibility or Input Monitoring prompt**.
- **Mail the list (`⌘E`):** Opens a `mailto:` URL via `/usr/bin/open` (`handout.blood`, `core/share.blood`) — **no Automation prompt**.
- **Show in Finder / Open link / Open file:** Uses `NSWorkspace` / `/usr/bin/open` — **no Automation prompt** (only the preceding `stat` on protected attachment folders can trigger #3 above).
- **Print (`⌘P`):** Standard `NSPrintOperation` (`mac/print.m`); Zonu opens zero network sockets — **no Local Network prompt**.
- **Sound / Clipboard / Appearance / Dock reopen:** Output-only `AVAudioPlayer` (`mac/sound.m`), user-initiated `NSPasteboard` reads/writes, KVO appearance checks (`mac/appearance.m`) — **no Microphone, Camera, Contacts, Calendar, Reminders, or Full Disk Access prompts**.

**Developer-only tools (outside the shipped app):**
- **PR #8 benchmark harness (`mac/speed_open.m`):** Triggers **Screen & System Audio Recording** (`ScreenCaptureKit`) attributed to the developer’s Terminal app—never compiled into `Zonu.app`.
- **PR #9 nightly LaunchAgent (`nu.zo.nightly.plist`):** Triggers macOS’s **“Background Items Added”** notification only if a maintainer manually installs it in `~/Library/LaunchAgents`.
