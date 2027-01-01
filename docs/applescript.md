# Scripting Zonu on the Mac

In Script Editor, choose **File → Open Dictionary** and select Zonu. macOS may ask whether the
app running your script can control Zonu. Grant access only to apps you trust. They can read
and change your to-dos. The switch and token for [Zonu links](url-scheme.md) apply only to links.

This example creates a project and a to-do, schedules the to-do for tomorrow and selects it.

```applescript
tell application "Zonu"
    set garden to make new project with properties {name:"Garden"}
    set seeds to make new to do at beginning of garden with properties {name:"Order seeds", notes:"Red beans", tag names:"Home, Shopping"}
    schedule seeds for (current date) + days
    show seeds
end tell
```

Use `project` for a list you made and `area` for a folder. A `list` is built in. Try
`get name of lists`, `get name of to dos of list "Today"` or `get selected to dos`.
Scripts can use either language for Inbox (Eingang), Today (Heute), Upcoming (Geplant),
Anytime (Jederzeit), Someday (Irgendwann), Logbook (Logbuch), Trash (Papierkorb) and
Starred (Mit Stern). Each list returns its to-dos in page order. Older scripts can still use
Week, Woche or Demnächst for Upcoming, All or Alle for Anytime and Completed or Erledigt for Logbook.
A finished project in the Logbook is one of its `projects`, not of its `to dos`.
With no to-do selected in a project, the selection includes the project itself.

Keep the reference returned by `make` or use `to do id "42"` with an ID from this book.
A name must be unique within the collection. Positions start at 1 and can change after an edit.
If a name matches several items, use an ID. A missing object gives error -1728 and a read-only
property gives -10003.

You can filter a collection with one comparison. These examples read names, then change just
the matching to-dos in one command.

```applescript
tell application "Zonu"
    get name of every to do of project "Garden" whose status is open
    set starred of every to do whose name begins with "Order " to true
end tell
```

`repeat with x in to dos of list "Inbox"` looks up each position again at every step, as in any app.
If the loop finishes, moves or deletes items, write `repeat with x in (get to dos of list "Inbox")`.

Use a single text, status, boolean or date comparison. Text ignores case. Compound conditions
and custom comparison options are refused. A group edit takes one collection or a list of
references of the same kind. Zonu resolves them all before changing anything. Repeated IDs,
mixed kinds and empty selections are refused.

- `move seeds to list "Today"` changes the start without changing the deadline.
  Use `schedule` for a future day. Use `set due date of seeds to ""` to clear the deadline.
- `complete seeds` marks the to-do done. Set its `status` to `open` to reopen it. In a finished project nothing reopens, and nothing can be
  moved there or made in it.
  You can also set `completion date` to a past date or clear it with `""`. Dates with
  times have minute precision. Finish a project's open to-dos before finishing the project.
- `show quick entry panel with properties {name:"Order seeds", notes:"Red beans"}` opens
  a draft. Use `show quick entry panel with autofill yes` for a link from the app in front.
  If macOS denies access or the other app cannot supply one, the panel still opens.
- `log completed now` sends waiting items to the Logbook.
- Set a to-do’s `name` or `notes` to `""` to clear the text. Its ID stays the same.
  `set project of seeds to ""` keeps the to-do in its area, just like `delete project of seeds`.
  `set area of seeds to ""` takes the to-do out of its area and any project in that area.
  Its former project and the other to-dos stay where they are. Clearing an absent parent does nothing.
- Read `modification date` for the last edit to a to-do or project, to the minute.
  Undo and redo restore the date along with the contents.
- `delete seeds` moves the to-do to Trash. Get `to dos of list "Trash"` or
  `projects of list "Trash"` and pass a returned reference to `restore`. Restore a project
  to bring back the to-dos inside it. If you deleted a to-do separately, restore its project first.
  Without its project the to-do keeps its start, or returns to the Inbox if it had none.
- `delete area "Garden"` removes the area immediately and sends its open projects and
  open to-dos to Trash. Finished work stays in the Logbook. **`empty trash` permanently
  erases the contents of Trash.**
- Renaming a tag reaches everything that has it, also in Trash. Its hashtags in titles become the tag itself.
- `delete tag "Shopping"` deletes a saved tag and all tags under it, without asking. Use its unique name or ID.
  To-dos, projects and areas stay, even in Trash. They lose those tags and any matching hashtags in their titles.
  Zonu refuses if a title is nothing but that hashtag or if a to-do you’re still writing has the tag.
  Everything that had it counts toward the limit of 250 changes in ten seconds.
- Stored tags and hashtags in titles appear together. Changing `tag names` can remove hashtags
  from the title. Use `delete tag "Shopping" of seeds` to remove one assignment.
- `parse quicksilver input "Order seeds #home [Garden] ::Red beans >+2"` adds a to-do with
  a deadline two days from today. Brackets accept a unique project or area name.
  The [Alfred workflow](../mac/alfred/README.md) sends this line with the `+` keyword.

Zonu rejects ambiguous references, unsupported properties and edits that would interrupt a draft
or break a repeating series. A finished project cannot receive new items. Use the app for an
edit that needs a decision about a reminder, a repeating item or a template. A command that
would change more than 250 records is refused in full, including when emptying Trash.
Each command saves as a unit. Earlier commands in a script stay saved
if a later command fails. ⌘Z takes back one command at a time, and ⇧⌘Z brings it back. Emptying Trash ends this history. While a menu or dialog is open
in Zonu, a command waits for up to a minute or the script’s own timeout. After that Zonu drops it and changes nothing.

## Scripts menu

Save a trusted compiled script (`.scpt`) in the **Scripts** folder inside Zonu’s data folder
and reopen the app. Create the folder if needed. The folder and file must belong to your account
and allow only you to write. Zonu skips links and hidden files. A script runs when you choose it
from the menu. You can assign its menu title a shortcut in macOS Keyboard settings.
