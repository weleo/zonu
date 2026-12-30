# Releases

There are two versions of Zonu to download.

|               | Zonu (stable)                           | Zonu Nightly                                      |
| ------------- | --------------------------------------- | ------------------------------------------------- |
| Built from    | an annotated tag `vX.Y.Z`               | the newest commit on `main`                       |
| Goes online   | when somebody decides so                | when `main` has something new and the checks pass |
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

`publish` does what `build` and `verify` do, if that hasn't happened yet. Both also work alone. Publishing works only from
a clean and up-to-date copy of GitHub's `main`.

**build** copies the one commit into an empty folder, so nothing lying around gets in, runs `blood check`, `blood lint`
and `blood test` there, and then `mac/bundle.sh`. A build that is here already is used again only if tag, version, commit,
number, checksum and what is written into the signed app all fit, and if its number is still free. **verify** checks the
image, the signature, identifier, versions, channel and commit, and that `LICENSE` and `THIRD_PARTY_NOTICES.md` are in
the app's `Contents/Resources` exactly as that commit has them. Then it starts the app from the image for a few seconds. For
that the system closes the folder with the real to-dos to it, and the app gets a scratch folder. A window shows up
meanwhile.

Of a version that is out already, `verify` takes the image from `~/.zonu-releases/dmg` or else from the website, and fails
if neither has it.

**publish** and **rollback** then go in this order:

1. A rehearsal. The whole website is put together, and `moves` says whether the one online may become it.
2. A commit with the new list goes to GitHub's `main`, by itself. If somebody pushed meanwhile, GitHub refuses it, and
   nothing has happened.
3. The website is uploaded without anybody seeing it. Vercel lists what arrived, and that is compared.
4. If nobody else published meanwhile, it goes online. Then the record and every download are fetched from there and compared.

So nothing is ever online without a record. **If anything fails or is cut off, run the same command again:** it finishes
what is recorded and not online yet, before it says that there is nothing to do.

**--dry-run** does all of it except steps 2 to 4, including build and start, in a copy of `~/.zonu-releases` that is
thrown away. It ends with an error if the real one would stop. `build --dry-run` only says what would be built.

`./releases/release_test.sh` tries all this, and everything that may go wrong, with stand-ins for GitHub, Vercel and the
app. Run it after changing any of these scripts. It takes about half a minute.

### A stable version

1. In a pull request: the new number in `package.blood` and `core/build.blood`, and the notes in `CHANGELOG.md`.
2. On the merged `main`: `git tag -a v0.2.0 -m "Zonu 0.2.0"` and `git push origin v0.2.0`.
3. `./releases/release.sh publish stable v0.2.0`

After that, nightlies are `0.3.0-nightly…` by themselves: always the next minor version, unless `package.blood` already
names a higher one.

### When something is wrong with a version

`rollback` marks it as yanked and points the download at the version before. It takes no build, because the old one is
still there. Run twice, it still withdraws only the one it names. The withdrawn file stays at its own address, and `main`
needs a fix, or the next nightly has the same problem. Whoever has installed the bad version has to install the older one
by hand.

If the Mac with the image is lost between steps 2 and 3, `main` lists a version that nobody has the file of, and nothing
can be published. Then take it out again and commit that: `blood run zonu.release.main -- drop VERSION`. If the version
was online after all, `deploy.sh` notices and stops.

## The website and the downloads

`./site/deploy.sh` makes the website what GitHub's `main` says, pages and downloads. It never builds an app. It stops if a
disk image isn't byte for byte the recorded one, or if a download that is online would change, vanish or go back.

A nightly or a rollback changes only the downloads: the pages stay those of the commit that is online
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

Releases and deployments wait for nobody: while one is at work on this Mac, another one stops at once. Between two Macs
there is no such lock, only the look right before going online. So publish from one place at a time.

**Where old versions are:** on the website itself, under `/downloads/`, and as a copy in `~/.zonu-releases/dmg`. If the
copy is missing, it is fetched from the website and checked. Every stable version stays, and the latest 7 nightlies.
That costs nothing. The free Vercel plan takes 100 MB at a time, which is enough for about 28 stable versions of
2.6 MB; `deploy.sh` stops before that. Then the oldest ones can move to Vercel Blob (1 GB free), with their `url` changed.
The scripts would have to learn that first: today a `url` is always under `/downloads/` and never changes.

## releases.json

Every version that can be downloaded, newest first. The release page and the changelog are made from it.
`schema.json` describes each field and ends with sample data. Only `tools/release.blood`, called by `release.sh`,
writes it. `blood run zonu.release.main` lists its commands. `check` says what is wrong with the list, and `moves OLD NEW`
whether the website may go from one list to another: no version may change or get lost on the way, except old nightlies.

- `lastBuild` is the highest build number ever recorded. It never falls, not even when that release is gone, so no number
  is used twice.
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

## Signed by Apple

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
| `ZONU_NOTARY`  | `releases/release.sh`                  | the name in the keychain. No password is ever in a file or a variable |
| `ZONU_RUNTIME` | `mac/bundle.sh`                        | `1` tries the hardened runtime without a certificate                  |

- `ZONU_NOTARY` without `ZONU_SIGN` is an error. `ZONU_SIGN` alone signs, but macOS still stops the app on the first start.
- **build** sends the image to Apple, waits for the answer, usually a few minutes, and puts Apple's ticket on it. That
  changes the file, so size and checksum are taken after it. If Apple refuses, its reasons are shown and there is no build.
- A notarised build has a file `notarised` beside it. While `ZONU_NOTARY` is set, one without it isn't used but built anew.
- Each build also has a file `signed`, which says whose signature it has. If `ZONU_SIGN` or `ZONU_RUNTIME` says something
  else by now, it isn't used but built anew.
- **verify** also checks the ticket, asks macOS whether it would open the image and start the app, and looks for the
  hardened runtime, the team, Apple's time, and that no other program may reach into the app.
- A dry run signs, but sends nothing to Apple and leaves out these checks.
- Only the image has a ticket. An app copied out of it asks Apple on its first start, so without internet it may be
  stopped. Nobody has tried that yet.
- Once it is on, the words about the first start change on the website, in `README.md`, in `SECURITY.md` and here.

## Later: updating itself

Not built.

**Updates by itself** would be [Sparkle 2](https://sparkle-project.org/documentation/): its framework in the bundle, a
little Objective-C to start it, `SUFeedURL` and `SUPublicEDKey` in `Info.plist`, and a key pair from `generate_keys`, whose
secret half stays in the keychain. Whoever loses it can't update anybody any more. The feed, `appcast.xml`, can be made
from `releases.json`, plus a signature from `sign_update` for each version.

- Sparkle compares `CFBundleVersion`. That is why `build` rises across both channels already.
- As two apps with two identifiers, Zonu and Zonu Nightly each get a feed of their own. Sparkle's channels are for one app
  that can switch, and whoever is on one always gets the stable versions as well.
- Notarise first. Sparkle works without it, but with an ad-hoc signature it is less safe, and the strict signing that
  Apple asks for may keep the framework from loading.
- "No updates by itself" on the website would need new words.
