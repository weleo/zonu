# Writing Tools in notes

Select words in an open note, Control-click the selection and choose **Writing Tools…**. The Mac shows its own
panel for proofreading, rewriting and shortening. It must have Apple Intelligence enabled and report that
Writing Tools is available. The custom-view API starts at macOS 15.2. On older systems and when unavailable
the menu leaves that command out. The Command Line Tools SDK includes the AppKit headers. Building this
feature requires neither the full Xcode nor a Developer ID.

Zonu gives the system only the selected text, and only when you choose this command. Apple explains that
some requests can use Private Cloud Compute in its [guide to Writing Tools in a custom
view](https://developer.apple.com/documentation/appkit/adding-writing-tools-support-to-a-custom-nsview).
The spelling checker works independently.

Zonu requests the panel experience and plain text. This lets you review the result before it changes the
note. Markdown is part of the plain text. The coordinator uses the same grapheme positions as VoiceOver.
A change from the panel enters the note through the same edit and undo path as a correction. If you type,
select something else, begin composing a word, restore a backup or leave the note, the pending change is
discarded. An invalid range or a range that splits a character cannot edit the note.
