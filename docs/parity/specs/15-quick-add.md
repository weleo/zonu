# 15 · Quick Add (Quick Entry and Autofill)

Use the 15 IDs below to look up the Source column in [the comparison](../things3.md#quick-entry).
Magic Plus drag-to-place creation (`M-06`, `Q-13`, `Q-13a`, `L-34c`) is delivered in
[13 · Open a to-do in place](13-todo-in-place.md); this chunk completes the global Quick Add panel
and Autofill. The Find mode, title parsing, fallback rules and security bounds below are Zonu’s.

## Build order and split

Depends on 01 (keys, `mac/front.m` stub, `package.blood` `zonu_front_*` symbols), #74 (Markdown notes,
already on `main`), and for full fields on 06 (When & Deadline pickers), 09 (Move picker), 11 (Tag
picker & window) and 13 (checklist draft). Autofill is marked `apple-later`: develop with ad hoc
signing and verify Automation permission across two builds.

- **`core/` (portable).** Extend `core/bar.blood` to hold the full draft (title, note, checklist
  steps + blank draft, tag IDs, `when`, `due`, `remind`, `repeat`, destination list/area/heading,
  star, Autofill note payload, Find mode) without adding `ui.` or screen-point geometry. Reuse
  `core/caught.blood` and `core/markdown.blood` (`goes`) for link validation. Keep `App.update`’s
  existing `.Bar { act }` arm. Add English/German strings in 15’s block of `core/words.blood`.
  Replace the reservation `capture` in `core/keys.blood` with a row beside `quick` that depends on the
  channel in the same way (`⌃⌥Space` Stable, `⌃⌥⇧Space` Nightly, K-09).
- **`view/`.** Grow `view/quick.blood` into an auto-sizing floating card (moving `BAR_W`/`BAR_H`
  layout math out of `core/bar.blood`) that embeds 06’s When/Deadline pickers, 09’s Move popover,
  11’s Tag picker, 13’s checklist editor and #74’s Markdown note editor. Add Quick Add settings in
  `view/settings.blood`. Append named light/dark values only in `view/look.blood`.
- **`mac/` and host glue.** Implement `zonu_front_*` in `mac/front.m` and wrap it in a new `front.blood`
  (`extern service Front`, enabled in `main.blood`’s two service lists). Register a second global hotkey
  (`HOTKEY_CAPTURE = 2` beside `HOTKEY = 1`) in `host.blood`, with `call_by_key` and its `zonu_key_taken`
  clash check taking either. Add `NSAppleEventsUsageDescription` to `mac/Info.plist` (check channel wording
  in `mac/bundle.sh`) and top-edge drag movement in `mac/bar.m`. A later Developer ID build needs an
  entitlement for Apple Events, which `releases/archive.sh` refuses today: leave that to
  [the parked work](../things3.md#parked-waits-for-the-apple-developer-account).
- **Saved fields.** `#73` has no field for Quick Add’s default destination (Q-02f). First land
  `Prefs.quick_today: bool = false` (Inbox) in a small model PR per the
  [saved-file rules](../things3.md#additions-to-the-saved-file), with `core/repair.blood`,
  `docs/data-format.md` and a sync number beside #82’s other settings. Autofill needs no switch of its
  own (Q-05a): clearing its shortcut in Settings → Shortcuts turns it off. No separate Helper app either,
  since unsandboxed Zonu asks the other apps itself.

## Panel behaviour and saving

See [Quick Entry](https://culturedcode.com/things/support/articles/2249437/) and the
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for Q-01b, Q-02f and Q-03.

- **Floating panel & drag (Q-01b).** Opens as an `NSPanel` over any app without activating Zonu’s
  main window (`host.blood:quick_window`), positioned at `quick_spot` on the pointer’s display.
  Dragging the top strip moves the panel freely, clamped to the screen’s visible frame; exact
  cross-session position memory in Things 3 is [unverified] (keep position while open, reset to
  `quick_spot` on fresh summon). Grow smoothly within 200 ms (instant with Reduce Motion) as fields
  expand, capping height to the visible screen with internal scroll.
- **Default destination (Q-02f).** Settings → General chooses **Inbox** (default) or **Today**. When
  set to Today, a fresh draft starts with `when = .Some(.Day { day: today, evening: false })` and
  files into the global loose list unless a project or area is chosen.
- **Saving & dismissing (Q-03).** ⌘Return or clicking **Save** commits the to-do (one 05 undo step),
  closes the panel and returns keyboard focus to the prior app (`want_back = true`). Return in the
  title saves when no popover or tag hint is open and the note/checklist are empty; Return in notes
  inserts a newline; Return in a checklist adds the next step. Refuse to save a completely empty
  draft. Escape closes the innermost popover first, then discards and closes. Losing focus or
  pressing the summon hotkey again hides the panel while preserving the unsaved draft.

## Fields and shortcuts in the panel

See [Quick Entry](https://culturedcode.com/things/support/articles/2249437/),
[Moving items](https://culturedcode.com/things/support/articles/9651894/) and
[Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) for Q-02–Q-02e and Q-03b.

| Rows | Keys / controls | Behaviour in Quick Add |
| --- | --- | --- |
| Q-02 | Note area, ↓ from title, ⌃⌘Space | Full #74 Markdown editor (`core/markdown.blood`, `view/note.blood`) with formatting shortcuts, clickable links and macOS emoji picker. ↑ on the first visual line returns to the title. |
| Q-02a | ⇧⌘T, ⌃⌘T, `#tag` in title | Opens 11’s tag picker inside the panel; ⌃⌘T opens the Tags window and returns focus to Quick Add on close. `#word` autocomplete works in the title. |
| Q-02b | ⌘S, ⌘T, ⌘E, ⌘R, ⌘O, ⌃]/⌃[ | Opens or applies 06’s When popover (Today, This Evening, calendar, typed dates, Someday, Reminder, Clear). |
| Q-02c | ⇧⌘D, ⌃./⌃, | Opens or applies 06’s Deadline popover independently of When. |
| Q-02d | ⇧⌘C, ⌘⌫ in step | Starts 13’s inline checklist; ⌘⌫ removes the focused step, multiline paste splits into steps. |
| Q-02e | Destination button, ⇧⌘M | Shows current target (`Inbox` or `Today`), opens 09’s searchable Move popover (areas, projects, unarchived headings, or New Project on the spot). New project + to-do commit on Save. |
| Q-03b | Main-window keys + ⌘N / ⌘F | Routes `core/keys.blood` shortcuts (honouring Classic and overrides) directly to the draft. ⌘N / ⌘F still toggle Add vs Zonu’s Find mode. |

**Zonu accents.** Keep Quick Add’s **Find mode** (`⌘F` from any app), importance star button, live
purple English/German date and repeat parsing in the title (`core/quick.blood`), hotkey clash warning
(`mac/bar.m`) and Nightly channel separation. Per the taken decision, dates typed in the title keep
Zonu’s current Deadline (`due`) behaviour; explicit When and Deadline pickers work independently, and
waving away parsed text keeps literal wording. Typed repeats stay enabled (Zonu’s T-104 advantage).

## Quick Entry with Autofill

See [Quick Entry](https://culturedcode.com/things/support/articles/2249437/),
[Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for Q-05, Q-06, Q-06a, Q-06b
and K-09.

- **Hotkey (Q-05, K-09).** `capture` (`⌃⌥Space` Stable, `⌃⌥⇧Space` Nightly, changeable in Settings →
  Shortcuts with `zonu_key_taken` warning) queries the frontmost app before opening Quick Add, places
  a link to the current item in the note, and focuses the empty title so the user types the action.
  Without a shortcut it is off. When nothing can be read, the panel opens as plain Quick Add.
- **Supported sources (Q-06, Q-06a, Q-06b).** Query `NSWorkspace.frontmostApplication` via bounded
  Apple Events (≤ 500 ms timeout, never blocking the render loop):
  - **Safari and the browsers the Mac notes name** (one script for those built on Chromium): active tab
    URL + title formatted as `[Title](url)` (or bare URL if untitled).
  - **Apple Mail:** selected message subject + `message://` deep link (opened by #74’s `.Open`).
  - **Finder:** selected file/folder `file:///` link(s) (revealed by #74’s `.Show`).
  - **Mail, note & research apps** (MailMate, DEVONthink, Obsidian, NetNewsWire, Drafts, etc.):
    standard Apple Events where exposed. What each app offers is [unverified]. Unsupported apps or a
    denied Automation permission still open Quick Add, with a hint that blocks nothing.
- **Security & automation.** Check every captured URL with `core/markdown.blood:goes` and by the rules of
  `core/caught.blood`: allow only safe schemes (`https`, `http`, `message`, `file`, `zonu`,
  `zonu-nightly`, `things`, `obsidian`), reject everything else and any URL with
  bidi or control characters, never repair one. Strip those characters from titles, escape Markdown
  brackets and parentheses there, and cap the note at 10,000 characters. Leave `core/command.blood`
  (A-22) and `core/script.blood` (A-111a, A-111b) to 18 and 19, which fill these fields once 15 lands.

## Acceptance checks

Test full-draft save/cancel/focus-loss preservation, Inbox vs Today default destination, title-date
Deadline + independent When/Deadline pickers, creating a project inside Quick Add’s Move popover and
canceling without leftovers, Autofill link sanitization (hostile titles, forbidden schemes, timeouts,
denied Automation permission), dual-hotkey clash warnings, and light/dark renders via
`blood run --release zonu.quick_shot.main -- DIR` in a scratch home.
