# 29 · Assistant access (CLI and local MCP server)

Use the 2 IDs below to look up the Source column in
[the comparison](../things3.md#ai-apps-mcp) (`S-17`, Settings for assistant access, is
folded into `A-133`–`A-135`; `A-135`, Cloud MCP server, is parked for sync/server).
IPC socket transport, `.zonu-assistant` gating, headless fallback, CLI subcommands and security
bounds below are Zonu’s.

## Build order and split

Depends on **18** (`core/command.blood`, `core/command_json.blood`, already on `main` via #70) and
**19** (`core/script*.blood`, already on `main` via #79). Follow the
[shared-file order](../things3.md#shared-files-and-how-to-stay-out-of-each-others-way): take
`core/command.blood` and `mac/bundle.sh` **after 19** and before 18/19’s later parameter extensions
for headings, tags and dates.

- **`core/` (portable).** Add `core/mcp.blood` (no `ui.` or screen points) implementing JSON-RPC 2.0
  framing, Model Context Protocol (`initialize`, `tools/list`, `tools/call`, `resources/list`,
  `resources/read`, `ping`) and tool schemas backed directly by `zonu.command` (`core/command.blood`,
  `core/command_json.blood` and `core/script*.blood`). Add `core/cli.blood` for argument parsing and
  human/JSON output formatting. Keep one nested message and short arm in `core/app.blood` (enable
  toggle), and English/German strings in 29’s block of `core/words.blood` (line 822).
- **`view/`.** Add an **Assistant Access** section in `view/settings.blood` (placed inside the
  existing `Links` tab — renamed **Automation** / **Automatisierung** — or as a dedicated tab if
  Settings `WIDE` is widened in 22, avoiding title-bar crowding at `WIDE = 520.0`). Mirror
  `view/settings.blood:160-191` (`links()`): master toggle (off by default), status/error line,
  copyable CLI binary path, and a **Copy Setup Prompt** button (`A-134`). Append named light/dark
  values only in `view/look.blood`.
- **Entry point, IPC & bundle glue.** Add `cli.blood` (`namespace zonu.cli`, `pub fn main()`) built
  into `Zonu.app/Contents/MacOS/zonu-cli` (`zonu-nightly-cli` in Nightly) by `mac/bundle.sh`. Add
  `assistant.blood` (IPC server + `.zonu-assistant` file I/O) polled by `main.blood`’s loop, woken
  by `zonu_wake()`. In `mac/bundle.sh`, sign `zonu-cli` inside-out with `codesign "${seal[@]}"`
  before signing `$app`, keep it a regular file (no symlinks, zero entitlements, within
  `releases/archive.sh`’s 128 MiB / 32 MiB bounds), and update `mac/bundle_test.sh`.
- **Saved fields & sync.** None in `zonu.json`. Store the enable switch in an owner-only private
  file `.zonu-assistant` (`0600`, `O_NOFOLLOW`, `nlink == 1`, `"on"` / `"off"`, absent = off) beside
  `zonu.json` — mirroring `.zonu-links` (`link.blood`) so backups, exports and sync never silently
  enable assistant access.

## Local MCP server and CLI (A-133)

See [Using AI Apps with Things (Beta)](https://culturedcode.com/things/support/articles/8842121/),
[Hi There MCP](https://culturedcode.com/things/blog/2026/12/hi-there-mcp/) and
[Mac notes](https://culturedcode.com/things/support/articles/1100684/).

- **Binary & subcommands.** Ship `zonu-cli` inside the app bundle (parallel to Things 3.26’s
  `Things3.app/Contents/MacOS/thingscli mcp`).
  - `zonu-cli mcp` — runs a local **stdio** MCP server (newline-delimited JSON-RPC 2.0 on
    stdin/stdout; logs only to stderr, never polluting stdout).
  - `zonu-cli <cmd>` (Zonu accent) — direct CLI access for scripts/terminals (`list`, `show`,
    `search`, `add`, `update`, `complete`, `cancel`, `delete`, `restore`, `version`, `--json`),
    respecting `ZONU_HOME` / `ZONU_NIGHTLY_HOME` automatically via channel stamping in `core/build.blood`.
- **Off by default & fail-closed.** Every `zonu-cli` invocation (CLI or `mcp`) checks `.zonu-assistant`
  in the resolved data folder; if absent or `"off"`, refuse with a clear error directing the user to
  Settings. No network listener (stdio + local Unix socket only).
- **Running app vs closed app (locking & IPC).** Because `store.blood` holds an exclusive lock on
  `.zonu.json.lock` while Zonu is open, `zonu-cli` uses one data-folder-scoped Unix domain socket
  (`.zonu-assistant.sock`, mode `0600`, verified owner UID via `getpeereid`):
  1. **Zonu running:** `zonu-cli` sends a length-bounded JSON request over `.zonu-assistant.sock`.
     `assistant.blood`’s `turn()` in `main.blood` checks `.zonu-assistant` + `zonu.link.busy()` +
     `zonu.link.Budget`, runs `zonu.command`, saves atomically (`home.save`), updates `App` +
     reminders + Services + undo (each write call is one 05 undo step), and replies.
  2. **Zonu closed (Zonu accent):** if no socket answers, `zonu-cli` acquires `Home.enter` (exact
     Stable/Nightly `.zonu-nightly` and `.zonu.json.lock` safety), loads `zonu.json`, runs pure
     `zonu.command` reads/writes, saves durably (`home.save(next, true)`), and releases the lock.
     UI-only actions (`show`, `window`, `selected`) return a structured “Zonu is not running” error
     rather than silently launching the GUI. (Exact Things 3 `thingscli` behaviour when Things is
     closed is [unverified].)
- **MCP tool surface.** Exact Things 3.26 MCP tool names and schemas are [unverified]; expose a
  compact, explicit set mapped 1-to-1 onto `zonu.command` (gaining headings, tags, When and repeats
  automatically as those chunks land in `core/command.blood`):
  - **Read:** `list_items` (Inbox, Today, Upcoming, Anytime, Someday, Logbook, Trash, Starred,
    special lists, project, area, tag, or current selection), `get_item`, `search_items`,
    `list_projects`, `list_areas`, `list_tags`, `get_settings`.
  - **Write:** `create_todo`, `update_todo`, `create_project`, `update_project`, `complete_item`,
    `cancel_item`, `delete_item` (moves to Trash — **never** exposes `empty_trash` to assistants),
    `restore_item`, `move_items`, `log_completed`, `batch_json` (reusing `core/command_json.blood`).
  - **App / UI (when running):** `show_view`, `open_quick_add`, `set_window` (position/size/sidebar,
    coordinating with 26 and 27), `update_settings` (safe allowlist only: `group_today`, `theme`,
    `text_size`, `week_start`, `next_steps`, `log`, `badge`; **never** lets an assistant toggle
    `.zonu-links`, `.zonu-assistant`, auth tokens or updater keys).
  - **Date rule:** explicit `when` and `deadline` tool parameters set `when` and `due` directly
    without re-parsing titles; an optional `parse_title` helper keeps the taken decision that dates
    typed in titles set Deadline (`due`).
- **Security bounds.** Enforce `core/command.blood` limits (strings ≤ 4,000 chars, notes ≤ 10,000,
  ≤ 100 steps, ≤ 250 items/batch, `core/command_json.blood` 256 KiB / depth 9 / duplicate-key
  rejection), `zonu.link.Budget` (250 writes / 10 s), 8 MiB response cap (`core/script.blood`),
  `O_NOFOLLOW` + `0600` on `.zonu-assistant` and `.zonu-assistant.sock`, and peer-UID verification.
  Never expose attachments’ file contents, backups, `.zonu-links` tokens or arbitrary shell/file ops.

## Set-up for assistant apps (A-134)

See [Using AI Apps with Things (Beta)](https://culturedcode.com/things/support/articles/8842121/).
Ship a concise `docs/assistant.md` guide (linked from Settings and `README.md`) with exact commands
and JSON snippets for **Claude Desktop**, **Claude Code**, **Codex CLI**, **Cursor** and **ChatGPT
Desktop**, using `/Applications/Zonu.app/Contents/MacOS/zonu-cli mcp` (and the Nightly path), plus
the one-click **Copy Setup Prompt** in Settings that instructs an assistant how to configure itself
for Zonu and notes that items read by an assistant enter that assistant’s conversation history.

## Parked for sync, server and Apple developer account

- **Cloud MCP server (`A-135`, parked `sync, server`).** Things 3.26’s remote write-only server
  (`api.culturedcode.com/mcp-beta`) requires a cloud service able to write to synced accounts.
  Zonu’s planned sync server is end-to-end encrypted and cannot read or write to-dos (`docs/sync.md`),
  so remote assistant capture stays parked for a separate design.
- **Apple developer account.** Local `zonu-cli` and Unix-socket IPC work under ad hoc signing with
  no entitlements. Notarization and Developer ID signing of the extra binary in `Contents/MacOS/`
  follow the existing `mac/bundle.sh` Developer ID path once the account is active.

## Acceptance checks

Test fail-closed gating when `.zonu-assistant` is absent/off/symlinked/group-readable, peer-UID and
`0600` socket checks, running-app IPC round-trip + undo + `Budget` rate limit + `busy()` rejection,
closed-app headless lock/save/unlock and Stable vs Nightly isolation (`ZONU_HOME`/`ZONU_NIGHTLY_HOME`),
JSON-RPC/MCP framing with malformed/oversized/duplicate-key payloads, refusal of `empty_trash` and
security-sensitive settings, and `mac/bundle_test.sh` verifying inside-out `codesign` and zero
entitlements on `zonu-cli`.
