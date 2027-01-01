# Zonu links

Choose **Settings → Automation → Open Zonu links**. The first external link also offers to turn this on.
Control-click a to-do or project and choose **Copy Link**, or use **Edit → Copy Link**. With several
to-dos selected, you get one link per line. With none selected or open, you get the current list.
On a page filtered by tags, the link of the page has the filter in it.
An item keeps its link when you rename or move it. In a note, ⌘-click an item link to follow it inside Zonu.

```text
zonu:///show?id=today
zonu:///show?id=42
zonu:///search?query=buy%20bread
```

The number at the end of an item link is its ID in this book. Opening it elsewhere can point to a
different item. Zonu Nightly uses `zonu-nightly:///` and has its own book, switch and token.

## Authorize changes

Use **Show token** or **Copy token** in Settings → Automation. Pass the 32 hex digits as `auth-token`
on **every** add, add-project, update, update-project and json request. In the examples below,
replace `TOKEN` locally. Copy Link never includes a token. Treat a link containing a token like a
password. Other apps, shared notes, browser history and command histories can expose it.

**New token** asks before replacing the token. Turning links off also revokes the token. Turning
them back on generates a new one. The switch and token live in the owner-only file `.zonu-links`
beside `zonu.json`. Restoring a book backup leaves them alone. If saving this setting fails, links
stop working for the session. Check the setting after restarting.

## Write a URL

Use `zonu:///command?name=value&name=value` or `zonu://x-callback-url/command?name=value`.
Percent-encode each UTF-8 value separately. Space is `%20`, newline is `%0A`, & is `%26`, # is
`%23`, and a literal plus stays a plus. Write booleans as `true` or `false`. Use positive decimal
IDs without leading zeroes. For a destination, an ID takes precedence over a name. Use an ID
when several projects or areas have the same name. A finished project takes nothing, by ID or by name.

Commands accept at most 32 parameters and 256 KiB for the entire encoded URL. A title, checklist
entry, tag or search can have 4,000 Unicode characters, and a list of tags 100 names. A note can have 10,000 after edits, and every
kind of line break in it becomes a newline. Unknown parameters, duplicate keys, malformed escapes,
invalid UTF-8, blank titles and invalid dates fail. Single-line fields also reject bidirectional formatting controls.
The 100-tag limit applies after combining `tags` and `add-tags` as well.
The limit is 250 to-dos, projects and headings in a rolling ten seconds, counting nested items and copies.
Zonu applies a batch in order and saves it together. A failed operation leaves the book unchanged.
In Zonu, ⌘Z takes back everything one link changed as one step, and ⇧⌘Z brings it back.

## Add or update to-dos

```text
zonu:///add?title=Book%20train&deadline=tomorrow&auth-token=TOKEN
zonu:///add?titles=Milk%0ACoffee&list-id=7&reveal=true&auth-token=TOKEN
zonu:///update?id=42&append-notes=%0ACall%20first&completed=true&auth-token=TOKEN
```

| Parameter | Meaning |
| --- | --- |
| `id` | Required for update. Use the number from Copy Link. |
| `title` | Required on add unless supplied by `titles` or the clipboard. An update leaves omitted fields alone. |
| `titles` | Add only. One title per line, in order. Overrides `title` and Quick Add. Other fields apply to each. |
| `list-id`, `list` | ID or name of a project or an area. Defaults to Inbox on add. An empty value moves a to-do to Inbox, where it has no start. |
| `heading-id`, `heading` | ID or title of a heading in the project that the to-do is in after the command. Passed over if there is none, if it is archived or if the to-do has no project. A title that two headings of the project have refuses the command. |
| `when` | `today`, `tomorrow`, `evening`, `someday`, `anytime`, a day such as `2027-03-05` or a phrase such as `in%203%20days`. `@9:30PM` or `@21:30` behind a day sets a reminder. With `someday` or `anytime` the time is ignored. `anytime` is for add only. An empty value takes the start and its reminder away. Another day keeps the time of the reminder. |
| `tags` | Names separated by commas. Replaces all tags on update. Unknown names are left out, and a name that several tags have refuses the command. |
| `add-tags` | Update only. Adds tags to those there are. |
| `notes` | Replace the note. Use `notes=` to clear it. |
| `prepend-notes`, `append-notes` | Update only. Attach text verbatim before or after the resulting note. Supply your own spaces or line breaks. |
| `checklist-items` | One entry per line. Replaces the checklist, including completion states. An empty value clears it. |
| `prepend-checklist-items`, `append-checklist-items` | Update only. Insert at either end, retaining existing steps. At most 100 steps in total. |
| `deadline` | A calendar day such as `2027-03-05`, `today`, `tomorrow` or `next%20Monday`. An empty value removes the deadline. |
| `completed`, `canceled` | Complete, cancel or reopen. `canceled=true` goes before `completed`. Nothing reopens in a finished project. |
| `starred` | Star or unstar. |
| `creation-date`, `completion-date` | Timestamps with a time zone, such as `2026-07-14T14:30:00Z`. Zonu keeps the local minute. Future timestamps and a completion date for an open to-do are ignored. |
| `duplicate` | Update only. Change a new copy, keeping the original. |
| `reveal` | Show the first result. Otherwise the command leaves the current page alone. |
| `use-clipboard` | Add only. `replace-title` uses the first line as title and further lines as notes. `replace-notes` or `replace-checklist-items` takes the whole clipboard for that field. |
| `show-quick-entry` | Add only. Prepare Quick Add for review. Accepts title, project, heading, notes, checklist, when, tags, star and deadline. Success means the draft was prepared. No item ID is returned. |

A URL cannot change `when`, `deadline`, `completed`, `canceled`, `completion-date` or `duplicate` of a repeating to-do or project.

Zonu treats date words in a link’s title as ordinary text, even when you change the deadline in Quick Add.
Use `when` and `deadline` for dates. If you clear the title and type a new one, Quick Add recognizes dates again.

## Add or update projects

```text
zonu:///add-project?title=Trip&to-dos=Book%20train%0APack&auth-token=TOKEN
zonu:///update-project?id=7&title=Summer%20trip&area-id=3&auth-token=TOKEN
```

`add-project` takes `title` (defaults to Untitled), `area-id` or `area`, `to-dos` (one title per line) and `reveal`.
`update-project` requires `id` and accepts `title`, `area-id` or `area`, `duplicate` and `reveal`. Both also take `notes`,
`when`, `deadline`, `tags`, `completed`, `canceled`, `creation-date` and `completion-date`, and an update takes
`prepend-notes`, `append-notes` and `add-tags`. All of these mean what they do for a to-do. An empty area moves the project
to the top level. The end of a new project is also that of its `to-dos`. Ending a project is passed over while a to-do in it
is open, a heading isn’t archived or something in it repeats. The rest of the command still happens. Duplicating copies the project's note, dates, tags, headings, to-dos and active
to-do templates. The copy starts open. Inbox cannot be changed as a project.

## Show, search and version

- `show` accepts the `id` of a to-do, project, area or tag, a built-in `id` or a `query` for a project, area or tag. A query uses Quick Search ranking and never opens a to-do.
  `filter` has the names of tags, separated by commas, and leaves only what has all of them. An unknown name is refused, and so is a filter on a to-do or a tag.
  `filter-id` takes the IDs of the tags instead, or `0` for what has no tag. Copy Link uses this, so that no name leaves Zonu.
  The sidebar IDs are `inbox`, `today`, `upcoming`, `anytime`, `someday`, `logbook`, `trash` and `starred`.
  You can also open `tomorrow`, `deadlines`, `repeating`, `all-projects`, `later-projects` and `logged-projects` directly.
  Older links still work. `week` opens Upcoming, `all` opens Anytime and `completed` opens Logbook.
- `search` shows the results for `query`, including search commands. Without one it opens Quick Search.
- `version` takes no command parameters. Use a success callback to receive the versions.

## JSON batches

Pass the percent-encoded array as `data` on `zonu:///json?auth-token=TOKEN&data=…`. Optional
`reveal=true` shows the first new top-level item, or the first result if all were updates. Here is the array before encoding.

```json
[
  {"type":"project","attributes":{"title":"Trip","items":[
    {"type":"to-do","attributes":{"title":"Pack","checklist-items":[
      {"type":"checklist-item","attributes":{"title":"Camera","completed":true}}
    ]}}
  ]}},
  {"type":"to-do","operation":"update","id":"42","attributes":{"starred":true}}
]
```

Each object needs `type` and `attributes`. The default `operation` is `create`. An `update` needs
`id` beside `operation`. Use the single-item parameters above inside `attributes`, with JSON booleans
and string or integer IDs. Leave out `titles`, `use-clipboard`, `show-quick-entry`, `reveal` and
`to-dos`. For a new project, `items` can contain new to-dos whose parent is implicit, so
`list`, `list-id`, `heading` and `heading-id` are ignored there. A `heading` object among them has a `title` and stands over the
to-dos behind it, until the next one. Its `archived` is passed over while something under it is open.
A new JSON project can be completed or canceled if all its to-dos are finished, even with unarchived headings.
An update still requires all headings to be archived. `tags` and `add-tags` take arrays of names. Checklist parameters take arrays of
`checklist-item` objects with a title and optional `completed` or `canceled`.

**Edit → Copy as JSON** copies the selection or the open to-do. A selected project includes all its to-dos.
On an unfiltered project page with nothing selected or open, it copies the whole project. On a filtered page,
select the rows to copy. IDs, locations, files, comments, repeats, reminders outside the start day
and the dates of creation and completion aren’t in the array. Only today’s evening has a separate name.
The same size and count limits apply when bringing a copy back through a link.

## Replies

All commands accept `x-success`, `x-error`, `x-cancel` and optional `x-source`. Encode the complete
callback URL as one value. Zonu preserves existing query parameters. For example,

```text
zonu:///version?x-success=demo%3A%2F%2Freturn%3Frequest%3D7
zonu:///add?title=Pack&auth-token=TOKEN&x-success=demo%3A%2F%2Fok&x-error=demo%3A%2F%2Ferror
```

Use another app's custom scheme such as `demo://return`, with a simple path and optional query.
Local files, web URLs, fragments and callbacks to either Zonu scheme are refused. Without a valid
token, Zonu asks before opening another app's callback. `x-source` does not authorize a caller.

- Success for saved edits includes `x-zonu-id` (comma-separated for multiple titles) or
  `x-zonu-ids` for JSON (top-level IDs only). Show and search return no extra fields.
- Version returns `x-zonu-scheme-version=2`, `x-zonu-client-version` (build number) and `x-zonu-version`.
- Errors include `errorCode` and `errorMessage`. Codes are 1 for invalid command, 2 for missing or
  incorrect token, 3 for a missing target or incompatible edit, 4 for editing in progress, 5 for
  the rate limit and 6 for a failed save. A caller can retry after the draft is finished or saved.
- Declining first-time activation uses `x-cancel`. Disabled links and malformed URL envelopes
  are ignored without opening a callback. The Mac queues up to 16 incoming URLs.
