# 29 · Assistant access (CLI and local MCP server)

Use the 2 IDs below to look up the Source column in
[the comparison](../things3.md#ai-apps-mcp) (`S-17`, Settings for assistant access, is
folded into `A-133`–`A-135`; `A-135`, Cloud MCP server, is parked for sync/server).
IPC socket transport, `.zonu-assistant` gating, CLI subcommands and security bounds below are Zonu’s.

## Build order and split

Depends on **18** (`core/command.blood`, `core/command_json.blood`, already on `main` via #70) and
**19** (`core/script*.blood`, already on `main` via #79). In
`core/command.blood` and `mac/bundle.sh` it goes **after 19**, one change at a time with 18’s and 19’s
later parameters for headings, tags and dates
([order](../things3.md#order)).

- **`core/` (portable).** Add `core/mcp.blood` (no `ui.` or screen points) implementing JSON-RPC 2.0
  framing, Model Context Protocol (`initialize`, `tools/list`, `tools/call`, `resources/list`,
  `resources/read`, `ping`) and tool schemas backed directly by `zonu.command` (`core/command.blood`,
  `core/command_json.blood` and `core/script*.blood`). Add `core/cli.blood` for argument parsing and
  human/JSON output formatting. Keep one nested message and short arm in `core/app.blood` (enable
  toggle), and English/German strings in 29’s block of `core/words.blood`.
- **`view/`.** Rename the `Links` tab to **Automation** / **Automatisierung** and put an **Assistant
  Access** section under its links section (decided: no further tab, `WIDE` stays 520; the German title
  needs 108 pt of 135). Both sections together are taller than the fixed page: let it scroll. Update
  `docs/url-scheme.md`, which names the Links page. Mirror `links()`: master toggle (off by default),
  status/error line, copyable CLI binary path, and a **Copy Setup Prompt** button (`A-134`). Append named
  light/dark values only in `view/look.blood`.
- **Entry point, IPC & bundle glue.** Add `cli.blood` (`namespace zonu.cli`, `pub fn main()`) built into
  `Zonu.app/Contents/MacOS/zonu-cli` (`zonu-nightly-cli` in Nightly) by `mac/bundle.sh`. Add
  `assistant.blood` (IPC server + `.zonu-assistant` file I/O) with a `turn` in `main.blood`’s loop, woken
  by `zonu_wake()` when a request arrives, never by a timer. `std.os` has `unix_listen_with_mode`,
  `unix_accept` and `unix_peer`: no native file and no dependency. In `mac/bundle.sh`, sign `zonu-cli`
  inside-out with `codesign "${seal[@]}"` before signing `$app`, keep it a regular file (no symlinks,
  zero entitlements, within `releases/archive.sh`’s 128 MiB / 32 MiB bounds), and update
  `mac/bundle_test.sh`.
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
  - `zonu-cli <cmd>` (Zonu accent) — the same from scripts and terminals, also through the running app
    (`list`, `show`, `search`, `add`, `update`, `complete`, `cancel`, `delete`, `restore`, `version`,
    `--json`), respecting `ZONU_HOME` / `ZONU_NIGHTLY_HOME` automatically via channel stamping in
    `core/build.blood`.
- **Off by default & fail-closed.** Every `zonu-cli` invocation (CLI or `mcp`) checks `.zonu-assistant`
  in the resolved data folder; if absent or `"off"`, refuse with a clear error directing the user to
  Settings. No network listener (stdio + local Unix socket only).
- **Only through the running app.** Zonu is the one writer of `zonu.json` and holds its lock while it
  is open. `zonu-cli` reaches it over one Unix domain socket in the data folder
  (`.zonu-assistant.sock`, mode `0600`, the peer’s UID checked). A socket’s path may have 103 bytes on
  macOS: with a longer `ZONU_HOME` say so and stay off.
  1. **Zonu running:** `zonu-cli` sends a length-bounded JSON request over `.zonu-assistant.sock`.
     `assistant.blood`’s `turn()` in `main.blood` checks `.zonu-assistant` + `zonu.link.busy()` +
     `zonu.link.Budget`, runs `zonu.command`, saves atomically (`home.save`), updates `App` +
     reminders + Services + undo (each write call is one 05 undo step), and replies.
  2. **Zonu closed:** every command and tool returns a structured “Zonu is not running” error. The tool
     neither opens `zonu.json` itself nor starts the app. A second writer would miss backups,
     reminders, undo and sync. What `thingscli` does when Things is closed is [unverified]; access to
     a closed Zonu can follow later as its own change.
- **MCP tool surface.** Exact Things 3.26 MCP tool names and schemas are [unverified]; expose a
  compact, explicit set mapped 1-to-1 onto `zonu.command` (gaining headings, tags, When and repeats
  automatically as those chunks land in `core/command.blood`):
  - **Read:** `list_items` (Inbox, Today, Upcoming, Anytime, Someday, Logbook, Trash, Starred,
    special lists, project, area, tag, or current selection), `get_item`, `search_items`,
    `list_projects`, `list_areas`, `list_tags`, `get_settings`.
  - **Write:** `create_todo`, `update_todo`, `create_project`, `update_project`, `complete_item`,
    `cancel_item`, `delete_item` (moves to Trash — **never** exposes `empty_trash` to assistants),
    `restore_item`, `move_items`, `log_completed`, `batch_json` (reusing `core/command_json.blood`).
  - **App / UI:** `show_view`, `open_quick_add`, `set_window` (position/size/sidebar,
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
the “not running” error with `zonu.json` untouched, Stable vs Nightly isolation
(`ZONU_HOME`/`ZONU_NIGHTLY_HOME`),
JSON-RPC/MCP framing with malformed/oversized/duplicate-key payloads, refusal of `empty_trash` and
security-sensitive settings, and `mac/bundle_test.sh` verifying inside-out `codesign` and zero
entitlements on `zonu-cli`.
