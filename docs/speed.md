# Speed

Being fast is one of Ding's goals, like the bell. So every release is measured by the same test, and what is published about
Ding's speed comes from it.

## Measuring a release

    ./tools/speed.sh --commit COMMIT --before LAST-RELEASE

This takes about an hour per version. Plug the Mac in, quit Ding, start it and leave the Mac alone: Ding opens in front again
and again. The terminal needs the permission to record the screen, because that is how the window is timed. Only the place where
Ding's window comes up is recorded, without the programs that were there before. The to-dos are made up and lie in a scratch
folder.

- If somebody uses the Mac, another Ding is open or something else keeps the Mac busy, the test waits and does that launch
  again. Don't build or test anything meanwhile. For others on the same Mac: a run is going on while `pgrep -f tools/speed.sh`
  finds something.
- The result is added to `docs/speed.json`, with everything behind it in `docs/speed/VERSION-COMMIT-EXPERIMENT`: `samples.csv`,
  `events.csv` with each key and click, pictures of one launch, and `notes.tar.xz`. Commit all of them. The very disk image that
  was measured stays in `build/speed/kept`.
- `--quick` tries out the test itself. Its numbers go to `build/speed/quick`, are marked as a placeholder and are never
  published.
- `--again docs/speed/…/notes.tar.xz` works out all numbers once more from the notes, without opening anything.

## Rules

- What is slow is shown as plainly as what is fast. No sample is dropped for being slow.
- The launch is a **warm launch in front**: a new process, opened through LaunchServices, of a program that had been open
  before. A cold launch, or one in the background, is something else and never called the same.
- No other apps, no "fastest", no "instant".
- "Faster than before" needs both versions in the same run and a 95 % interval of the difference that leaves out zero. The
  launch with 100 to-dos is what the test is for. All other comparisons only point at something, because among many one comes
  out by chance.
- How many launches there are is fixed before the run and the same for both versions. The test never goes on until it likes the
  result.
- A number belongs to the program with the SHA-256 beside it, and to no other build.

## What is measured

| Name in the file | From | To |
| --- | --- | --- |
| `launch.ready`, the main number | the request to LaunchServices | the display has the first picture of the window that looks finished: at most a thousandth of the pixels differ from the finished window, by more than 6 of 255 in any colour |
| `launch.first` | the same | the display has at least half of the window's area |
| `launch.answer` | the same | the display has the answer to the earliest click there can be. It is sent the moment there is a window, on the list All, and waits until Ding takes it. The answer is the finished picture of that list |
| `launch.*.seen` | the same | the same without the offset explained below |
| `mark.*` | the same | a step inside Ding, in launches with the listener |
| `input.letter`, `.add`, `.tick`, `.search`, `.clear` | the moment the key or button was due | the first picture that Ding begins after taking it is presented, says Metal |
| `input.*.work` | Ding takes the event | the picture is handed over. Processor time of the main thread, so waiting doesn't count |
| `scroll.hitch` | | how late pictures came, in ms per second of scrolling. An estimate like Apple's hitch time ratio, not what Instruments says |
| `scroll.frame` | | how long each picture stayed |
| `memory.idle`, `memory.spike` | | physical footprint: median and most of the last 20 of 30 seconds at rest |
| `memory.peak` | | the most since the launch, as macOS keeps it |
| `memory.typed`, `memory.scrolled` | | the footprint after about 25 seconds of keys and clicks, and after five of scrolling, both with the listener. One look at the end, which may meet a redraw |
| `cpu.idle` | | of the last 20 of 30 seconds at rest |

Every ten seconds Ding draws its window again, and the footprint jumps. Mostly it is back within two seconds, but sometimes it
stays up for many more, so `memory.idle` can differ a lot from one launch to the next. `samples.csv` has each look.

A MB is a million bytes. The size of the app is the length of its files together.

Not measured: a cold launch (it takes a restart), a launch in the background, the first one after a download, other Macs,
wakeups, and the time in the keyboard and the panel. That would take a camera or a light sensor, so nothing here is called
input-to-photon.

Ding's settings are as it comes, with the sound on. Only where to-dos are ticked off is it silent, or the Mac would ring for an
hour.

## How it works

- `tools/speed.sh` builds each version from a clean copy of its commit and takes `Ding.app` out of the disk image, as people do.
- `tools/speed.blood` warms up with three launches per version and keeps a picture of what each finished window looks like. Then
  it mixes versions, books of 100 and 5,000 to-dos and kinds of launches in random order (the seed is kept). `speed_notes.blood`
  reads the notes, `speed_stats.blood` has the arithmetic.
- `mac/speed_open.m` opens one Ding and is the **eye**: it records the place of the window with ScreenCaptureKit, which gives
  each picture a time on the display. This is how launches are timed. Ding itself is untouched. Metal can't tell, because it has
  no time for the first two pictures, which reach the display along with the window. A launch counts only if the window ends up
  looking as it should, has been still for 0.6 seconds, is in front and in its place, and nothing was there before.
- `mac/speed_watch.m` is the **listener**, loaded beside Ding with `DYLD_INSERT_LIBRARIES` in the launches that need it. It
  notes the steps, as signposts too, sends keys, clicks and scrolling, and asks Metal when each picture was presented. The
  schedule has nothing to do with the refresh of the display and doesn't wait for answers. So a freeze makes all keys late that
  were due during it. One picture may answer several, and a key without an answer is counted as such.
- **Every launch has a number**, which stands in the notes of both along with the process, and they are only read together.
  Notes are never written over. The Ding that is opened is always a new one, and only that process, checked by path and start
  time, is ever quit.
- **A quiet Mac.** Before a launch and five times a second during it the test looks for people, programs that build something,
  heat, battery, Low Power Mode and another display mode, and at how busy all processors are. Launches that don't count are done
  again. Their notes and the reason stay (`excluded`).

### Two clocks

Metal and the eye each have a time for a picture, and they aren't the same. In five launches per version and book the listener
paints a number into every picture, so that the same picture is found in both. In a trial 1,961 of 1,964 were 7.8 ms later for
Metal to within a millisecond, and none was missing. There is no result if more than a tenth is missing, if more than a fifth is
off by over 1 ms, or if one launch disagrees.

This **offset** is added to every launch, and its own uncertainty is in the interval. We don't know which part of the way to the
display lies in it, only that Metal counts further. Right after a launch, at the answer to the first click, it isn't steady:
Metal's time was there between 9 ms before and 8 ms after the eye's (`offset.early`). Without a camera nobody can say which is
right at that moment, so a launch is rather stated 8 ms too long than too short. A difference between two versions doesn't
contain the offset.

### Late pictures

While scrolling the display itself says when it takes a picture. If it doesn't keep one rate, that launch has no result. A
picture that stays more than one and a half times as long as that is followed by a late one, and what it stayed too long counts.
The time before the first and after the last picture counts too. Who is to blame for a late one, Ding or the graphics, isn't
said, because that would be a guess.

### What watching costs

The same moment is measured with and without the listener (`launch.ready`, seen by the eye), and with and without the eye (the
answer to the first click, seen by Metal). Before measuring we said that either may cost 8.3 ms, one refresh of the display.
Only an interval that lies within that on both sides shows it. One that merely has zero in it shows nothing.

## Statistics

Medians and quartiles, because launches have slow outliers and no fast ones. The p95 only from 59 launches and the p99 only from
299, since fewer can't bound them with 95 % confidence. Keys of one launch resemble each other and don't count as many.
Intervals are 95 % percentile bootstraps of 10,000 rounds that draw whole launches, and percentages are worked out anew in each
round.

Per version and book: 60 launches, 40 more with the listener, 40 with a first click and 40 of those without the eye, 12 with
keys, 12 that scroll, 8 at rest and 5 for the offset. A trial decided this: launches had a standard deviation of about 13 ms
there, on a Mac that wasn't quiet, so 60 should give the median to about 4 ms. With fewer than six launches nothing is called
sure. `sharp` says whether the interval reaches at most 5 % to either side. If it doesn't, the result stands as it is and says
so.

Where a key's time goes (`splits`) is worked out for each key first and then averaged over the middle fifth, so that the parts
add up. Medians of parts wouldn't.

## `docs/speed.json`

`tools/speed_stats.blood` defines it, with a comment on everything that needs one. `runs` has the newest last. A run's `id` is
`VERSION-COMMIT`, and its `experiment` tells two runs of one version apart. `method` goes up when a change to the test would
move the numbers. Only runs with the same method, model of Mac, macOS and refresh rate can stand side by side.