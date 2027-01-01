<img src="site/img/icon.svg" width="96" alt="">

# Zonu

A tiny, fast to-do list for the Mac. Zonu lives at [zo.nu](https://zo.nu).

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/zonu-dark.png">
  <img src="docs/zonu.png" alt="Zonu with a to-do open">
</picture>

You’re halfway through a sentence when you remember the bread. Press ⌃Space, type "Buy bread tomorrow" and hit Return. Back to your sentence.
When the bread is bought, tick it off and a bell rings.

Collect to-dos in the Inbox, plan them in Today, Upcoming, Anytime or Someday, and find finished ones in the Logbook.
The sidebar also shows Trash and your projects and areas. Star a to-do and Starred appears there too.
To-dos can have a deadline, repeats, a reminder, subtasks, a note, files and comments.
Choose from seven wallpapers drawn by code. Light or dark with the Mac.

Zonu is inspired by Wunderlist 3. It isn't affiliated with Microsoft or Wunderlist and uses none of their code, pictures, sounds or logos.
[docs/parity.md](docs/parity.md) records which parts of that design Zonu follows and where it stands.

It was called Ding until 0.1.0, whose [notes and checksum](docs/history/ding-0.1.0.md) are kept.

## Install

Download Zonu from [zo.nu](https://zo.nu). It needs a Mac with Apple silicon and macOS 15 or later. macOS stops the first
start, because Zonu isn't notarised yet: allow it in System Settings → Privacy & Security. The website shows how.

That is the stable version. **Zonu Nightly** is for trying what comes next: built from the newest state of `main`, with an icon and to-dos of its
own, so it can be installed beside Zonu. The first nightly isn't out yet. Version 0.2.0 needs a manual download. In builds with an updater, each app follows its own channel.
[CHANGELOG.md](CHANGELOG.md) says what changes, and [docs/releasing.md](docs/releasing.md) where all versions are listed.

Use **Edit → Copy Link** to open a to-do or list from somewhere else. [Zonu links](docs/url-scheme.md) also let
other apps search, add and update to-dos with your permission.

In an open to-do, press **⌘;** to find the next misspelling or **⌘:** to open the Mac’s spelling panel.
Control-click an underlined word for suggestions. The Edit menu also has language, substitutions, case and speech controls.

[Assistants](docs/assistant.md) such as Claude, ChatGPT and Cursor can read and change to-dos on the same Mac once you switch that on in
Settings → Automation. The same tool works in a terminal.

## Speed

Being fast is a goal, and it gets measured. No numbers are published yet: they come with the first measurement of a Zonu that people can
download, together with the Mac and the method. [docs/benchmarks.md](docs/benchmarks.md) says where.

## Build from source

Zonu is written in [Blood](https://blood-lang.org) 0.0.26 and needs a Mac with Apple silicon, macOS 15
and Apple's Command Line Tools.

    xcode-select --install

    # Already have another Blood? Add --no-default, or this one becomes your default.
    curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version 0.0.26
    export PATH="$HOME/.blood/bin:$PATH"

    git clone https://github.com/weleo/zonu.git && cd zonu
    export ZONU_HOME="$(mktemp -d)"      # a scratch folder instead of your own to-dos

    blood run --release      # start it
    blood test               # no window needed
    blood check && blood lint
    ./mac/bundle.sh          # build/Zonu.app and build/Zonu.dmg, for Apple silicon
    ./mac/bundle.sh nightly  # the same for Zonu Nightly

[docs/building.md](docs/building.md) explains each step.

## Privacy

- **Your to-dos stay on your Mac**, in `~/Library/Application Support/Zonu/zonu.json`. No account, no sync, no statistics.
- Zonu uses the Mac’s spelling checker. If you choose [Writing Tools](docs/writing-tools.md) in a note, Zonu gives
  Apple Intelligence the selected words. Apple may process the request with Private Cloud Compute.
- **Version 0.2.0 and builds without Developer ID make no update requests.** If Settings → General has **Update automatically**,
  Zonu checks zo.nu about once a day and installs verified updates when you quit. Turn that off to check only when you ask.
  The server sees the IP address, time, channel and requested file. Zonu sends no to-dos, account or device identifier.
  [How updates work](docs/updates.md) explains the checks and limits.
- Titles, notes, subtasks and comments link to the web, email, phone numbers and items in Zonu, Things, Obsidian
  and the mail, note and research apps that Quick Add takes a link from.
  Hold ⌘ when clicking to open an external link in the background. In a field, ⌥⌘Return opens the link at the caret
  or all complete links in the selection. A file link only reveals the file in the Finder.
- **They are yours to take along.** Copy and paste lists as text, print them or save them as a PDF, mail them, or copy the file, which is plain JSON:
  [docs/data-format.md](docs/data-format.md).
- Set `ZONU_HOME` to use another folder, which is the safe way to try things out. For Zonu Nightly that is `ZONU_NIGHTLY_HOME`;
  neither opens a folder of the other's.

## Where things are

More about each part: [architecture](docs/architecture.md), [building](docs/building.md), [testing](docs/testing.md) and
[the saved file](docs/data-format.md).

| Folder  | What's in it                                                                  |
| ------- | ----------------------------------------------------------------------------- |
| `core/` | To-dos, dates, the quick-add parser, app state and every action, and all texts in nine languages (`words.blood`). No window |
| `view/` | What is drawn. Colours, sizes and motion are in `look.blood`                  |
| `art/`  | The icon, the wallpapers and the sounds, all made in code                     |
| `mac/`  | The app bundle, and the little Objective-C there is: light and dark, the title bar and accent colour, menus, Quick Add's corners and how it is dragged, the link to what the app in front shows, the print dialog, what is dropped on the window and the Dock icon, photos made small, sounds played at once, reminders, Calendar and Reminders, the Services and share menus, AppleScript |
| `site/` | The website                                                                   |
| `tools/`| `zonu.shot.main` draws screenshots and `zonu.quick_shot.main` those of Quick Add, `zonu.paper.main` writes a printed list as a PDF, `zonu.pace.main` times the slow parts, `zonu.artwork.main` writes the artwork, `zonu.pages.main` fills the release page and the changelog, `zonu.release.main` keeps `releases/releases.json` |
| `docs/` | What we build towards, and the pictures above                                 |

`main.blood` ties it together: windows, menus, saving, sound and reminders. Which action makes which sound is in
`core/sounds.blood`. `finder.blood` chooses and opens files, `exchange.blood` imports and exports them,
`board.blood` reads the clipboard and drops in a second, short-lived Zonu process, because another app may be slow or hand over too much, `drops.blood` takes what is dropped on the window and `drag.blood` what is dropped on the Dock icon, `previews.blood` makes small pictures of files on a thread of
its own, and `handout.blood` copies, prints, mails and shares. `remind.blood` hands reminders to macOS ahead of time, and
`services.blood` is the Services menu. `front.blood` asks the app in front for a link while Quick Add opens. `script.blood` answers AppleScript. `assistant.blood` answers assistants,
and `cli.blood` is the tool they do it with, a program of its own.
`events.blood` reads Calendar and Reminders once you ask for it, and copies entries of Reminders to Zonu. `pen.blood` connects the note with the clipboard, the
browser, input methods and the pointer.

Two rules for anything that moves: it is over within 200 ms (a test checks this for the detail panel), and
going somewhere else is instant.

## Website

`site/` is plain HTML, CSS and a little JavaScript, hosted on Vercel. `./site/deploy.sh` publishes it, from `main`,
together with the disk images that `releases/releases.json` lists. It builds none, and stops if one of them isn't the
recorded one. In between, `site/stamp.sh` copies everything to `build/site`, writes version, size and checksum into the
page and gives each file an address that changes with it, so that browsers can keep it. The images aren't in Git, so a
deploy from the repository would replace the site with one that has no download. `vercel.json` in the root turns those
deploys off.

The demo opens on Night lake. The first button restores the wide or tall crop for the screen. The other
buttons load their pictures on demand. Run `./art/pictures.sh` after a wallpaper change to refresh the demo scenes
and thumbnails. The link preview uses the wide crop in `site/img/night-lake-2080.webp`.

`./art/pictures.sh` draws the site's icons, the pictures of the app, also those above, and the one that links to the site show.
`./art/letters.sh` cuts the handwriting font down to the letters in use. The opening picture is the app's Night lake, painted 3600 × 2250 and cut twice as `site/img/night-lake-*.webp`: wide
with the moon beside the headline, and tall without it for phones. A new domain has to be written into the pages, `robots.txt` and
`tools/links.blood`. How the site is found, and what is checked for that before each publication: [docs/seo.md](docs/seo.md).

### The release page and the changelog

What changed is written once, by hand, in `CHANGELOG.md`: under "Unreleased" as soon as it's on `main`, for the people who
use Zonu and only if they would notice. For a release that part gets the version and the day. `blood run zonu.changelog.main --
notes 0.2.0` prints it the way `releases/releases.json` keeps it, next to size, checksum and address of the download.

`/releases/`, `/changelog/` and the feed are made from these two files by `zonu.pages.main`, which `site/stamp.sh` calls. Their
frames are in `site/releases/` and `site/changelog/`. The opening page gets the macOS it asks for from there too. `blood test`
fails, and nothing is published, if a stable release has no notes (a nightly may have none) or the two files disagree.
Only a nightly or a way back puts a newer list into the pages that are online already, and then its notes are shown.

`zonu.final.main` then looks at the finished files: every download has to be the recorded one, what a page says about a version
has to be true of that very version, and nothing may lead to another GitHub repository or to the download of a withdrawn version. Notes
can link to downloads, and lose those links by themselves when a version is withdrawn. To see the pages with more versions than there
are, with made-up ones from `tools/sample`:

    rm -rf build/sample && mkdir -p build && cp -R site build/sample
    blood run zonu.pages.main -- build/sample tools/sample
    python3 -m http.server -d build/sample

## Releases

There is a stable Zonu, built from a tag, and Zonu Nightly, built from `main`, which has its own icon and its own to-dos
and can be installed beside it. `./releases/release.sh` builds, checks, publishes and withdraws both.
[releases/README.md](releases/README.md) says how.

## Known limits

- Zonu isn't notarised, because that needs an Apple Developer ID. macOS blocks the first start until it's
  allowed in System Settings → Privacy & Security.
- Zonu runs only on Macs with Apple silicon, not on those with an Intel processor.
- No sync or shared lists. The Share menu sends a copy as text.
- Buttons, switches, sheets and popovers are drawn after those of macOS 27. On an older macOS they look the same,
  next to that system's own menus and window buttons.
- Files on a to-do are remembered by where they are. One that is moved or renamed has to be added again.
- Quick Add and the number on the Dock icon need Zonu to be running. Closing the window leaves it running, ⌘Q doesn't.
- Zonu gives macOS the next 64 reminders to show while Zonu is closed. Later ones are handed over when Zonu runs again.
- macOS shows reminders only once you allow it. Without an Apple Developer ID it may ask again after an update.
- If macOS uses ⌃Space to switch keyboards, choose a different Quick Add key in Settings → Shortcuts. The Classic set uses ⌃⌥W.
- Quick Add with a link works with apps that answer AppleScript, such as Safari, Mail and the Finder. macOS asks once for each
  app, and may ask again after an update as long as Zonu has no Apple Developer ID. Other apps open Quick Add without a link.

## Taking part

Bug reports and ideas are very welcome through the [issue forms](https://github.com/weleo/zonu/issues/new/choose). Code from outside isn't accepted
yet, and forking is fine: [CONTRIBUTING.md](CONTRIBUTING.md). Please report security problems [privately](SECURITY.md).

## Licence

[MIT](LICENSE), © 2026 Leonard Weise. `SPDX-License-Identifier: MIT`

Zonu is built with the work of others, whose licences are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). The website's fonts, Figtree and
Caveat, are under the SIL Open Font License 1.1.
