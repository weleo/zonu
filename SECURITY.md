# Security

## Reporting a vulnerability

Please report security problems privately, not in a public issue:
[**Report a vulnerability**](https://github.com/weleo/ding/security/advisories/new). Only you and the maintainer see the report,
and it is where the fix is worked out with you (GitHub calls this
[private vulnerability reporting](https://docs.github.com/en/code-security/security-advisories/guidance-on-reporting-and-writing-information-about-vulnerabilities/privately-reporting-a-security-vulnerability)).

Helpful to know:

- the version of Ding, from its settings under About, and the version of macOS
- what an attacker needs, and what they get
- the steps, or a small file that shows it. Please make one up instead of sending your own to-dos.

Ding follows responsible disclosure: please keep the problem to yourself until a fixed version is out. You are credited in the
advisory and the changelog, unless you would rather not be. Ding is made by one person, so there is no bounty and no guaranteed time to answer.

## Supported versions

Fixes go into the next release. Supported are the newest stable Ding on [its website](https://ding-gules.vercel.app) and, once there are nightlies,
the newest Ding Nightly. A version with a problem can be withdrawn: the download then leads to the one before. Neither app updates itself or
looks for updates.

## What Ding touches

This may help to judge what matters:

- Ding has no network client and no account. It opens links in your browser and mails in your mail app, and only when you ask it to.
- It keeps your to-dos in a file that is not encrypted, `~/Library/Application Support/Ding/ding.json`
  (Ding Nightly: `Ding Nightly/ding.json` beside it). Any program that runs
  as you can read it. That is known and not a vulnerability of its own.
- Input that Ding didn't write: that file, pasted text, dropped files, pictures of which it makes previews, and links in notes
  and comments.
- The disk image is not notarised, so macOS can't check who made it. Compare the checksum on the website.
