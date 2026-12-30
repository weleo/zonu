# Releases

`releases.json` lists every version of Ding that can be downloaded, newest first. The website, its release page and
its changelog are made from it. `schema.json` describes each field and ends with sample data. Only the release scripts
write `releases.json`.

- `latest` says what `/Ding.dmg` and `/Ding-Nightly.dmg` serve. It never names a yanked version, and is `null` for a
  channel without one.
- `version` is the key. Newest first means by SemVer: `0.2.0-nightly.20270103+abc1234` stands above `0.1.0` and below
  `0.2.0`. What follows `+` doesn't count.
- `notes` always has all six lists. Stable versions need at least one line, nightlies don't.
- `url` never serves anything else. `/downloads/…` has the exact file with this `sizeBytes` and `sha256`.
- `benchmarks` is a path on the site (`/speed/`) or a full address, or `null`.
- `build` is the bundle's `CFBundleVersion`.
- The site also serves the file itself, as `/releases.json`.
- 0.1.0 has no tag: it was published before versions were tagged.
