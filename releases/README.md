# Releases

There are two versions of Zonu to download.

|               | Zonu (stable)                           | Zonu Nightly                                      |
| ------------- | --------------------------------------- | ------------------------------------------------- |
| Built from    | an annotated tag `vX.Y.Z`               | the newest commit on `main`                       |
| Goes online   | when somebody decides so                | by hand, after changes on `main` |
| Version       | `0.2.0`                                 | `0.2.0-nightly.20261230+abc1234`, before `0.2.0`  |
| Identifier    | `nu.zo.app`                             | `nu.zo.app.nightly`                               |
| To-dos        | `~/Library/Application Support/Zonu`    | `~/Library/Application Support/Zonu Nightly`      |
| Quick Add     | ⌃⌥W                                     | ⌃⌥⇧W                                              |
| Always newest | `/Zonu.dmg`                             | `/Zonu-Nightly.dmg`                               |
| This version  | `/downloads/Zonu-0.2.0.dmg`             | `/downloads/Zonu-Nightly-0.2.0-nightly.20261230-abc1234.dmg` |

Both can be installed side by side. A nightly never takes the folder of the stable Zonu, wherever that is: `ZONU_HOME`
moves only the stable one's, and `ZONU_NIGHTLY_HOME` only the nightly's.

## Commands

    ./releases/release.sh publish nightly             # build, check, record, put online
    ./releases/release.sh publish stable v0.2.0
    ./releases/release.sh rollback stable v0.2.0      # withdraw this one for the one before it
    ./releases/release.sh rollback nightly 0.2.0-nightly.20261230+abc1234
    ./releases/release.sh refresh stable             # renew the signed feed after switch-on
    ./releases/release.sh refresh nightly

`publish` does what `build` and `verify` do, if that hasn't happened yet. Both also work alone. Publishing works only from
a clean and up-to-date copy of GitHub's `main`.

**build** copies the one commit into an empty folder, so nothing lying around gets in, runs `blood check`, `blood lint`
and `blood test` there, and then `mac/bundle.sh`. A build that is here already is used again only if tag, version, commit,
number, checksum and what is written into the signed app all fit, and if its number is still free. **verify** checks the
image, the signature, identifier, versions, channel and commit, and that `LICENSE` and `THIRD_PARTY_NOTICES.md` are in
the app's `Contents/Resources` exactly as that commit has them. Then it starts the app from the image for a few seconds. For
that the system closes the folder with the real to-dos to it, and the app gets a scratch folder. A window shows up
meanwhile.

For a recorded version, `verify` looks in `~/.zonu-releases/dmg`, then on the website and finally on GitHub if configured.

**publish** and **rollback** then go in this order:

1. A rehearsal. The whole website is put together, and `moves` says whether the one online may become it.
2. For a new version, save and verify the GitHub copies if enabled below. Then push one commit with the list and
   any changed update feed to GitHub’s `main`. If somebody pushed meanwhile, GitHub refuses the commit.
3. The website is uploaded without anybody seeing it. Vercel lists what arrived, and that is compared.
4. If nobody else published meanwhile, it goes online. Then the record and every download are fetched from there and compared.

So the website only serves recorded releases. **If anything fails or is cut off, run the same command again:** it finishes
what is recorded and not online yet, before it says that there is nothing to do.

**--dry-run** rehearses through step 1, including build and start, in a temporary copy of `~/.zonu-releases`.
`build --dry-run` only says what would be built.

A stable publish runs `./mac/bundle_test.sh` and `./releases/release_test.sh` on the Mac before building or resuming
a recorded release. Either failure stops publication. Nightlies and dry runs skip these suites.

The trials use stand-ins for GitHub, Vercel and the app. The keeper, Apple Archive and CryptoKit verifier are real.
The test signer uses disposable keys in a private scratch directory outside the test repositories. Run both suites
after changing these scripts.

### A stable version

1. In a pull request: the new number in `package.blood` and `core/build.blood`, and the notes in `CHANGELOG.md`.
2. On the merged `main`: `git tag -a v0.2.0 -m "Zonu 0.2.0"` and `git push origin v0.2.0`.
3. `./releases/release.sh publish stable v0.2.0`

After that, nightlies are `0.3.0-nightly…` by themselves: always the next minor version, unless `package.blood` already
names a higher one.

### When something is wrong with a version

`rollback` marks it as yanked and points the download at the version before. It takes no build, because the old one is
still there. Run twice, it still withdraws only the one it names. The withdrawn file stays at its own address, and `main`
needs a fix, or the next nightly has the same problem. The first signed Nightly can be withdrawn without a predecessor. Its alias goes away
and its feed offers nothing. Stable always needs a download. The manual 0.2.0 can be that fallback.

Once a channel has a signed release, withdrawing a version needs `ZONU_SIGN` and someone at the release Mac
to approve the new feed. During a primary key rotation, have the recovery volume ready too. If the live feed's
signature is damaged, deployment warns and checks the last cached deployment and the feed on GitHub's `main`.
A valid newer live feed still stops deployment. Investigate the damage and check the repaired bytes after deployment.

**Withdrawing when the live release list needs repair.** Normally, use plain `rollback`. If the list
cannot be reconciled with the record, first check the last successful deployment in Vercel and the
release history on GitHub. Confirm there is no later release or withdrawal. On the release Mac, fetch
`origin/main` and inspect its full commit ID and release list. If that list and its feeds are exactly
the last good deployment, use that 40-digit commit ID in place of `COMMIT` below.

    ./releases/release.sh rollback stable vX.Y.Z --repair-list=COMMIT --dry-run
    ./releases/release.sh rollback stable vX.Y.Z --repair-list=COMMIT

This option is only for a withdrawal. It compares the cached list and feeds with the confirmed
commit and reproduces the requested withdrawal from that list. It takes the page commit from
`~/.zonu-releases/online/commit.txt` alongside the cached list. This must be one full commit ID on
`origin/main`. Normal feed, archive and deployment checks still apply. If recording succeeded but deployment
stopped, repeat the command with the same ID while the withdrawal is still the tip of `main`. Stop if the cache
or history differs.
Verify the served list and both channels against the new record afterwards.

**If both live files are damaged**, a second way out is to restore the last good deployment at Vercel
and then run plain `rollback`. First rule out a later release, feed or withdrawal. Check the deployment’s
`releases.json` and both channels’ feeds against the latest record on `origin/main`, and its `commit.txt`
against the last verified page commit. Stop if they differ or if the deployment is unavailable.
Never restore an older feed over a newer one.

1. Bring that exact deployment back. Nothing is rebuilt. Vercel's team `weleo` is on the Pro plan (checked on
   2026-12-30 with `vercel teams ls`), where [Instant Rollback](https://vercel.com/docs/instant-rollback) reaches every
   deployment that was on zo.nu before and still exists, not only the previous one. In the dashboard that is "Choose
   another deployment". Or take its address from `vercel ls zonu --environment production --scope weleo`, look at it once
   more, and use it for `DEPLOYMENT`:

       vercel inspect DEPLOYMENT --scope weleo
       vercel rollback DEPLOYMENT --scope weleo
       vercel rollback status zonu --scope weleo

   Three cases are different:

   - **It never was on zo.nu**, because a publish stopped between upload and promotion. Vercel calls it "Staged", and
     Instant Rollback can't reach it. After the same checks: `vercel promote DEPLOYMENT --scope weleo`. Promote only that
     exact production deployment. Promoting a preview would build something new. A deployment that was promoted before
     [can't be promoted again](https://vercel.com/docs/deployments/promoting-a-deployment#production-deployment-state),
     says Vercel, only rolled back to.
   - **It was deleted.** Vercel keeps production deployments of `zonu` for 30 days, and on Pro the latest 20 finished ones
     beyond that. A deleted one can be [restored](https://vercel.com/docs/deployment-retention#restoring-a-deleted-deployment)
     for a while in the project's Settings → Security → Recently Deleted Deployments. Then roll back to it.
   - **The team is on the Hobby plan by then.** Instant Rollback reaches only the deployment right before the current one
     there. For an older one that was online before, the way is an upgrade to Pro.

   Check that zo.nu serves those good files again. Until the next promotion, Vercel no longer gives new production
   deployments the domains by itself. Step 2 promotes one, which ends that.
2. Run `./releases/release.sh rollback stable vX.Y.Z` (or `rollback nightly VERSION`) without
   `--repair-list`. Verify the withdrawal, feeds and downloads against the new record.

The `repair_pages` trial uses a local Git remote and stand-ins for Vercel and the website. With both
files damaged, plain rollback stopped. After switching back to the last good deployment, the same command
withdrew the manual stable version, kept its pages and served the preceding download. The trial did not use
Vercel’s dashboard or a real signing operation.

Always ship the fix with a higher version and build. Withdrawal cannot undo an installation. An update that is
waiting can still be installed for up to 26 hours after the last confirmation. A replay of a still-valid signed
feed can reach a Mac that has yet to see its replacement.

If the Mac is lost between steps 2 and 3, enable GitHub recovery on its replacement as described below and
repeat the publish from an up-to-date checkout. For files without a GitHub copy, restore the exact image and
any signed update archive from backup. For a manual release that never went online, take it out again
and commit that change with `blood run zonu.release.main -- drop VERSION`. If the version
was online after all, `deploy.sh` notices and stops.

## The website and the downloads

`./site/deploy.sh` makes the website what GitHub's `main` says, pages and downloads. It never builds an app. It stops if a
disk image isn't byte for byte the recorded one, or if a download that is online would change, vanish or go back.

A nightly, rollback or refresh changes the record, downloads and update feeds. The pages stay those of the commit online
(`/commit.txt`), so unfinished work on the website doesn't slip out with a nightly. A stable version brings the pages of
`main` along.

After it, `./site/live.sh` looks at zo.nu as browsers and search engines get it, and only reads. [docs/seo.md](../docs/seo.md) has
the steps for the day zo.nu goes online.

**The first time**, when nothing is at the address yet, exactly one thing can go there: one stable version, with the pages
of `main`. A nightly, or `deploy.sh` alone with nothing recorded, is refused. "Nothing is there" counts only if Vercel says
that there is no deployment *and* the address answers "not found", at its front door as well as where a release would be.
If either doesn't answer, nothing is recorded or uploaded. If they contradict each other, `deploy.sh` says so and stops.

**It publishes to the project `zonu` of the Vercel team `weleo` and to no other.** Before anything is recorded or uploaded,
`deploy.sh` reads `site/.vercel/project.json` and `VERCEL_PROJECT_ID`, and asks Vercel what that project is called, whose
it is, and whether zo.nu and www.zo.nu belong to it and are verified. www.zo.nu may lead on to zo.nu, but not the other way
round. It only asks and changes nothing; if something is missing, it says which command adds it. A checkout from before the
new name leads to the old project, `ding`. Link it anew: `cd site && vercel link --project zonu --scope weleo`. Whoever uses
`VERCEL_PROJECT_ID` has to set `VERCEL_ORG_ID` too. A rehearsal and a dry run ask Vercel as well, so they need the sign-in.

Publish from **one account on one Mac**. Every checkout, including the nightly runner and website alone, locks
`~/.zonu-releases/lock` before reading production, even with another `ZONU_RELEASES` cache. Nested commands
inherit the same open file through live verification. Another publisher stops immediately, as does one that
cannot get the lock. The system releases it when the last holder exits. Leave the file in place.
Before using a second Mac, replace this local lock with one both machines can take. The check at Vercel
just before promotion cannot keep two machines apart.

The website keeps every stable version and the latest seven nightlies under `/downloads/`, plus any older
nightlies needed for a fallback. A copy stays in `~/.zonu-releases/dmg`. If it is missing, `fetch.sh` tries the
website and then the configured GitHub release. It checks size and SHA-256 before caching either download.
The update archives share that space. The site budget is 95 MB and `deploy.sh` stops before that. Then the oldest ones can move to Vercel Blob (1 GB free), with their `url` changed.
The scripts would have to learn that first: today a `url` is always under `/downloads/` and never changes.

### Copies on GitHub

**Off until set up.** Once, publish a pre-release in `weleo/zonu` with the tag `zonu-files` on
`main`. Label it as file storage and point people to zo.nu for downloads. It must allow adding assets.
On the release Mac, check that `gh` is signed into GitHub with write access to this repository.
Enable it for the publishing account, including on a replacement Mac, with

    mkdir -p ~/.zonu-releases
    touch ~/.zonu-releases/github

The marker applies across checkouts and build caches. Keep it in place. The scripts never create a release or
tag. Each new publish saves the DMG and, when present, the update archive as `SHA256.dmg` and `SHA256.aar`
using each file’s own lowercase checksum. They are **public** as soon as uploaded, even if recording or
deployment later fails. Only the same files intended for the website go there. Dry runs never upload.

The release command downloads each asset and checks its size and checksum before pushing the record. It stops
on failure. Retry the same command to reuse verified assets. It never replaces or deletes a complete one. Earlier releases
are not copied retroactively.

An upload that breaks off can leave an empty or partial asset that keeps the name. The next try removes it, but only
under that exact name, only if the account signed into `gh` uploaded it, and only if it is shorter than our file and
either empty or byte for byte the beginning of it. One that GitHub calls `starter`,
[an upload that never finished](https://docs.github.com/en/rest/releases/assets#upload-a-release-asset), must also be
unchanged for ten minutes. Right before removing it, the command reads it again and stops if anything changed.
Anything else stays: the command says what it found and stops. Then wait or look at the asset by hand, as it says.

Plan another storage release before reaching
[GitHub’s 1,000 assets per release](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases#storage-and-bandwidth-quotas).

## releases.json

Every version that can be downloaded, newest first. The release page and the changelog are made from it.
`schema.json` describes each field and ends with sample data. Only `tools/release.blood`, called by `release.sh`,
writes it. `blood run zonu.release.main` lists its commands. `check` says what is wrong with the list, and `moves OLD NEW`
whether the website may go from one list to another: no version may change or get lost on the way, except old nightlies.

- `lastBuild` is the highest build number ever recorded. It never falls, not even when that release is gone, so no number
  is used twice. Builds are whole numbers from 1 through 2147483647.
- `update` exists only for a signed update. It records the archive URL, `sizeBytes`, SHA-256, `buildTime` in Unix
  seconds, `unpacked` in bytes and `entries`. These values are immutable. Existing records stay as they are.
- `retired` preserves withdrawn Nightly build numbers after their downloads age out. A feed carries both these and
  the withdrawn builds still listed for its channel.
- `latest` says what `/Zonu.dmg` and `/Zonu-Nightly.dmg` serve. It never names a yanked version, and is `null` for a
  channel without one.
- A withdrawn version keeps its place and its number, and can't come back.
- `version` is the key. Newest first means by SemVer: `0.2.0-nightly.20270103+abc1234` stands above `0.1.0` and below
  `0.2.0`. What follows `+` doesn't count. Each new version is above all others of its channel. So after nightlies of
  0.2.0 the next one is of 0.2.0 too, even if a patch 0.1.2 is prepared or comes out in between.
- The newest nightlies are kept, and beyond them always the two highest that aren't withdrawn, to have one to go back to.
- `notes` always has all six lists. Stable versions need at least one line, nightlies don't. They come from
  `CHANGELOG.md`: its section for the version, or "Unreleased" for a nightly.
- `url` never serves anything else.
- `benchmarks` is `/speed/` or a place on that page, like `/speed/#0.2.0`, or `null`.
- `build` is `CFBundleVersion`. It rises with every release, whichever channel. `CFBundleShortVersionString` is only
  the three numbers, as Apple wants it; the full version is in `ZonuVersion`, and in Settings → About.
- The site also serves the file itself, as `/releases.json`.

## A nightly every night

Prepared in `nightly/`, and not switched on. `nightly/README.md` compares the two ways.

## Signing and notarisation

Prepared, and not switched on. Without the variables below everything is as it always was, and Apple is never asked: the app
is signed for the Mac it was built on, and whoever downloads it has to allow it in System Settings on the first start.
Apple's notarisation gets rid of that detour.

It needs a membership in the Apple Developer Program, $99 a year, its certificate "Developer ID Application" in the
keychain, and once `xcrun notarytool store-credentials zonu`, which puts the sign-in there too, under the name `zonu`.
Then these switch it on, for each `build`, `verify` and `publish`:

    export ZONU_SIGN="Developer ID Application: NAME (TEAM)"
    export ZONU_NOTARY=zonu
    ./releases/release.sh publish stable vX.Y.Z

| Variable       | Read by                                | Means                                                                 |
| -------------- | -------------------------------------- | --------------------------------------------------------------------- |
| `ZONU_SIGN`    | `mac/bundle.sh`, `releases/release.sh` | whose signature. The hardened runtime and Apple's time come with it   |
| `ZONU_NOTARY`  | `mac/bundle.sh`, `releases/release.sh`                  | the name in the keychain. No password is ever in a file or a variable |
| `ZONU_RUNTIME` | `mac/bundle.sh`                        | `1` tries the hardened runtime without a certificate                  |

- `ZONU_NOTARY` needs `ZONU_SIGN`. From 0.3.0 on, setting `ZONU_SIGN` selects the updater. Use the full identity
  ending in the ten-character team ID. A release with updates needs both variables. Without a certificate a new
  channel can still ship manual downloads. An established signed channel cannot silently revert to manual builds.
- The bundler signs the library and app, gets Apple's ticket for the app and staples it before creating the image.
  The release command then notarises and staples the image. Checksums always cover the final bytes.
- The build cache records the signing choice and whether the image was notarised. Verification checks signatures,
  tickets, Gatekeeper, hardened runtime, timestamps, team and entitlements again, including the extracted app and
  its build-specific library. The app and library must have no entitlements.
- A dry run removes `ZONU_NOTARY` from the bundle subprocess and skips new submissions. A signed build still needs
  its Developer ID for code signing. The feed rehearsal uses fresh in-memory keys. It never opens a release feed key.

## Signed updates

**Prepared, off.** There are no release keys here yet. Before enabling either channel, Leonard should follow
[the key ceremony](../docs/update-keys.md), test backup and recovery, then review the two public lines in each
`releases/updates/CHANNEL.keys`. The first update-capable version must be installed from the DMG. That includes
the move from 0.2.0. Keep Nightly automation off. Signing needs a person at the Mac.

1. Build and verify with the two variables above. The tool makes a versioned Apple Archive beside the disk image,
   with the same basename and an `.aar` extension. It unpacks it again and compares every file and mode with the
   mounted app. Only directories and ordinary files under `app` are allowed. The limits are 32 MiB compressed,
   128 MiB of file data and 4096 entries including `app`. Owners, groups, ACLs, extended attributes and flags stay out.
2. Rehearse with `./releases/release.sh publish stable vX.Y.Z --dry-run` or the Nightly equivalent. Inspect the staged
   website in `build/site`. The trial feed cannot be verified with release pins. A successful rehearsal does not
   demonstrate that Apple will accept the build or that Keychain authorisation will work.
3. When authorised, publish without `--dry-run`. After verification and website rehearsal, the separately signed
   tool asks for access. Check the channel, version, build and first 12 digits of the archive SHA-256 against the
   rehearsal, or confirm that no update should be offered. The finished app and every listed signed version of
   the channel, including withdrawn ones, must be able to verify the signature. During primary rotation use
   `--recovery=/Volumes/ZonuRecovery` on every publish, refresh and withdrawal. See the [key guide](../docs/update-keys.md)
   before giving up support for any version with `--abandon=VERSION`.
4. The ledger and feed go to Git together. The site uses both channel feeds from that record, even when it keeps
   older pages. Each upload and the live site must contain the exact feeds and archives. A repeat publish or
   rollback finishes an interrupted deployment. After a recorded refresh, rerun `./site/deploy.sh --as-live --at origin/main`
   from an up-to-date checkout to finish deploying it without signing again.
5. Renew each channel within 60 days with `refresh`. This consumes no build number. Deploy warns with 14 days left.
   Expiry pauses updates. If the clock has moved backwards, correct it before signing. Never restore an old deployment
   over a withdrawal. Use `rollback`, which signs a later feed with the withdrawn build and the previous eligible
   offer, or no offer when the predecessor is manual.

The files are served at `https://zo.nu/updates/stable.txt` and `https://zo.nu/updates/nightly.txt`. Each is at most
64 KiB. The first line is `zonu-1 `, a standard Base64 Ed25519 signature and LF. The signature covers
`zonu update feed 1`, LF and the exact JSON bytes including the final LF. The signed size and SHA-256 authenticate
the archive. Deployment checks the proposed feed against both main and the last cached deployment.
An older live feed matching the last deployment is routine. Otherwise an older copy or a broken
signature triggers a repair warning. A channel without a recorded feed omits any unexpected live
copy and warns. A newer signed live feed, different bytes at the same issue time or a missing
withdrawal on main stop deployment. The human Atom feed is separate.

To check a recorded feed locally, from a clean checkout at the record commit, run the following for each channel.
The public verifier has no Keychain code. The release scripts get the pins from the source commit of the most
recent update-capable build, even after a rollback.

```sh
set -euo pipefail
. releases/shared.sh
git fetch -q origin main
channel=stable
work=$(mktemp -d)
feed="releases/updates/$channel.txt"
source=$(jq -er --arg c "$channel" '[.releases[] | select(.channel == $c and .update)][0].commit' releases/releases.json | main_commit)
git show "$source:releases/updates/$channel.keys" > "$work/pins"
swiftc tools/update_key.swift -o "$work/verify"
"$work/verify" verify "$work/pins" "$feed"
tail -n +2 "$feed" > "$work/body"
blood run zonu.release.main -- feed "$channel" "$(jq -r .issued "$work/body")" > "$work/expected"
cmp "$work/body" "$work/expected"
jq -e '.issued <= now and .expires > now' "$work/body"
```

Before switch-on, rehearse a real Developer ID build on disposable Macs, including macOS 15, a standard account,
offline Gatekeeper checks of both copies, restart and a withdrawal. Verify the privacy and installation wording
in the app and on the site. No real signing, submission or publication is part of the local tests.
