# Security

## Reporting a vulnerability

Please report security problems privately, not in a public issue:
[**Report a vulnerability**](https://github.com/weleo/zonu/security/advisories/new). Only you and the maintainer see the report,
and it is where the fix is worked out with you (GitHub calls this
[private vulnerability reporting](https://docs.github.com/en/code-security/security-advisories/guidance-on-reporting-and-writing-information-about-vulnerabilities/privately-reporting-a-security-vulnerability)).

Helpful to know:

- the version of Zonu, from its settings under About, and the version of macOS
- what an attacker needs, and what they get
- the steps, or a small file that shows it. Please make one up instead of sending your own to-dos.

Zonu follows responsible disclosure: please keep the problem to yourself until a fixed version is out. You are credited in the
advisory and the changelog, unless you would rather not be. Zonu is made by one person, so there is no bounty and no guaranteed time to answer.

## Supported versions

Fixes go into the next release. Supported are the newest stable Zonu on [its website](https://zo.nu) and, once there are nightlies,
the newest Zonu Nightly. A version with a problem can be withdrawn: the download then leads to the one before. Zonu 0.2.0 needs a manual download.
A build with automatic updates rejects downgrades. A fix for a withdrawn build has to have a higher build number.

## What Zonu touches

This may help to judge what matters:

- Zonu has no account. It opens links in your browser and mails in your mail app when you ask.
- Version 0.2.0 and builds without Developer ID make no update requests. Where **Update automatically** is present in
  Settings → General, it is on by default. Turning it off leaves only manual checks and downloads. HTTPS requests to zo.nu
  reveal the IP address, time, channel and requested file. They carry no to-dos, cookies or device identifiers.
  See [the update protocol and its limits](docs/updates.md), including the window for withdrawals.
- It keeps your to-dos in a file that is not encrypted, `~/Library/Application Support/Zonu/zonu.json`
  (Zonu Nightly: `Zonu Nightly/zonu.json` beside it). Any program that runs
  as you can read it. That is known and not a vulnerability of its own.
- Input that Zonu didn't write: that file, pasted text, dropped files, pictures of which it makes previews, links in notes
  and comments, and `zonu:///` links from other apps and websites.
- `zonu:///` links are off until you allow them. After that any of them can show a list or to-do or start a search. Adding and
  changing needs the token in `.zonu-links`, a file only you can read. It isn't encrypted either. See [Zonu links](docs/url-scheme.md).
- [Access for assistants](docs/assistant.md) is off until you switch it on. After that programs that run as you can read and change to-dos
  through a socket in Zonu's folder, with the token in `.zonu-assistant`. Zonu never listens on the network. What an assistant reads may leave the Mac with its conversation.
- The 0.2.0 disk image is not notarised, so macOS can't check who made it. Compare the checksum on the website.
