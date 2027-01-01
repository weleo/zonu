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

- `move seeds to list "Today"` changes the start without changing the deadline.
  Use `schedule` for a future day. Use `set due date of seeds to ""` to clear the deadline.
- `complete seeds` marks the to-do done. Set its `status` to `open` to reopen it. In a finished project nothing reopens, and nothing can be
  moved there or made in it.
- `delete project of seeds` takes the to-do out of its project and keeps it in the same area.
- `delete seeds` moves the to-do to Trash. Get `to dos of list "Trash"` or
  `projects of list "Trash"` and pass a returned reference to `restore`. Restore a project
  to bring back the to-dos inside it. If you deleted a to-do separately, restore its project first.
  Without its project the to-do keeps its start, or returns to the Inbox if it had none.
- Renaming a tag reaches everything that has it, also in Trash. Its hashtags in titles become the tag itself.
- `delete tag "Shopping"` deletes a saved tag and all tags under it, without asking. Use its unique name or ID.
  To-dos, projects and areas stay, even in Trash. They lose those tags and any matching hashtags in their titles.
  Zonu refuses if a title is nothing but that hashtag or if a to-do you’re still writing has the tag.
  Everything that had it counts toward the limit of 250 changes in ten seconds.
- Stored tags and hashtags in titles appear together. Changing `tag names` can remove hashtags
  from the title. Use `delete tag "Shopping" of seeds` to remove one assignment.
- `parse quicksilver input "Order seeds #home [Garden] ::Red beans >+2"` adds a to-do with
  a deadline two days from today. Brackets accept a unique project or area name.

Zonu rejects ambiguous references, unsupported properties and edits that would interrupt a draft
or break a repeating series. Each command saves as a unit. Earlier commands in a script stay saved
if a later command fails. In Zonu, ⌘Z takes back a script’s edits one command at a time, and ⇧⌘Z brings them back. While a menu or dialog is open
in Zonu, a command waits for up to a minute or the script’s own timeout. After that Zonu drops it and changes nothing. Scripts cannot erase areas or empty Trash.

## Scripts menu

Save a trusted compiled script (`.scpt`) in the **Scripts** folder inside Zonu’s data folder
and reopen the app. Create the folder if needed. The folder and file must belong to your account
and allow only you to write. Zonu skips links and hidden files. A script runs when you choose it
from the menu. You can assign its menu title a shortcut in macOS Keyboard settings.
