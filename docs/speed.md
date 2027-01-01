# Speed

Being fast is one of Zonu's goals, like the bell. So every release is measured by the same test, and what is published about
Zonu's speed comes from it.

## Measuring a release

    ./tools/speed.sh --dmg https://…/Zonu.dmg --before LAST-RELEASE

`--dmg` takes a disk image that was released, a file or an https address, and measures that very image. `--before` takes an
image or a commit. To measure something that isn't released yet, use `--commit COMMIT` instead: the image is then built from
a clean copy of that commit. The first run has no `--before`: what came before 0.2.0
had another name, keeps its to-dos in another folder and is refused. The build gets no variables of this shell that a release would set, so it can't write over
another build or pass for one.

**The test ticks off to-dos, so they must never be somebody's real ones.**

- An image is only opened if `releases/releases.json` on the `main` of github.com/weleo/zonu lists its SHA-256 as a stable
  version that wasn't withdrawn. It is asked for by that address, whatever is called `origin` here. The release
  tools write that list. The commit is the one listed there. Nothing the image says about itself is taken for an answer, and
  its signature isn't either, because anybody can make one like it.
- For images and commits alike, `store.blood` of that commit has to know `ZONU_HOME`, which names the scratch folder.
- With no such release in the list, no image is opened.
- The listener looks at each file that Zonu did open, and at the folder it really lies in, whatever way led there. Before every
  single key and click it asks again whether the made-up `zonu.json` was opened and no other. If Zonu ever opens another one,
  not one more key is sent, those still waiting are dropped, and the run ends, even if that launch failed for another reason.
- The mark that browsers put on what they load is taken off our own releases only, once they are known to be that.

What the app, its program and its bundle are called is read from the image. If `ZONU_HOME`, `zonu.json` or `store.blood` is
renamed, `tools/speed.sh`, `mac/speed_open.m`, `mac/speed_watch.m` and `tools/speed.blood` have to learn the new name.

This takes about an hour per version. Plug the Mac in, quit Zonu, start it and leave the Mac alone: Zonu opens in front again
and again. The terminal needs the permission to record the screen, because that is how the window is timed. Only the place
where Zonu's window comes up is recorded, without the programs that were there before. The to-dos are made up and lie in a
scratch folder.

- If somebody uses the Mac, another Zonu is open, something else keeps the Mac busy or the display isn't as it was, the test
  waits and does that launch again. As soon as somebody is back, the window it opened goes away. Don't build or test anything
  meanwhile. For others on the same Mac: a run is going on while `pgrep -f tools/speed.sh` finds something.
- The result is added to `docs/speed.json`, with everything behind it in `docs/speed/VERSION-COMMIT-EXPERIMENT`:
  `samples.csv`, `events.csv` with each key and click, pictures of one launch (`window-*.avif`), and `notes.tar.xz`. Look at
  the pictures, which should show Zonu and nothing else, and then commit these files and no others.
- **What stays on this Mac:** all notes as they were taken, in `build/speed/notes-SEED`. They have pictures of launches that
  went wrong, on which another program may be seen, the names of such programs, and paths. `notes.tar.xz` gets only what
  `tools/speed_public.blood` names: lines of numbers and fixed words, the pictures of the finished window that two launches
  agreed on, and the film. Why a launch was left out is in there too. That names kinds of work from a fixed list, such as
  `work:clang` or `work:node`, so anybody can see that something of the kind ran on this Mac, but not what it was working on.
  Of other windows it only says that there was one. All numbers can be worked out again from the archive. The disk image that
  was measured stays in `build/speed/kept`.
- `--quick` tries out the test itself. Its numbers go to `build/speed/quick`, are marked as a placeholder and are never
  published. That word alone decides whether a run is a trial. It stands in the notes of the run and of each launch, and
  notes in which they disagree aren't read.
- `./build/speed/bench check docs/speed.json` says whether the results are fit to be published. Everything has to be there:
  every kind of launch and key as often as planned, whole traces, both comparisons of what watching costs, every file, and a
  method that is still the same. And it has to agree: each summary with its samples, the samples with the launches, and those
  with what became of them. A comparison has to follow from its two medians and may only be called sure if its interval leaves
  out zero. The estimate of each launch has to be what was seen plus the allowance. The archive has to be readable to its end,
  with the notes of every launch, no line or file that isn't named above, and exactly the pictures of the film that is published. What is *on* those
  pictures nobody checks but you. Once the website has a page about speed, which is a change of its own, `site/stamp.sh` asks it.
- `--again docs/speed/…/notes.tar.xz` works out all numbers once more from the notes, without opening anything.

## Rules

- What is slow is shown as plainly as what is fast. No sample is dropped for being slow, and no launch in which Zonu failed is
  replaced by a better one.
- The launch is a **warm launch in front**: a new process, opened through LaunchServices, of a program that had been open
  before. A cold launch, or one in the background, is something else and never called the same.
- No other apps, no "fastest", no "instant".
- "Faster than before" needs both versions in the same run and a 95 % interval of the difference that leaves out zero. The
  launch with 100 to-dos is what the test is for. All other comparisons only point at something, because among many one comes
  out by chance.
- How many launches there are is fixed before the run and the same for both versions. The test never goes on until it likes the
  result.
- A number belongs to the program with the SHA-256 beside it, and to no other build.
- Trials show that the test works. Their numbers are never results, wherever they turn up.

## What is measured

| Name in the file | From | To |
| --- | --- | --- |
| `launch.ready`, the main number | the request to LaunchServices | the display has the first picture of the window that looks finished, as macOS says, plus the allowance explained below. Finished means: at most a thousandth of the pixels differ from the finished window, by more than 6 of 255 in any colour |
| `launch.first` | the same | the display has at least half of the window's area |
| `launch.answer` | the same | the display has the answer to the earliest click there can be. It is sent the moment there is a window, on the list All, and waits until Zonu takes it. The answer is the finished picture of that list |
| `launch.*.seen` | the same | the same without the allowance, just as macOS said. It always stands beside the other |
| `mark.*` | the same | a step inside Zonu, in launches with the listener |
| `input.letter`, `.add`, `.tick`, `.search`, `.clear` | the moment the key or button was due | the first picture that Zonu begins after taking it is presented, says Metal |
| `input.*.work` | Zonu takes the event | the picture is handed over. Processor time of the main thread, so waiting doesn't count |
| `scroll.start` | the first step of the wheel was due | its answer is presented, says Metal |
| `scroll.hitch` | that answer | the last step of the wheel. How late pictures came, in ms per second of scrolling. An estimate like Apple's hitch time ratio, not what Instruments says |
| `scroll.frame` | | how long each picture stayed |
| `memory.idle`, `memory.spike` | | physical footprint: median and most of the last 20 of 30 seconds at rest, looked at 121 times. If macOS doesn't answer once, or one of those last looks comes more than half a second late, the launch is done again. In the first ten seconds they only have to come in order, because only the peak and the curve use them |
| `memory.peak` | | the most since the launch, as macOS keeps it |
| `memory.typed`, `memory.scrolled` | | the footprint after about 25 seconds of keys and clicks, and after five of scrolling, both with the listener. One look at the end, which may meet a redraw |
| `cpu.idle` | | of the last 20 of 30 seconds at rest |

Every ten seconds Zonu draws its window again, and the footprint jumps. Mostly it is back within two seconds, but sometimes
it stays up for many more, so `memory.idle` can differ a lot from one launch to the next. All of that is in the results.
`samples.csv` has each look. `memory.spike` is the most in one launch, and what is published is the median of these, not the
most there ever was.

A MB is a million bytes. The size of the app is the length of its files together.

Not measured: a cold launch (it takes a restart), a launch in the background, the first one after a download, other Macs,
wakeups, and the time in the keyboard and the panel. That would take a camera or a light sensor, so nothing here is called
input-to-photon.

Zonu's settings are as it comes, with the sound on. Only where to-dos are ticked off is it silent, or the Mac would ring for an
hour.

## How it works

- `tools/speed.sh` builds each version from a clean copy of its commit and takes `Zonu.app` out of the disk image, as people
  do.
- `tools/speed.blood` warms up with three launches per version and keeps a picture of what each finished window looks like.
  Then it mixes versions, books of 100 and 5,000 to-dos and kinds of launches in random order (the seed is kept).
  `speed_notes.blood` reads the notes, `speed_stats.blood` has the arithmetic.
- `mac/speed_open.m` opens one Zonu and is the **eye**: it records the place of the window with ScreenCaptureKit, which gives
  each picture a time on the display. This is how launches are timed. Zonu itself is untouched. Metal can't tell, because it
  has no time for the first two pictures, which reach the display along with the window. A launch is right only if the window
  ends up looking as it should, has been still for 0.6 seconds, is in front and in its place, and nothing was there before.
- **What the finished window looks like** is taken from two launches per version, book and list. Both have to count, with
  nothing from outside in between, both need to have the wallpaper, and the second has to look like the first. Only then does
  the first become the model for others. If they differ, both are dropped, because nobody knows which is right.
- `mac/speed_watch.m` is the **listener**, loaded beside Zonu with `DYLD_INSERT_LIBRARIES` in the launches that need it. It
  notes the steps, as signposts too, sends keys, clicks and scrolling, and asks Metal when each picture was presented. The
  schedule has nothing to do with the refresh of the display and doesn't wait for answers. So a freeze makes all keys late
  that were due during it. One picture may answer several, and a key without an answer is counted as such.
  It knows the main window by its layer, whatever size that has, and counts the wallpaper from the frame it is drawn into. If it
  misses that or never sees Zonu wait for keys, it is at fault and not Zonu, and the launch is done again.
- **Nothing of anybody's is in reach.** Besides `ZONU_HOME` each launch gets an empty `HOME` of its own, because Zonu's updater
  keeps its files there and not beside the to-dos. Right after opening Zonu the eye asks macOS what the process was told. If
  either folder is another one, Zonu is stopped at once and the run ends. It ends as well if a Zonu with an updater doesn't use
  that home. After the last launch the checksums of program and image have to be what they were before the first, and the
  signatures have to hold.
- **Every launch has a number**, which stands in the notes of both along with the process, and they are only read together.
  Notes are never written over. The Zonu that is opened is always a new one, and only that process, checked by path and start
  time, is ever quit.
- **A quiet Mac.** Before a launch and five times a second during it the test looks for people, programs that build
  something, heat, battery, Low Power Mode and a display that isn't as it was when the run began. It also looks at how busy
  all processors are: on average during each launch, and in the long ones for each second by itself. Zonu's own work is no
  reason. While it starts, nobody knows yet which process it is, so everything is noted and Zonu's part is taken out later.

### When something goes wrong

There are three cases, and they aren't treated alike.

| What | Then |
| --- | --- |
| **Something from outside**: a person, a build, heat, another display mode, busy processors | The launch is done again. `excluded` counts it, and says in how many of them Zonu had failed as well |
| **The test itself** didn't work: no listener, one that missed the wallpaper or never saw Zonu wait for keys, no picture, a display that changed its rate while scrolling | Done again and counted as `wrong`. The run ends after five in a row, or once it is more than five and more than 5 % |
| **Zonu failed**: its window was finished or came to rest only after 8 seconds, crashed, hung for 70, wasn't in front, left a key without effect, scrolled nothing, or looks wrong in the end | That is the result. The launch isn't done again. `outcomes` has for each kind how many were planned, failed and timed out, and why |

The 8 seconds go by the times at which the pictures were on the display. With a listener the test itself often gets round to
looking much later, and a window that came too late has long been still by then.

What can't be explained counts as Zonu's failure. A failed launch is among the launch times with a **penalty of 8 seconds**.
That is a rule and no measurement: a Zonu that crashed after 0.2 seconds didn't take eight. It is as long as a launch may take, so no
launch that worked is slower, and failures move the median, the p95 and the interval as they should. The allowance explained
below isn't added to it. Failed launches of other kinds have no samples, apart from the keys that were answered, and each
number says how many they are (`failed`). If macOS can't open Zonu at all, the run ends without a result.

How many keys and clicks there are is known beforehand. A Zonu that crashes or hangs takes the listener's notes along, so its
keys are `unseen` in `answered`: nobody knows whether they were answered. Those that were sent and had no answer are `missing`.

### Two clocks: the launch is an estimate

Metal and the eye each have a time for a picture, and they aren't the same. In five launches per version and book the
listener paints a number into every picture, so that the same picture is found in both. The numbers begin when Zonu has long
been running, so this is about steady running. There is no result if more than a tenth is missing, if more than a fifth is
off by over 1 ms, or if one launch disagrees.

The headline is therefore an **estimate on the long side**: the time at which macOS says the display had the picture, plus this
steady offset as an allowance. The time without it stands right beside it. Two kinds of doubt are kept apart:

- **Chance.** The interval says how far the median may be off because there are only so many launches. The offset is drawn
  anew in each round, so its own scatter is in there.
- **Whether the allowance is right for a launch.** No interval covers that. The first pictures carry no number. What we have
  is the answer to the first click (`offset.early`): Metal's time of it less the eye's time of the first picture that shows
  it. Those may be two different pictures, so it's a hint and no proof. In a trial it was mostly smaller than the steady
  offset, never larger. If that is right, a launch is stated too long, by up to two refreshes of the display.

A difference between two versions in ms doesn't contain the allowance. A percentage does, in what it is a share of.

### Does the picture really answer the key?

The answer to a key is the first picture that Zonu begins after taking it. In the launches with numbered pictures the eye
also sees whether that picture differs from the one before (`changes`): a letter, a new row, a tick, or another list of
results. It says that something changed, not that the results of a search are right. That is what Zonu's own tests are for.

### Late pictures

While scrolling the display says at each refresh when it was and when it wants the next picture. If that isn't the rate of
the mode the display is in, differs in more than one refresh in a hundred, or differs four times in a row, the launch is done
again.

Nothing is left out at the beginning. How long the first step of the wheel takes to be answered is a number of its own
(`scroll.start`), and from that picture on everything counts. A picture that stays more than one and a half times as long as
that is followed by a late one, and what it stayed too long counts. The time after the last picture counts too. Who is to
blame for a late one, Zonu or the graphics, isn't said, because that would be a guess.

### When keys come

A key may be due right after a refresh or right before one, which makes up to 8 ms at 120 Hz. `phases` shows that the test
favours neither: in which eighth of a refresh each was due, counted back from when its answer was shown. This goes by the
rate that macOS names for the display, not by the refreshes there really were, so it's an approximation. A display that
names no rate has no `phases`.

### An app that lets no listener in

An app that Apple has notarised has the hardened runtime, and under that macOS ignores `DYLD_INSERT_LIBRARIES`. The released app
isn't changed for this test, and it gets no entitlement either. Launches with the listener open a copy of it then, signed again
for this Mac without the hardened runtime. Everything timed from outside alone, the headline first of all, opens the untouched
app: the launches without the listener, memory at rest, and the film.

`heard_sha256` is the program in launches with the listener, and `exe_sha256` the one that was released. If they differ, then
`input.*`, `scroll.*`, `launch.answer`, `mark.*`, `memory.typed` and `memory.scrolled` come from the copy. What the listener costs
then compares the released app with the copy, so any effect of the other signature is in there as well and can't be told apart.

### What watching costs

The same moment is measured with and without the listener (`launch.ready`, seen by the eye), and with and without the eye
(the answer to the first click, seen by Metal). Before measuring we said that either may cost 8.3 ms, one refresh of the
display. Only an interval that lies within that on both sides shows it. One that merely has zero in it shows nothing. This is
done for both versions. Each side says how many launches were planned, and how many of them have no time: Zonu failed, or
Metal had none for an early answer. With more than a tenth missing nothing is shown. If watching surely costs more than that, the results can't be published. If it can't be
told, the page says so.

## Waking up at rest

    ./tools/idle.sh

counts for 30 s how often Zonu wakes while nothing happens: with the main window alone, with Settings, Tags and Quick Add beside it,
and with up to five plain windows on the same loop (`tools/idle.blood`). It needs no `sudo`. `wake-ups` are the interrupt wake-ups
macOS keeps for the process (`proc_pid_rusage`), and `turns` how often the loop ran. Several windows have to stay at what one does.
What is left is the tick every 10 s with the frame it draws, and some ten wake-ups of macOS and of the listener itself, which the
rows without the tick show. After a frame, several windows take a second turn without sleeping in between. Counts hold on a busy
Mac, where times don't.

`mac/rest.m` replaces AppKit’s `nextEventMatchingMask:untilDate:inMode:dequeue:` to extend the toolkit’s 16 ms wait.
It looks for the first call in a poll asking to dequeue any event in the default run loop mode with 15–16 ms left.
At every Blood update, compare the loop with `turn.blood` and `mac/rest.m`, then run both `./tools/idle.sh` and
`./tools/idle.sh --answers`. If the call changes, the wake-ups may return. If another call matches, its timeout may come late.

`./tools/idle.sh --answers` shows that nothing is lost by sleeping: how soon a click, `wake_now`, a timer and another thread are
answered, and whether Quick Add grows without a stop. Run it after every change to `turn.blood` or `mac/rest.m`.

## Statistics

Medians and quartiles, because launches have slow outliers and no fast ones. The p95 only from 59 launches and the p99 only
from 299, since fewer can't bound them with 95 % confidence. Keys of one launch resemble each other and don't count as many.
Intervals are 95 % percentile bootstraps of 10,000 rounds that draw whole launches, and percentages are worked out anew in
each round.

Per version and book: 60 launches, 40 more with the listener, 40 with a first click and 40 of those without the eye, 12 with
keys, 12 that scroll, 8 at rest and 5 for the offset. A trial on a Mac that wasn't quiet decided this. It isn't evidence for
anything else. With fewer than six launches nothing is called sure. `sharp` says whether the interval reaches at most 5 % to
either side. If it doesn't, the result stands as it is and says so.

Where a key's time goes (`splits`) is worked out for each key first and then averaged over the middle fifth, so that the parts
add up. Medians of parts wouldn't.

## `docs/speed.json`

`tools/speed_stats.blood` defines it, with a comment on everything that needs one. `runs` has the newest last. A run's
`id` is `VERSION-COMMIT`, and its `experiment` tells two runs of one version apart: `/speed/#VERSION-COMMIT-EXPERIMENT`
shows that one. `notes.tar.xz` has what was noted, without what stays on this Mac. `method` goes up when a change to the
test would move the numbers. Only runs with the same method, model of Mac, macOS and refresh rate can stand side by side.
