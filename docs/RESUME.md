# Resume Zonu

Handover written on 1 January 2027, after Zonu 0.4.1 went live and all Zonu work was shut down at Leonard's request
("find a good cutting-off point… shut it down, and then we pick it up when I say so again", 9:47 AM AST).
Nothing should restart until Leonard says so.

## Where things stand

| | |
| --- | --- |
| Live version | 0.4.1, build 1936, unnotarised, sync off |
| Tag | `v0.4.1` on the release commit `7762f482ca3536173bada3cd44d414a6069c3045` (merge of #182) |
| `main` after publishing | `92cab0559` "Publish Zonu 0.4.1" (the release script records the release on `main`) |
| Download | https://zo.nu/Zonu.dmg, SHA-256 `ea8d60957cf08d5878e73435940cc4dc72ae0c130ecab0aa65242cfab6155aee` |
| GitHub release | https://github.com/weleo/zonu/releases/tag/v0.4.1 |
| Vercel (website `zonu`) | `dpl_4twR1eCwoLGtJZNCha3ULseiM7Co`; rollback target is 0.4.0, `dpl_8EcbP17e2HZ7sjbLw8ENhD8uKFra` |
| Sync server | https://sync.zo.nu (Vercel project `zonu-sync`), left running as it was |
| Release before | 0.4.0, build 1346, tag `v0.4.0` on `72f3b31b` |

Checks at publish: release suite on the Mac passed (bundle and release script trials 56 of 56, `blood check` ok,
lint 0, `blood test` 2072 of 2072). Live: `zo.nu/Zonu.dmg` returns 200 with the matching SHA-256,
`changelog.xml` shows 0.4.1, and `./site/live.sh` passed 71 checks.

### What 0.4.1 contains (merged after 0.4.0)

These pull requests, each reviewed by the other model (from `git log --first-parent v0.4.0..v0.4.1`; #116 and #167 landed inside #168):
#106, #116, #127, #132, #135, #136, #137, #141, #143, #144, #147, #150, #153, #154, #156, #160, #161, #162, #163, #164, #166,
#167, #168, #169, #170, #171, #172, #173, #174, #175, #176 and #177, plus the release pull request #182.
In short: headings in projects, the repeats dialog and repeating lists, seven more languages, drag and drop on every
list and to other apps, sidebar multi-select, spelling and Writing Tools, more AppleScript and link commands,
VoiceOver fixes, calmer lists, and Zonu resting while nothing happens (#143). The notes are under 0.4.1 in
`CHANGELOG.md`.

Sync stays off (`ON = false` in `sync/flag.blood`). #144 only lets a device take over the stream place it left
behind on the server.

## Open pull requests

| PR | Branch | State | Blocker | Next step |
| --- | --- | --- | --- | --- |
| #138 Quick Search: go elsewhere from a page title (16c) | `parity/16c-page-travel` | draft, mergeable | none; parked for the wind-down | merge `main`, full `blood test`, short look at the hand-merged `view/header.blood`, mark ready, merge. Then `parity/16d-scrolled-title` (no PR yet) |
| #180 Undo: outside change while typing (05d) | `parity/05d-undo-outside-2` | draft, not reviewed | needs an Astra review | Astra reviews head 2edc5601, then merge `main` |
| #181 Undo and Redo go to where the step happened (05c) | `parity/05c-undo-go-there` | draft, not reviewed | needs an Opus review; conflicts with #180 in `core/deeds.blood` and `docs/architecture.md` | Opus reviews head 1122fb48; whichever of #180 and #181 merges second needs a small merge by hand |
| #179 Assistant tools (29b) | `parity/29b-assistant-tools` | draft, conflicts with `main` | merge of `main`, then one review | resolve `script.blood` and `script_tests.blood` as the PR note says, add tools for repeats and headings, review |
| #60 Dock tile memory | `t3/zonu-dock-icon-reset-memory` | open, not draft | Astra review: hold. `drop_tile_pixels` uses a borrowed address after `display` returns; no safe-by-construction fix found | Leonard decides: ship with a macOS version gate and accept the residual risk, or leave the leak to Apple |
| #87 Sync engine in the background | `sync/stage2-engine` | draft, mergeable | conditional pass only (sync off); Leonard's decision on the split with #178 | see the sync steps below |
| #178 Joining with a copy of the same book | `sync/join-copies` | draft, conflicts with `main` | #87; partial review found an upgrade problem with sync off (unmarked waits can move to the Logbook early) | Astra finishes the review of c144fe15; decide the upgrade behaviour |
| #89 Encryption review fixes | `sync/stage2-crypto-fixes` | draft, conflicts with `main` | #87 | merge #87 and `main`, suites, Neon's last look |
| #145 Real-host tests | `sync/real-host-tests` | draft, stacked on #89's branch | #89 | merge #89's final head, Node tests, merge; do not delete #89's branch before this |
| #148 Older book restored, then Send | `sync/rollback-send` | draft, conflicts with `main` | #87 | merge #87 and `main`, full suites |
| #159 Many changes in a repeat | `sync/series-many-differences` | draft, conflicts with `main`, not reviewed | #87 | merge #87 and `main`, first review |
| #155 Connect sync to the app | `sync/stage3-runner` | draft, conflicts with `main` | #87 and #178; the fix for Astra's fifth look is not reviewed | review `a2ec080c..4c198763`, then merge #87, #178 and `main` |
| #8 Speed numbers on the website | `t3/ding-speed-benchmarks-on-the-website` | old draft, stacked on `t3/ding-speed-tools` | waits for Leonard (COS-13) | leave until he raises it |
| #2 iPhone test app | `t3/ding-iphone-test-app` | old draft | postponed until Leonard raises the hands-on test | leave |

Each parked PR has a status note at the top of its description.

## Branches that remain

| Branch | Why it stays |
| --- | --- |
| `main` | the trunk |
| `parity/05c-undo-go-there`, `parity/05d-undo-outside-2`, `parity/29b-assistant-tools`, `parity/16c-page-travel` | heads of open drafts #181, #180, #179, #138 |
| `parity/16d-scrolled-title` | pushed, no PR yet; follows #138 and conflicts with it in `tools/shot.blood` and `view/window.blood` |
| `parity/27c-pane-move-script` | pushed, no PR; chunk 27 window work |
| `parity/27-spike` | pushed, no PR; chunk 27 spike for several windows |
| `parity/11g-tag-drops` | pushed, no PR; the coordinator said it must never be merged as it is |
| `sync/stage2-engine`, `sync/stage2-crypto-fixes`, `sync/real-host-tests`, `sync/rollback-send`, `sync/series-many-differences`, `sync/stage3-runner`, `sync/join-copies` | heads of the open sync drafts |
| `sync/candidate` | what runs on sync.zo.nu; holds the resolution of files shared with #144 |
| `wip/sync-stage3-merge-notes` | notes for merging #87 and #178 into #155, plus Sync page texts in nine languages (seven machine-made and unread); not for merging |
| `t3/zonu-dock-icon-reset-memory` | head of #60 |
| `t3/ding-speed-benchmarks-on-the-website`, `t3/ding-speed-tools` | #8 and its base |
| `t3/ding-iphone-test-app` | head of #2 |
| `archive/2027-01-01/...` (125 branches) | saved copies of local-only work, detached commits, untracked files and leftover scratch, preview and design branches, pushed before cleanup so nothing was lost. Not needed for the work; delete them when Leonard agrees |

Merged branches were deleted on GitHub. Local branches were deleted once their commits were on GitHub.
Worktrees: only the main checkout `~/Developer/ding`, the deploy checkout `~/Developer/zonu-deploy-main`, and the two
unsaved old worktrees `~/.t3/worktrees/ding/t3-200dcdae-623b6965b7233fef` and `t3-47d3fc0a-70e6952c5db3fd4e` remain.
The untracked `docs/brand.md` in the first of those is kept there (Leonard has not decided whether to keep it) and is
also saved on `archive/2027-01-01/brand-md`. The untracked `site/Ding.dmg` in `~/Developer/ding` is an old build.

## Parity scorecard

`docs/parity/things3.md` still holds the recount from #134 (main `80a9e058`, 1 January 2027):
**729 rows: 298 present, 157 partial, 274 missing.** That is before the pull requests merged for 0.4.1, so it is
too low. No newer recount was made. Chunk 17 alone reports 19 more rows present (L-32, Q-16, P-58a to P-58d, K-18,
K-19, K-22, K-23, K-24, K-26, K-29, K-30, Q-14b, Q-16b, Q-17a, Q-18, M-01 for to-dos). **First job on resume: recount
the scorecard on current `main`.**

Top missing features, in priority order, as the chunks reported them (no verified cross-chunk list exists):

1. Recount, then take the P0 rows that are still partial or missing in the fresh scorecard. On the old scorecard these
   included project dates in the window (P-15, P-16), order by hand in Today (L-32a), typing the target in Move (Q-19a)
   and Space for a new to-do below the selection (K-02); check each against what merged.
2. Reschedule by dragging onto days and between Today and This Evening (L-34b, P1).
3. Copy and paste whole projects (K-13, K-14, P1).
4. Finish the parked drafts: #138 and #16d, #180 and #181, #179.
5. Removing the old repeat kind (12c), which waits for Leonard's yes.
6. Several windows: the pane-move script and three window questions (chunk 27).
7. Glass sidebar (M-26) and icon variants (S-20, needs full Xcode).
8. Drag tags onto to-dos (P-51a, P2) and sweep-select a range (M-02, P2).

Known small limits: after reordering in the sidebar with nothing selected, Undo deselects a to-do clicked since
(small fix in `App.end_turn`, `core/deeds.blood`); Move Here does nothing with copied projects or headings; swipes
work on to-dos only. Dragging was not tried by hand in the running window.

Open decisions for Leonard: English compact dates 22/12 or 12/22; whether "no old formats" includes the published
`zonu.json`; the Apple-events entitlement for the signed build (#162); #60 as above; the #87 split.

## Sync

Status: off in 0.4.1. #144 is in `main`. The rest of the chain is parked as drafts: #87 → #89 → #145, plus #178,
#148, #159 and #155. #87 has a conditional pass from Astra with sync off; its full `blood test` last passed on
d6b2de58, not on the final head 5a95e4b4.

Steps to finish the chain and turn sync on, in order:

1. Decide #87: merge it with sync off and treat its open findings as gates, or keep it out until Astra passes it
   outright. Merge `main` into it first and run the full `blood test`.
2. #89: merge #87's final head and `main`. Expect conflicts in `sync/sidecar.blood` and `sync/vectors/README.md`,
   plus files shared with #144, whose resolution is on `sync/candidate`. Run the suites, get Neon's last look, merge.
   Keep its branch until #145 is in.
3. #145: merge #89's final head, run the Node tests, merge. Then delete #89's branch.
4. #178: Astra reviews c144fe15. Decide its change that shows with sync off (a completed to-do that is imported or
   restored from the Trash goes straight to the Logbook).
5. #148 and #159: merge the new base, run full suites; #159 needs its first review.
6. Sync-file layouts: #148 and #178 both use layout 3 with different contents, #155 uses 4. Whoever merges later keeps
   every field and takes the next number.
7. #155: review `a2ec080c..4c198763`, merge #87, #178 and `main`, run the suites, get Astra's re-check, then try sync
   in a real window.
8. Close the gates in #87's note "Before sync is switched on": joining with copies of a book; two deletions in the same
   minute; notes lost when the one before is reopened; a double series when a repeating to-do becomes a template while
   another Mac completes it; a finish paired with the wrong day; conflicting series edits from three devices; old
   experiment records must never meet this version.
9. Outside the code: the Data Protection Keychain decision, a camera entitlement for scanning a number, the sync
   library bundled and signed, README and privacy texts, a cryptography review by someone who did not build it,
   server limits and spending caps, and a rerun of the real-host tests from `main`.
10. Set `ON = true` in `sync/flag.blood`, redeploy `zonu-sync` if the server changed, and release.

## Speed benchmark

The official speed benchmark for 0.4.0 and 0.4.1 has **not** run. It was skipped because the Mac was hot, and it needs
about an hour with nobody using the Mac and no agents building.

It also needs a script fix first. In `mac/speed_watch.m` (around line 377) the live input part clicks at y=120, which
on 0.4.0 and later hits the new Inbox heading, so it records zero completions. The checkbox moved to about y=174, and
changing only that click restored 8 of 8 completions in a scratch build. A global change would hit a different row on
0.3.0, so the fix must pick the click position per version (or find the checkbox) so 0.3.0 and the new version are
both measured correctly. The sidebar target also changed from All to Anytime (`plan_scroll` clicks "all" at 90, 193),
which needs the same per-version treatment. Fix it in its own pull request, have the other model review it, then run
the benchmark on an idle Mac and publish the numbers.

Earlier indicative numbers, measured on a busy Mac during the 0.4.0 suite, are not official: launch 238 ms (0.3.0) vs
274 ms (0.4.0 cut) at 40 items.

## Kickoff prompts

Parity coordinator (Claude Fable 5.2):

```
Resume Zonu parity work. Read docs/RESUME.md first. Leonard wants Things 3 parity with Zonu's own character, shipped fast, in parallel worktrees with one pull request each.
1. Recount the parity scorecard in docs/parity/things3.md on current main and open a PR with the recount.
2. Finish the parked drafts in this order: #138 (merge main, full blood test, look at view/header.blood, review), then parity/16d-scrolled-title; #180 and #181 (reviews by the other model; they conflict with each other); #179 (merge main, finish repeats and headings tools, review).
3. Then take the top missing features in docs/RESUME.md in priority order, in sizeable chunks.
Rules: implementation split between Claude Opus 5.6 high and GPT-6.3 Astra high, each reviewed by the other model; separate threads for implementing and checking; merge only reviewed, green, conflict-free PRs; slow tests run on the Mac, not GitHub; keep testing lean; every sizeable thread ends in a PR; delete merged branches and worktrees afterwards. Do not touch the sync PRs.
```

Sync coordinator (Claude Fable 5.2):

```
Resume Zonu sync. Read docs/RESUME.md, section "Sync", and the status notes on #87, #178, #89, #145, #148, #159 and #155. Sync is off (ON = false in sync/flag.blood) and stays off until every gate is closed.
Follow the steps in docs/RESUME.md in order, starting with #87: merge main into it, run the full blood test, and get Astra's verdict. Do not merge #87 without a clean review by the other model.
Rules: implementation by Claude Opus 5.6 high or GPT-6.3 Astra high, real-fault review by the other model (Neon may check encryption); separate threads for implementing and checking; each PR ends reviewed and mergeable; keep #89's branch until #145 is merged; join the sync-file layouts by hand, keeping every field. Report the gates still open before anyone proposes turning sync on.
```
