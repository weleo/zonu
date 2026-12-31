# 11 · Tags

The 28 IDs below refer to the Source column in [the comparison](../things3.md#tags).
The title rules, name validation, deletion safeguards and filter defaults are Zonu choices.

## Build order

After 01–05, extend `core/tags.blood`, `core/search.blood` and `view/hints.blood`. Keep new tree and
membership logic in a separate portable core file. Add `view/tags.blood` and `view/tagbar.blood`
through 04’s header slot, coordinating with 09. Use one nested message and short arm in `core/app.blood`,
11’s English/German block in `core/words.blood` and 24’s light/dark scale. Append only in `view/look.blood`.
Keep navigation instant and motion within 200 ms.

Follow the [shared-file order](../things3.md#shared-files-and-how-to-stay-out-of-each-others-way).
Only 03 changes `Place`. Supply menu actions to 08 then 09, sidebar actions to 09 and controls to 13.
Leave page, rows, sidebar, pick and command files to their owners. Reuse the picker in 15, results in
16, drag actions in 17 and filtered links in 18. Coordinate the same identity rules with 19’s scripting.

## The Tags window

See [Using Tags](https://culturedcode.com/things/support/articles/2803581/),
[Mac shortcuts](https://culturedcode.com/things/support/articles/2785159/) and the
[Mac notes](https://culturedcode.com/things/support/articles/1100684/).

- **P-43.** Only when `store.blood` creates a new starter book seed Home, Office, Errand, Important,
  Pending (Zuhause, Büro, Besorgung, Wichtig, Wartend). Never repopulate an existing empty collection.
- **P-44, K-79.** Window → Tags or ⌃⌘T activates one management window, also from Quick Add. Return
  focus to the originating editor on close. Show the tree, editable names, assigned keys and a plus
  button even when empty. Arrow keys move focus and expand or collapse branches. Return edits a name,
  Escape reverts. Provide menu equivalents for drag operations.
- **P-45, P-45a.** Create with plus, in an open item or from the picker. Use #73’s
  [`zonu.Tag`](../../../core/model.blood), distinct from `zonu.tags.Tag` used for title suggestions.
  Allocate `id` with `Book.fresh_id`. Trim `name`, reject empty names, line breaks, commas and `#`.
  Match identity with `std.text.eq_fold`. Reuse a unique match on assignment. Reject an ambiguous name
  or a rename collision without merging records. Rename in place, keeping ID, order, key, parent and
  `more`. All ID references then display the new name.
- **P-45c, P-46.** `Book.tags` is the ordered sequence. `parent: Option<u64>` is absent at the root.
  A gap moves a branch among siblings, a drop on a tag nests the branch under it. Preserve subtree
  order. Reject missing targets, self and descendant drops. Bound walks on damaged input. Use this
  same order in the picker and filter bar.
- **P-45b.** Show how many tags, including descendants, and distinct items deletion affects. Confirm
  a used tag or subtree. Remove those records and references from `Folder.tags`, `List.tags` and
  `Todo.tags`, including `trash.todos[].todo`, `templates.todos[].todo` and the lists and to-dos
  inside `trash.lists[].it` and `templates.lists[].it`. Preserve the items and unrelated fields.
  Clear deleted filters and keys. Undo restores records, parent links, order, keys and all references.

### Titles and old books (decision 6)

Keep existing `#words` searchable alongside stored IDs. A missing or empty tag list cannot date a book.
Opening, saving, searching and merely focusing a title never strip text or rewrite a repeat fingerprint.

1. In an edited to-do title use `zonu.tags.find` on the original text. A token starts at the beginning,
   after whitespace or an opening bracket and contains a letter. Keep `C#`, `#1` and `a#b` literal.
   Protect tag ranges from 06’s date reader, including `#tomorrow`. Ignore notes, steps and comments.
2. Show matching suggestions in purple. Arrows choose, Return accepts the lit suggestion and Escape
   dismisses. Keep the choice in the draft. Commit at title acceptance, after input method composition.
   A multiword suggestion supplies its ID directly. Resolve all tokens first, create missing tags once,
   add distinct direct IDs and remove accepted spans back to front. Tidy only adjacent spaces.
3. Never commit a newly empty title or expose an unintended token such as a second `#` in `#one#two`.
   Leave ambiguous text intact for correction. A canceled draft creates no tags. Undo restores text,
   assignments and newly created records together.
4. For rename, removal or deletion touching legacy words, include affected references in the confirmed
   change. Resolve them to IDs before renaming or removing. If a rewrite would alter unrelated text,
   lose data, break a repeat link or leave stale archived uses, explain and stop before mutating.
   Apply the same checks to collisions with the proposed name. Preserve unknown fields throughout.

## Assignment and inheritance

**P-04, P-04a, P-14, P-47.** Offer Tags on project and area titles, their menus and sidebar context
menus. Include area headers in Anytime, Someday and grouped Today. Use a to-do’s direct IDs plus those
of its project and area for matching. Direct area to-dos inherit the area through their loose list.
Matching a parent includes descendants. Show only direct tags on the item. Never materialize inherited
IDs on a move. Recompute after moves, reparenting, undo and day changes.

**P-51, K-80, K-211.** Activate `tags` and `edit-tags` in `core/keys.blood`. ⇧⌘T opens the picker
for the selected rows or open to-do and enters the tag field from a project or area title. Focus search.
Show matching tags with ancestry and a Create row for a valid unmatched name. Snapshot the target IDs.
Skip read-only Trash. A check means all have the tag directly, a dash means some, an empty box means none.

- Click or ⌥Space adds to all missing targets, or removes from all if all already have it. A mixed
  first press never strips tags. Keep focus in the picker. Return commits a highlighted choice and
  closes, or just closes after an explicit toggle. Escape discards uncommitted search text.
- **P-51a, P-52.** Dropping to-dos on a tag in the window or a tag on rows, including in Upcoming,
  assigns it once. Delete on a focused tag chip or toggling its key removes only that assignment.
  An inherited match can remain. Explain its source instead of deleting a parent’s tag.
- **P-50, K-81, K-82.** `Tag.key` is one letter or digit, `""` for none. ⌃ plus that key toggles
  assignment, ⌃⌥ plus it toggles a filter. Check both chords against other tags, active preset,
  overrides, reservations and global Quick Add. Reject collisions, preserving the old key. On preset
  changes flag conflicting bindings without erasing them. Respect text input, system and VoiceOver keys.

## Filtering and search

- **P-48, P-49.** Build the bar from the list before filtering. Include used tags and their ancestors.
  On a project or area page omit tags already supplied by that container and its ancestors. In Zonu,
  [No Tag](https://culturedcode.com/things/blog/2018/04/things-3-5/) means no remaining eligible tag.
  On a smart list inherited tags count. Keep All, active choices and Clear accessible through overflow.
- **P-48a, K-83, K-84.** Click selects one, ⌘-click toggles membership in an AND filter. No Tag
  is exclusive. All or ⌃Escape clears. Preserve grouping and drop empty sections. Retain controls when
  no items match. Announce result counts and expose selected states to VoiceOver.
- **P-48b.** Clear on changing lists or revealing a hidden target. A new item gets no implicit tags.
  Keep 13’s card visible while editing, then reapply the filter and focus the nearest surviving row.
- **P-53, P-53a.** Use `zonu.search.fold` for accent-insensitive substring lookup. A matching tag
  opens results by stable ID, grouped by list, including inherited and child matches even under a
  nonmatching project. Keep same-named items distinguishable. On deletion return to the originating
  list. Supply this to [Quick Find](https://culturedcode.com/things/support/articles/2803584/) in 16.

Use 05 for one undo step per committed change. Test legacy title integrity, subtree edits across
Trash and templates, repeat links, undo and save. Index membership once per change for large trees.
