# A nightly every night

**Keep automation off.** Use `./releases/release.sh publish nightly` by hand. Signed updates require a person
to approve the signature. The examples below predate signed updates and must never receive signing keys.

Both ways run that same command. Each night with something new on `main` they publish a nightly, and push one
commit to `main` that changes only `releases/releases.json`. Switching either on means allowing that. The pages of the
website stay as they are; see `../README.md`.

|                      | On a Mac of our own (`run.sh`, `nu.zo.nightly.plist`)   | On GitHub's Macs (`github.yml`)                          |
| -------------------- | ------------------------------------------------------------ | -------------------------------------------------------- |
| Cost                 | nothing                                                      | about $0.31 a night, $9.50 a month if `main` changes daily. $12 a month are included |
| Works when           | it's on, online, and somebody is logged in. Asleep at 4:10, it runs when it wakes up | always, though GitHub may start late or skip a night when it's busy |
| Takes                | under a minute                                               | about 5 minutes, estimated                               |
| Has to be trusted with | nothing new: Vercel and GitHub are logged in already       | a Vercel token, kept as a secret on GitHub               |
| Gets in the way      | Zonu Nightly opens three times for 6 seconds, perhaps just as you open the Mac, and it disturbs a speed measurement | no |
| If it fails          | a line in `~/.zonu-releases/nightly.log`, which nobody reads by themselves | GitHub sends a mail                    |
| Tried                | the command, yes. The timer, no                              | no                                                       |

**Recommended: by hand for the first few, then the Mac.** It costs nothing, and it's the machine this is known to work
on. GitHub is the better place once a night without a nightly matters, or once the repository is public: its standard
Macs cost nothing then.

## Where the numbers come from

Measured on 30 December 2026 on a Mac with 18 cores: checks, 443 tests, build and disk image take 18 to 26 seconds, and
125 to 135 seconds of processor time. Starting the app takes another 25 seconds.

GitHub's `macos-15` has 3 cores of an M1. The same work should take 1 to 2 minutes there. Fetching Blood (140 MB) and
the Vercel tool, the starts and the upload bring it to roughly 5. A minute of Mac costs
[$0.062](https://docs.github.com/en/billing/reference/actions-runner-pricing) in a private repository, rounded up for each
job, so 5 minutes are $0.31. The look at whether there is anything new takes a minute of Linux. Even at 6 minutes every
night it stays within the [$12 a month](https://docs.github.com/en/billing/concepts/product-billing/github-actions) that
GitHub Free includes, as long as nothing else uses them; at 10 minutes it wouldn't. Without a payment method GitHub then
stops instead of charging.

Blood 0.0.26 has a build for these Macs and an [action](https://github.com/anomalyco/blood/blob/v0.0.26/docs/releasing.md)
that installs it. Whether Zonu builds there, and whether its window opens there, only a first run will tell.

## Before switching either on

- **One place at a time.** The lock that keeps two deployments apart works on one Mac. Between two there are a few seconds
  in which one can undo the other, so they need a lock in common first.
- **The image has to survive.** If the upload fails after a nightly is recorded, its image is only where it was built. On
  GitHub's Macs it is gone then, and nothing can be published until that version is dropped by hand. It has to be kept
  somewhere else before it is recorded.

## Switching it on: a Mac

    cd ~/Developer/zonu && git pull
    sed "s|REPOSITORY|$HOME/Developer/zonu|" releases/nightly/nu.zo.nightly.plist > ~/Library/LaunchAgents/nu.zo.nightly.plist
    git clone https://github.com/weleo/zonu.git ~/.zonu-releases/repository
    cp -R site/.vercel ~/.zonu-releases/repository/site/
    launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/nu.zo.nightly.plist

Once right away: `launchctl kickstart gui/$(id -u)/nu.zo.nightly`. Off again:
`launchctl bootout gui/$(id -u)/nu.zo.nightly`, and remove the file from `~/Library/LaunchAgents`.

## Switching it on: GitHub

1. Create a token at Vercel, and store it on GitHub under Settings → Secrets and variables → Actions as `VERCEL_TOKEN`.
   `VERCEL_ORG_ID` and `VERCEL_PROJECT_ID` are the two numbers in `site/.vercel/project.json`.
2. Copy `github.yml` to `.github/workflows/nightly.yml` on `main`. It then runs every night at 7:23 UTC, and at once with
   "Run workflow".

Off again: "Disable workflow" on the same page.
