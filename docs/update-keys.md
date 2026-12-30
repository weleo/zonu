# Update keys for Leonard

Do this in person, once per channel, before turning on updates. Keep Nightly scheduling off.
Zonu and Zonu Nightly each trust two Ed25519 public keys, in this order.

1. The primary signs ordinary releases. Its private half lives in the signing Mac's Data Protection
   Keychain, restricted to the signer’s application identifier, with user presence required on each read.
   It cannot sync. Make a separate offline backup.
2. The recovery key can sign a release that replaces the primary. Its private half lives only in an
   offline keychain on another encrypted volume. Keep the two volumes apart.

The app, the website and Git get no private material. The signer moves a key between CryptoKit and
Keychain in memory. Never export a seed, pass a password on the command line, enable shell tracing,
or send anyone a private key. Decline unexpected prompts and never choose Always Allow.

## Prepare the signer

Review [the source](../tools/update_key.swift) and build it on the release Mac, outside the release
scripts. The ordinary build of this file can only check public keys, verify signatures and rehearse with
fresh keys held in memory. Only the build with `-D SIGNER` contains the Keychain commands. A script
run through the Swift interpreter cannot use them.

Register the explicit macOS app ID `nu.zo.update-key` with the same Developer ID team as Zonu. Get
its Developer ID provisioning profile. Use a team whose App ID prefix is its Team ID. Keep the profile
outside Git. Set `PROFILE` to its path and `ZONU_SIGN` to the Developer ID Application identity as in
[Releases](../releases/README.md). From the reviewed checkout, in a fresh shell, run these commands.
Stop on any error. They refuse to replace an existing installation.

```sh
set -eu
umask 077
app="$HOME/Applications/Zonu Update Key.app"
tool="$app/Contents/MacOS/update-key"
work=$(mktemp -d)
security cms -D -i "$PROFILE" > "$work/profile.plist"
team=$(plutil -extract TeamIdentifier.0 raw "$work/profile.plist")
plutil -extract Entitlements xml1 -o "$work/allowed.plist" "$work/profile.plist"
[ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.application-identifier' "$work/allowed.plist")" = "$team.nu.zo.update-key" ]
mkdir -p "$HOME/Applications"
mkdir "$app"
mkdir -p "$app/Contents/MacOS"
cp "$PROFILE" "$app/Contents/embedded.provisionprofile"
info="$app/Contents/Info.plist"
plutil -create xml1 "$info"
plutil -insert CFBundleIdentifier -string nu.zo.update-key "$info"
plutil -insert CFBundleExecutable -string update-key "$info"
plutil -insert CFBundlePackageType -string APPL "$info"
plutil -insert CFBundleName -string 'Zonu Update Key' "$info"
plutil -insert CFBundleVersion -string 1 "$info"
plutil -insert CFBundleShortVersionString -string 1.0 "$info"
rights="$work/rights.plist"
plutil -create xml1 "$rights"
/usr/libexec/PlistBuddy -c "Add :com.apple.application-identifier string $team.nu.zo.update-key" "$rights"
/usr/libexec/PlistBuddy -c "Add :com.apple.developer.team-identifier string $team" "$rights"
xcrun swiftc -O -target arm64-apple-macosx15.0 -D SIGNER tools/update_key.swift -o "$tool"
codesign --sign "$ZONU_SIGN" --options runtime --timestamp --entitlements "$rights" "$app"
codesign --verify --strict --verbose=2 "$app"
"$tool" check-signer
```

Check the Team ID against the one you expect. Keep the profile valid and rebuild after reviewing
any signer changes. The signer checks its own identifier, Developer ID, timestamp, hardened runtime
and exact entitlements. It has no debug or library validation exceptions.

## Prepare two removable volumes

Use Disk Utility to make two external APFS (Encrypted) volumes. Use separate strong passwords
in a password manager. On each volume use Keychain Access to make a dedicated, password-protected
file keychain called Zonu at the root. Verify that its filename is `Zonu.keychain-db`. Keep these
passwords separately too. Do not save them in the login keychain or make either keychain the default.
The tool checks that the mount is local, external and encrypted, opens only the named file keychain
and locks it again. The macOS APIs for movable file keychains are deprecated. Stop if this fails.

Before creating release keys, prove the complete procedure with a disposable signing identity and
separate test Mac, including denial of access, a second prompt on the next signature, backup, restore
on another Mac and recovery signing. These checks require a signed, provisioned tool and real media.

## Make and test the keys

Mount the two volumes. Adjust their names below. From the repository root, run this for stable, then
repeat with `channel=nightly`. Each command that makes a key refuses to replace one. Only public
keys go to the two temporary files. Check the requested operation and channel at each prompt.

```sh
set -euC
umask 077
tool="$HOME/Applications/Zonu Update Key.app/Contents/MacOS/update-key"
backup=/Volumes/ZonuBackup
recovery=/Volumes/ZonuRecovery
channel=stable
work=$(mktemp -d)
"$tool" create "$channel" > "$work/primary"
"$tool" backup "$channel" "$backup"
"$tool" create-recovery "$channel" "$recovery" > "$work/recovery"
cat "$work/primary" "$work/recovery" > "$work/pair"
"$tool" keys "$work/pair"
"$tool" test-backup "$channel" "$backup" "$work/pair"
"$tool" test-recovery "$channel" "$recovery" "$work/pair"
mkdir -p releases/updates
cat "$work/pair" > "releases/updates/$channel.keys"
```

If interrupted, `public CHANNEL` and `public-recovery CHANNEL VOLUME` recover the public lines.
Each test signs a new challenge with the corresponding offline key and verifies it with the public
line. Eject, reconnect and repeat both tests against the finished `.keys` file. Eject again and store
the volumes apart. Check that all four public keys differ. Review and commit only the two public
files at switch-on. For ordinary releases, leave both disks disconnected and use
[`release.sh`](../releases/README.md). Approve one signature only after checking the release.

## Loss or compromise

* **A lost Mac with a safe primary backup** can be replaced. Install the reviewed signer under the
  same team and app ID. Check the pinned public keys against a trusted copy. On the new Mac use
  `"$tool" restore "$channel" "$backup" "releases/updates/$channel.keys"`. This tests the backup
  before creating a new device-local item. Eject the disk.
* **A missing or compromised primary** calls for a replacement on a clean Mac. Create and back up
  a fresh primary, keep the old recovery line, test both and review the new public pair. Build a
  higher release with the new pair. Pass `--recovery=/Volumes/ZonuRecovery` to the release command so
  both old and new copies can verify it. Keep using recovery signatures for every publish, refresh
  and withdrawal while older installations need that transition. Check the channel, version, build
  and first 12 digits of the archive SHA-256 in the approval prompt, or confirm the absence of an offer.
  Recovery signing asks for authentication before opening the offline keychain. Eject after every use.
  A stolen key still works for copies that have yet to install the replacement. Warn affected users and investigate the Developer ID separately.
* **A lost recovery key** can be replaced in a higher release signed with the intact primary.
  If both keys are lost or untrustworthy, stop signing, tell users and distribute a fresh trusted
  build for manual installation. Withdrawing an offer cannot undo an installation.

## Ending support for a signing key

A Mac can miss the entire transition. Before each signature the release tool checks the intended key
against every listed update-capable version of that channel, including withdrawn versions. After signing,
it checks the actual feed with each pair of public keys. Deployment repeats the signature checks.

Nightly keeps only the latest seven builds, about a week at one build a day. Once a build leaves
the list, these checks no longer cover it. After changing the primary, keep signing Nightly
publishes, refreshes and withdrawals with the shared recovery key beyond that week so Macs
that missed the transition can still update.

If Leonard decides to leave a version behind, tell its users to install the new DMG manually.
For example, `./releases/release.sh refresh stable --abandon=0.3.0` permits just 0.3.0 to lose access
to this feed. Give the exact ledger version without a leading `v`, once for each incompatible version.
The tool rejects extra, missing and repeated names. The release commit records the exceptions for
redeployment of those same bytes. Each new signature requires a fresh decision. A later feed signed
with a shared recovery key can reach those installations again.
