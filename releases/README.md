# Releases

There are two Dings to download.

|               | Ding (stable)                           | Ding Nightly                                      |
| ------------- | --------------------------------------- | ------------------------------------------------- |
| Built from    | an annotated tag `vX.Y.Z`               | the newest commit on `main`                       |
| Goes online   | when somebody decides so                | when `main` has something new and the checks pass |
| Version       | `0.2.0`                                 | `0.2.0-nightly.20261230+abc1234`, before `0.2.0`  |
| Identifier    | `local.ding.app`                        | `local.ding.app.nightly`                          |
| To-dos        | `~/Library/Application Support/Ding`    | `~/Library/Application Support/Ding Nightly`      |
| Quick Add     | ⌃⌥W                                     | ⌃⌥⇧W                                              |
| Always newest | `/Ding.dmg`                             | `/Ding-Nightly.dmg`                               |
| This version  | `/downloads/Ding-0.2.0.dmg`             | `/downloads/Ding-Nightly-0.2.0-nightly.20261230-abc1234.dmg` |

Both can be installed side by side. A nightly refuses to start on the folder of the stable Ding, even if `DING_HOME`
says so.

## Commands

    ./releases/release.sh publish nightly             # build, check, put online
    ./releases/release.sh publish stable v0.2.0
    ./releases/release.sh rollback nightly            # withdraw the latest for the one before it
    ./releases/release.sh rollback stable

`publish` does what `build` and `verify` do, if that hasn't happened yet. Both also work alone. Everything can be run
again, and `--dry-run` tries it all without publishing. Publishing works only from a clean `main` that is the same as
GitHub's, and ends with a commit that records it in `releases.json`; push that.

**build** copies the one commit into an empty folder, so nothing lying around gets in, runs `blood check`, `blood lint`
and `blood test` there, and then `mac/bundle.sh`. **verify** checks size and checksum, the image, the signature,
identifier, versions, channel and commit, and starts the app from the image for a few seconds. For that the system
closes the folder with the real to-dos to it, and the app gets a scratch folder. A window shows up meanwhile.
**publish** then checks that what people get online has the recorded checksum.

### A stable version

1. In a pull request: the new number in `package.blood` and `core/build.blood`, and the notes in `CHANGELOG.md`.
2. On the merged `main`: `git tag -a v0.2.0 -m "Ding 0.2.0"` and `git push origin v0.2.0`.
3. `./releases/release.sh publish stable v0.2.0`, then `git push origin main`.

After that, nightlies are `0.3.0-nightly…` by themselves: always the next minor version, unless `package.blood` already
names a higher one.

### When something is wrong with a version

`rollback` marks it as yanked and points the download at the version before. It takes no build, because the old one is
still there. The withdrawn file stays at its own address, and `main` needs a fix, or the next nightly has the same
problem. Whoever has installed the bad version has to install the older one by hand.

## The website and the downloads

`./site/deploy.sh` publishes the website and never builds an app. It takes the disk images listed in `releases.json`,
stops if one isn't byte for byte the recorded one, and stops if the downloads online would change. Only `release.sh`
may change them, and only in the channel it was called for.

A nightly or a rollback changes only the downloads: the pages stay those of the commit that is online
(`/commit.txt`), so unfinished work on the website doesn't slip out with a nightly.

**Where old versions are:** on the website itself, under `/downloads/`, and as a copy in `~/.ding-releases/dmg`. If the
copy is missing, it is fetched from the website and checked. Every stable version stays, and the latest 7 nightlies.
That costs nothing. The free Vercel plan takes 100 MB at a time, which is enough for about 28 stable versions of
2.6 MB; `deploy.sh` stops before that. Then the oldest ones can move to Vercel Blob (1 GB free), with their `url` changed.

## releases.json

Every version that can be downloaded, newest first. The release page and the changelog are made from it.
`schema.json` describes each field and ends with sample data. Only `tools/release.blood`, called by `release.sh`,
writes it. `blood run ding.release.main` lists its commands. `check` says what is wrong with the list, and `moves OLD NEW`
whether the website may go from one list to another: no version may change or get lost on the way, except old nightlies.

- `lastBuild` is the highest build number ever recorded. It never falls, not even when that release is gone, so no number
  is used twice.
- `latest` says what `/Ding.dmg` and `/Ding-Nightly.dmg` serve. It never names a yanked version, and is `null` for a
  channel without one.
- A withdrawn version keeps its place and its number, and can't come back.
- `version` is the key. Newest first means by SemVer: `0.2.0-nightly.20270103+abc1234` stands above `0.1.0` and below
  `0.2.0`. What follows `+` doesn't count. Each new version is above all others of its channel. So after nightlies of
  0.2.0 the next one is of 0.2.0 too, even if a patch 0.1.2 is prepared or comes out in between.
- The newest nightlies are kept, and beyond them always the two highest that aren't withdrawn, to have one to go back to.
- `notes` always has all six lists. Stable versions need at least one line, nightlies don't. They come from
  `CHANGELOG.md`: its section for the version, or "Unreleased" for a nightly.
- `url` never serves anything else.
- `benchmarks` is a path on the site (`/speed/`) or a full `https://` address, or `null`.
- `build` is `CFBundleVersion`. It rises with every release, whichever channel. `CFBundleShortVersionString` is only
  the three numbers, as Apple wants it; the full version is in `DingVersion`, and in Settings → About.
- The site also serves the file itself, as `/releases.json`.
- 0.1.0 has no tag: it was published before versions were tagged.

## A nightly every night

Prepared in `nightly/`, and not switched on. `nightly/README.md` compares the two ways.

## Later: signed by Apple, and updating itself

Neither is built.

**Notarisation** gets rid of the detour through System Settings on the first start. It needs a membership in the Apple
Developer Program, $99 a year, and its Developer ID Application certificate. In `mac/bundle.sh`, `codesign --sign -`
becomes `codesign --options runtime --timestamp --sign "Developer ID Application: …"`. After that come
`xcrun notarytool submit Ding.dmg --wait` and `xcrun stapler staple Ding.dmg`, which change the file, so size and checksum
have to be taken after them. `verify` would also ask `spctl`. Every nightly can go the same way; it usually takes a few
minutes.

**Updates by itself** would be [Sparkle 2](https://sparkle-project.org/documentation/): its framework in the bundle, a
little Objective-C to start it, `SUFeedURL` and `SUPublicEDKey` in `Info.plist`, and a key pair from `generate_keys`, whose
secret half stays in the keychain. Whoever loses it can't update anybody any more. The feed, `appcast.xml`, can be made
from `releases.json`, plus a signature from `sign_update` for each version.

- Sparkle compares `CFBundleVersion`. That is why `build` rises across both channels already.
- As two apps with two identifiers, Ding and Ding Nightly each get a feed of their own. Sparkle's channels are for one app
  that can switch, and whoever is on one always gets the stable versions as well.
- Notarise first. Sparkle works without it, but with an ad-hoc signature it is less safe, and the strict signing that
  Apple asks for may keep the framework from loading.
- "No updates by itself" on the website would need new words.
