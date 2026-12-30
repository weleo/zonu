# Ding becomes Zonu: the plan

For whoever does the rename ("Stage B"): one branch, one pull request, after the open pull requests have merged. You need nothing else than this
file, [copy.md](copy.md) for the texts and [README.md](README.md) for the icon. Nothing here publishes anything; what does is in part 6 and waits for Leonard.

**Where it stands.** Done on 30 December 2026, before #9 and #7 had merged, so part 1 went another way: both were merged into the branch first, and
`bring.sh` brings in what changes in them later. All steps are in except 8, which needs #10 and #8, and the parts of 12 that only a person at the Mac can do.
What was decided differently: #9's rules for the licences were there already (step 5), `docs/benchmarks.md` stays until #8 replaces it (step 9), and
`art/pictures.sh` now holds the recipe for every picture (step 10).

**How sure is this?** Everything was read in the code on 30 December 2026. Line numbers belong to these states and will shift:

| Short | Branch | State read |
| --- | --- | --- |
| main | `origin/main` | `f435426` |
| #9 | `t3/ding-stable-and-nightly-versions` | `cb442e2`, on GitHub since. `b29e786`, which some numbers below call "as pushed", is the older and quite different state |
| #7 | `t3/ding-release-page-and-changelog` | `8e87e27`, and `44322db` where it is already merged with #9 as pushed (local branch `t3/ding-release-page-on-pr9`). Line numbers are from the second |
| #10 | `t3/ding-speed-tools` | `cc0b0f7`, new: the measuring half of #8 |
| #8 | `t3/ding-speed-benchmarks-on-the-website` | `62a4d59`, contains #10 |

All four moved while this was written, so expect them to have moved again.

**Not run**, because other work was timing things on this Mac: `blood check`, `lint`, `test`, `build`, the app. The one exception came afterwards: on a throwaway clone of `main` with `art/zonu` (`7a023dc`), the block of step 2 was run and `blood check`, `blood lint` and
`blood test` passed under the new names. What else was tried is marked *tried*.
What nobody has seen yet is marked **unverified**.

## 1. Before you start

1. #9, #7, #10 and #8 are merged, in this order, and `main` passes `blood check`, `blood lint`, `blood test`, `./mac/bundle_test.sh` and `./releases/release_test.sh`.
   #7 also needs the merge with #9 (both change `README.md` and `site/stamp.sh`; #7 and #8 also `site/index.html`, `site/sitemap.xml`, `site/style.css`).
2. **Nobody has published from the new tools yet.** `curl -s -o /dev/null -w '%{http_code}\n' https://ding-gules.vercel.app/releases.json` says 404, as on 30 December. If
   it says 200, the feed and its ids are out under Ding. Nothing breaks, but tell Leonard, and leave the old address as it is.
3. The branch starts from the newest `main`. Take the inventory again and compare it with [inventory.tsv](inventory.tsv):

       ./docs/zonu/inventory.sh origin/main > "$TMPDIR/now.tsv"

   Read the last column of the `other` rows once. They have to be ordinary words (landing, padding, Paddington). A name that stands there is a mistake in the script.
4. Look at each of these again, because the merges decide them:

| Check | Expected | If not |
| --- | --- | --- |
| `grep -n 'LICENSE' mac/bundle.sh releases/release.sh` | one line in each | step 5 |
| `grep -n 'exe_sha256\|EXE=' site/stamp.sh` | the old rule from #8 | step 8 is partly done |
| `git ls-files docs/speed.json docs/speed` | only if a real run of Ding was recorded | step 1, history |
| `grep -n '^## ' README.md` | one section about speed | step 9 |
| `git ls-files '*speed*' '*bench*'` | `docs/benchmarks.md` beside `docs/speed.md` | step 9 |
| `git grep -nE '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[a-z]{2,}'` | only made-up addresses in tests, `git@github.com`, `icon_…@2x.png`, action versions, GitHub's bot in `releases/nightly/github.yml` | take it out |

**Other open branches** (pull request #2, the iPhone app, and unmerged worktrees): run the block of step 2 on them first and commit, then merge `main`. Then both sides
changed the same lines the same way. #2 also has `phone/Ding.xcodeproj`, which has to be moved by hand.

How many names there are: 4,330 on `main`, 4,534 with #9 as pushed (4,990 as it lies here), 4,768 with #7, 4,710 with #8, in 130 to 170 files. The last column of the TSV lists them, file by file.

## 2. Old and new

| What | Ding | Zonu | Where, and what to know |
| --- | --- | --- | --- |
| Name | Ding, Ding Nightly | Zonu, Zonu Nightly | `core/build.blood` `Channel.name()` in #9; menus, dialogs, texts |
| Address | `ding-gules.vercel.app` | `zo.nu` | `core/settings.blood:4`, #7 `tools/links.blood:5`, #9 `releases/release.sh:18`, `releases/fetch.sh:9`, `site/deploy.sh:19`, canonical, Open Graph, JSON-LD, robots, sitemap, docs |
| Repository | `weleo/ding` | `weleo/zonu` | links in docs, issue forms, `SECURITY.md`, and #7 `tools/links.blood:36`, which looks for the name |
| Package, entry | `ding`, `ding.main` | `zonu`, `zonu.main` | `package.blood`. `package.lock` doesn't have the name, leave it |
| Namespaces | `ding`, `ding.*` | `zonu`, `zonu.*` | every `.blood` file, and commands like `blood run ding.release.main` in scripts and docs |
| C functions | `ding_*` | `zonu_*` | definitions in `mac/*.m`, strings in `host.blood`, `drops.blood`, `handout.blood`, `previews.blood`, **and the list of allowed symbols in `package.blood:7`** with wildcards such as `ding_menu*` |
| Objective-C classes | `DingAppearance`, `DingMenu`, `DingPop`, `DingPage`, `DingZone` | `Zonu…` | `mac/appearance.m:14`, `menu.m:18,95`, `print.m:6`, `drop.m:14` |
| Hot key signature | `'Ding'` | `'Zonu'` | `mac/bar.m`. Has to be exactly four letters, and is |
| Queue, signposts | `ding.sound`, `local.ding.speed` | `zonu.sound`, `nu.zo.speed` | `mac/sound.m:12`, #8 `mac/speed_watch.m:450` |
| Bundle ids | `local.ding.app`, `.nightly` | `nu.zo.app`, `nu.zo.app.nightly` | #9 `mac/bundle.sh:14-15`, `release.sh:218`, `mac/Info.plist:6` |
| Info.plist keys | `DingChannel`, `DingVersion`, `DingCommit` | `ZonuChannel`, … | written in #9 `mac/bundle.sh:69-71`, read in `release.sh:224-226` |
| Programs, apps | `ding`, `ding-nightly`, `Ding.app` | `zonu`, `zonu-nightly`, `Zonu.app` | #9 `mac/bundle.sh`, #8 `tools/speed.sh:66`, `tools/speed.blood:203`, `mac/speed_open.m:402` |
| Images | `Ding.dmg`, `Ding-Nightly.dmg`, `downloads/Ding-X.dmg` | `Zonu…` | #9 scripts, `tools/releases.blood` (checks the end of each url), #7 `tools/final.blood:32`, `site/vercel.json`, `.gitignore` |
| To-dos | `~/Library/Application Support/Ding/ding.json` | `…/Zonu/zonu.json` | `store.blood`, `core/app.blood:163`. #9 also bars the nightly from the stable folder, in `store.blood`, `nightly.blood`, and `release.sh:193` |
| Nightly's to-dos, its mark | `Ding Nightly`, `.ding-nightly` | `Zonu Nightly`, `.zonu-nightly` | #9 `nightly.blood:12` |
| Damaged file | `ding-damaged-N.json` | `zonu-damaged-N.json` | `store.blood:144` |
| Variables of the app | `DING_HOME`, `DING_NIGHTLY_HOME` | `ZONU_HOME`, `ZONU_NIGHTLY_HOME` | `store.blood`, tests, `.github/workflows/check.yml:35` |
| Variables of the tools | `DING_VERSION`, `_COMMIT`, `_BUILD`, `_OUT`, `_RELEASES`, `_RELEASES_FILE`, `_LOCK`, `_SITE`, `_WAITS`, `_LAUNCH`, `_SPEED`, `_SPEED_ID`, `_SPEED_LOG`, `_SPEED_SEED`, `_SPEED_TRIAL` | `ZONU_…` | #9 and #8. No old name is read any more |
| Release store | `~/.ding-releases` | `~/.zonu-releases` | #9 `releases/shared.sh`. Starts empty, on purpose: what the old one remembers in `online/` is Ding's website |
| LaunchAgent, not switched on | `local.ding.nightly` | `nu.zo.nightly` | #9 `releases/nightly/`, the file and what is in it |
| Vercel project | `ding` | `zonu` | `site/deploy.sh`, and the ignored folder `site/.vercel` of the checkout that publishes: see part 6 |
| Feed ids | `tag:leowe.com,2026-12-30:ding/X` | `tag:zo.nu,DAY:zonu/X` | #7 `FEED` in `tools/links.blood:7`. By hand; DAY is the planned day of the first publication. Its comment says that the id stays when the address changes. That holds from the first publication on, and this feed was never online |
| Website files | `ding.js`, `img/ding.m4a` | `zonu.js`, `img/done.m4a` | the recording is the sound of ticking off, so it isn't named after the app. Key `ding` in `site/ding.js:8,49,55,66` becomes `done` |
| Pictures in docs | `docs/ding.png`, `docs/ding-dark.png` | `docs/zonu.png`, `docs/zonu-dark.png` | moved in step 2, drawn again in step 10 |
| Menu under the app's icon | `Popup.Ding` | `Popup.AppMenu` | `core/app.blood:27`, `core/pop.blood:33,70`, `view/window.blood:90,102`, two tests. It names a menu and not the app |
| Error lines | `ding: …` | `zonu: …` | `main.blood`, `finder.blood`, `pen.blood`. #9 `release.sh:243` looks for `^ding` in what the app says |
| Steps in the speed notes | `ding` | `zonu` | #8 `mac/speed_watch.m:472` writes it, `site/speed/speed.js` reads it |

Nothing in `ding.json` itself has the name in a key, and the website keeps nothing in the browser. Bell, sounds, the six scenes and their numbers stay.
All of this is a clean start: no import, no old variable, no old file name.

## 3. The steps

One commit each. **After every step:** `blood check`, `blood lint` with 0 findings, `blood test`, `./mac/bundle_test.sh`, `./releases/release_test.sh`. Below stands only what comes on top.
Never start the app without `ZONU_HOME` (before step 2: `DING_HOME`) set to a scratch folder.

### Step 1. Put Ding 0.1.0 into the history *(thought)*

Do this first, still under the old names, so that the block in step 2 can't touch it.

- `docs/history/ding-0.1.0.md`: the section `[0.1.0]` of `CHANGELOG.md`, word for word, and what was published: `Ding.dmg`, 2,603,111 bytes, SHA-256
  `bab7ac9cbc9bf573f9575923f011cda91bccca861609fd809cea6372f008ddf1`, commit `3741536cdda8fc264a4305ef9a01651cf6ed047e`, no tag, build 1, online 2026-12-30T17:22:04Z.
  If #8 brought a real run of Ding, its `docs/speed.json` and `docs/speed/` go to `docs/history/speed/`, unchanged. Zonu's list of runs starts empty.
- `CHANGELOG.md`: take the section out. The pointer to it comes in step 2, because the block there would rename it. It can't stay a section: as soon as 0.2.0 is listed, `tools/agree.blood:65` calls an older version without a download a mistake,
  and the first Zonu couldn't be published.
- `releases/releases.json` becomes `{"schema": 1, "lastBuild": 0, "latest": {"stable": null, "nightly": null}, "releases": []}`. Two spaces and line breaks as today:
  the test "the real list and the schema's sample have no problems…" compares it with what the tool would write. This has to happen **before the first publication**: after it,
  `tools/releases_moves.blood` lets no stable version ever leave the list. A rollback can only choose from the list, so it can't reach Ding.
- Take out what was only there for 0.1.0: the exception in `tools/releases.blood:253` and its test, the sentence in `releases/schema.json:41`, the last point in `releases/README.md`, the second address in
  `releases/fetch.sh:22-23`.
- `releases/release_test.sh:105` builds its world from the real list and picks 0.1.0 out of it. Give it an entry of its own instead.
- Two tests read the real list and fail when it is empty: `tools/agree_tests.blood` ("the list of releases and the changelog agree") and `tools/pages_tests.blood` ("no page leads to the private repository",
  which stops at `releases[0]`). Both skip that part while `releases` is empty. The tools themselves stay strict: `ding.pages.main` says "there is no stable version to download".
- `site/stamp.sh:17` ends without a word when there is no stable version (*tried*). Add to that line: `|| { echo "There is no stable version in releases/releases.json." >&2; exit 1; }`
- New number **0.2.0** (a proposal; 0.1.0 is taken by Ding): `package.blood:3`, `core/build.blood:9`, `site/index.html:244`, `.github/ISSUE_TEMPLATE/bug.yml:30`.

**Check:** `blood run ding.release.main -- check` is happy with the empty list. `./site/stamp.sh` ends with the new sentence and code 1. `git grep -n '0\.1\.0' -- ':!docs/history'` shows only tests, examples and what step 9 rewrites.

### Step 2. The name *(mechanical, then some small edits)*

With a clean tree:

    ./docs/zonu/rename.sh

It is the only thing in the commit "Rename Ding to Zonu by script". What comes later under the old names, such as a fix in an open pull request, goes
through the same script and arrives as an ordinary merge: `./docs/zonu/bring.sh REF...` says how.

*Tried* on throwaway copies of `main` and of every state in the table on top, and of #9 as pushed: no name is left, every other word is as it was, as many lines went as came, the C names in `.blood` and `.m` are
the same, `bash -n` is happy with every script, and in #9 the renamed `./mac/bundle_test.sh` passes. Ding and Zonu are equally long, so nothing moves or wraps differently.

**It leaves alone:** `docs/zonu`, `docs/history`, `releases/old-address`, `LICENSE`, `package.lock`, all pictures and sounds, and words such as landing, Paddington and encoding. A plain `sed s/ding/zonu/` would break those.

In the same commit, by hand:

1. `.Zonu` of `Popup` to `.AppMenu`, only where it is the popup: `git grep -n '\.Zonu\b' -- '*.blood'`. `Home.Zonu` in `store.blood` is something else.
2. `zonus()` in `mac/speed_open.m` (it was `dings()`, which counts running copies) to `running()`.
3. `FEED` in `tools/links.blood`.
4. Read `git grep -n "Zonu's\|a Zonu\|Zonus"` once for odd sentences.
5. In `CHANGELOG.md`, above the first `##`, where the tools don't read: "Zonu was called Ding until 0.1.0. What that version had is in
   [docs/history/ding-0.1.0.md](docs/history/ding-0.1.0.md)."
6. In the checkout that publishes: nothing yet. `site/.vercel` is ignored by Git and still leads to the old project, see part 6.

**Why each trap matters:**

| Trap | What would happen |
| --- | --- |
| `package.blood` allows C functions by name | a function left out only fails when the app is linked, so look at the build and not only at `blood check` |
| `mac/bundle.sh` writes three lines of `core/build.blood` with `sed` | loud: it counts them. `CHANNEL: ding.Channel` has the namespace in it |
| `release.sh:243` looks for `^ding` in the log | **silent**: the app says `zonu: …`, nobody finds it, and a broken app passes |
| #8 `mac/speed_watch.m:223` finds the window by its title | silent: it waits, then says that there was no window |
| #8 `mac/speed_open.m:47,70` looks for running copies by bundle id and program name | silent: it would measure beside a running Zonu |
| `tools/final_tests.blood:5` has the SHA-256 of the word "ding" | loud. The block swaps in the one of "zonu". `dong` stays |
| `art/icon_tests.blood` has checksums of the drawn icons | data. They only change with the icon, in step 4 |
| `?v=` in `site/index.html` for the icons is set by hand | zo.nu has no visitors with an old copy yet. Raise it in step 4 anyway |
| `tools/shot.blood` names pictures and `tools/sample` has made-up versions | renamed along on both sides. `sample.invalid` and `site.test` stay |
| `tools/links.blood` allows only our own address and refuses `weleo/ding` | both names change together. The ban on GitHub links stays until the repository is public |

**Check:**

```bash
diff <(grep -ho '"zonu_[a-z_]*"' *.blood | tr -d '"' | sort -u) \
     <(grep -hoE '^(void|uint32_t|int32_t|uint64_t) zonu_[a-z_]*\(' mac/*.m | sed -E 's/.* (zonu_[a-z_]*)\(/\1/' | sort -u) && echo same
./docs/zonu/inventory.sh --left      # after the commit: "Only the names that are allowed are left."
./mac/bundle.sh && ./mac/bundle.sh nightly
plutil -p build/Zonu.app/Contents/Info.plist | grep -i -E 'nu.zo|zonu'
```

The apps are `build/Zonu.app` and `build/Zonu Nightly.app`. `nm -u build/Zonu.app/Contents/MacOS/zonu | grep -i ding` finds nothing of ours.

### Step 3. Clean start and Night lake *(thought, small)*

- `main.blood:81`: the lines that remove `done.wav` and `reminder.wav` go. They clean up after old Dings.
- `starter()` in `store.blood` gets `b.prefs.scene = 3`. Leave the default in `core/model.blood:94` at 0: a file without the field is an old one, and `Book.new()` serves tests, pictures and a file that can't be opened.
- The five first to-dos come from copy.md, "The first to-dos". The due date moves to the third (`b.todos[2].due`), and the keys come from `Channel.call_keys`, so `starter` needs the channel. It is called in
  `store.blood`, `nightly.blood:102` and `main.blood:92`.
- `tools/speed.blood:33` starts from `Book.new()`, so it would measure Fernsehturm while `docs/speed.md` says that the settings are as they come. Give it scene 3 **before the first real run**. A run with another scene can't be compared with it.

**Check:** in `store_tests.blood`, "a new folder gets the starter book" also has `assert book.prefs.scene == 3`; the test with an old file still finds scene 2. With an empty `ZONU_HOME` the app opens on the lake; with a file that says
`"scene":0` it opens on Fernsehturm.

### Step 4. The icon *(thought)*

As [README.md](README.md) says under "Putting it in place". `cut(px)`, `draw(cut, channel)` and the cuts Full, Small, Tiny, Touch and Mask keep their names, so `tools/artwork.blood` doesn't change.
The test "Ding's own icon is still the one that was published" and its five checksums go. So do tests that look for the old colours (red ribbon, night sky).
Then `blood run --release zonu.artwork.main -- DIR` draws the icons for the website, and `?v=` in `site/index.html:29,240` goes up.

**Check:** look at 16, 32, 128 and 512 px, light and dark, stable and nightly. In the built app: `iconutil -c iconset build/Zonu.app/Contents/Resources/Zonu.icns -o "$TMPDIR/z.iconset"` has ten files.

### Step 5. Licences in the app *(check, and only write if missing)*

**The answer:** yes, #9 does it since `9c0a603`, and `cb442e2` on GitHub has it. `main`, #7 and #8 don't, and neither does the published Ding 0.1.0.
`mac/bundle.sh:57` copies both files before `codesign` in line 73, so they are covered by the signature, and `release.sh:227` compares them with those of the commit.

If they are missing after all: in `mac/bundle.sh`, after the program is copied and before `codesign`:

    cp LICENSE THIRD_PARTY_NOTICES.md "$app/Contents/Resources/"

and in `release.sh`, beside the other looks into the app:

    for part in LICENSE THIRD_PARTY_NOTICES.md; do cmp -s "$part" "$app/Contents/Resources/$part" || fail "$part isn't in the app."; done

**Check:** both files are in both built apps, and `codesign --verify --strict` is happy.

### Step 6. Ready for Apple's signature, switched off *(thought)*

Three variables, all empty by default. With none of them set, the commands are exactly those of today.

| Variable | Read by | Means |
| --- | --- | --- |
| `ZONU_SIGN` | `mac/bundle.sh` | the identity, such as `Developer ID Application: NAME (TEAM)`. Default `-`, for this Mac only |
| `ZONU_RUNTIME` | `mac/bundle.sh` | `1` turns on the hardened runtime without a certificate, to try it. With `ZONU_SIGN` it is always on |
| `ZONU_NOTARY` | `releases/release.sh` | name of a keychain profile made with `xcrun notarytool store-credentials`. No password is ever in a file or variable |

In `mac/bundle.sh`, for lines 72 and 73:

```bash
identity=${ZONU_SIGN:--}
hard=${ZONU_RUNTIME:-}; [ "$identity" = - ] || hard=1
seal=(--force --sign "$identity")
[ -z "$hard" ] || seal+=(--options runtime)
[ "$identity" = - ] || seal+=(--timestamp)
codesign "${seal[@]}" "$app"
```

and after `hdiutil create`: `[ "$identity" = - ] || codesign --force --timestamp --sign "$identity" "$work/$image"`

In `releases/release.sh`, a function, called in `build()` **between** `mv … "$build.part/$file"` (line 174) and the `jq` that takes size and checksum (lines 175 to 179). Stapling changes the file, so nothing may be counted before it:

```bash
notarise() { # IMAGE
  local id
  xcrun notarytool submit "$1" --keychain-profile "$ZONU_NOTARY" --wait --output-format json > "$trash/notary.json" || true
  # The answer counts, not the exit code.
  if [ "$(jq -r '.status // empty' "$trash/notary.json")" != Accepted ]; then
    cat "$trash/notary.json" >&2
    id=$(jq -r '.id // empty' "$trash/notary.json")
    [ -z "$id" ] || xcrun notarytool log "$id" --keychain-profile "$ZONU_NOTARY" >&2 || true
    fail "Apple didn't accept it. Nothing was built."
  fi
  xcrun stapler staple "$1"
  xcrun stapler validate "$1"
}
if [ -n "${ZONU_NOTARY:-}" ] && [ -z "$dry" ]; then notarise "$build.part/$file"; touch "$build.part/notarised"; fi    # this line in build()
```

Right after the arguments are read: `ZONU_NOTARY` without `ZONU_SIGN` is an error. A dry run sends nothing to Apple.

`look()` (it runs for `build`, `verify` and `publish`) also checks:

- `ZONU_NOTARY` is set and there is no `$build/notarised` → stop. Otherwise `choose()` takes an older unsigned build of the same tag and publishes that.
- With `$build/notarised`: `xcrun stapler validate FILE`; `spctl --assess --type open --context context:primary-signature -v FILE` accepts; `spctl --assess --type execute -vv APP` says `source=Notarized Developer ID`;
  `codesign -dvv APP` shows `flags=…(runtime)`, a `TeamIdentifier` and a `Timestamp`; `codesign -d --entitlements - APP` has no `get-task-allow`.

**Only the image is sent and stapled.** Apple's ticket covers the app in it. An app copied out of it has no ticket of its own and asks Apple on its first start, so one without internet may be stopped: **unverified**. If that matters,
the app has to be sent and stapled before the image is made, which means two waits.

**Entitlements: none**, as far as can be read: the app loads only Apple's frameworks, brings no library of its own and makes no code while it runs. **Unverified:** a start under the hardened runtime, and print dialogs with add-ons of printer makers.

**Check, without a certificate:**

- `./mac/bundle.sh && codesign -dv build/Zonu.app 2>&1 | grep flags` → `0x2(adhoc)`; with `ZONU_RUNTIME=1` → `0x10002(adhoc,runtime)`, and that app starts, rings, prints, opens a file and takes Quick Add in a scratch folder.
- `releases/release_test.sh` gets a stand-in `xcrun` that notes its arguments, answers Accepted or Invalid, and adds a line to the file on `staple`. Trials: the recorded checksum is that of the stapled file; Invalid leaves no build; a build from before the
  switch isn't taken; without the variables `xcrun` is never called. The function above was *tried* like this on its own.

### Step 7. A first publication on an empty address *(thought)*

With #9 as it is, **nothing at all can be published on zo.nu**. Two places in `site/deploy.sh` expect a website that is there already:

- Line 47 wants the name of the deployment that is online. A new project has none.
- Lines 79 to 94: without a list online it looks for the old `Ding.dmg`. There is none, so `new_stable` stays empty, and it stops with "Run ./site/deploy.sh once first". That one can't work either, because there is no version for the page yet.

Change it so:

```bash
# line 47
before=none
[ -n "$dry" ] || before=$(name_of "${site#*://}") || before=none

# the else branch, lines 79 to 88
else
  # Nothing is online yet. The first thing to go there is one stable version, with the pages of main.
  keeper check >&2 || stop "Something is wrong with $list on main."
  for file in Zonu.dmg Zonu-Nightly.dmg; do
    online "$file" "$work/live/$file"
    [ ! -f "$work/live/$file" ] || stop "$site/$file is online, but no list of releases. Look at that first."
  done
  jq -e '(.releases | length) == 1 and .latest.stable == .releases[0].version and .latest.nightly == null
    and .releases[0].channel == "stable" and (.releases[0].yanked | not)' "$work/releases.json" > /dev/null ||
    stop "Nothing is online yet. The first publication is a stable version: ./releases/release.sh publish stable vX.Y.Z"
  new_stable=1
fi

# line 146: the same rule, so that two "none" are equal
[ "$(name_of "${site#*://}" || echo none)" = "$before" ] || fail "Somebody else published meanwhile. …"
```

If a list is online but `before` is `none`, stop as today: then Vercel didn't answer.

In the same step, a guard against the worst mistake here. The checkout in `~/Developer/ding` has a `site/.vercel` that leads to the **old** project; publishing from there would put Zonu on Ding's address:

```bash
[ ! -f site/.vercel/project.json ] || [ "$(jq -r .projectName site/.vercel/project.json)" = zonu ] ||
  stop "site/.vercel leads to another project. Link it anew: cd site && vercel link --project zonu"
```

**Check:** new trials in `release_test.sh`, in a world with an empty web: a stable version goes out; a nightly first is refused; `deploy.sh` alone is refused; a wrong `projectName` is refused. All old trials still pass.
The real program, 69.10.0, was tried with it against a stand-in for Vercel's servers: "not found" is exit code 1, nothing on the output and `Error: … (404)` as the error. **Unverified:** what `vercel promote` does in a project without any deployment. That shows on the day; a failure there leaves an empty site and no harm.

### Step 8. Speed: only for the program people get *(thought)*

Today it can never fit. `tools/speed.sh:54-69` builds its own copy without version and commit, but both are compiled into the released one. And #8's `stamp.sh:31` reads `build/Ding.app`, which publishing no longer makes.

1. **Measure the released image.** `./tools/speed.sh --release v0.2.0` takes `entry.json` and the image from `${ZONU_RELEASES:-~/.zonu-releases}/builds/0.2.0/`, checks its SHA-256, and unpacks that instead of building. The run records the image's `dmg_sha256`, the `exe_sha256` of the
   program in it and the commit from `entry.json`.
2. **One rule for showing it,** in `site/stamp.sh`. The run isn't a trial, and its `now` build has the SHA-256 of the released image and a commit that the released one starts with. The same image means the same program, so nothing has to be opened again. What comes after that run is left out,
   because the page shows the last one:

```bash
IFS=$'\t' read -r version bytes sum commit < <(jq -r '.latest.stable as $v | .releases[] | select(.version == $v) | [.version, .sizeBytes, .sha256, .commit] | @tsv' releases/releases.json) || …
rm -f "$out/speed.json"
if [ -f docs/speed.json ]; then
  jq --arg sum "$sum" --arg commit "$commit" '
    ([.runs | to_entries[] | select(.value.placeholder == false and any(.value.builds[];
      .name == "now" and .dmg_sha256 == $sum and (.commit | length) >= 7 and (.commit as $c | $commit | startswith($c)))) | .key] | last) as $i
    | if $i == null then empty else .runs |= .[:$i + 1] end' docs/speed.json > "$out/speed.json"
  [ -s "$out/speed.json" ] || rm "$out/speed.json"
fi
```

   Then `if [ -f "$out/speed.json" ]` fills the page from **that** file. Otherwise `/speed/` is removed, and so are all comments that begin with `<!-- speed` in `index.html` and `sitemap.xml`: `perl -0pi -e 's/[ \t]*<!-- speed\b.*?-->\n//gs'`.
   The sentence "The download is another build than the one measured" goes, with `{build}`, `EXE` and the warning. The link "Speed" in the navigation and the line under the button go into such comments, too (copy.md, "Speed").
3. **Order in the merged `stamp.sh`:** downloads → version and checksum → speed → `zonu.pages.main` (it looks whether `/speed/` is there) → addresses with `?v=` (also `speed/speed.css` and `speed/speed.js`) → `zonu.final.main`.
4. **The listener needs a copy.** #8 loads its listener with `DYLD_INSERT_LIBRARIES` (`mac/speed_open.m:405`), and the hardened runtime ignores that. Once Zonu is signed by Apple, launches with the listener use a copy signed again with
   `codesign --force --sign -`; those that time the opening from outside keep the untouched app. Don't add an entitlement to the released app for this.
5. `--before` can't reach back across the rename: old commits build Ding. The first run of Zonu has no comparison.

**Check:** put runs into a scratch copy: right image and commit → shown, and a newer run for another build is cut off; trial, other image, other commit, no run → no speed link, section, page, `speed.json` or sitemap entry; broken JSON → `stamp.sh` stops. The rule was *tried* with these cases.

### Step 9. Documents *(thought)*

- `README.md`: opening and speed section from copy.md. **The section "How fast it is" goes, with its placeholder; copy.md's "Speed" takes its place.** It is the only one. #8 has no second one any more.
- `docs/benchmarks.md` goes; `docs/speed.md` says it better. Its links lead there.
- `CODE_OF_CONDUCT.md:41`: for "at **[contact to be named before launch]**" write "by opening an [issue](https://github.com/weleo/zonu/issues) if it can be public, or privately to GitHub through
  [Report abuse](https://docs.github.com/en/communities/maintaining-your-safety-on-github/reporting-abuse-or-spam)". The comment in line 1 and the row in `THIRD_PARTY_NOTICES.md:20` already say that only the contact differs. The text under it promises the reporter privacy, which an open issue can't give, so the second half matters.
- `SECURITY.md` already leads to GitHub's private report. Only the name and the way to it change.
- `docs/parity.md`: put this above everything and drop the first paragraph, which describes the old icon:

  > This is a design record. It says which parts of Wunderlist 3's design, as it was in March 2015, Zonu follows, where it differs on purpose, and what is still missing. The sizes, colours and times in it are our own measurements, taken from pictures and videos
  > that anybody can see. Zonu has none of Wunderlist's code, pictures, sounds, texts, name or logo: every wallpaper, symbol and sound was made for Zonu. Zonu isn't affiliated with Microsoft or Wunderlist, whose names belong to their owners.

  Read the rest once against it, above all "taken from pictures". **Unverified:** where each measurement came from can't be seen in the repository.
- `docs/releasing.md`, `releases/README.md` (its part on notarisation now names the three variables), `docs/building.md`, `docs/open-source-checklist.md` (rows 7, 8, 11, 12 to 14, 16, 17).
- `CHANGELOG.md`: a section `[0.2.0]` for the first Zonu, with what it has. Without it `release.sh` refuses. What stands under `[Unreleased]` compares with Ding and goes.

**Check:** `git grep -n 'contact to be named\|SPEED:\|benchmarks.md'` finds nothing. `grep -c '^## .*\(Speed\|fast\)' README.md` says 1. Every relative link in the changed files leads to a file.

### Step 10. Words and pictures *(thought)*

- Website and app texts from copy.md. The new line on the About page needs a look at the window's height. For "Done sounds good." the font Caveat has to be cut anew first.
- These pictures have the old name or icon **drawn into them**, which no search finds: `docs/zonu.png`, `docs/zonu-dark.png`, `site/img/detail*.webp`, `site/img/week*.webp`, `site/img/preview.jpg`, all `site/img/icon*` and `favicon.ico`.
  `blood run --release zonu.shot.main -- DIR` and `zonu.artwork.main` draw them; `art/preview.sh` makes the link preview. The WebP files are 2360×1520, and 800, 1200 and 1600 wide. **How they were made isn't written down**, and `cwebp` isn't on this Mac: write the command into `site/README` or the script when you have one.
- Look at `/`, `/releases/` and `/changelog/` with `tools/sample`, the way `README.md` describes it.

**Check:** open every picture once. At 375 and 1200 px, light and dark, nothing runs over the edge. The page has no GitHub link, no "open source" and no number for speed.

### Step 11. The old address *(small)*

`releases/old-address/vercel.json`, not used by anything yet:

```json
{
  "$schema": "https://openapi.vercel.sh/vercel.json",
  "redirects": [{ "source": "/((?!Ding\\.dmg$).*)", "destination": "https://zo.nu/$1", "permanent": true }]
}
```

`Ding.dmg` stays there with its own bytes and is never replaced by Zonu's. A short `README.md` beside it says how it goes online (part 6). **Unverified:** the pattern on Vercel; look at a preview first.

### Step 12. The last look

1. `./docs/zonu/inventory.sh --left` → "Only the names that are allowed are left."
2. `./mac/bundle.sh && ./mac/bundle.sh nightly`, then both apps from `build/`, each with `ZONU_HOME` and `ZONU_NIGHTLY_HOME` in a scratch folder: menu, title bar, Dock, About, Quick Add with ⌃⌥W and ⌃⌥⇧W, tick with bell, a reminder, print, a dropped file.
   An installed Ding that runs also answers to ⌃⌥W. Don't quit it; ask Leonard, or test Quick Add in the nightly.
3. A rehearsal of the first release that GitHub never sees:

```bash
T=$(mktemp -d); git clone -q --bare . "$T/origin.git"; git -C "$T/origin.git" update-ref refs/heads/main "$(git rev-parse HEAD)"
git clone -q -b main "$T/origin.git" "$T/repo"; cd "$T/repo"
git tag -a v0.2.0 -m "Zonu 0.2.0"; git push -q origin v0.2.0
ZONU_RELEASES="$T/store" ./releases/release.sh publish stable v0.2.0 --dry-run
```

   It builds, tests, starts the app and puts the website together in `build/site`. The only thing it may still complain about is the missing link to Vercel. (**Unverified** as a whole; the pieces are #9's.)
4. Fill in the table in part 5.
5. Delete `docs/zonu/` and `art/zonu/` or keep them, as Leonard likes. If they go, `inventory.sh` goes too.

## 4. What stays Ding

- **History:** commits, tags, branches, pull requests. Nothing is rewritten.
- **Ding 0.1.0:** its notes, checksum and any speed run, in `docs/history/`. A number measured with Ding is never shown as Zonu's.
- **The origin story** on the website, word for word from copy.md.
- **The old address:** `releases/old-address/`, where `Ding.dmg` is a file name, and what tries it: `site/live.sh`, `site/rehearse.sh`, `tools/old_address_tests.blood`.
- **The old Vercel project** is called `ding`. The guard against publishing there is explained in `releases/README.md` and tried in `releases/release_test.sh`.
- **Licences:** `LICENSE` names no app. In `THIRD_PARTY_NOTICES.md` "Ding" is only the app's name and changes; the licence texts don't have it.

`inventory.sh --left` compares with this list. A number is the most names that file may have, `*` is any number, and `/` at the end means everything below. If a text needs one more, change the number here and say why in the commit.

```
<!-- allowed -->
* docs/zonu/
* docs/history/
* releases/old-address/
3 CHANGELOG.md
1 site/index.html
2 README.md
2 docs/open-source-checklist.md
2 docs/releasing.md
1 releases/README.md
12 releases/release_test.sh
* site/live.sh
* site/rehearse.sh
* tools/old_address_tests.blood
<!-- end of allowed -->
```

## 5. What macOS asks

To fill in for Zonu and Zonu Nightly, from the downloaded image where it says so. Only accept prompts that name Zonu and are expected here. If one needs a password or Touch ID, or can't be clicked, skip it, note it, go on. Nothing is changed in the
privacy database, no security setting is touched, no quarantine flag is taken off.

| Prompt | Trigger | Expected words (macOS 27.3, English) | Stable | Nightly |
| --- | --- | --- | --- | --- |
| Gatekeeper, first start | open an app that came through a browser | “Zonu” Not Opened. Apple could not verify “Zonu” is free of malware that may harm your Mac or compromise your privacy. **Done** · Move to Trash | | |
| Gatekeeper, allow | System Settings → Privacy & Security → Open Anyway | asks once more, then for a password or Touch ID: for Leonard | | |
| Notifications | the **first reminder that is due**, not the first start | “Zonu” Notifications. Notifications may include alerts, sounds, and icon badges. Allow · Don’t Allow | | |
| Files | add, show or open a file in Documents, Desktop, Downloads, on a USB or network drive | “Zonu” would like to access files in your Documents folder. (or the other place). A file picked in the open panel or dropped may not ask: **unverified** | | |

Should **not** ask, note it if it does:

| Action | Why not |
| --- | --- |
| Quick Add from another app | registered as a hot key with Carbon (`mac/bar.m`), needs neither Accessibility nor Input Monitoring |
| Links, mail, "Show in Finder" | handed to macOS, Zonu doesn't control another app |
| Printing, sound, pasting, the number in the Dock | no permission exists for them, or it was the user's own action |
| Network | Zonu has no network client |

For developers only: the speed test asks for Screen Recording **for the terminal** (#10 uses ScreenCaptureKit), and "Background Items Added" would come with the nightly LaunchAgent, which stays off.

With the present signature, macOS may see every new build as another app and ask for files and notifications again (**unverified** for notifications). An Apple certificate ends that, after asking once more at the change.

## 6. What waits for Leonard

None of this is part of the pull request. In this order; each needs Leonard's own yes.

| | Step | Before it | How | Undo |
| --- | --- | --- | --- | --- |
| 1 | Merge the rename | all of part 3, no other pull request half merged | GitHub | revert the merge |
| 2 | Rename the repository to `weleo/zonu` | 1, because docs and links then fit | GitHub → Settings → General. Then `git remote set-url origin …` in each checkout | rename back. GitHub forwards the old name until somebody uses it again |
| 3 | A **new** Vercel project `zonu` with zo.nu and www.zo.nu | 1 | `vercel project add zonu --scope weleo`, `vercel domains add zo.nu zonu --scope weleo`, `vercel domains add www.zo.nu zonu --redirect zo.nu --redirect-status-code 308 --scope weleo`, then `vercel link --project zonu --scope weleo` in `site/` of the checkout that publishes. `site/deploy.sh` checks the team, the project and both domains by itself, and says what is missing. Keep the project `ding`: its address, its image and its rollback stay | take the domain off the project |
| 4 | Tag `v0.2.0`, build and verify | 1 to 3, the notes are dated | `git tag -a`, `git push origin v0.2.0`, `./releases/release.sh build stable v0.2.0`, `verify` | delete the tag, as long as nothing is published |
| 5 | Measure that image | 4, a Mac nobody uses for one to two hours, Ding and Zonu quit | `./tools/speed.sh --release v0.2.0`, then a pull request with `docs/speed.json` and `docs/speed/` | leave it out. The website then says nothing about speed, and that is fine |
| 6 | First publication | 3, 4, and 5 if wanted | `publish stable v0.2.0 --dry-run`, look at `build/site`, then without `--dry-run`. **It pushes a commit with the record to `main`** | before a second version there is no older one, and `rollback` refuses. Then: `vercel remove` for the deployment, or a fixed 0.2.1. The record in the list stays for good |
| 7 | Forward the old address | 6, and zo.nu works | from a folder with `releases/old-address/vercel.json` and the original `Ding.dmg` (check its SHA-256): `vercel link --project ding`, first a preview, then `--prod`. Permanent (308), page by page, or search engines go on showing the old site beside the new one. So before zo.nu is announced, but only once it is right | `vercel rollback` in the project `ding`. A 308 stays in browsers |
| 8 | Make the repository public | rows 3, 4, 6b, 9, 18, 19 of `docs/open-source-checklist.md` | GitHub → Settings → Danger Zone | private again, but copies stay out |
| 9 | Private vulnerability reporting | right after 8, before anybody is told | GitHub → Settings → Advanced Security → Enable. Until then the link in `SECURITY.md` leads nowhere | switch it off |
| 10 | After 8: allow links to `github.com/weleo/zonu` on the website | 8 | `tools/links.blood` `names_repository` and its tests; then source, licence and "open source" from copy.md | revert |
| 11 | Apple certificate | Leonard's membership is renewed | certificate "Developer ID Application", `xcrun notarytool store-credentials zonu`, then `ZONU_SIGN` and `ZONU_NOTARY` for the next version. Its texts about the first start change: website steps 2 and 3, README, `SECURITY.md`, `releases/README.md` | unset the variables. What is out stays signed |

**Never:** publish or tag anything as Ding from the new tools; copy `Zonu.dmg` to `/Ding.dmg`; put 0.1.0 back into the list; switch on the nightly LaunchAgent or `releases/nightly/github.yml`.

**On Leonard's Mac, if they like** (only listed, nothing was opened or changed): `/Applications/Ding.app` · `~/Library/Application Support/Ding`, which has the real to-dos, and Zonu doesn't take them over · `~/.ding-releases`, whose `dmg/Ding-0.1.0.dmg` is worth keeping for step 7 ·
`~/Library/Preferences/ding.phone.catalyst.plist` and `~/Library/Saved Application State/ding.phone.catalyst~iosmac.savedState` from the iPhone trial.

## 7. Problems found, worst first

| | Problem | Do |
| --- | --- | --- |
| 1 | **#9 can't make the first publication on an empty address.** It wants a deployment, a list or a `commit.txt` that is there already (`site/deploy.sh:47,79-94`) | step 7 |
| 2 | **A checkout linked to the old Vercel project would put Zonu on Ding's address.** `~/Developer/ding/site/.vercel` is such a link, and no script looks at it | the guard in step 7, new link in part 6 |
| 3 | **Taking 0.1.0 out of the list breaks tests and tools**, and leaving it in the changelog stops the first release (`tools/agree.blood:65`). This is where a decision meets the code: the entry can't stay a section of `CHANGELOG.md` *and* be missing in the list | step 1: it moves to `docs/history/`, with a pointer. It has to happen before the first publication, because no stable version can leave the list after it |
| 4 | **#8 can never measure the program that people get.** It builds its own without version and commit, so the "hidden unless it fits" rule would hide the speed section for ever | step 8 |
| 5 | **The hardened runtime shuts out #8's listener** | step 8, point 4 |
| 6 | **An unsigned build could go out after signing was switched on**, because #9 takes a finished build of the same tag again | the mark `notarised` in step 6 |
| 7 | Two silent failures: `release.sh:243` looks for `^ding`; `stamp.sh:17` ends without a word on an empty list | steps 2 and 1 |
| 8 | Night lake is the default, but the speed test uses scene 0 and says that settings are as they come | step 3, before the first real run |
| 9 | The licences, the copy to build in and the new way to publish came into #9 late, with `cb442e2` | reviews of `b29e786` are out of date; read the merged state |
| 10 | #10 is new. #8 builds on it, so the order is #9, #7, #10, #8. All but #10 collide in `README.md` or `site/stamp.sh` | the order in step 8, point 3 is the merged `stamp.sh` |
| 11 | Pull request #8 still plans a real run with `--before 3741536`. If that run happens before the rename, it is Ding's | `docs/history/speed/` |
| 12 | Links to `weleo/zonu` lead nowhere between merge and repository rename | part 6, steps 1 and 2 on the same day |
| 13 | #7 forbids every GitHub link on the website, and copy.md wants one later | part 6, step 10 |
| 14 | The recipe for the WebP pictures is missing | step 10 |

No contact address was found, neither in the files of `main` and the pull requests nor in texts inside pictures and sounds that a search can read. Every commit on `main`, #9, #7 and #8 has a GitHub no-reply address. What is *drawn* in pictures was not searched for addresses.
