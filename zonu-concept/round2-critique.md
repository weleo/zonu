# Zonu · Round two

**Keep “Jot it down. Carry on.” Use Neon’s centred bookmark, give the coloured dot to zo.nu, and put one measured launch chart beside the download.**

The most memorable thing about Zonu is that you can tell someone the whole story of its name in one line. **“Take the dot out of zo.nu and you get Zonu.”** Let people hear the bell as they tick the announcement off.

I read Neon’s concept, inspected all six SVGs and nine PNGs, and compared both sets of icons at actual size. Neon supplied a dedicated 16 px stable cut. For Nightly, I also rendered its small SVG at 16 px in memory.

## 1. Where Neon is stronger

**The dot has a job.** My wordmark ends in a red full stop. Neon puts the accent between *zo* and *nu*, exactly where you pause when you say the address. The [light and dark lockups](/Users/leowe/.t3/worktrees/ding/t3-zonu-brand-concept-n-2cc15b3878dfb654/zonu-concept/png/wordmark-lockup.png) teach the spelling at a glance. I would drop my full stop.

**The small icon wins.** At 16 px, the two cream strips on either side of Neon’s red ribbon make the bookmark easy to see. At 32 and 64 px the tick has room around it. Mine has a more distinctive silhouette at 128 and 512 px, but at 16 px the moon looks like a second status indicator. The smaller sizes settle it for me.

**The first interaction is better.** “Tick this box and listen” gives a visitor something rewarding to do with one click, even on a phone. My unfinished sentence takes too much explaining. Keep the sentence as an example and put a working checkbox next to it.

**Neon gives speed a life after launch.** People may leave Zonu running all day. Showing how it searches 5,000 to-dos gives them a reason to care about performance every time they use it. Put that demonstration high on the detailed speed page.

## 2. What I would take

| From Neon | Where it belongs |
|---|---|
| “Small, fast, and yours.” | The enduring tagline. Local storage, no account and the MIT licence give “yours” substance. |
| “Tick this box and listen” | First demo row when sound is on. When muted, use “Tick this box”. Show the tick either way. |
| “Just type ‘tomorrow’” | First feature heading. Carry the same errand through the headline example, demo and date explanation. |
| “Zonu lives at zo.nu.” | README opening and release announcement. Four words teach both the name and the address. |
| Plain Zonu, lowercase zo.nu | Figtree for the editorial wordmark, native type in macOS and a coloured dot in the address. |
| One-colour ribbon with a tick cut out | Print and template mark. Test the knockout at 16 px. Use Neon’s [scale sheet](/Users/leowe/.t3/worktrees/ding/t3-zonu-brand-concept-n-2cc15b3878dfb654/zonu-concept/png/icon-scale-sheet.png) as the model for checking both appearances. |
| Permanent feed and entry IDs | Give the unpublished Atom feed its Zonu identity before first publication. Keep published IDs stable even if URLs change. |

## 3. Where Neon would fail in practice

**“Open in no time.”** In English it reads like an instruction. It also sets an expectation that the first launch will be effortless, just when someone may encounter Gatekeeper. The benchmark excludes that first open. “Your to-dos, in no time” leaves it unclear whether the list opens quickly or the chores somehow get done faster. “Im Nu notiert” gives the German line a useful verb.

**The speed story overstates the evidence.** Four changes would bring it into line with [the benchmark work](https://github.com/weleo/ding/pull/8).

- Replace “switching lists happens in zero” with “Lists switch without an animation.” Elapsed time is a separate measurement.
- ScreenCaptureKit observes launches. Separate instrumented runs supply input and internal timings. Key-event timing excludes physical keyboard and display-panel delay.
- `launch.first` means at least half the window area is visible. `launch.ready` means the image matches the settled window within tolerance. Neither establishes when the app first accepts input.
- Both concepts describe the replay too literally. [The replay code](https://github.com/weleo/ding/blob/83b6547337c6afe94b483adfd022e09b321e7cf5/site/speed/speed.js#L129-L164) combines stills from one launch with another launch’s timings. Caption it “Pictures from one launch, shown at the measured times of launch [ID].”

Drop the 60, 100 and 400 ms landmarks from the homepage. Mouse delay, a usability rule of thumb and an iPhone first-frame goal answer different questions. Keep the Mac, sample count and warm-launch condition beside the visual. Leave changing millisecond figures out of search and social metadata, where the chart and caveats disappear.

**The icon improves as it loses detail.** At 128 px Neon’s ring, sparks, seams and ruled lines make the tick look like a certification seal. At 512 px the craft is clear, but the image says stationery more readily than Night lake. At 16 px Nightly’s blue ribbon recedes into the navy background. The crescent disappears from the small SVG. Give Nightly a dedicated tiny cut and a pointed ribbon end.

**The colour needs adjusting.** Neon’s `#DB4C3F` dot on `#FBFBFF` measures **3.98:1**, below the stated 4.5:1. My red measures **3.90:1**. Use `#C6372C` on light paper for **5.11:1** where the address appears as small text.

**Correct the practical details.** “Weekend experiment” adds an origin Leonard never supplied. “Built automatically” promises a schedule [#9](https://github.com/weleo/ding/pull/9) leaves off. The [interaction test](https://github.com/weleo/ding/blob/011b335cfb5dfd0c640faee07bacfc23559d0762/view/view_tests.blood#L88-L105) confirms that one click selects a to-do and a double-click opens it. Describe the first-open warning in terms of notarisation.

## 4. Where my first proposal was weaker

- **I asked the icon to carry the whole landscape.** The wallpaper already does that beautifully. Give the bookmark the space.
- **I gave Quick Add too much of the page.** Show a real list and a glimpse of Today or Week near the top. People should see what they’ll come back to.
- **My empty ruler was an honest placeholder and a weak demonstration.** It showed no distribution. With verified data, use a compact strip of real launch dots and a labelled median. Without it, omit the block.
- **I made the first release too complicated.** Keep historical notes under their original names and preserve the release record in Git. Start fresh Zonu downloads. Redirect the old homepage to zo.nu with a brief rename notice and preserve working deep links. An old disk-image URL must never silently deliver a different binary.
- **I made the name sound more engineered than it was.** Leonard had a short address he liked. That is enough. The German association is a lovely bonus.

## 5. Revised final recommendation

**Positioning** — Zonu is a free, open-source Mac to-do list for people who remember something halfway through something else. It lets them write it down without losing their place and shows how its speed was measured.

| Surface | English | German |
|---|---|---|
| Headline | **Jot it down. Carry on.** | **Im Nu notiert. Weiter geht’s.** |
| Tagline | **Small, fast, and yours.** | **Klein, schnell und deins.** |
| Strapline | A free to-do list for the Mac. | Eine kostenlose To-do-Liste für den Mac. |

Use the headline and strapline in the hero. Save the tagline for the closing line and share card. I still prefer my headline because the two halves describe exactly what someone can try.

### Make Zonu stick

**Give the rename a to-do of its own.** For the launch announcement, put this working row above the address.

> ☐ Tell everyone Ding is now Zonu
>
> **Zonu lives at zo.nu.**

Ticking the box strikes through the errand and rings the familiar bell once if sound is on. The address stays visible. Under the completed row, reveal **“Kept the bell.”** The static share card can show the completed version. After launch, return the demo to everyday errands.

**Make the dot the moon.** On the share card, set *zo.nu* large over Night lake. Let the brass dot between the syllables be the only moon, with a short reflection directly below it. Keep the dot on the type baseline so the address reads naturally. In ordinary text, use a plain working link.

**Give the bookmark a second job.** Use the same red swallowtail from the Dock as the median marker on the speed chart. The dots show individual launches. The bookmark shows the middle result. Label it “Median” so the meaning survives in monochrome.

### Short description

> You’re halfway through an email when you remember the bread. Press ⌃⌥W, type “Buy bread tomorrow” and hit Return. Finish your sentence.
>
> Zonu keeps your lists on your Mac. No account needed.

### Speed proof beside the download

> **[median] ms to the finished window**  
> Median of [n] warm launches with 100 to-dos on [Mac and chip], macOS [version].  
> **See every launch and how we measured it →**

Plot the matching `launch.ready` observations on a zero-based axis. Include every counted launch, extending the axis for slow results. Use the stable release’s verified executable and commit. Hide trials and mismatches. On the detailed page, follow the replay with typing, adding, ticking and searching, then show the full distributions and raw data.

### Origin story

> I called the app Ding because I liked the sound it made when I ticked something off. When it came time to give it a home, I already had an address I loved. Take the dot out of zo.nu and you get Zonu.
>
> In German, *im Nu* means “in no time”. A nice coincidence for a little Mac app I keep trying to make faster.
>
> I kept the bell.

**Icon direction** — Start from Neon’s 32 px composition. Keep the centred red swallowtail, cream paper and indigo rim. Use a larger ivory tick, remove the circle and sparks, and bring back fine stitching at 128 px. Keep Night lake in the wallpaper and website. Give Nightly cobalt, dark paper, a pointed ribbon and a crescent only where it reads. Test the revised cuts at actual size before approval.

**Bell** — Keep the current completion strike, distinct reminder and mute controls. Put “Done sounds good.” beside the everyday checklist. The bell is the sound of finishing something.

**Nightly** — **Zonu Nightly**. “Try the latest changes in a separate copy of Zonu. It has its own lists and shortcut, ⌃⌥⇧W. Expect rough edges.”

**Pronunciation** — ZOH-noo in English. I prefer TSOH-nu as the natural German reading. Either is welcome. Say the name in two beats, just like the headline.

**Test the idea** — Show the share card briefly, then put it away. Ask someone to type the address, pick the app out of a Dock and describe what happens when they tick a box. Those answers will tell us which details stuck.

## Implementation corrections

In the round-two review, [#6](https://github.com/weleo/ding/pull/6) had merged. Its checklist identified Alpenglow as a Codex-generated illustration. Leonard’s decision about publishing that history remained open.

Use [#9](https://github.com/weleo/ding/pull/9)’s release manifest before integrating [#7](https://github.com/weleo/ding/pull/7), then reconcile #8 with that pipeline. Refresh the inventory before the rename. Include #7’s [final output checks](https://github.com/weleo/ding/blob/51b1a451605613c58ce3a3553554e7fc7e61b7e7/tools/final.blood) and [URL rules](https://github.com/weleo/ding/blob/51b1a451605613c58ce3a3553554e7fc7e61b7e7/tools/links.blood). Update download names and the allowed origin there. The reviewed version rejects GitHub links. Allow the project’s source links once the repository is public.

**Clean start.** Finish the package, namespace, FFI and script rename before shipping. Use `nu.zo.app` and `nu.zo.app.nightly`, executables `zonu` and `zonu-nightly`, and only `ZONU_HOME` as the data override. Each channel starts with its own `zonu.json` in `~/Library/Application Support/Zonu/` or `~/Library/Application Support/Zonu Nightly/`. Keep Nightly’s stable-folder protection. Leave any Ding.app and its folder untouched. Optional cleanup belongs to Leonard.

### macOS prompt checklist

I checked the English strings in this Mac’s macOS 27.3 resources and traced the code during round two. No prompts were triggered. Wording and presentation can vary by system. Nightly uses its own name and permissions.

| When | Expected behaviour |
|---|---|
| First open of a quarantined, unnotarised download | [Gatekeeper](https://support.apple.com/en-us/102445) may show **“Zonu” Not Opened** and *Apple could not verify “Zonu” is free of malware that may harm your Mac or compromise your privacy.* A separate confirmation may say *Opening “Zonu” will always allow it to run on this Mac.* Authentication may follow. Local builds may skip this. |
| First due reminder with Mac notifications enabled and permission undecided | **“Zonu” Notifications** · “Notifications may include alerts, sounds, and icon badges.” · Allow / Don’t Allow. [Blood requests permission](https://github.com/anomalyco/blood/blob/5e39bf1df33b6f948a10ad29dc8060682bf0233d/pkg/ui/desktop/mac/desktop_mac.m#L1116-L1119) on delivery. Creating a reminder alone does not ask. The in-window reminder remains available. |
| Quick Add registration at startup | No Accessibility or Input Monitoring prompt expected. Carbon registers the shortcut. If the keys are taken, an in-app warning points to Quick Add in the File menu. |
| Own lists and attachments | No broad prompt for normal list storage. [Selecting or dropping a file](https://developer.apple.com/documentation/bundleresources/information-property-list/nsdesktopfolderusagedescription) normally grants access to that item. A later direct read without a grant may ask *“Zonu” would like to access files in your Documents folder.* Desktop and Downloads substitute their names. Volume variants end *on a removable volume* or *on a network volume*. |
| Speed measurement | Screen Recording belongs to the external benchmark tool. The distributed list app has no such requirement. |

During implementation, try computer use to accept only Zonu’s own expected prompts in the authorised test. If macOS blocks interaction, requires a security settings change, or asks for a password or Touch ID, skip that prompt, continue independent checks and report the channel, trigger, wording and unfinished check to Leonard. Leave unexpected prompts alone. No TCC edits, quarantine removal or security workarounds.
