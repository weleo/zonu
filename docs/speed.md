# Speed

Being fast is one of Ding's goals, like the bell. So every release is measured, and the website shows the result with everything
behind it: the front page one number, `/speed/` the rest.

## Measuring a release

    ./tools/speed.sh --commit COMMIT --before LAST-RELEASE

This takes about half an hour per version. Plug the Mac in, quit Ding, start it and leave the Mac alone: Ding opens in front again and
again. The terminal needs the permission to record the screen, because that is how the window is timed. Only Ding's window is
recorded. The to-dos are made up and lie in a scratch folder.

- If somebody uses the Mac, another Ding is open or something else keeps the Mac busy, the test waits and does that launch again.
  Don't build or test anything meanwhile. For others on the same Mac: a run is going on while `pgrep -f tools/speed.sh` finds something.
- The result is added to `docs/speed.json`, with each sample in `docs/speed/ID.csv` and pictures of one launch beside it. Commit all
  of them. `./site/stamp.sh` puts them on the website, and warns when the program in `Ding.dmg` isn't the one that was measured.
- `--quick` tries out the test itself. Its numbers go to `build/speed/quick`, are marked as a placeholder and can't be published.
- Then add what made the release faster or slower to "What changed" in `site/speed/index.html`.

## Rules

- Every number on the website comes from `docs/speed.json`. None is typed.
- What is slow is shown as plainly as what is fast. No sample is dropped for being slow.
- The launch is a **warm launch in front**: a new process, opened through LaunchServices, of a program that had been open before.
  A cold launch, or one in the background, is something else and never called the same.
- No other apps, no "fastest", no "instant".
- "Faster than before" needs both versions in the same run and a 95 % interval of the difference that leaves out zero.

## What is measured

| Name in the file | From | To |
| --- | --- | --- |
| `launch.ready`, the number on the front page | the request to LaunchServices | the display shows the first picture of the window that looks like the window at rest: at most a thousandth of the pixels differ, by more than 6 of 255 in any colour |
| `launch.first` | the same | the display shows at least half of the window's area |
| `mark.*` | the same | a step inside Ding, in launches with the listener |
| `input.letter`, `.add`, `.tick`, `.search` | the moment the key or button was due | the first picture that Ding draws after taking it is presented |
| `input.*.work` | Ding takes the event | the picture is handed over. Processor time of the main thread, so waiting doesn't count |
| `scroll.hitch` | | how late pictures came, in ms per second of scrolling |
| `scroll.frame` | | how long each picture stayed |
| `memory.idle`, `memory.peak` | | physical footprint: median of the last 20 of 30 seconds at rest, and the most |
| `memory.used` | | the footprint after a minute of keys and clicks, with the listener |
| `cpu.idle`, `wakeups.idle` | | of the last 20 of 30 seconds at rest |

Not measured: a cold launch (it takes a restart), a launch in the background, the first one after a download, other Macs, and the time
in the keyboard and the panel. That would take a camera or a light sensor, so nothing here is called input-to-photon.

## How it works

- `tools/speed.sh` builds each version from a clean copy of its commit and takes `Ding.app` out of the disk image, as people do.
- `tools/speed.blood` warms up with three launches per version, mixes versions, books of 100 and 5,000 to-dos and kinds of launches in
  random order (the seed is kept), and works out the numbers with `tools/speed_stats.blood`.
- `mac/speed_open.m` opens one Ding and is the **eye**: it records Ding's window with ScreenCaptureKit, which gives each picture the
  time the display took it. This is how launches are timed. Ding itself is untouched. Metal can't tell, because the first two
  pictures reach the display along with the window, and Metal has no time for those.
- `mac/speed_watch.m` is the **listener**, loaded beside Ding with `DYLD_INSERT_LIBRARIES` in the launches that need it. It notes the
  steps, as signposts too, sends keys, clicks and scrolling at random moments between two pictures, on a schedule that doesn't wait for
  answers, and asks Metal when each picture was presented.
- **One clock.** The eye stamps a picture about 8 ms before Metal says it was presented. Every run sees the same keys with both, takes
  the median difference and adds it to all launches. If fewer than 8 of 10 keys agree on it to half a millisecond, there is no result.
- **What watching costs** is measured as well: launches with and without the listener, and with and without the eye.

## Statistics

Medians and quartiles, because launches have slow outliers and no fast ones. The p95 only from 59 samples and the p99 only from 299,
since fewer can't bound them with 95 % confidence. Intervals are 95 % percentile bootstraps of 10,000 rounds that draw whole launches,
because the keys of one launch resemble each other. At least 60 launches per version and book, and up to 120 until the interval of the median
lies within 5 % of it.

## `docs/speed.json`

`tools/speed_stats.blood` defines it, with a comment on everything that needs one. `runs` has the newest last. A run's `id` is
`VERSION-COMMIT`, and `/speed/#VERSION-COMMIT` shows that run. `method` in it goes up when a change to the test would move the
numbers. The chart from release to release only puts runs with the same method, model of Mac and refresh rate side by side.
