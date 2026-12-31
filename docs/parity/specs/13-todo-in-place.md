# 13 · Open a to-do in place

The 19 IDs below refer to the Source column in [the comparison](../things3.md#the-to-do-and-its-fields).
Focus, draft handling, placement and splice rules are Zonu choices.

## Build order

After 01–05, use `view/card.blood` for the expanded row. Split reusable parts out of `view/detail.blood`.
Remove the right panel and width reservation in `view/window.blood` (decision 3). Keep the large note.
Retarget `core/steps.blood`’s panel-based control IDs, `drops.blood` landing, `pen.blood` caret reveal
and `view/note_access.blood` to the card. Keep new editing logic portable in new core files.

- Follow the [shared-file order](../things3.md#shared-files-and-how-to-stay-out-of-each-others-way).
  Take `view/page.blood` and `view/rows.blood` **after 06 and before 07**. Use 04’s variable heights,
  stable row IDs, visible band and pinning. Do not edit `core/pick.blood` or `view/sidebar.blood`.
  Only 03 changes `Place`. No new saved fields.
- One nested message and short arm in `core/app.blood`. Use 13’s English/German block in `core/words.blood`.
  Use 24’s light/dark scale. Append named values only in `view/look.blood`. Navigation is instant,
  motion at most 200 ms and optional with Reduce Motion. Leave the final motion pass to 25.
- Use `core/keys.blood` and the active preset. Reuse `step`, `close`, `link` and `pick`. Activate
  `below`, `find-text`, `replace`, `find-next` and `find-previous`. Preserve Classic, changed keys,
  Markdown task commands, input method composition and focused controls. Shortcuts below are defaults.

## Open, edit and close

**T-01, T-02.** See [features](https://culturedcode.com/things/features/) and
[Mac keys](https://culturedcode.com/things/support/articles/2785159/).

1. Click selects. Return on one selected to-do or double-click on a row opens it in place, focusing
   the title at its end. Checkbox, star and other controls act directly. Double-click in a selection
   opens only the clicked item. Keep one card open. Opening another commits the previous one.
2. Expand within the list, keeping surrounding rows visible. Lead with the box, plain single-line
   title and star. Follow with #74’s Markdown note, checklist, direct tags, When and Deadline,
   files with previews and comments with composer. Keep unused fields as small labelled buttons
   at the foot, including add file and comment. Reuse 06’s pickers, 08’s finish states and
   11’s tag editor. Historical items obey 08’s restrictions. Trash opens a read-only preview.
3. Down from the title enters the note. Up on the first visual note line returns to the title.
   Preserve horizontal caret position where possible. Tab and ⇧Tab walk controls in display order
   unless the editor owns the key. Expose expanded state, labels, checklist status and actions to
   VoiceOver. Keep the file drop target clipped to the visible card or large note.
4. ⌘Return, clicking outside or navigating commits edits and closes. Escape cancels the innermost
   drag, composition, picker, Find bar or checklist selection first. With none active, close and
   keep edits. Return focus to the row or nearest survivor unless another destination was chosen.
   Keep unsent comment drafts with their owner. Never post a comment on close.
5. Apply 06 and 11’s title rules once on acceptance of an edited title. Preserve `core/title.blood`’s
   last nonempty title on blur. Drop only an untouched new draft, ignoring inherited defaults. Keep
   a draft with notes, dates, tags, steps, files, a star or comments even if its title is blank.
   Show a localized placeholder. Save real edits as they happen, including before a place change.

Measure at the actual width. In 04’s layout use the expanded height for drawing, hit testing, scroll
limits, keyboard reveal and drag gaps. Pin `App.open` even outside the visible band. Scroll just
enough to clear the toolbar. For a tall card reveal the header initially, then the caret or active
match. Recompute on resize, text changes and previews. During midnight rollover or filtering keep
an edited row once until editing ends, then reapply membership. Never reinsert a deleted record
from an editor snapshot. A changed sort or move must not send edits to the next row at that index.

## Checklist

**T-36, T-37, K-213.** See [gestures](https://culturedcode.com/things/support/articles/2803582/)
and [Mac notes](https://culturedcode.com/things/support/articles/1100684/).

- ⇧⌘C or Checklist focuses one blank step. Return in a nonempty step inserts a blank below it.
  Return or blur on a blank discards the draft. Backspace there moves up. `App.blank` holds the
  editing row outside `Todo.steps`. Commit it once at its predecessor. 15 reuses this in Quick Add.
- Text clicks edit a step. A trailing grip selects the whole step. ⌘-click toggles, ⇧-click extends,
  ⌘A in this mode selects all steps. Drag selected grips together in display order. Compute the gap
  after removing the selected IDs. Offer keyboard movement. Escape cancels without reordering.
- Delete removes selected steps. ⌘⌫ while editing removes that step only. ⌘X on selected steps
  copies them in order and removes them only after a successful clipboard write. In text, ordinary
  cut and delete affect the text selection. Focus the next step, previous step or add control.

## Paste

[Clipboard behaviour](https://culturedcode.com/things/support/articles/2803569/) and
[title paste](https://culturedcode.com/things/blog/2018/04/things-3-5/) cover T-38, T-39 and T-117.

- Normalize CRLF, CR and Unicode line separators. In a title insert the first nonblank line over
  the selection. Append the remainder to existing notes, separating paragraphs and preserving internal
  line breaks and Markdown. Never parse note text as dates or tags. Keep the caret after the title
  insertion. All blank multiline input does nothing. Plain note and comment paste stays ordinary text.
- For list and checklist paste accept at most 100 lines and report omissions. Main currently allows
  500 in `core/share.blood`. Change the clipboard paths together, update `core/share_tests.blood`
  and [the format guide](../../data-format.md#out-and-in-as-text), preserve the 10,000-byte line
  bound and valid UTF-8. Avoid changing import or other consumers of the reader.
- Inside nonempty step text, single-line paste is literal. For a blank step or multiple lines, strip
  leading bullets or numbering and optional Markdown boxes, recognize checked boxes, clean each
  line with `zonu.share.one_line` and discard empty results. Share the existing marker logic rather
  than calling the private `marked` helper from another file. Never run title parsing here.

For the focused step, let `prefix` and `suffix` be the text outside the selection. Branch **after**
filtering. Keep the existing step ID and extra fields. Allocate fresh IDs for additional steps.

| Parsed items | Edit |
| --- | --- |
| Zero | Leave content, selection and undo history untouched. |
| One | Replace the selection once with `prefix + text + suffix` as the resulting step. Pasting `x` followed by a newline into `a❘b` yields `axb`. |
| Two or more | Keep `prefix + first` in the original row, insert the middle rows in order, then `last + suffix` exactly once. Put the caret before the suffix. |

Preserve `done` and optional `canceled` on partial edits. Only apply an explicit checkbox state to
a wholly replaced or new step, clearing its canceled mark. New unmarked steps start open. A paste is
one undo step including the existing note, step states and focus.

## Insert below or drag Add

**K-02, Q-13, Q-13a, M-06, L-34c.** The [mobile gestures](https://culturedcode.com/things/support/articles/2803582/)
inspire Zonu’s Mac toolbar Add button in `view/tools.blood`. The Mac drag targets below are Zonu’s.

Space on closed rows inserts below the selection’s last visible to-do. Text fields, popovers and
focused buttons keep Space. Click Add or use ⌘N for the normal insertion point. Drag Add to preview
a gap, scrolling near the edges. Escape, invalid targets and release outside cancel without saving.
On commit focus the new title. Preserve hidden neighbours and never copy the anchor’s deadline.

| Target | Action |
| --- | --- |
| Project, area or Inbox | Use its list, the area’s loose list or Inbox respectively. Preserve a valid enclosing heading. The lower-left Inbox target always starts in Inbox. |
| Today or This Evening | Set `when = .Some(.Day { day: today, evening })` for the chosen section. Use the visible group’s destination or global loose list. 07 uses one `Book.today` order for both. |
| Anytime, Someday, Starred | Apply `.Anytime`, `.Someday` or the independent star respectively. Never infer tags from a filter. |
| Upcoming day | With 07, set the exact day and use the global loose list. Require a day for a month bucket. Never invent one. |
| Sidebar area or project | Through 09’s targets, create a project in that area or a to-do in that project. |
| Left edge of a project | Hand the gap to 10 to insert a heading. Never silently move existing children. |
| History, Trash or unavailable target | No insertion. Hide unsupported targets until the owning chunk lands. 17 handles general drag and drop. |

## Find and replace

**T-26, T-27, K-54, K-55, K-56, K-57.** Follow [Find in Text](https://culturedcode.com/things/support/articles/4438545/).
⇧⌘F opens Find at the top of the card. ⌥⇧⌘F adds Replace. ⌘F stays global. Search the note source,
then checklist text in order including finished steps. In a project search only its note. Exclude
titles, filenames and comments. Prefill selected text or the last query. Match literal text without
case by default and offer Match Case.

Highlight hits and reveal the current one with its count. ⌘G and ⇧⌘G wrap forward and back, as do
Return and ⇧Return in Find. Disable navigation and replacement for empty or unmatched queries.
Escape returns focus to the active match. Replace changes one and advances. Replace All snapshots
nonoverlapping original UTF-8 ranges per field, validates IDs and text, then edits back to front.
Keep step metadata intact. Never rescan inserted text or invoke date and tag parsing.

Use 05 for one undo operation per paste, cut, move, insertion or replacement batch. Test clipboard
bounds, zero/one/many splices, preservation across undo, Unicode replacement and tall-list speed.
For this visible change append scenes only in `tools/shot.blood` and `view/fits_tests.blood`.
Inspect light/dark renders via `blood run --release zonu.shot.main -- DIR` in a scratch home.
