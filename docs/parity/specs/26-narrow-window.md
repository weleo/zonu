# 26 · Narrow window and window memory

Use the 9 IDs below to look up the Source column in [the comparison](../things3.md#slim-mode).
Per decision 10, Zonu calls Things 3’s Slim Mode simply a narrow window (no coined name).
Minimum width bounds, `window.json` layout, toolbar composition and swipe arbitration below are Zonu’s.

## Build order and split

Depends on 13 (removes `DETAIL_W = 340.0` right panel so the window can narrow below 900 pt) and 16
(retires the 200 pt title-bar search field in favour of Quick Find and adds `⇧⌘O` / page-title
Navigation popover). Runs **before** 24’s final pass and 27 (Several windows).

- **`core/` (portable).** Add `core/window_state.blood` (no `ui.` or screen points — logical frame
  numbers, sidebar width, visibility flags, last `Place`, toolbar context/availability rules and
  serialization ready to hold `windows: Vec<...>` in 27). Keep one nested message and short arm in
  `core/app.blood`, and English/German strings in 26’s block of `core/words.blood` (line 816).
  Update `core/menu.blood` (`.ToggleToolbar` in View menu, alongside `.ToggleSide`) and
  `core/settings.blood` (General checkbox for `S-07`).
- **`view/`.** Update `view/window.blood` (variable sidebar width with edge resize handle, narrow
  window layout down to Slim Mode minimum, title-bar compaction), `view/tools.blood` (contextual
  bottom toolbar matching Things 3 + Zonu’s Add/drag, Scene/Sort/Print access and hover tooltips),
  `view/page.blood` (adjust bottom padding `LIST_END` and click-blocker `cover("tools")` when
  toolbar width changes or toolbar is hidden), `view/popups.blood` (undo toast offset when toolbar
  is hidden) and `view/settings.blood` (`S-07` checkbox). Append named light/dark values only in
  `view/look.blood`. Motion stays within 200 ms; navigation is instant.
- **`mac/` and host glue.** Extend `mac/title.m` with frame read/write (`NSWindow.frame`), live
  move/resize notification -> `zonu_wake()`, full-screen/tiled state check (`NSWindowStyleMaskFullScreen`
  and macOS Sequoia/Stage Manager tile detection) and two-finger horizontal trackpad gesture
  forwarding for `Q-20b`. Because `package.blood:8` lists `zonu_slim_title`, `zonu_title_size` and
  `zonu_system_color` explicitly, add the new `zonu_win_*` symbols to `package.blood` and
  `host.blood:Mac`. Lower `MIN_W` in `host.blood:142` (from `900.0`) and wire `window.json` load/save
  in new `window_store.blood` (mirroring `shortcuts.blood`).
- **Keys (`core/keys.blood`).** Keep `sidebar` (`⌘/`, K-47; Classic `⌘1`/`⌘2`). Promote reserved
  `later("toolbar", "t", 5)` (line 175) to an active View-menu row `toolbar` (`⌥⌘T`, K-48, active in
  both Default and Classic, changeable in Settings → Shortcuts). Tooltips (`Q-26a`) read
  `a.keys.map.get(id).caps(a.lang)` live so changed shortcuts and Classic bindings always match.
- **Saved fields & sync.** Do **not** add window geometry, last place or chrome toggles to `Book.prefs`:
  `Prefs` is `Copy` (cannot grow to 27’s multi-window list), unknown keys in `Book.prefs_more` are
  synced by `sync/extensions.blood`, and frequent resize/move saves would dirty `zonu.json` and burn
  backup slots. Keep `Prefs.side_hidden` intact (never remove it per `docs/data-format.md` rule 1)
  and mirror it into a new atomic, device-local `window.json` beside `zonu.json` (like
  `shortcuts.json`, excluded from backups, exports and sync). Nothing is parked for the Apple
  developer account.

## Narrow window, sidebar resizing and tiling

See [Sidebar](https://culturedcode.com/things/support/articles/3238254/),
[Features](https://culturedcode.com/things/features/),
[Stage Manager post](https://culturedcode.com/things/blog/2022/10/things-for-ipados-16-and-macos-13/),
[3.21 post](https://culturedcode.com/things/blog/2024/09/things-for-the-latest-os-releases/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/) for Q-20–Q-20b, Q-22 and S-07.

- **Narrow window & minimum sizes (Q-20, Q-22).** Once 13 removes the right panel and 16 retires the
  inline search bar, lower the main window minimum size from `900 × 520` to **`360 × 420` pt** when
  the sidebar is hidden and **`560 × 420` pt** when the sidebar is visible (exact Things 3 pixel
  minimums are [unverified]; scale with `a.scale()` clamped to visible display in `host.zoom`).
  Full screen, Split View, macOS window tiling and Stage Manager all work smoothly down to `360 pt`,
  with 13’s in-place card reflowing cleanly to the page width and 16’s clickable page title + `⇧⌘O`
  providing full list navigation without a sidebar.
- **Drag the sidebar’s edge (Q-20a).** Dragging the divider along the right edge of the sidebar
  (8 pt hit strip, horizontal resize cursor) resizes the sidebar continuously between **`180` pt and
  `360` pt** (default `SIDE_W = 234.0` pt, exact Things 3 bounds [unverified]). Pulling the divider
  past `< 110` pt snaps the sidebar closed; dragging inward from the window’s left edge (≤ 10 pt
  strip) when closed pulls it back open. Double-clicking the divider resets to `234` pt. If the
  window is narrowed below `560` pt while the sidebar is open, auto-hide the sidebar into narrow
  mode (and restore it if widened back in the same drag, [unverified]).
- **Preserve window width when resizing sidebar (S-07).** Checkbox in Settings → General (default
  **off**, matching Things 3’s Slim Mode feel where hiding the sidebar shrinks the window’s left
  edge to a narrow list; [unverified] default on macOS). When **off**: hiding/showing or dragging
  the sidebar grows or shrinks the window’s outer width (keeping the list’s content width and right
  edge anchored, clamped to the current display’s visible frame). When **on**: the outer window
  width stays fixed and the list content area expands or contracts. Full-screen, Split View and
  system-tiled windows **always** preserve their tile width regardless of this setting.
- **Two-finger swipe for the sidebar (Q-20b).** Two-finger horizontal trackpad swipe left hides the
  sidebar; swipe right shows it (≤ 200 ms slide, instant with Reduce Motion). Arbitration shared
  with 16 (`M-04`) and 17 (`M-01`/`M-02`): swipes starting directly over a closed selectable to-do
  row belong to 17; swipes over the sidebar, page header or empty list background toggle the sidebar
  (`Q-20b`), and a left-edge swipe right while the sidebar is already visible pops 16’s Back stack.

## Window memory (Q-21d)

See [Mac notes](https://culturedcode.com/things/support/articles/1100684/).

- Persist `{ frame: { x, y, w, h }, side_w, side_hidden, toolbar_hidden, preserve_width, place }` in
  `window.json` (debounced 400 ms after move/resize/navigate, flushed on quit).
- On launch, restore the saved frame clamped into the visible frame of the display with the largest
  overlap (falling back to the main screen’s centered `1180 × 760` if disconnected or invalid),
  restore sidebar width/visibility and toolbar visibility, and open the last `Place` (falling back
  to `Today` or `Inbox` if a saved project/area was deleted or trashed). Never restore ephemeral
  modals, popovers or search queries. Full-screen state follows macOS session restoration.

## Contextual bottom toolbar and tooltips (Q-26, Q-26a, K-48)

See [Moving items](https://culturedcode.com/things/support/articles/9651894/),
[Quick Find update](https://culturedcode.com/things/blog/2019/12/the-quick-find-update/),
[Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/).

- **Buttons & adaptation (Q-26).** Replace the fixed 4-button bar in `view/tools.blood` with a
  contextual bottom bar whose buttons adapt to the current place, selection and window width:
  - **Normal browsing:** **New To-Do** (`+`, keeping 13’s Magic Plus drag-to-place), **New Heading**
    (shown inside open projects only, `10`), **When** (`⌘S`, enabled with selection), **Move**
    (`⇧⌘M`, enabled with selection), **Quick Find** (`⌘F`), and **More** (`•••`).
  - **Zonu accents kept in More:** Zonu’s **Sort**, **Wallpaper (Scene)**, **Print** and list/selection
    actions live cleanly in `More` (with Sort promoted beside More when wide enough in reorderable
    lists). In **Trash**, show **Put Back** (when selected) and **Empty Trash** instead of creation
    buttons; in **All Projects**, show **New Project** (`L-18b`).
  - **Narrow width:** Below `440` pt, drop text labels to icons only and fold secondary buttons into
    `More`, always keeping **New To-Do (`+`)**, **Quick Find** and **More** reachable.
- **Show / hide toolbar (K-48).** `⌥⌘T` or View → Show/Hide Toolbar toggles the bar (≤ 200 ms,
  persisted in `window.json`). When hidden, remove the click-blocker `cover("tools")`, reclaim
  `LIST_END` bottom padding in `view/page.blood`, and drop the undo toast to `bottom: TOOLS_GAP`.
- **Tooltips with live shortcuts (Q-26a).** Hovering any toolbar button for 500 ms shows a compact
  light/dark tooltip naming the action and its current shortcut from `a.keys.map` (e.g. `When  ⌘S`,
  omitting the chord when unbound). Dismiss immediately on click, drag, scroll or key press.

## Acceptance checks

Test `window.json` atomic save, corrupted-file fallback, disconnected-monitor clamping and deleted
`Place` fallback; sidebar drag clamping (`180`–`360` pt), snap-close (`< 110` pt) and `S-07`
preserve-width on vs off (including full-screen/tiled lock); `⌥⌘T` toggling padding, toast offset
and click-blocker; tooltip shortcut updates after changing keys or switching to Classic; and
`view/fits_tests.blood` + `zonu.shot.main` renders at `360 × 520` (narrow, card open), `560 × 520`
(sidebar open) and `1180 × 760` in light, dark and `.Long`.
