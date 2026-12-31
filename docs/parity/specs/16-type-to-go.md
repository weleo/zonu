# 16 · Type to go and Quick Find

Use the 32 IDs below to look up the Source column in
[the comparison](../things3.md#type-travel-and-quick-find). Per decision 10, Zonu keeps Things 3’s interaction
model under plain names of its own (**Type to go**, **Quick Search** / **Schnellsuche**, **Go To** / **Gehe
zu**). Ranking weights, typo bounds and Zonu’s `/` commands below are Zonu’s.

## Build order and split

Depends on 03 (all `Place` targets), 04 (page title header slot, viewport scroll hooks) and gains
full coverage after 07, 08, 09, 10, 11 and 12 land their lists, projects, areas, headings, tags and
templates.

- **`core/` (portable).** Add `core/travel.blood` (no `ui.` or screen points) for Quick Find ranking,
  typo-tolerant matching, Recents, Back history snapshots, reveal-with-unfold plans, sidebar stepping and
  `A-85` place resolution. `core/search.blood` already finds words in titles, notes, checklists, comments
  and file names in one pass: split off a pass over titles for the popover, keep the full one for Continue
  Search and add the Trash. Reuse `zonu.search.fold`, `zonu.search.settings` and the `/` commands. Keep one
  nested message and short arm in `core/app.blood` and English/German text in 16’s block of
  `core/words.blood`.
- **`view/`.** Add `view/travel.blood` for the Quick Find and Navigation popover floating over the
  page. Update `view/window.blood` for printable-key Type to go, `⌘F`, `⇧⌘O`, `⌘←`/`⌘→`,
  `⌃⌥⌘↑`/`⌃⌥⌘↓`, PageUp/PageDown/Home/End and pull-down/title-click hooks, retiring the inline
  title-bar search box that replaces the page on the first keystroke. Append named light/dark values
  only in `view/look.blood`.
- **`mac/`.** No new native file is required; standard scroll/overscroll and keyboard events arrive
  through `ui`. If trackpad swipe-back (M-04) requires native gesture events not exposed by `ui`,
  keep it behind the same `core/travel.blood` Back action without blocking `⌘←`.
- **Saved fields.** None. Recents and Back history are per-session window state (ready for 27’s
  per-window split).
- **Keys (`core/keys.blood`).** Reuse `find` (⌘F); activate `navigate` (⇧⌘O, K-58), `forward`
  (⌘→, K-66), `back` (⌘←, K-67), `above` (⌃⌥⌘↑, K-72) and `below-list` (⌃⌥⌘↓, K-73). Bind fixed list
  scroll keys `fn↑`/`fn↓` (PageUp/PageDown, K-68/K-69) and `fn←`/`fn→` (Home/End, K-70/K-71) outside
  text fields. Honour Classic and overrides.

## Type to go, Quick Find and Recents

See [Quick Find](https://culturedcode.com/things/support/articles/2803584/),
[3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/),
[features](https://culturedcode.com/things/features/) and
[gestures](https://culturedcode.com/things/support/articles/2803582/) for Q-07, Q-08, Q-08b and M-03.

- **Type to go (Q-07).** Whenever no text field, inline editor, sheet, popover or IME composition is
  active and no `⌘`/`⌃`/`⌥` modifier is held, typing any printable character opens the Quick Find
  popover over the upper-center of the page with that character already entered. Exclude bare Space
  when 13’s insert-below owns it on closed rows.
- **Popover & pull-down (Q-08, M-03).** ⌘F or pulling down past the top of a scrolled-to-top list
  opens the same popover empty while leaving the current page visible behind it. Motion stays within
  200 ms; choosing a result navigates instantly. Escape or an outside click closes the popover and
  restores prior focus without altering the page.
- **Recents (Q-08b).** With an empty query, show up to 8 recently visited destinations (lists,
  projects, areas, tags and special lists, deduplicated, most recent first, omitting the current
  place). Pressing ⌘F then Return hops straight back to the last visited list.

## Matching, ranking and Continue Search

See [Quick Find](https://culturedcode.com/things/support/articles/2803584/),
[3.11 post](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/),
[Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for P-41, Q-09–Q-10a and
K-74–K-78.

- **Folding & typo tolerance (Q-09b).** Normalize via `zonu.search.fold` (case-, accent- and
  `ß`/ligature-insensitive). Allow one-character edit or adjacent transposition on tokens ≥ 3 chars;
  exact and prefix matches always outrank substring matches, which outrank fuzzy hits.
- **Initial results (ranked):**
  1. **Built-in lists & Settings (Q-09c).** Inbox, Today, Upcoming, Anytime, Someday, Logbook, Trash,
     Zonu’s Starred (when enabled/non-empty), plus `Settings` / `Preferences` / `Einstellungen` (opens
     the Settings window).
  2. **Special lists by name (Q-09d).** `Tomorrow` (`Tomo…`, K-74), `Deadlines` (`Dead…`, K-75),
     `Repeating` (`Repe…`, K-76), `All Projects` (`Proj…`, K-77) and `Logged Projects` (`Logg…`,
     K-78), matched in both English and German. 03 (#84) already lists them in the View menu.
  3. **Areas, projects, headings and tags (Q-09, Q-09a, Q-09b, P-41).** Active and later areas and
     projects, unarchived headings (showing parent project subtitle), and saved tags (with ancestry).
  4. **Open to-dos by title (Q-09).** Showing parent project or list subtitle.
- **Zonu accent — `/` commands.** Typing `/` suggests and completes Zonu’s search commands (`/today`,
  `/tomorrow`, `/week`, `/overdue`, `/completed`, `/starred`, `/notes`, `/files`), opening filtered
  results on Return. Search answers synchronously per keystroke, so no spinner (Q-10b) is needed.
- **Continue Search (Q-10, Q-10a).** Always offer **Continue Search** as the last row when text is
  entered. Activating it opens the full search results view scanning titles, **notes, checklists,
  comments and file names**, with open hits first, then dedicated **Logbook** (completed/canceled items
  and logged projects) and **Trash** sections below (Q-10a).
- **URL handoff (A-85).** Export `resolve_place(book, query, lang)` in `core/travel.blood` returning
  the top matching list, project, area or tag (never a to-do) for 18’s `show?query=`.

## Reveal, Navigation popover and Back history

See [Quick Find](https://culturedcode.com/things/support/articles/2803584/),
[Sidebar](https://culturedcode.com/things/support/articles/3238254/),
[Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for L-31b, Q-11, Q-24–Q-24b,
K-58, K-66–K-73 and M-04.

- **Open in place & unfold (Q-11, L-31b).** Choosing a list, project, area or tag opens it directly.
  Choosing a heading opens its project and scrolls to it. Choosing a to-do opens its home view (Today
  if active there, otherwise its project, area or Inbox; Logbook or Trash for logged/trashed hits),
  clears any tag filter that would hide it (11), unfolds Later Items (07) or Logged Items (08) when
  needed (L-31b), scrolls the row into view, selects and focuses it (exact open-card vs select-only
  behaviour on Mac Quick Find is [unverified]; selecting lets Return open immediately).
- **Navigation popover (K-58, Q-24b).** ⇧⌘O or clicking the page title (especially when the sidebar is
  hidden) opens the same popover populated with all built-in lists, special lists, areas and active
  projects in sidebar order; typing filters immediately.
- **Back history & headers (Q-24, Q-24a, K-66, K-67, M-04).** Every navigation (sidebar click, Quick
  Find, ⌘L Show in Project, clicking a project/area group header in Anytime/Someday/grouped Today,
  or Return/⌘→ entering a selected project row per K-66) pushes a snapshot `{ place, tag_filter,
  later_open, done_open, scroll_y, focus_id }` (capped at 50 entries). ⌘← (or left-edge trackpad
  swipe M-04 when not serving the sidebar) pops and restores place, tag filter, unfolded sections,
  scroll offset and surviving focus, skipping deleted targets. Keep ⌘→ for K-66 outside text fields.
- **Sidebar stepping & page scroll (K-68–K-73).** ⌃⌥⌘↑ and ⌃⌥⌘↓ step directly to the previous or next
  visible sidebar entry (skipping collapsed area children and hidden loose lists) without moving
  focus out of the list. Outside text fields, PageUp/PageDown (`fn↑`/`fn↓`) scroll the list by one
  viewport height and Home/End (`fn←`/`fn→`) jump instantly to the top or bottom.

## Acceptance checks

Test Type-to-go gating (never fires inside text fields, IME composition, modified chords or bare
Space on closed rows), ranking and 1-edit typo matching across English/German built-in and special
lists, Continue Search spanning notes/steps/comments/files/Logbook/Trash, reveal clearing tag filters
and unfolding Later/Logged sections, Back history restoring view state and surviving deleted lists,
`⌃⌥⌘↑`/`↓` skipping collapsed areas and loose lists, and latency on a 5,000-item book. Inspect
light/dark popover contrast and VoiceOver announcements via `zonu.shot.main` in a scratch home.
