# Before and after going public

What has to happen before this repository is public, and what follows. State of 30 December 2026.

**Who**: *us* means in a pull request; *Leonard* means a decision, an account or a setting only he can change.
**Status**: done · open · waiting (for another branch) · decide.

## Must fix before public

| | Item | Status | Who |
| --- | --- | --- | --- |
| 1 | Licence: MIT, in `LICENSE`, named in the README | done | us |
| 2 | Third-party notices for Blood, what it contains, and the fonts | done | us |
| 3 | Scan the full history of every ref for secrets | done, once more on the day | us |
| 4 | Look at every picture in the history for private details | done, once more for new ones | us |
| 5 | Link preview without a picture of unknown origin | done | us |
| 6 | The same picture (`alpenglow.webp`) is still in the history, on the branch `t3/website-visual-refresh` and in pictures of pull request 3. Does Leonard know where it came from, and may it be passed on? If not, whether to publish with this history | decide | Leonard |
| 7 | Contact for the code of conduct: replace "contact to be named before launch" in `CODE_OF_CONDUCT.md` | open | Leonard |
| 8 | What to do with `docs/parity.md`: keep it as a record, reword it or move it | decide | Leonard |
| 9 | Read all pull requests, comments and branch names once as a stranger would: they become public too. Delete branches that are done | open | Leonard |
| 10 | Build from a clean clone with the steps in `docs/building.md` | done, once more on the day | us |

## Should have at launch

| | Item | Status | Who |
| --- | --- | --- | --- |
| 11 | `LICENSE` and `THIRD_PARTY_NOTICES.md` inside `Ding.app` or the disk image. The MIT, BSD and Unicode licences ask for their notices with every copy, also of the built app. Best done **before the next download is published** | open | us |
| 12 | `CHANGELOG.md` and `releases/README.md`. README and `docs/releasing.md` already link to them | waiting | us |
| 13 | First published speed numbers: README, "Speed", and `docs/benchmarks.md` | waiting | us |
| 14 | Remove "aren't on `main` yet" from `docs/releasing.md` and `docs/benchmarks.md` once they are | waiting | us |
| 15 | Link to the source and the licence on the website | open | us |
| 16 | Own domain. Then change it in `site/index.html`, `site/robots.txt`, `site/sitemap.xml`, `core/settings.blood`, the README and `docs/` | open | Leonard, then us |
| 17 | Notarisation: Apple Developer ID, then sign and notarise in `mac/bundle.sh`. Until then the README and the website explain the first start | open | Leonard, then us |

## On the day, in this order

These are settings on GitHub. None of them has been changed yet.

| | Step | Status | Who |
| --- | --- | --- | --- |
| 18 | Repeat 3, 4 and 10 with the state that goes public | open | us |
| 19 | Restrict pull requests: Settings → General → Features → the dropdown under "Pull requests" → **Collaborators only** ([GitHub Docs](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/enabling-features-for-your-repository/disabling-pull-requests)). Before going public if GitHub offers it by then, otherwise right after | open | Leonard |
| 20 | Make the repository public: Settings → General → Danger Zone → Change visibility | open | Leonard |
| 21 | Security contact: Settings → Advanced Security → Private vulnerability reporting → **Enable** ([GitHub Docs](https://docs.github.com/en/code-security/security-advisories/working-with-repository-security-advisories/configuring-private-vulnerability-reporting-for-a-repository)). `SECURITY.md` and the issue forms point there, and lead nowhere without it | open | Leonard |
| 22 | Secret scanning and push protection: on, same page | open | Leonard |
| 23 | Actions: Settings → Actions → General. Approval for all outside collaborators, read-only token, actions pinned to a full commit SHA | open | Leonard |
| 24 | Start the workflow **Check** with a push to `main` and read the result. It has never run: it is skipped while the repository is private | open | us |
| 25 | Protect `main`: Settings → Rules. Pull request and the check `check` required, no force pushes, no deletion | open | Leonard |
| 26 | Open the links in the README, the issue forms and the clone command in a private browser window | open | us |

## Can follow later

| | Item | Status | Who |
| --- | --- | --- | --- |
| 27 | Machine-readable SBOM (SPDX) with each release, made from `package.lock` | open | us |
| 28 | `SPDX-License-Identifier` lines in the source files | open | us |
| 29 | Run the checks on macOS 15 too, the oldest version Ding promises | open | us |
| 30 | Bit-for-bit reproducible disk image, so that anyone can compare a download with the source | open | us |
| 31 | Topics, a social preview and the website's address on the repository page. Turn off the empty wiki | open | Leonard |
| 32 | Open up for code: contribution guide, and how rights are handled | decide | Leonard |
