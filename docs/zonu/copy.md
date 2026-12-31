# Zonu: the copy

Every text a person meets, ready to paste in Stage B. Texts are in English unless marked. `{like this}` is filled in by the release
and speed tools, never by hand.

## How to write it

- **Zonu** in sentences, menus and the Dock. **zo.nu**, always lowercase, for the address. Never "Zonu." as a logo, "ZoNu" or "Zo.nu".
- The other app is **Zonu Nightly**, both words, everywhere.
- To-dos are **to-dos**. You **tick** one **off**; the menu says **Complete** and the list **Completed**.
- The layers of the name are there to be found. Speed has the headline, focus has Quick Add, *im Nu* has the origin story. No page explains
  all three, and none gets a second pun.
- Speed is said with a number, the Mac and the method, or not at all. Not "instant", not "fastest", no other apps. The 200 ms limit is a
  rule for animations. It never stands next to a measured time.
- Nothing about focus as health or getting more done. Quick Add gives you your sentence back, that's all.

| | English | German |
| --- | --- | --- |
| Headline | Open in no time. | Im Nu offen. |
| Strapline | A tiny, fast to-do list for the Mac. | |
| Tagline | Small, fast, and yours. | Klein, schnell und deins. |

The app speaks German since the version after 0.2.0; the site doesn't yet. The headline and the tagline stand on the site only, so their German
waits here.

### German

Every text of the app stands in `core/words.blood`, the English and the German on one line. German is written anew, not translated word for word.

- Swiss Standard German: always **ss**, quotes like «this», a space that doesn't break before "…", 5’000, 17:30.
- **du**, never "Sie". Short, warm, and how people talk: "Hak das hier ab und hör hin".
- A to-do is a **To-do**, plural **To-dos**. You **hakst** one **ab**; it's then **erledigt**. A subtask is a **Schritt**, the Inbox the
  **Eingang**, a star a **Stern**, Quick Add the **Schnelleingabe**. A backup is a **Backup**, and what is kept
  before a restore is called **Vor dem Wiederherstellen**.
- Menus and buttons take Apple's own words where it has some: Ablage, Widerrufen, Einsetzen, Einstellungen.

## Search and link preview

| Where | Text |
| --- | --- |
| Page title | Zonu: a tiny, fast to-do list for the Mac |
| Meta description | Zonu is a tiny, fast to-do list for the Mac. Add a to-do from any app, tick it off and a bell rings. Free, no account, and your to-dos stay on your Mac. |
| `og:site_name`, `og:title` | Zonu |
| `og:description` | A tiny, fast to-do list for the Mac. Free, no account, and your to-dos stay on your Mac. |
| `og:image:alt` | Open in no time. Zonu’s window with a to-do list, in front of a lake at night. |
| JSON-LD description | A tiny, fast to-do list for the Mac. |
| `twitter:title`, `twitter:description` | the same as `og:title` and `og:description`, on every page |
| Share sheet title | Zonu for Mac |

No milliseconds here: the Mac and the method wouldn't be next to them.

## Landing page

### Top

Navigation: **Zonu** · Features · Speed · Install · Sound. "Speed" is only there when the speed section is, and not on phones under 386 px.

> # Open in *no time.*
>
> A tiny, fast to-do list for the Mac. No account needed, and your to-dos stay on your Mac.
>
> **Download for Mac**
>
> The first time, macOS wants one extra step. [See how](#steps)
>
> Free and open source · M1 or later, not Intel · macOS 15 or later

The extra step comes right under the button, before the small print. With a real run for this release, one line follows it:

> Opens in {ready} ms. [How we measured](/speed/)

On a phone the button is **Send the link to your Mac**, and below it: Zonu only runs on a Mac. [Download anyway]

### The list to try

Beside the list, by hand: **Done sounds good.** It takes the place of "Try it!" and "Tap a box!".
`site/fonts/caveat.woff2` has only the letters of today's words, and D, n, u, d, g and the full stop are missing: cut the font again from the
original first, or the line comes out in two typefaces.

> ☐ Tick this box and listen ★
> ☐ Water the plants (every week)
> ☐ Call Grandma (17:00)
> ☐ Watch the sunset

With the sound off, the first one reads "Tick this box". Pictures: "Change the scenery", with the names as they are.

### Just type “tomorrow”

> Type “Book the dentist tomorrow” and Zonu adds the date. Try “Clean the windows every 2 weeks” and it comes back on its own.
>
> Open a to-do to add a reminder or files, break it into subtasks or leave yourself a note or comment.

Picture: The Zonu window with a list called New flat. Paint the hallway is open beside it, with its due date, reminder, subtasks, note and
comment.

### Your week in one place

> Today and Week gather what’s due across your lists. Star a to-do to keep it close, or put a #hashtag in it and click that to see all the
> others that have it.
>
> Group lists into folders. Drag a to-do to move it between lists or reorder it within one. And when your Mac goes dark, so does Zonu.

Picture: Zonu’s Week view in dark mode, with to-dos grouped by day, from Overdue to next Monday.

### Quick Add

> ## Jot it down. Stay in the zone.
>
> You’re halfway through a sentence when you remember the bread. Press **⌃ ⌥ W**, type “Buy bread tomorrow” and hit Return. Back to your
> sentence.
>
> That’s Quick Add. It works in any app, and finds to-dos, too.

The field starts with "Buy bread tomorrow". The tips stay: "Press them, or click!" and "Tap to try it!".

This heading stays. It says what you do and what you get, and the bread below it makes clear at once that "the zone" is only the sentence you
were writing. "Jot it down. Carry on." is as true but could be about any notes app, and this is the one place where the name's second meaning
costs nothing: whoever doesn't hear it loses nothing.

### Quick on the keys

> Add, find and tick off to-dos without the mouse. No animation keeps you waiting longer than 200 milliseconds.

⌘ N New to-do · ⌘ L New list · ⌘ F Search · ⌘ D Complete

### Speed

The whole section, its link in the navigation and the line at the top are left out unless `docs/speed.json` has a run that isn't a trial
and whose program is the released one, by checksum and commit. No grey box and no "coming soon" in its place.

> ## Open in {ready} milliseconds
>
> That’s from asking macOS to open Zonu until its finished window is on the display.
>
> [the chart]
>
> Each dot is one successful launch, and the slow ones are here, too. The bookmark marks the median: half were faster, half were slower. {failed}
>
> **{letter} ms** from a key to the letter on the display
> **{search} ms** to search 5,000 to-dos as you type
> **{slow} ms** to open Zonu with 5,000 to-dos
>
> Medians of Zonu {version} on a {mac} and macOS {macos}, measured {date}. The launches are warm ones with 100 to-dos: Zonu
> opened in front and had been open before. We add {allowance} ms to what macOS says, so the times are more likely too long than too short. [See every launch, and how we measure](/speed/)

{failed} is "All {n} launches worked." or "Of {n} launches, {worked} worked. The {failures} crosses are those that failed. For the median, each counts
as eight seconds." What an older Mac takes is only said once one has been measured. {progress} may follow the first sentence, under the rule #8 already has: both versions in the same run, and an interval without zero.

**The chart.** Night lake, cut at the shore. The waterline is the ruler: "You open Zonu" at the left end is 0, "1 second" at the right.
A tick every 100 ms. One dot per launch of `launch.ready` with 100 to-dos that worked stands on the water at its time. Times too close to stand
side by side pile up, so that no dot lies on another, on a phone neither. If a launch took longer than a second the ruler ends at the next full
second, and nothing is cut off. A launch that failed has no time and is a cross above the lake, with "{failures} failed" beside them. The red bookmark hangs at the median, its ends on the line,
with "Median {ready} ms" beside it. On a narrow screen the label goes above and the ruler keeps its full width. The dots are the light colour of
the moon and the bookmark has its label, so nothing depends on seeing red. Where text or a marker stands on paper, the red is #C6372C.

As text, for those who don't see it: "{n} launches between {fastest} and {slowest} ms. The median is {ready} ms." With failures: "{n}
launches. {worked} worked, between {fastest} and {slowest} ms. {failures} failed. The median of all {n} is {ready} ms, with each failed one counted as eight seconds." The numbers are also in a
table on /speed/. Nothing moves by itself.

### Put Zonu on your Mac

> **Download Zonu.dmg**
>
> Free · Version {version} · {size} · macOS 15 or later · [All versions](/releases/)
>
> Zonu needs a Mac with Apple silicon, so an M1 or later. Intel Macs aren’t supported. Not sure? Choose **About This Mac** in the Apple menu. It
> has to list a **Chip**, not a **Processor**, and macOS 15 or later.
>
> Check the download: run `shasum -a 256 ~/Downloads/Zonu.dmg` in Terminal. You should see: {sha256}

> 1. **Drag it over.** Open Zonu.dmg and drag Zonu into the Applications folder.
> 2. **Open it once.** macOS stops it and says Apple could not verify that Zonu is free of malware. That’s because Zonu isn’t registered with
>    Apple yet. Click **Done**, not Move to Trash.
> 3. **Allow it.** In System Settings, open **Privacy & Security**, scroll down and click **Open Anyway**. macOS warns you once more, then asks for
>    your password or Touch ID. After that, Zonu opens like any other app.
>
> The button goes away after about an hour. If it’s gone, open Zonu again. [Apple’s own instructions](https://support.apple.com/guide/mac-help/mh40616/mac)

Once Zonu is notarised, steps 2 and 3 and the line under the first button go.

> **Only on your Mac.** Your to-dos are kept in a file there. So there’s no sync, no sharing and no app for your phone.
>
> **Keep it running.** Reminders and Quick Add work while Zonu is running. You can close its window, but ⌘ Q ends them, too.
>
> **Getting updates.** Check the [changelog](/changelog/) for new versions, then download them here.

### How it got its name

Leonard's words, approved. They are published exactly as they stand here, above the footer. The heading may change, the story may not.

> I called the app Ding because I liked the sound it made when I ticked something off. When it came time to give it a home, I already had an address I loved. Take the dot out of zo.nu and you get Zonu.
>
> In German, *im Nu* means “in no time”. A nice coincidence for a little Mac app I keep trying to make faster.
>
> I kept the bell.

In HTML, *im Nu* is `<i lang="de">im Nu</i>`, so that a screen reader says it in German.

### Footer

> **zo.nu** · Small, fast, and yours.
>
> Made by [Leonard Weise](https://www.leowe.com) · Written in [Blood](https://blood-lang.org) · [Releases](/releases/) · [Changelog](/changelog/) · [RSS](/changelog.xml)
>
> [Source](https://github.com/weleo/zonu), under the MIT licence · [Report a bug](https://github.com/weleo/zonu/issues/new?template=bug.yml) · [Suggest an idea](https://github.com/weleo/zonu/issues/new?template=idea.yml)

The address is the signature, set in Figtree with the dot in #C6372C on paper.

## Speed page

| Where | Text |
| --- | --- |
| Title | How fast is Zonu? Every launch, key and frame, measured |
| Description | How long Zonu takes to open, to answer a key and to scroll, measured on a real Mac. With every sample, the method and what wasn’t measured. |
| First words | Zonu opens in {ready} ms. That’s the median of {n} warm launches in front, from asking macOS to open Zonu until its finished window is on the display. |
| Replay | Pictures from one launch, shown at the measured times of a launch, as closely as your display can. |
| Dots | A median hides the slow ones. Each successful launch appears as a dot. Failed launches are counted separately. No launch was left out for being slow. |
| What it can’t say | It’s one Mac, and a fast one. We don’t know how long anything takes on another. |

The rest of #8's page keeps its words, with the name changed. Measurements of Ding stay labelled as Ding's and are not Zonu's numbers.

## Release page

| Where | Text |
| --- | --- |
| Title | Download Zonu for Mac: stable and nightly versions. Without a nightly: Download Zonu for Mac |
| Description | The current version of Zonu for the Mac, with its size, requirements and checksum, how to open it the first time, and earlier versions. |

> ## Get Zonu

> ### Zonu Nightly
>
> For the curious: the latest work on Zonu, before it’s ready.
>
> - **It may break.** Nobody has used it for long, so don’t rely on it for anything that matters.
> - **It keeps its own to-dos.** Yours in Zonu stay where they are, and don’t show up in it.
> - **It installs beside Zonu.** It’s an app of its own, so you can have both, and throw it away whenever you like. Its Quick Add is on ⌃⌥⇧W.
> - **Its bookmark is blue and ends in a point,** so you can tell the two apart in the Dock.

Without one: "There is no nightly to try at the moment. When there is one, you’ll find it here." No text says that one is made every night, as long
as that is switched off.

Changelog: title "What’s new in Zonu: the changelog", heading "What’s new in Zonu", first line "Every change you’d notice, newest version
first."

> [RSS](/changelog.xml)
>
> For release notes, add this link to your feed reader.

Both here and in the footer, the accessible name of the RSS link is “RSS feed for new versions”.

## Not found

Title: Zonu: page not found

> # Not on the list
>
> There’s no page at this address.
>
> **Go to zo.nu**

## In the app

### The first to-dos

A new book opens in the Inbox with Night lake behind it. No welcome window.

1. Tick this box and listen
2. Type “Call Grandma tomorrow” in the bar above ★
3. Double-click a to-do to add a date, subtasks or a note *(due today)*
4. Press ⌃⌥W in any other app to add a to-do
5. Pick another picture with the Scene button

- The third is a correction: today it says "Click a to-do", but one click only picks it (`view/view_tests.blood`, "a click picks a to-do, a
  double click opens it").
- The due date now belongs to the third, so `b.todos[1].due` in `store.blood` becomes `b.todos[2].due`.
- The keys in the fourth come from `Channel.call_keys`, so a nightly says ⌃⌥⇧W.
- It takes the place of "Drag a to-do onto a list on the left to move it", which people find out by themselves.

Lists stay: Groceries (Bread, Coffee beans, Apples), Movies to watch (Paddington 2, Good Bye, Lenin!), Work (Plan the week).

In German:

1. Hak das hier ab und hör hin
2. Tipp oben «Morgen Grosi anrufen» ein ★
3. Doppelklick auf ein To-do: für Datum, Schritte oder Notiz *(due today)*
4. Drück ⌃⌥W in einer anderen App und schreib ein To-do auf
5. Such dir unten bei «Bild» ein anderes aus

Einkauf (Brot, Kaffeebohnen, Äpfel), Filme für später (Paddington 2, Good Bye, Lenin!), Arbeit (Die Woche planen).

### Scene / Bild

The button and picker use “Scene” in English and «Bild» in German. VoiceOver reads the same names as the tiles.

| English | Deutsch |
| --- | --- |
| Alpine dawn | Alpenmorgen |
| Pine mist | Föhrennebel |
| Night lake | See bei Nacht |
| Dunes | Dünen |
| Linen | Leinen |
| Graphite | Graphit |
| Dusk | Abendrot |

Linen, Graphite and Dusk are new wallpaper choices. Fernsehturm and Workbench have been removed. Anyone who used either now sees Night lake.

### About

> [icon]
> **Zonu**
> Version {version} · Stable · {commit}
> A tiny, fast to-do list for the Mac.
>
> Your to-dos stay on this Mac, in this folder:
> {folder}
>
> [Show in Finder] [Website]

One new line, the third. Check that the window still fits. Zonu Nightly has its own name, "Nightly" and its own folder there; a build by hand
says "Local build".

### Everywhere else

| Where | Text |
| --- | --- |
| Menu, title bar, Dock, notification title | Zonu, or Zonu Nightly |
| Help menu | Zonu Website |
| Notification settings | Reminders arrive while Zonu is running, and always show at the bottom of its window. If the Mac shows none, allow Zonu in System Settings → Notifications. |
| Couldn’t save | Couldn’t save your to-dos ({kind}). Zonu keeps trying. |
| Quitting when changes couldn’t be saved, below the same message | If you quit now, your latest changes will be lost. |
| A mail that is too long | [The list is too long for a mail and ends here. Copy it in Zonu with ⌘C and paste it into this mail to send all of it.] |

In a nightly, "Zonu" in these is "Zonu Nightly".

## GitHub

**Description**, now and later:

> A tiny, fast to-do list for the Mac, written in Blood. No account, and your to-dos stay on your Mac. zo.nu

**Website**: `https://zo.nu` · **Topics**: `macos` `todo` `todo-list` `blood` `apple-silicon` `native`

**README opening**:

> # Zonu
>
> A tiny, fast to-do list for the Mac. Zonu lives at [zo.nu](https://zo.nu).
>
> [picture]
>
> You’re halfway through a sentence when you remember the bread. Press ⌃⌥W, type "Buy bread tomorrow" and hit Return. Back to your sentence.
> When the bread is bought, tick it off and a bell rings.
>
> There are lists and folders, an Inbox, and smart lists for Starred, Today, Week, All and Completed. To-dos have a due date, repeats, a
> reminder, subtasks, a note, files and comments. Choose a wallpaper drawn by code. Light or dark with the Mac.
>
> Zonu is inspired by Wunderlist 3. It isn't affiliated with Microsoft or Wunderlist and uses none of their code, pictures, sounds or logos.
> [docs/parity.md](docs/parity.md) records which parts of that design Zonu follows and where it stands.

**README, the one speed section.** It takes the place of "How fast it is" on `main` and "Speed" from #8:

> ## Speed
>
> Being fast is a goal, and it's measured: `./tools/speed.sh` opens Zonu a few hundred times on a real Mac and times each launch from outside, by
> what the display shows. The results, the slow launches included, are at [zo.nu/speed](https://zo.nu/speed/). [docs/speed.md](docs/speed.md) says
> how it works.

Until Zonu has a run of its own, the second sentence is "No numbers are published yet." No number is written into the README: it would go stale.

## Not in the copy

- **No contact address.** Bugs and ideas go to GitHub issues, security to GitHub's private report.
- **No announcement of the new name** on the page beyond the story. Whoever comes from Ding finds it there.
