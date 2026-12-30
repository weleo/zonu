# Releasing

Zonu 0.2.0 went live at <https://zo.nu> on 30 December 2026. The old address, <https://ding-gules.vercel.app>, forwards there.
No nightly has been published yet. The app's only earlier version is [Ding 0.1.0](history/ding-0.1.0.md).

Before publishing a stable version, `./releases/release.sh publish stable vX.Y.Z` runs `./mac/bundle_test.sh` and
`./releases/release_test.sh` on the Mac. Either failure stops publication, including when resuming an interrupted release.
Nightlies and dry runs skip these suites.

There are two release channels, stable and nightly, with [semantic versioning](https://semver.org). What each of them is, and what comes when:

| What | Where |
| --- | --- |
| The channels, and how a version is built, checked, published and withdrawn | [releases/README.md](../releases/README.md) |
| Every version that can be downloaded, with size, SHA-256 and commit | [releases/releases.json](../releases/releases.json) |
| What changed | [CHANGELOG.md](../CHANGELOG.md) |

Zonu 0.2.0 has no update archive. Install the first update-capable version manually.
Nightly automation stays off. See [Update keys for Leonard](update-keys.md) for signing, backups and recovery.
