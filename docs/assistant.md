# Assistants

An assistant on the same Mac can read and change your to-dos while Zonu is open. This is off until you switch it on in
**Settings → Automation**. Then choose **Copy Setup Prompt** there and paste it into your assistant, or set it up yourself
as shown below.

**What an assistant reads becomes part of its conversation.** Most assistants send that to the company that runs them, and may keep it.
Zonu itself sends nothing anywhere. An assistant can read everything in the book: notes, comments, the Logbook and the Trash. Of
attached files it only sees how many there are. While access is on, an assistant can also ask which rows you have selected
in the window. Opening a card or project alone does not select it.

## Set up an app

The server is a program inside of Zonu, started with the one word `mcp`:

    /Applications/Zonu.app/Contents/MacOS/zonu-cli mcp

For Zonu Nightly, which has to-dos and a switch of its own, put this path in its place below:

    /Applications/Zonu Nightly.app/Contents/MacOS/zonu-nightly-cli

**Claude Code**

    claude mcp add --scope user zonu -- /Applications/Zonu.app/Contents/MacOS/zonu-cli mcp

**Codex CLI**

    codex mcp add zonu -- /Applications/Zonu.app/Contents/MacOS/zonu-cli mcp

**ChatGPT Desktop** shares its servers with the Codex CLI. Use the command above, or this in `~/.codex/config.toml`, and restart the app:

```toml
[mcp_servers.zonu]
command = "/Applications/Zonu.app/Contents/MacOS/zonu-cli"
args = ["mcp"]
```

**Claude Desktop** takes an extension. Choose **Show Extension for Claude Desktop** in Zonu's Settings → Automation and double-click the
file, or add it in Claude under Settings → Extensions → Advanced settings → Install Extension. It lies in the app, as
`Contents/Resources/Zonu.mcpb`, and holds a copy of the same tool. It gives no access by itself: the switch in Zonu still
decides. Claude keeps its own copy, so install it again after an update of Zonu that brings new tools.

**Cursor** reads this from `~/.cursor/mcp.json`. Claude Desktop takes the same without the extension (Settings → Developer → Edit Config):

```json
{
  "mcpServers": {
    "zonu": { "command": "/Applications/Zonu.app/Contents/MacOS/zonu-cli", "args": ["mcp"] }
  }
}
```

If the file already has servers, add only the line with `zonu`.

## What it can do

It can list, search, add, change, move, complete, cancel, delete and restore to-dos and projects, read areas and tags, rename a tag, set and clear reminders, see what is selected in the window, move
completed to-dos to the Logbook, show something in Zonu's window, fill in Quick Add, and change how Zonu looks: theme, text size, first day of the week, grouping of Today,
the next steps in Today, when to log, and the Dock number.

- Deleting moves to the Trash. An assistant can't empty the Trash.
- ⌘Z takes back what it did, one request at a time. Changed settings stay, as they do elsewhere.
- Dates, place and state of what repeats can only be changed in Zonu. So can anything that would lose a reminder nobody
  spoke of. A reminder belongs to the day something starts, and has to be still to come.
- A project with open to-dos, or something in it that repeats, can't be completed or canceled. Nothing can be moved into a finished one.
- A to-do that has a start can't be moved to the Inbox, where the start would be lost. The assistant has to clear it first.
- It can't switch on access, run anything, open an address, or read a file. Titles and notes are only ever text.
- While you are in the middle of typing something, a change is refused as `busy` instead of getting in your way.
- At most 250 changes in ten seconds, and 250 in one request. A request of several changes is saved as a whole or not at all.
- An answer holds up to 8 MiB, counted as it goes to the assistant. A longer list comes in parts. A program that takes longer than
  two seconds to ask, or to take its answer, is dropped, so that it can't hold up the next one.

## In a terminal

The same program has a few commands for people and scripts. `--json` gives the answer as JSON.

```sh
alias zonu=/Applications/Zonu.app/Contents/MacOS/zonu-cli
zonu list today
zonu search bread
zonu add Buy bread --when tomorrow --tags Errands
zonu complete 42
zonu help
```

A problem ends with the status 1, words it doesn't know with 2. If it says that Zonu didn't answer, the change may have been
saved all the same: look before you try again. It never repeats a change by itself.

## How it is kept to this Mac

- There is no network server. The app listens on `.zonu-assistant.sock` in the folder of the to-dos, a socket that only your user can
  open, and only while access is on. Both ends check that the other one runs as the same user.
- Every request, also one that only reads, needs the token in `.zonu-assistant`, a file that only you can read. The tool takes it from there, so
  you never have to copy it. Turning access on makes a new token, and turning it off ends access at once. It has nothing to do with the
  token for [links](url-scheme.md).
- **Any program that runs as you can read that file**, just as it can read the to-dos themselves. The switch keeps
  assistants out that you haven't invited. It is no protection from a malicious program on your Mac.
- A socket's path can have 103 characters. With a longer `ZONU_HOME`, access stays off and Settings says so.

It speaks the [Model Context Protocol](https://modelcontextprotocol.io/specification/2026-07-28) of 2026-07-28, and with older clients
that of 2025-11-25, 2025-06-18, 2025-03-26 and 2024-11-05.
