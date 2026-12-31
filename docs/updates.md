# How Zonu updates

Zonu 0.2.0 gets its next version by hand. Starting at 0.3.0, only a build made with a Developer ID through
`ZONU_SIGN` has the library, public keys, menu and setting. The public release also needs Apple’s notarisation.
A copy without the updater will never start looking for it. Stable and Nightly have separate app identifiers,
settings, feeds and signing keys. Neither can install the other.

## What leaves the Mac

When **Settings → General → Update automatically** is on, Zonu checks after launch when due, then about daily.
It waits 30–90 seconds at first and retries after one, six and 24 hours on failure. After a relaunch, a download that
never finished is retried an hour after its check. Automatic requests avoid Low
Data Mode. The menu lets you check immediately. With updates off, checking and downloading require separate
clicks, and only **Restart to update** installs the download. Switching off cancels work and invalidates anything waiting.

The only update requests are HTTPS GETs to zo.nu for the channel feed and the offered archive. The server sees
the connection’s IP address, the time, the channel and the file requested. No book data, installed version, language
preference, cookie or identifier is attached. There is no tracking, user account, helper or privileged installer.

## What is trusted

1. The build embeds its channel, identifier, team, two public keys, build number and build time. Only that build’s
   library can be loaded. A missing function disables the check. Neither a feed nor an environment variable can
   choose the host, channel, signer or installation path.
2. Before a request, the worker checks the location, write access, same-volume swap support and a 200 MiB reserve.
   It also verifies the installed app. If that fails, Settings points to the website for a fresh copy.
   It uses `~/Library/Application Support/<bundle identifier>/Updates`, separate from the book. A missing
   `settings.json` means on. An unreadable one means off. A separate nonblocking lock serialises checks and installs.
3. The feed is `/updates/stable.txt` or `/updates/nightly.txt`, at most 64 KiB with no redirects. Its first line
   is `zonu-1 `, a Base64 Ed25519 signature and LF. CryptoKit verifies the bytes of `zonu update feed 1`, LF and
   the exact remaining bytes before the JSON is interpreted. Either the primary or the offline recovery key works.
   Use the retained recovery key to sign a transition that changes the primary. Keep signing with it while
   earlier builds need it to verify the feed.
4. Blood checks schema, channel, identifier, dates, cumulative withdrawals, build, version, minimum macOS and
   the exact versioned download URL. `seen.json` records the signed text and signature, issue and check times,
   preference change, the build offered and any refused build. A lower issue time, different text for the same time, a dropped
   withdrawal, or a feed predating the build fails closed. Feeds expire at 60 days even if signed for longer.
   No validity interval above 90 days is accepted. The clock cannot go below the build time.
   Only a fresh check can recover from a missing, damaged or retired-key receipt. It first removes staged
   offers from consideration, then starts with the build-time floor and requires a new signed feed. Actual
   read errors stop the check. Neither displaying a pending update nor installing it permits this reset.
5. URLSession callbacks own their memory until completion, even during cancellation. The archive is capped at
   32 MiB. Only the signed byte count and SHA-256 unlock Apple Archive decoding of that same memory snapshot.
   The signed `unpacked` and `entries` must exactly match regular-file bytes and the number of directories and
   files including `app`. The caps are 128 MiB and 4096 entries. The reader checks for cancellation per block,
   rejects links and special files, and ignores owners, flags, extended attributes and ACLs.
6. Security checks the complete app, nested code, Developer ID, team, notarisation, identifier, channel, build
   and version. It checks the named library against the team as well. Files are ordered, the disk is flushed
   and the app is renamed to `ready-N`. A partial extraction never has this name. A failed refresh keeps
   Restart to update available only if the previous receipt and both apps still pass verification. It does
   not extend the 26-hour confirmation window.

## Quitting

Closing the window leaves Zonu running. Quit signals cancellation without waiting. A clean book needs no rewrite.
Dirty or unflushed data must finish saving before replacement. A failed restart save keeps the window open.
A failed final save or a session that opened with a damaged, missing or inaccessible book prevents installation.
Zonu waits for any backup in progress and lets the backup worker check the final saved generation under its
usual rotation rules. The backup worker exits before the book lock is released. The updater never writes to the
book or its backups. Only after releasing the lock does Zonu wait up to two seconds for the update worker.
A timeout ends this process without installing.

With the update lock held, Zonu verifies the saved signature and checks that the offer was confirmed within 26 hours.
It verifies the installed and staged apps again, compares the running bundle and executable with their original
file identities and checks for other instances. An exclusive lock on the running executable prevents another cooperating
copy from starting during replacement. Blood’s `Fs.exchange` swaps directories in one step, with no delete or
copy fallback. Zonu checks both directory identities and verifies the installed app again. It reverses a failed
check only if the old bundle is still there.

An explicit restart passes both home overrides to Launch Services. Only a definite launch refusal with no other
process permits reversal and a remembered refusal. A slow or ambiguous launch leaves the new app in place.
After a successful swap the previous app remains under the staging name until cleanup. Cleanup moves old
copies to separate temporary directories before deletion. Each check retries leftover directories.
Locked files can remain there without preventing later updates. Zonu never clears file flags.

## Limits and release gates

A static feed cannot report a withdrawal instantly. A staged offer can still install for 26 hours after the last
confirmation. A Mac that missed the withdrawal can receive an older, still-valid feed until it expires. A withdrawal
already seen cannot be replayed while the saved record remains intact. Offline validation does not make a live
certificate revocation query. A process controlling this user’s files can erase local history or race a check.
No automatic reversal is safe once the new app may have used the book. Repair a bad release with a higher build.

Before enabling public updates, test a stapled, hardened pair on macOS 15 and the current macOS, including offline
signature checks, loading the library, genuine translocation, a standard user in Applications with App Management
unchanged, a slow first launch, permission retention, logout, shutdown and hard power loss in a disposable VM.
An ad hoc run cannot establish these. Review the code and test the offline key backup first.

Run `python3 -B tools/update-test/proof.py` on a logged-in test Mac. It builds scratch copies, binds the transport
to loopback and substitutes an ad hoc signing requirement in those copies alone. For warm launch measurements run
`python3 -B tools/update-test/proof.py --benchmark`, then `python3 -B tools/update-test/measure.py DIR` with its
printed scratch folder. The window timer uses Launch Services and the first on-screen window wider than 400 points.
