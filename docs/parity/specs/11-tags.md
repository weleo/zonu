# Chunk 11: Tags — Interaction Specification

**Status:** Implementation-ready specification  
**Target files (new/touched):** `core/tags.blood` (reworked for data tags + `#word` extraction), `core/tag_filter.blood` (new), `core/tag_search.blood` (new), `view/tag_bar.blood` (new), `view/tag_popover.blood` (new), `view/tag_window.blood` (new), `view/tag_pills.blood` (new), `view/hints.blood` (updated for data-tag autocomplete), `view/look.blood` (tag tokens), short arm in `core/app.blood` (`App.update`), menu/hotkey hooks in `core/menu.blood`, `core/pop.blood`, `host.blood`  
**Assigned rows:** 28 rows (`P-04, P-04a, P-14, P-43, P-44, P-45, P-45a, P-45b, P-45c, P-46, P-47, P-48, P-48a, P-48b, P-49, P-50, P-51, P-51a, P-52, P-53, P-53a, K-79, K-80, K-81, K-82, K-83, K-84, K-211`) + cross-referenced `L-20`, `L-40`

---

## 1. Scope, Dependencies & Complete Row Coverage Matrix

### 1.1 Scope & Chunk Boundaries

Chunk 11 replaces Zonu's legacy hashtag-in-title implementation (`core/tags.blood`) with first-class **data tags**: persistent, globally named, nestable, orderable, shortcut-bindable tags attachable to to-dos, projects, and areas, with inheritance, per-list filtering, bulk tagging, drag-and-drop, and cross-list tag views — while preserving `#word` inline entry per Decision 6.

| Adjacent Chunk | Boundary / Contract with Chunk 11 |
| --- | --- |
| **Chunk 01** (Shortcuts) | Owns the unified shortcut registry and Classic vs. Things key sets. Chunk 11 registers `K-79`, `K-80`, `K-84`, `K-211` and dynamic bindings `K-81` (`⌃<key>`), `K-82` (`⌃⌥<key>`). |
| **Chunk 02** (Data format) | Owns persisted schema fields (`book.tags`, `todo.tags`, `list.tags`, `folder.tags`), unknown-field preservation, `Book.mend`, `mend_ids`, `backups.checked`, `share.duplicate`, and undo snapshots. Chunk 11 defines the exact invariants `Book.mend` must enforce for tags. |
| **Chunk 04** (Page layout) | Owns the page header structure and reserves a dedicated horizontal slot immediately beneath the page title/notes/header area where Chunk 11 mounts the Tag Filter Bar (`view/tag_bar.blood`). |
| **Chunk 09** (Areas & Projects) | Owns Area and Project page headers, sidebar project/area context menus, and area section headers in Anytime, Someday, and grouped Today. Chunk 11 supplies the tag pill strip for those headers, the `Tags…` menu item (`P-04`, `P-04a`, `P-14`), and the Tags Popover (`⇧⌘T`). |
| **Chunk 13** (In-place to-do card) | Owns the expanded in-place to-do card. Chunk 11 supplies the direct-tag pill strip, inline tag input/deletion (`P-52`), and `#word` extraction when editing the card's title. |
| **Chunk 15** (Quick Add) | Owns the floating Quick Add panel. Chunk 11 supplies `⇧⌘T` inside Quick Add, `#word` autocomplete & commit-time extraction, and ensures the Tags utility window (`⌃⌘T`) remains usable while Quick Add is open. |
| **Chunk 16** (Quick Find) | Owns global Quick Find overlay (`⌘F` / type-to-find). Chunk 11 supplies the forgiving tag matcher (`P-53a`) and the `Place.Tag { id }` destination page (`P-53`). |
| **Chunk 18** (Links & Automation) | Owns URL scheme (`zonu:///show?id=...&filter=...`, `M-46a`) and AppleScript tag endpoints. Parked out of Chunk 11; Chunk 11 exposes a clean core filter API (`TagFilter`) that Chunk 18 can invoke. |
| **Chunk 24** (Visual theme) | Applies the final warm-neutral palette and purple accent across all views. Chunk 11 defines semantic color tokens in `view/look.blood` so purple accent applies automatically with zero hardcoded hex values in tag views. |
| **Chunk 27** (Multiple windows) | Each window maintains its own independent active `TagFilter` state; `book.tags` and the single Tags utility window are shared app-wide. |

### 1.2 Complete Row Coverage Matrix (28 / 28 Rows + Cross-References)

| Row ID | Feature | Priority | Covered In |
| --- | --- | --- | --- |
| **P-04** | Tags on an area | P1 | §3.2, §3.3, §3.4, §5.1, §5.5 |
| **P-04a** | Tags command on an area header | P2 | §5.1, §5.5 |
| **P-14** | Tags on a project | P1 | §3.2, §3.3, §3.4, §5.1, §5.5 |
| **P-43** | Starter tags | P2 | §2.3, §3.5 |
| **P-44** | Tags window | P1 | §4 (full specification) |
| **P-45** | Creating a tag | P1 | §2.1, §4.2, §5.3, §5.5 |
| **P-45a** | Renaming a tag everywhere | P1 | §3.1, §4.2, §7.3, §8.2 |
| **P-45b** | Deleting a tag everywhere | P1 | §4.2, §4.5, §7.3, §8.2 |
| **P-45c** | Order of tags | P2 | §3.1, §4.3, §6.2 |
| **P-46** | Nested tags | P1 | §3.1, §3.2, §4.3, §6.1, §6.2, §7.2 |
| **P-47** | Inherited tags | P1 | §3.2, §3.3, §3.4, §6.1, §7.2 |
| **P-48** | Tag filter bar *(also L-40)* | P1 | §6 (full specification) |
| **P-48a** | Filter by several tags | P1 | §6.3, §6.4 |
| **P-48b** | When a filter ends | P2 | §6.5 |
| **P-49** | No Tag | P2 | §6.1, §6.2, §6.3 |
| **P-50** | Keys for tags | P2 | §2.2, §4.4, §6.4 |
| **P-51** | Tags popover for several to-dos | P1 | §5.1, §5.2, §5.3, §5.4 |
| **P-51a** | Dragging tags | P2 | §4.6 |
| **P-52** | Removing a tag from an item | P1 | §5.5, §5.6 |
| **P-53** | All items with a tag *(also L-20)* | P1 | §7 (full specification) |
| **P-53a** | Forgiving tag search | P2 | §2.1, §5.2, §7.1 |
| **K-79** | `⌃⌘T` Open tag window | P1 | §4.1 |
| **K-80** | `⇧⌘T` Edit tags for selected item | P0 | §5.1 |
| **K-81** | `⌃` + tag's key: Toggle tag | P2 | §2.2, §5.6 |
| **K-82** | `⌃⌥` + tag's key: Filter by tag | P2 | §2.2, §6.4 |
| **K-83** | `⌘`-click tags: Filter by several tags | P1 | §6.3 |
| **K-84** | `⌃Esc` Escape filtered state | P2 | §6.4 |
| **K-211** | `⌥Space` Toggle tag in Tags popover | P2 | §5.4 |

---

## 2. Zonu Decisions & Divergences from Things 3

### 2.1 Decision 6: `#word` in Titles → Data Tags

In Things 3, typing `#word` into a title leaves literal text `#word` and never creates a tag. Per **Decision 6**, Zonu retains `#word` as a fast inline entry shorthand that converts into a first-class data tag and removes the `#word` token from the title.

#### 2.1.1 Tokenization Boundary Rules (Preserved from `core/tags.blood`)

A `#` at byte index `at` begins a `#word` token **if and only if**:
1. **Valid opening boundary (`opens(text, at)`):** `at == 0`, OR the character immediately preceding `at` is Unicode whitespace (`std.text.is_whitespace`) or an opening delimiter `(`, `[`, `{`.
   - Therefore `C#`, `foo#bar`, and URL fragments `https://example.com/page#section` are **never** parsed as tags.
2. **Valid word body (`word_end(text, at + 1)`):** One or more grapheme clusters whose base scalar satisfies `is_alphanumeric(c) || c == '-' || c == '_'`, containing **at least one** alphabetic scalar (`is_alphabetic(c)`).
   - Therefore `#1`, `#42`, `#---`, and bare `#` are **never** extracted as tags.
   - Multi-word tags (e.g., `"High Priority"`, `"Waiting For"`) are fully valid as data tags via the Tags window, Tags popover, or inline tag input, and CAN be selected from the `#` autocomplete popup, while raw unconfirmed `#word` extraction handles single space-free tokens.

#### 2.1.2 Live Typing & Autocomplete Popup (`view/hints.blood`)

Applies in every title-entry surface: Quick Add title field, in-list add bar (where present), and the inline title editor of an open to-do card. (Project and area page titles do **not** run `#word` extraction so titles like `"Release #alpha"` are never surprised; projects/areas use `⇧⌘T`, the header tag strip, or drag-and-drop.)

1. **Activation:** As soon as `typing(text_before_caret)` detects an active `#` token at the caret (even a bare `#` at a valid opening boundary), open the non-blocking autocomplete popover anchored beneath the `#` character.
2. **Matching (`P-53a`):** Match the fragment after `#` (call it `q`) against all tags in `book.tags` (excluding tags already attached to this draft/to-do) using **forgiving search** (`fold(tag.name)` via `core/search.blood:fold` — case-insensitive, diacritic/accent-insensitive, `ß→ss`, `æ→ae`, etc., substring matching).
   - **Ranking:**
     1. Exact folded match (`fold(name) == fold(q)`)
     2. Folded prefix match (`fold(name).starts_with(fold(q))`)
     3. Word-start match inside multi-word tag (e.g., `#prio` matching `"High Priority"`)
     4. Substring match (`fold(name).contains(fold(q))`)
     5. Tie-breaker within same rank: Tags-window pre-order DFS order (`P-45c`).
   - Show up to **6** matching existing tags (scrollable if needed, or capped at 6 + optional create row).
   - If a matching tag is nested under a parent, render its parent path in muted secondary text to the right (e.g., `Email` with `Work ›` muted).
3. **Create row:** If `q` is non-empty, passes `word_end` (contains at least one letter), and no existing tag has `fold(tag.name) == fold(q)`, append a final row: **`+ Create tag “<q>”`**.
4. **Live highlighting (Decision 8):** While typing in the title field, any valid completed `#word` token (before commit) is highlighted in Zonu's purple **"understood"** accent (`c.understood()`).
5. **Accepting a suggestion (`Tab`, arrow-selected `Return`, or click):**
   - Immediately strips the `#<fragment>` at the caret from the title text (collapsing any redundant double space at the removal site, keeping one space if words stand on both sides, or positioning caret cleanly).
   - Attaches the chosen tag's `id` (or creates a new top-level tag if `+ Create tag` was chosen) directly to the draft's / to-do's `tags` list so its pill appears immediately on the card/draft.
   - Dismisses the autocomplete popup and keeps keyboard focus in the title field.
   - Because acceptance immediately converts to a data tag ID, selecting a multi-word tag like `"High Priority"` via `#high` + `Tab` works seamlessly without leaving `"#High Priority"` in the title!
6. **Dismissing without accepting:** Pressing `Esc` while the `#` popup is open dismisses ONLY the popup (leaving the literal `#word` text intact for further editing and keeping focus in the title field).

#### 2.1.3 Commit-Time Extraction (Return / Blur / Save)

When the user commits a title (pressing `Return` in Quick Add or add bar, pressing `Return` or blurring the inline title editor of an open to-do card):

1. Scan `title` with `zonu.tags.find(title)` from left to right.
2. For each span `(start, end)`:
   - Extract `raw = title[start + 1 .. end]`.
   - Look up `fold(raw)` in `book.tags`:
     - **Hit:** reuse existing `tag.id`.
     - **Miss:** create a new top-level tag (`parent = 0`, `key = .None`, `name = raw`) appended to the end of `book.tags`.
   - Append `tag.id` to `item.tags` if not already present (deduplicated).
3. **Title cleanup:** Remove all extracted spans `(start, end)` from `title`. Around each removal site:
   - Collapse adjacent ASCII spaces into at most one space.
   - Trim leading and trailing whitespace.
   - Do **not** delete user punctuation such as `()`, `[]`, `,`, or `:`.
   - *Examples:*
     - `"Buy milk #errand"` → title `"Buy milk"`, tag `Errand`
     - `"#important Review Q3 budget #office"` → title `"Review Q3 budget"`, tags `[Important, Office]`
     - `"Fix C# parser #1 bug"` → title `"Fix C# parser #1 bug"`, tags `[]` (untouched)
     - `"Read https://example.com/a#top #reading"` → title `"Read https://example.com/a#top"`, tag `Reading`
4. **Empty-title guard (CRITICAL edge case):**
   - **New draft (Quick Add / add bar):** If stripping `#word` (and parsed dates per Decision 7) leaves an empty title `""`: do **not** create a blank nameless to-do. Instead, attach the extracted tag(s) to the draft's `draft_tags` (showing their pills), clear the `#word` text from the input, and keep focus in the title field so the user can type the title (or press `Return` again after typing).
   - **Existing to-do being edited inline:**
     - If the to-do previously had a non-empty title `prev_title` and the user replaced the entire text solely with `#word` token(s) so stripping yields `""`: attach the extracted tag(s) to `todo.tags` and **restore `prev_title`** (all in one Undo step) so no to-do is accidentally blanked.
     - If the to-do was newly created with an empty title (`"New To-Do"` placeholder) and the user types `#urgent` and blurs/commits: attach `urgent` to `todo.tags` and leave `todo.title == ""` (rendering placeholder `"New To-Do"`).
5. **Undo:** Committing a title that extracted `#word` tag(s) (and any newly auto-created `book.tags` entry) is recorded as **one atomic Undo step**. Undoing restores the pre-edit title, removes the newly attached tag(s) from the item, and removes any newly auto-created tag from `book.tags` (if no other action used it).

#### 2.1.4 Upgrading Legacy 0.3.0 `zonu.json` Files

Version 0.3.0 stores `#word` inside `todo.title` and has no top-level `"tags"` array.
- **Trigger:** Runs **once** on opening a `zonu.json` file that has **no top-level `"tags"` key** AND contains at least one existing to-do. (A file with `"tags": []` is already migrated and is never re-migrated.)
- **Safety:** Before modifying the in-memory book for migration, ensure Zonu's existing backup system (`backups.blood`) retains the untouched pre-migration 0.3.0 file.
- **Algorithm:**
  1. Iterate over `book.todos` in file order.
  2. Run `zonu.tags.find(todo.title)`.
  3. For each `#word`, find or create a top-level tag in `book.tags` matching `fold(word)` (preserving first-seen casing, `parent = 0`, `key = .None`), and append its `id` to `todo.tags` (deduplicated).
  4. Strip extracted `#word` spans from `todo.title` using §2.1.3's whitespace normalization — **except** if stripping would leave `todo.title` empty (e.g., a legacy to-do literally titled `"#errand"`), keep `todo.title` untouched while still attaching the `errand` tag ID.
  5. Do **not** inject starter tags (`P-43`) during migration; starter tags are only for brand-new books (§3.5).

### 2.2 Decision 2 & Keyboard Collisions (`K-81`, `K-82`, `P-50`)

1. **Text-field precedence (`K-81`):** While keyboard focus (first responder) is inside **any text input or editable text view** (to-do title, note, checklist item, project/area title, search field, Quick Find, Tags popover filter field, Tags window inline rename), macOS standard Emacs editing bindings (`⌃A`, `⌃B`, `⌃D`, `⌃E`, `⌃F`, `⌃H`, `⌃K`, `⌃U`) **always take precedence** over `⌃<key>` tag toggling.
   - Outside text fields (closed row selection, focused list, non-editing open card chrome), ALL assigned alphanumeric `⌃<key>` bindings work, including `A, B, D, E, F, H, K, U`.
   - Inside text fields, `⌃<key>` for letters **not** in `{A, B, D, E, F, H, K, U}` (and all digits `0–9`) may still toggle the tag on the open to-do/project/area unless consumed by macOS IME/system text input.
   - `⌃⌥<key>` (`K-82`, filter list) does **not** conflict with macOS Emacs keys and works whenever the main window is key and no modal sheet/popover captures it.
2. **`⌃⌥W` collision (`host.blood:29`):**
   - In Zonu today, global Quick Add is bound to `⌃⌥W`. If Quick Add moves to `⌃Space` (Chunk 01/15), `W` is completely free as a tag shortcut key.
   - **Dynamic collision rule:** The tag shortcut recorder (`§4.4`) inspects the active global Quick Add hotkey from Settings. If Quick Add is bound to `⌃⌥<X>` (e.g., `⌃⌥W`), `<X>` is dynamically refused as a tag key with inline explanation: `"⌃⌥W is currently used by Quick Add (change in Settings → Shortcuts)."` If the user later changes Quick Add to `⌃⌥<X>` while a tag already uses `<X>`, Settings warns and clears or flags the conflict.

### 2.3 Decisions 8 & 10: Visual Accent, Motion & Naming

- **Colours (Decision 8):** All tag colors live as semantic light/dark/high-contrast tokens in `view/look.blood`. Understood `#word` tokens during typing and active Tag Filter Bar pills use Zonu's purple accent (`c.tag_accent()` / `c.understood()`); neutral tag pills use calm warm-neutral chip surfaces.
- **Motion:** All tag transitions (filter bar show/hide, row fade-out on filter mismatch, pill selection state, popover appearance) stay within `≤ 200 ms` (`zonu.look.QUICK` 130 ms enter / 110 ms exit; instant when `reduce_motion` is enabled). Navigating to `Place.Tag { id }` is instant (0 ms).
- **Naming & Localization (Decision 10, `P-43`):** Use ordinary words (`Tags`, `No Tag`, `All`, `New Tag`, `Create tag`). Starter tags are localized to Zonu's two supported languages (English and German) on first run only (§3.5).

---

## 3. Tag Data Model, Hierarchy & Inheritance

### 3.1 Schema, Uniqueness & Canonical Order (`P-45a`, `P-45c`, `P-46`)

Persisted in `zonu.json` (fields defined with Chunk 02; empty fields omitted on to-dos/projects/areas for 0.3.0 compatibility):

```blood
@derive(Eq, std.Json)
pub struct Tag {
    pub id: u64
    pub name: str
    /// Parent tag ID, or 0 for a top-level tag.
    pub parent: u64 = 0
    /// Optional single ASCII lowercase letter ('a'..'z') or digit ('0'..'9').
    pub key: Option<str> = .None
}
```

Item references:
- `Todo.tags: Vec<u64> = []` (omitted from JSON when empty)
- `List.tags: Vec<u64> = []` (project tags; omitted when empty)
- `Folder.tags: Vec<u64> = []` (area tags; omitted when empty)
- `Book.tags: Vec<zonu.Tag> = []` (top-level array; omitted when empty on pre-tag books, written once tags exist)

#### Invariants (Enforced on Mutate and in `Book.mend`)

1. **Global folded uniqueness:** No two tags in `book.tags` may share the same `fold(tag.name)`, even under different parents (matching Things 3).
   - Leading/trailing whitespace is trimmed; internal newlines are replaced by spaces; empty names are rejected; maximum length 100 Unicode scalars.
   - If `Book.mend` encounters duplicate folded names from a hand-edited/corrupted file, it keeps the first tag, remaps all references to the duplicate ID onto the kept ID, and removes the duplicate.
2. **Valid acyclic tree:**
   - Every non-zero `tag.parent` must reference an existing tag in `book.tags`.
   - No tag may be its own ancestor (cycle prevention).
   - `Book.mend` resets any dangling or cyclic `parent` to `0`.
   - Arbitrary nesting depth is permitted in data; visual indentation caps at **6 levels** (see §4.1 & §5.2).
3. **Unique canonical shortcut keys:**
   - `tag.key`, when `.Some(k)`, is a single ASCII lowercase character in `'a'..'z' | '0'..'9'`.
   - At most one tag in `book.tags` may hold a given `key`. `Book.mend` clears invalid or duplicate keys (keeping first).
4. **Clean item references:**
   - `todo.tags`, `list.tags`, `folder.tags` contain unique valid tag IDs in `book.tags` (no duplicates, no dangling IDs; `Book.mend` prunes dangling/duplicate IDs).
5. **Canonical display order (`P-45c`):**
   - Sibling order is the relative order of tags sharing the same `parent` in `book.tags`.
   - **Canonical flat order** (used by Tag Filter Bar, Tags Popover unfiltered list, and Tags window outline) is **pre-order depth-first traversal**: each top-level tag in `book.tags` order, immediately followed recursively by its children in `book.tags` order.

### 3.2 Inheritance & Ancestor Closure (`P-04`, `P-14`, `P-46`, `P-47`)

Define helper functions on `Book`:

- `ancestors(book, tag_id)` = `{tag_id}` ∪ `{all ancestor IDs walking tag.parent up to 0}`.
- `closure(book, set)` = ⋃ `{ancestors(book, t) | t ∈ set}`.
- `direct_inherited(book, item)`:
  - For an **Area** `a`: `∅`
  - For a **Project** `p` in Area `a` (if `p.folder != 0`): `a.tags` (else `∅`)
  - For a **To-do** `t` in Project `p` (where `!p.loose`) in Area `a`: `p.tags ∪ a.tags`
  - For a **To-do** `t` directly in Area `a` (in `a`'s hidden `loose` list): `a.tags`
  - For a **To-do** `t` in Inbox or global loose list (`folder == 0`, `loose` or `INBOX`): `∅`
- `effective_direct(book, item)` = `item.tags ∪ direct_inherited(book, item)`.
- `matching_tags(book, item)` = `closure(book, effective_direct(book, item))`.

**Matching rule (`P-46`, `P-47`):** An item matches a tag `T` (for filtering, cross-list tag view, and search) **if and only if** `T ∈ matching_tags(book, item)`.
- Example: Area `Work` has tag `Office`. Project `Q3` (inside `Work`) has tag `Finance`. Tag `Urgent` is nested under parent tag `Priority`. To-do `"Send invoice"` (inside `Q3`) has direct tag `Urgent`.
  - `effective_direct("Send invoice")` = `{Urgent, Finance, Office}`.
  - `matching_tags("Send invoice")` = `{Urgent, Priority, Finance, Office}`.
  - Filtering Today by `Priority` matches `"Send invoice"`. Filtering Today by `Office` matches `"Send invoice"`. Filtering Today by `Office` + `Priority` (`⌘-click`) matches `"Send invoice"`.

### 3.3 Visibility of Direct vs. Inherited Tags (`P-04`, `P-14`, `P-47`)

| Surface | Tags Displayed | Interactive? |
| --- | --- | --- |
| **Closed to-do row** | Direct `todo.tags` only (in canonical order; truncated with `+N` overflow badge if narrow). **Never** shows inherited project/area tags. | Display-only (clicks pass to row selection/open) |
| **Open to-do card (Chunk 13)** | Direct `todo.tags` only as removable pills (`P-52`). Inherited tags are **not** shown on the card (matches Things 3; avoids user attempting to delete an area/project tag from one to-do). | Selectable pill + `⌫` / `×`, inline add |
| **Project row** (sidebar/Area/Today/Upcoming/Anytime/Someday) | Direct `project.tags` only (subtle pills on list rows; sidebar rows show no tag pills). **Never** shows area tags. | Display-only on list row |
| **Project page header (Chunk 09)** | Direct `project.tags` only beneath the project title. Does **not** repeat parent area tags. | Selectable pill + `⌫` / `×`, `⇧⌘T` |
| **Area page header (Chunk 09)** | Direct `area.tags` beneath the area title. | Selectable pill + `⌫` / `×`, `⇧⌘T` |
| **Quick Add panel (Chunk 15)** | Draft direct `tags` only. | Removable pills + `⇧⌘T` + `#word` |

### 3.4 Container-Tag Exclusion Rule for Filter Bars (`P-04`, `P-14`)

To prevent redundant filter pills that trivially match 100% of items on the current page:

- **On a Project page (`Place.Project { id: p }`):**
  `excluded = closure(book, p.tags ∪ area(p).tags)`.
  Every tag in `excluded` is omitted from the project page's Tag Filter Bar.
  *Note:* Descendant tags of a tag in `p.tags` are **not** in `excluded` (closure walks *up* to ancestors, not *down* to children), so if project `p` has parent tag `Priority` and one to-do inside `p` has child tag `High`, `High` **still appears** in `p`'s filter bar so the user can narrow to `High`!
- **On an Area page (`Place.Area { id: a }`):**
  `excluded = closure(book, a.tags)`.
  Tags directly on `a` (and their ancestors) are omitted from the area page's filter bar; tags on projects inside `a` and on to-dos inside `a` (or its projects) **are** included.
- **On a Cross-List Tag View (`Place.Tag { id: t }`):**
  `excluded = closure(book, {t})`.
  The viewed tag `t` and its ancestors are omitted; child tags of `t` and all other co-occurring tags **are** included so the user can intersect or narrow further.
- **On all Smart Lists** (`Inbox`, `Today`, `Upcoming`, `Anytime`, `Someday`, `Tomorrow`, `Deadlines`, `Logbook`, `Trash`, `Starred`, `All Projects`, `Later Projects`):
  `excluded = ∅`.

### 3.5 Starter Tags (`P-43`)

Seeded **only** inside `store.starter(lang, ...)` when creating a brand-new `zonu.json` on first run. **Never** re-added if deleted by the user, and **never** injected when opening or migrating an existing `zonu.json`.

| Order | English (`Lang.En`) | German (`Lang.De`) | Default Parent | Default Shortcut |
| --- | --- | --- | --- | --- |
| 1 | `Home` | `Zuhause` | `0` (top-level) | `.None` |
| 2 | `Office` | `Büro` | `0` (top-level) | `.None` |
| 3 | `Errand` | `Besorgung` | `0` (top-level) | `.None` |
| 4 | `Important` | `Wichtig` | `0` (top-level) | `.None` |
| 5 | `Pending` | `Wartend` | `0` (top-level) | `.None` |

All starter tags are ordinary tags in `book.tags` and may be freely renamed, nested, reordered, given shortcuts, or deleted.

---

## 4. Tags Management Window (`⌃⌘T`, `P-44`, `K-79`)

### 4.1 Window Behaviour, Geometry & Anatomy

- **Type:** Non-modal floating utility window (`NSPanel`-style utility window, `Win.Tags` in `host.blood`), titled `"Tags"` (DE: `"Tags"`).
- **Opening / Closing (`K-79`):**
  - Menu bar: **`Window → Tags`** (`⌃⌘T`).
  - Also accessible while **Quick Add** is open: pressing `⌃⌘T` from Quick Add opens/focuses the Tags utility window without dismissing Quick Add (so the user can create, reorder, or drag tags into Quick Add or verify shortcuts).
  - Pressing `⌃⌘T` when the Tags window is already open: if not key, brings it to front and makes it key; if already key, closes it (toggle).
  - `⌘W` closes the Tags window. `Esc` closes the Tags window **only** when neither inline rename nor shortcut recording is active.
  - Window size & position persist across sessions within the running app (default size: `320 × 440 pt`, min `260 × 280 pt`, resizable).
- **Layout:**
  - **Main area:** Scrollable outline view displaying `book.tags` in canonical pre-order DFS order.
    - Row height: `30 pt`, horizontal padding `10 pt`.
    - Indentation: `16 pt` per nesting level, visually capped at 6 levels (`96 pt`).
    - **Disclosure triangle (`14 × 14 pt`):** Shown only on tags that have ≥ 1 child tag. Click or `→` expands; click or `←` collapses. Collapse state is UI-only per session (all tags default expanded on app launch; dragging a tag over a collapsed parent for `≥ 500 ms` auto-expands it).
    - **Tag name:** Single-line truncated with ellipsis on overflow; full name shown in tooltip.
    - **Shortcut cell (right-aligned, `52 pt` wide):** Displays assigned key cap (e.g., `⌃H`) in subtle secondary pill; empty (or subtle `+` / keycap outline on row hover) when unassigned.
  - **Bottom action bar (`34 pt` height, top hairline):**
    - Left: `+` button (`New Tag`, tooltip `⌘N`), `−` button (`Delete Tag`, disabled when no row selected, tooltip `⌫`).
    - Right: subtle count label (`"<N> tags"` or `"<K> items"` for the selected tag).

### 4.2 Creating, Renaming & Deleting Tags (`P-45`, `P-45a`, `P-45b`)

- **Create (`P-45`):**
  - Click `+`, press `⌘N` while Tags window is key, or right-click empty area → `New Tag`.
  - Appends a new sibling tag after the currently selected tag (at the same `parent` level as the selection; or at the end of top-level tags if nothing is selected), scrolls it into view, and immediately enters inline rename mode with placeholder `"New Tag"`.
  - Context menu on a tag row also offers **`New Nested Tag`** (creates a child under that tag, expands the parent if collapsed, enters inline rename).
  - Committing (`Return` or blur):
    - If empty/whitespace-only: silently cancels creation (removes the temporary row, no undo entry).
    - If `fold(name)` collides with an existing tag: plays system beep, shows inline popover/error `"A tag named “<Existing>” already exists."`, keeps inline editor active with text selected.
    - Otherwise: persists tag (1 Undo step).
  - Cancelling (`Esc` during initial creation): removes the temporary row without creating an undo entry.
- **Rename (`P-45a`):**
  - Double-click the tag name, press `Return` while a tag row is selected, or context menu → `Rename Tag`.
  - Enters inline text field over the row's name with entire text selected.
  - `Return` or blur commits:
    - If unchanged or empty: reverts to previous name (no-op).
    - If `fold(new_name)` collides with a *different* existing tag: system beep + inline error `"A tag named “<Existing>” already exists."`, keeps editor focused. (Changing only capitalization/accents on the *same* tag, e.g. `errand` → `Errand`, IS allowed!)
    - Otherwise: updates `tag.name` in `book.tags` (1 Undo step). Because all to-dos, projects, areas, filter bars, and open tag views reference `tag.id`, the new name updates **everywhere immediately**.
  - `Esc` cancels and restores the previous name.
- **Delete (`P-45b`):**
  - Click `−`, press `⌫` / `⌘⌫` while a tag row is selected (outside inline text editing), or context menu → `Delete Tag`.
  - Supports multi-selection (`⌘-click` / `⇧-click`) in the Tags outline view for batch delete.
  - **Confirmation rule:**
    - Compute `subtree` = selected tag(s) ∪ all their descendant tags.
    - Compute `usage_count` = number of distinct items (open, logged, or trashed to-dos, projects, areas, and repeating templates) referencing any tag in `subtree`.
    - If `subtree.len() == 1` (single leaf tag) AND `usage_count == 0`: delete immediately without modal alert (1 Undo step).
    - Otherwise, present a sheet attached to the Tags window:
      - Leaf tag in use: Title `"Delete tag “<Name>”?"`, body `"This tag will be removed from <N> items. The items themselves will not be deleted."`, buttons `Cancel` (default `Esc`), `Delete` (destructive).
      - Parent tag with children (or multiple tags): Title `"Delete “<Name>” and <M> nested tags?"` (or `"Delete <K> tags?"`), body `"These tags will be removed from <N> items. The items themselves will not be deleted."`, buttons `Cancel`, `Delete` (destructive).
  - On confirm: remove all IDs in `subtree` from `book.tags`, `todo.tags`, `list.tags`, `folder.tags`, `trash`, and `templates` in **one atomic Undo step**.

### 4.3 Reordering & Nesting Tags (`P-45c`, `P-46`)

- **Drag-and-drop inside Tags outline view:**
  - Dragging a tag row carries the tag **together with its entire descendant subtree**.
  - **Drop targets (standard macOS outline view visual feedback):**
    1. **Between rows (horizontal accent insertion line with leading circle):** Reorders the dragged tag among siblings at the target indentation level (moving horizontally left/right while hovering at the end of a parent's children chooses between nesting inside that parent vs. outdenting to the parent's sibling level!).
    2. **Directly onto a tag row (rounded accent ring around the target row):** Nests the dragged tag as the **last child** of the target tag (`tag.parent = target.id`), auto-expanding `target` if collapsed.
  - **Cycle prevention:** If the drop target is the dragged tag itself or any descendant of the dragged tag, reject the drop (no drop indicator, forbidden cursor, no-op on release).
  - **Live effect (`P-45c`):** Reordering immediately updates the Tag Filter Bar pill order in all open main windows and the Tags Popover list order.
- **Keyboard reordering/nesting in Tags window:**
  - `⌘↑` / `⌘↓`: move selected tag up/down among its siblings (consistent with Chunk 01's `K-27`/`K-28`).
  - `Tab` / `⇧Tab` (when row selected, not editing): nest under previous sibling / outdent to parent's sibling level.
  - Every reorder/reparent is 1 Undo step.

### 4.4 Assigning Tag Keyboard Shortcuts (`P-50`)

- **Entering recording mode:**
  - Click the shortcut cell on a tag row, choose context menu → `Assign Shortcut`, or press `Tab` from an active inline rename to jump straight into that row's shortcut cell.
  - While recording: the shortcut cell displays a focused purple/system accent ring and placeholder text `"Type key…"`.
- **Accepted keys:**
  - Single Latin letter `A–Z` (normalized to lowercase `'a'..'z'`, displayed uppercase as `⌃A`…`⌃Z`) or ASCII digit `0–9` (`⌃0`…`⌃9`), pressed with **no modifiers** (or with `⌃` held, stripped to the base key for convenience).
  - Use physical/layout-aware base character so US and German QWERTZ keyboards map naturally (e.g., pressing `Y` or `Z` records the character on that keyboard layout; Umlauts `ä/ö/ü` are refused to keep shortcut storage ASCII-portable, or refused cleanly with feedback).
- **Clearing / Cancelling:**
  - `⌫` or `Delete` while recording: clears `tag.key = .None` and exits recording (1 Undo step).
  - `Esc` or clicking outside: exits recording without changing `tag.key`.
- **Refused keys (3.0.3 + Zonu collisions):**
  - **System/app reserved keys:** Refuse Space, Return, Tab, Escape, arrows, function keys, punctuation (`[`, `]`, etc.), and any key bound to global Quick Add as `⌃⌥<key>` (e.g., `W` while Quick Add is `⌃⌥W`; see §2.2).
  - **Already-assigned tag key:** If another tag `other` already has `other.key == .Some(k)`, refuse the assignment, play system beep, and show an inline tooltip/popover anchored to the cell: `"Already used by “<other.name>”"` while keeping recording active so the user can type a different key.
  - **Note on `A, B, D, E, F, H, K, U`:** These keys ARE accepted here because they work on rows/lists (`K-81`) and for filtering (`K-82`). Inside text fields, macOS Emacs editing keys take priority (§2.2).

### 4.5 Context Menu in Tags Window

Right-clicking (or `Control-click`) a tag row opens a native macOS menu (`mac/menu.m`):
- `Show Tagged Items` (opens `Place.Tag { id }` in the frontmost main window, `P-53`)
- `Rename Tag` (`P-45a`)
- `Assign Shortcut` / `Clear Shortcut` (`P-50`)
- `New Nested Tag` (`P-46`)
- *(separator)*
- `Delete Tag…` (`P-45b`)

### 4.6 Dragging Tags Between Windows (`P-51a`)

Both directions are supported, including in **Upcoming**:

1. **Tag (from Tags window) → Item (in Main Window or Quick Add):**
   - Dragging a tag row out of the Tags window shows a compact floating tag-pill drag preview (`"<TagName>"`) with a copy (`+`) badge over valid drop targets.
   - **Valid drop targets:**
     - Any to-do row in any list (`Inbox`, `Today`, `Upcoming`, `Anytime`, `Someday`, `Project`, `Area`, `Search`, `Tag view`, `Starred`, `Tomorrow`, `Deadlines`). If the hovered to-do row is part of a multi-selection (`picked`), **all selected to-dos** highlight and receive the tag on drop!
     - An open in-place to-do card (Chunk 13).
     - A project row (in sidebar, Area page, Today, Upcoming, Anytime, Someday) → attaches tag to `project.tags` (`P-14`).
     - A project page header or area page header → attaches tag to `project.tags` / `area.tags`.
     - An area row in sidebar or area section header in Anytime / Someday / grouped Today → attaches tag to `area.tags` (`P-04`).
     - The Quick Add panel → attaches tag to Quick Add's draft tags.
   - **Invalid drop targets:** Bare date headers in Upcoming, smart-list sidebar rows (`Inbox`, `Today`, etc.), Trash/Logbook read-only chrome, empty page background.
   - Dropping a tag that an item already directly has is a safe no-op (no duplicate ID).
2. **Item(s) (from Main Window) → Tag (in Tags window):**
   - Dragging 1 or N selected to-do rows (or a project from the sidebar/list) onto a tag row in the Tags window highlights that tag row with a rounded accent ring and shows the copy (`+`) cursor badge.
   - On drop: attaches that tag directly to every dragged item (`todo.tags` / `list.tags`) in **one Undo step**. Does **not** move the dragged items out of their current list, project, or schedule!

---

## 5. Tags Popover (`⇧⌘T`, `P-51`, `K-80`, `K-211`) & Removing Tags (`P-52`)

### 5.1 Entry Points & Target Resolution (`K-80`, `P-04`, `P-04a`, `P-14`, `P-51`)

Pressing **`⇧⌘T`** (`K-80`) — or choosing **`Tags…`** from a context menu, toolbar, or header button — opens the Tags Popover bound to the resolved target set:

| Active Context | Target Items Modified | Popover Anchor |
| --- | --- | --- |
| 1 or N closed to-do rows selected | All selected to-dos (`picked`) | Topmost visible selected row (or toolbar Tags button if triggered by click) |
| 1 open in-place to-do card | That open to-do | Card's tag strip / Tags icon button |
| Project header focused, OR `Tags…` on project header/overflow menu | That project (`list.tags`, `P-14`) | Project header's tag strip / button |
| Control-click project in sidebar → `Tags…` (3.20.7, `P-14`) | That project (`list.tags`) | Sidebar project row |
| Area header focused, OR `Tags…` on area header/sidebar (`P-04`) | That area (`folder.tags`) | Area header / sidebar area row |
| Control-click area section header in Anytime, Someday, or grouped Today → `Tags…` (3.21, `P-04a`) | That area (`folder.tags`) | Area section header |
| Quick Add panel active (Chunk 15) | Quick Add's draft `tags` | Quick Add's Tags button |
| Nothing selected on a Project or Area page | Fallback to the current Project or Area itself! | Page header |
| Nothing selected on a Smart List (Inbox/Today/etc.) | `⇧⌘T` disabled / no-op (menu item greyed out) | — |

### 5.2 Popover Structure & Forgiving Search (`P-53a`)

- **Surface:** Native macOS frosted popover (`surface(c)` in `view/hints.blood`, `240 pt` wide, max height `320 pt` scrollable body, 11 pt corner radius, directional arrow toward anchor).
- **Top search field (`32 pt` height):**
  - Auto-focused as **first responder** immediately when the popover opens.
  - Placeholder: `"Filter or create tag…"` (DE: `"Tag filtern oder erstellen…"`).
- **Tag list body:**
  - **When query is empty:** Lists every tag in `book.tags` in canonical pre-order DFS order (`P-45c`), visually indented by `12 pt × min(depth, 5)`.
  - **When query `q` is non-empty:** Filters `book.tags` using **forgiving search (`P-53a`)**: `fold(tag.name).contains(fold(q))` (case-insensitive, diacritic/accent-insensitive, substring match — e.g., `"ran"` matches `"Errand"`, `"buro"` matches `"Büro"`, `"cafe"` matches `"Café"`).
    - Results ranked: exact folded match > prefix > word-boundary > substring > canonical order.
    - Nested matches render unindented in the filtered list with a muted trailing parent breadcrumb (`Work ›`) so hierarchy remains clear.
  - **Each row (`28 pt` height):**
    1. **Leading tri-state check column (`18 pt`):**
       - Unchecked: blank (subtle empty square on hover or clean Things-style checkmark column — checkmark absent when off).
       - Checked: **`✓`** in accent color (ALL target items directly carry this tag).
       - Mixed / Indeterminate: **`–`** horizontal dash in accent color (SOME, not all, target items directly carry this tag).
    2. **Tag name** (13 pt regular, matching substring subtly semibold when filtering).
    3. **Trailing metadata:** Assigned shortcut badge (`⌃H`) in muted 11 pt text (or parent breadcrumb when filtered).

### 5.3 Tri-State Mixed-Selection Rule (`P-51`, 3.15.2) & On-the-Fly Creation (`P-45`, 3.13.9)

#### Tri-State Toggle Semantics (CRITICAL — Things 3.15.2)

For target set `Targets` (`|Targets| >= 1`) and tag `T`:
- Let `have = |{x ∈ Targets | T ∈ x.tags}|`. (Uses **direct** tags only; inherited tags do NOT count as checked!)
- Display state:
  - `have == 0` → **Unchecked**
  - `0 < have < |Targets|` → **Mixed (`–`)**
  - `have == |Targets|` → **Checked (`✓`)**
- **State transition on toggle (click, `⌥Space`, or `Return`):**
  - **Unchecked → Checked:** Add `T` to `x.tags` for every `x ∈ Targets`.
  - **Mixed (`–`) → Checked:** Add `T` to `x.tags` for every `x ∈ Targets` that did not already have `T`. **Never removes `T` from items that already had it on the first press!**
  - **Checked (`✓`) → Unchecked:** Remove `T` from `x.tags` for every `x ∈ Targets`.

#### Creating a New Tag On the Fly (Things 3.13.9)

- When the trimmed query `Q` is non-empty and **no** existing tag in `book.tags` satisfies `fold(tag.name) == fold(Q)`:
  - Show a dedicated row at the bottom of the list (or as the sole row if 0 existing tags match): **`+ Create tag “<Q>”`** (DE: **`+ Tag „<Q>“ erstellen`**).
  - Activating this row (click, `Return`, or `⌥Space`):
    1. Appends a new top-level tag (`name: Q, parent: 0, key: .None`) to `book.tags`.
    2. Immediately attaches the new tag's `id` to every item in `Targets`.
    3. Updates filter bars and Tags window live.

### 5.4 Keyboard Navigation Inside Tags Popover (`K-211`)

Track two UI states inside the popover: `query: str` and `lit: Option<usize>` (roving highlight index).
- On open: `query = ""`, `lit = .None` (unless there are tags and the user starts typing or presses `↓`, at which point `lit = .Some(0)`).
- **Typing any text:** updates `query` and sets `lit = .Some(0)` (highlighting the top matching tag, or the `+ Create tag` row if 0 matches).
- **`↓` / `↑`:** moves roving highlight `lit` down/up through visible rows (stops at top/bottom; scrolls highlighted row into view; VoiceOver announces tag name + state `"checked"` / `"mixed"` / `"unchecked"`).
- **`⌥Space` (`K-211`):**
  - If `lit` is `.Some(i)`: toggles row `i` using the tri-state rule (or creates & attaches if row `i` is `+ Create tag`), **keeps the popover open**, and selects all text in `query` (or clears `query` if created) so the user can immediately type or arrow to the next tag!
  - If `lit` is `.None` and list is non-empty: sets `lit = .Some(0)` and toggles row `0`, keeping popover open.
- **`Return` / `Enter`:**
  - If `lit` is `.Some(i)` **and** the user has typed a non-empty query OR arrowed to row `i` without yet toggling it via `⌥Space`: toggles row `i` (or creates & attaches if `+ Create tag`) and **closes the popover**.
  - Otherwise (e.g., user toggled tags with mouse clicks or `⌥Space` and now presses `Return` to finish): **closes the popover** without accidentally toggling an unintended row.
- **Mouse click on a row:** immediately toggles that row (or creates & attaches), sets `lit = .None`, keeps the popover open for multi-tagging, and returns focus to the search field.
- **`Esc` or click outside:** closes the popover immediately. All changes toggled before closing are preserved (each popover session coalesces into **one atomic Undo step** `"Edit Tags"`).

### 5.5 Removing a Tag from an Item (`P-52`)

Removing a tag from an item removes the tag ID from that item's `tags` array ONLY; the tag itself remains intact in `book.tags` (even if 0 items now use it).

All supported removal methods:
1. **Inline pill deletion (open to-do card, project header, area header, Quick Add):**
   - Click a direct tag pill → pill enters **selected** state (filled accent background + focus ring).
   - Press `⌫` (Backspace) or `Delete` → removes that tag from the item; focus moves to the next pill (or previous pill if it was last, or the inline tag field if none left).
   - Clicking the subtle `×` button on a hovered/selected pill removes it in one click.
   - Pressing `←` / `→` moves roving selection between pills in the strip.
   - Pressing `⌫` at caret offset 0 of the inline tag text field selects the rightmost pill; a second `⌫` removes it (standard `NSTokenField` ergonomics).
2. **Tags Popover (`⇧⌘T`):** Uncheck a checked tag (click, `⌥Space`, or `Return`).
3. **Tag Keyboard Shortcut (`⌃<key>`, `K-81`):** Pressing the tag's shortcut again removes it (§5.6).
4. **Inherited tags cannot be removed from a child item:** Because inherited tags are owned by the project or area, they do not render as removable pills on the to-do. To remove them, edit the project or area via its header or context menu (`P-04`, `P-04a`, `P-14`).

### 5.6 Toggling a Tag via Keyboard Shortcut (`⌃<key>`, `K-81`)

When the user presses **`⌃<key>`** (where `<key>` is bound to tag `T` in `book.tags`) and text-field Emacs precedence (§2.2) does **not** consume it:
- Resolves the same target set `Targets` as `⇧⌘T` (§5.1: selected closed rows, open to-do card, focused project/area header, or Quick Add draft).
- Applies the exact same **non-destructive tri-state rule** as the Tags Popover (§5.3, 3.15.2):
  - If `0` or `some` targets directly have `T` → adds `T` directly to all targets (`1 Undo step`).
  - If `all` targets directly have `T` → removes `T` directly from all targets (`1 Undo step`).
- **Feedback:** Tag pills on the target row(s)/card/header appear or disappear immediately (≤ 130 ms `QUICK` transition). When VoiceOver is enabled, announces `"Added tag <Name>"` or `"Removed tag <Name>"` (with item count if multi-select).

---

## 6. Tag Filter Bar (`P-48`, `P-48a`, `P-48b`, `P-49`, `K-82`, `K-83`, `K-84`)

### 6.1 Visibility & Eligible Tag Set (`P-48`, `L-40`, `P-49`)

Mounted inside Chunk 04's reserved filter-bar slot directly below the page title (and below project/area notes when present, above the list rows/sections).

Given the current page (`Place`) and its unfiltered item set `Items` (every open/visible item belonging to that place; on Logbook/Trash, the items in that list):
1. Compute `excluded` per §3.4 (empty on smart lists; `closure(project ∪ area)` on Project page; `closure(area)` on Area page; `closure({tag})` on Tag view).
2. For each `item ∈ Items`, compute its **view-eligible tags**:
   `eligible(item) = matching_tags(book, item) \ excluded`.
3. Compute the bar's **eligible tag set**:
   `BarTags = ⋃ { eligible(item) | item ∈ Items }`, ordered in canonical pre-order DFS order (`P-45c`).
4. **Bar visibility:**
   - If `BarTags` is **empty**: the Tag Filter Bar is **hidden** (`0 pt` height; no vertical gap added).
   - If `BarTags` is **non-empty**: the Tag Filter Bar is **visible** (`32 pt` row height).
5. **`No Tag` pill visibility (`P-49`):**
   - Shown **if and only if** the bar is visible (`BarTags` non-empty) **AND** at least one `item ∈ Items` has `eligible(item) == ∅`.
   - *Subtle parity check:*
     - On a Smart List (`Today`, `Anytime`, etc.), an item inheriting a project/area tag has non-empty `eligible(item)`, so it is **not** untagged and does **not** match `No Tag`.
     - On a Project page whose project has tag `Work`, `Work ∈ excluded`; an item in that project with no *additional* tags has `eligible(item) == ∅`, so `No Tag` **is** shown if another item in that project has an additional tag (e.g., `Urgent`), letting the user isolate items with no extra tags.
     - If **every** item in the view has at least one eligible tag, `No Tag` is hidden.

### 6.2 Pill Layout & Overflow Handling (`P-45c`, `P-48`)

Single horizontal strip (never wraps to multiple lines, preventing vertical page jump):
- Left-to-right pill order:
  1. **`All`** pill (DE: **`Alle`**)
  2. Each tag in `BarTags` in canonical pre-order DFS order (`P-45c`)
  3. **`No Tag`** pill (DE: **`Kein Tag`**), when applicable (§6.1)
- **Pill height & spacing:** `22 pt` height, `11 pt` corner radius (full capsule), `9 pt` horizontal padding, `6 pt` horizontal gap between pills, `12 pt` medium label.
- **Overflow:** When pills exceed the available content width:
  - Always keep `All` and every **currently active** filter pill visible in the main strip (promoting active overflow pills immediately after `All` if necessary, so an active filter is **never** hidden out of sight!).
  - Remaining pills that do not fit are placed behind a trailing **`…`** capsule button (labeled `"More tags"` for VoiceOver; shows a subtle purple tint/dot if any overflow pill is active).
  - Clicking **`…`** opens a compact frosted popover listing the overflow pills vertically with checkmarks for active tags; plain click and `⌘-click` work identically to the bar.
- **Hover tooltip:** Hovering any tag pill with an assigned shortcut displays `"<TagName> (⌃⌥<KEY>)"`; hovering without a shortcut displays the full name (useful if truncated) and parent path if nested (`"Work › Email"`).

### 6.3 Filter State Machine & Pointer Interactions (`P-48`, `P-48a`, `P-49`, `K-83`)

Per-window filter state:
```blood
pub enum TagFilter {
    All
    NoTag
    Tags { ids: Vec<u64> } // non-empty, conjunctive AND
}
```

**Matching predicate for an item in the current view:**
- `.All` → `true`
- `.NoTag` → `eligible(item).is_empty()`
- `.Tags { ids }` → `∀ t ∈ ids : t ∈ matching_tags(book, item)` (conjunctive **AND**, where each `t` matches direct, inherited, and descendant tags!)

**Pointer actions:**

| Current State | Action | Next State |
| --- | --- | --- |
| Any | Click `All` | `.All` |
| `.All` or `.NoTag` | Plain click tag `T` | `.Tags { ids: [T] }` |
| `.Tags { ids: [T] }` | Plain click same tag `T` | `.All` *(toggle off)* |
| `.Tags { ids: [T, U, ...] }` | Plain click tag `T` (or another tag `V`) | `.Tags { ids: [T] }` (or `.Tags { ids: [V] }`) |
| `.All` or `.NoTag` | `⌘-click` tag `T` (`K-83`) | `.Tags { ids: [T] }` |
| `.Tags { ids }` (`T ∉ ids`) | `⌘-click` tag `T` (`K-83`) | `.Tags { ids: ids + [T] }` *(AND)* |
| `.Tags { ids }` (`T ∈ ids`, `|ids| > 1`) | `⌘-click` tag `T` (`K-83`) | `.Tags { ids: ids \ {T} }` |
| `.Tags { ids: [T] }` | `⌘-click` tag `T` (`K-83`) | `.All` |
| `.All` or `.Tags { .. }` | Plain click or `⌘-click` `No Tag` | `.NoTag` *(mutually exclusive with tags)* |
| `.NoTag` | Plain click or `⌘-click` `No Tag` | `.All` |

- **Section & heading visibility under a filter:**
  - In grouped views (Anytime, Someday, grouped Today, Upcoming, Project with headings): hide sections/groups/headings that have 0 matching items while a filter is active (exception: keep a heading visible if a newly created open card sits inside it).
  - Preserve the view's native grouping (e.g., grouped Today stays grouped by project/area; Upcoming stays grouped by date; Logbook stays grouped chronologically).

### 6.4 Keyboard Filtering (`K-82`, `K-84`)

- **`⌃⌥<key>` (`K-82`):**
  1. Look up tag `T` in `book.tags` with `tag.key == .Some(<key>)`. If none, no-op.
  2. Check whether `T ∈ BarTags` (eligible and present on ≥ 1 item in the current view).
     - **If `T ∉ BarTags`:** No-op (do not apply an empty filter). If VoiceOver is active, announce `"No items with tag <T.name> in <Place>"`.
     - **If `T ∈ BarTags`:** Toggle `T` in the active filter set (full keyboard parity with `⌘-click` multi-tag filtering):
       - `.All` or `.NoTag` → `.Tags { ids: [T] }`
       - `.Tags { ids }` with `T ∉ ids` → `.Tags { ids: ids + [T] }`
       - `.Tags { ids }` with `T ∈ ids` → remove `T` (revert to `.All` if empty).
  3. Announce active filter state to VoiceOver (e.g., `"Filtered by Errand, 4 items"` or `"Filter cleared"`).
- **`⌃Esc` (`K-84`):**
  - If `filter != .All`, resets `filter = .All` and announces `"Tag filter cleared"` to VoiceOver.
  - Does not steal plain `Esc` (which dismisses popovers, closes an open card, or clears row selection).
- **Focus navigation on the bar:** When Full Keyboard Access (`F6` / `Tab`) focuses the Tag Filter Bar, `←` / `→` move roving focus across pills, `Space` / `Return` activates (plain click), and `⌘Return` / `⌘Space` multi-toggles (`⌘-click`).

### 6.5 Auto-Clearing Rules (`P-48b`) & Creating Items While Filtered

1. **Switching lists (`P-48b`, 3.15.7):** Navigating to any different `Place` (`App.go`) immediately resets that window's `TagFilter` to `.All`.
2. **Revealing a hidden item (`P-48b`, 3.8.1):** Whenever an action reveals or navigates to a specific to-do or project inside the current view that is currently hidden by `TagFilter` — including `⌘L` (Show in Project), selecting a Quick Find result, opening a `zonu://` item link, or clicking Undo to restore a deleted/completed item that doesn't match the filter — automatically reset `TagFilter` to `.All` **before** scrolling to and selecting the target item.
3. **Creating a new to-do while a tag filter is active (CRITICAL edge case):**
   - **No auto-tagging (matches Things 3):** A tag filter is strictly a visual lens, not a creation context. Creating a new to-do (via `Space`, `⌘N`, `+`, or Quick Add) does **not** automatically add the active filter tag(s) to the new to-do.
   - **In-place visibility safeguard:** When a new to-do is created inside the currently filtered list and opens in-place (Chunk 13), **exempt the currently open card (`a.open`) from `TagFilter` hiding** while it remains open! This lets the user type the title and add tags (`#word`, `⇧⌘T`, `⌃<key>`) without the card vanishing mid-edit.
   - When the user closes the card (`⌘Return`, `Esc`, click outside): re-evaluate `TagFilter`. If the to-do now matches (e.g., user added the filtered tag), it stays cleanly in place; if it does not match, it fades out smoothly (`≤ 130 ms`) while remaining saved in the unfiltered list.
4. **Live tag removal while filtered:** If the user removes the filtered tag from a closed selected row (via `⌃<key>` or `⇧⌘T`), the row lingers briefly (or fades out over `≤ 130 ms` using `fade_exit`) and selection advances cleanly to the next visible row. If removing a tag from the **last** matching item empties the filtered result, show the filtered empty state (§8.3) with a one-click `Clear Filter` button (and `All` still active/clickable in the bar) rather than jarring the user by silently yanking the filter away mid-batch-edit!

---

## 7. Cross-List Tag View (`P-53`, `P-53a`, `also L-20`)

### 7.1 Forgiving Tag Search (`P-53a`)

Shared matcher `core/tag_search.blood`:
- Normalizes both query `q` and candidate `tag.name` with `zonu.search.fold(...)` (ASCII lowercase, Latin diacritics stripped, Greek/Cyrillic folded, `ß→ss`, `æ→ae`, `œ→oe`, curly quotes normalized).
- Matches any tag where `fold(tag.name).contains(fold(q))` (forgiving substring match, not prefix-only — Things 3.13.8).
- Used identically in **three places**:
  1. Quick Find (Chunk 16): typing any substring of a tag name surfaces matching tags as top-level jump targets (with tag icon, parent breadcrumb if nested, and count of matching open items). Selecting one opens `Place.Tag { id }`.
  2. Tags Popover search field (§5.2).
  3. `#word` title autocomplete popup (§2.1.2).
- **Zonu search bar compatibility:** Typing `#<word>` in Zonu's search field (`core/search.blood`) also matches data tags (using `matching_tags`, so child and inherited tags count!) in addition to legacy literal `#word` fallback if any exist. Multiple `#tag1 #tag2` terms in search remain conjunctive AND.

### 7.2 Cross-List Tag Page (`Place.Tag { id }`, `P-53`, `L-20`)

- **Entry points:**
  - Selecting a tag in Quick Find (Chunk 16).
  - Context menu `Show Tagged Items` in the Tags window (§4.5).
  - Pressing `⌘-click` on a tag in Quick Find opens `Place.Tag { id }` in a new window (when Chunk 27 lands).
- **Header:**
  - Tag symbol + tag name (page title scale).
  - If nested, muted parent breadcrumb above or beside title (e.g., `Work › Email`); clicking an ancestor in the breadcrumb jumps to `Place.Tag { id: ancestor }`.
  - If the tag has a shortcut key, display a quiet badge (`⌃H`).
  - **Tag Filter Bar** directly below header (§6.1, excluding `closure({id})` so child tags and co-occurring tags can narrow the view).
- **Item inclusion:**
  - Every non-trashed **open project** and **open to-do** whose `matching_tags(book, item)` contains `id` (direct, inherited from project/area, or via any descendant tag of `id`).
  - Excludes items in Trash (`L-09`).
- **Grouping & Ordering (`P-53`):**
  1. **Inbox** section (if ≥ 1 matching open to-do is in Inbox).
  2. **Loose active to-dos** (no project, no area, outside Inbox — e.g., Today/Anytime loose to-dos).
  3. **Areas & Projects in sidebar order:**
     - Projects with no area, then each Area in sidebar order:
       - Area heading (clickable to open the Area page): area's loose matching to-dos, followed by its matching projects.
       - Project section (clickable header with progress mark): if the project itself matches `id`, show the project's matching to-dos beneath its header (and if the project matches directly/by inheritance but has 0 open to-dos, still show the project as a clickable project row so tagged empty projects are never invisible!).
  4. **Later (Scheduled & Someday):** Collapsible disclosure row `"<N> later items"` at the bottom of the active sections for matching Someday / future-scheduled projects and to-dos (matching Area page `P-09`).
  5. **Logged items:** Collapsible button `"Show <N> logged items"` at the very foot of the page (default collapsed) revealing completed/canceled items carrying `id`, ordered newest-completed first.
- **Interaction:** All standard row/card actions work directly inside `Place.Tag { id }` (complete, schedule, open in-place, multi-select, `⇧⌘T`, `⌃<key>`, `⌘L` Show in Project). Drag-to-reorder between different projects/areas is disabled (cross-list view), while dragging a row to the sidebar to move it to another project/area works normally.

### 7.3 Live Sync When Tags Change While Viewing `Place.Tag { id }`

- **Tag renamed (`P-45a`):** Page title updates immediately.
- **Tag reparented (`P-46`):** Breadcrumb updates immediately; if children were added/removed beneath `id`, matching item set recomputes immediately.
- **Tag deleted (`P-45b`):** If `id` (or an ancestor of `id`) is deleted while `Place.Tag { id }` is open, immediately navigate that window back to its previous `Place` in navigation history (or `Anytime` if none).

---

## 8. Midnight Rollover, Edge Cases, Empty States, Undo & Accessibility

### 8.1 Midnight / Day-Change Behaviour

At local midnight (when `a.today` advances):
1. Items scheduled for the new day enter **Today** (and leave Upcoming's future days); newly active projects enter **Anytime**.
2. `BarTags` for every open window's active `Place` recomputes automatically from the updated item set.
3. **If a window has an active `TagFilter`:**
   - If the filtered tag(s) still match ≥ 1 item: keep the filter active and update the visible rows.
   - If a filtered tag no longer exists on any item in the updated view (e.g., the last tagged item moved out of Tomorrow at midnight): keep the active pill visible in the bar with the filtered empty state (§8.3) and `Clear Filter` button so the user immediately understands why the view is empty rather than silently losing their context.

### 8.2 Edge Cases Matrix

| Edge Case | Required Behaviour |
| --- | --- |
| **Deleting a tag currently active in a window's `TagFilter`** | Remove the deleted tag ID(s) from `TagFilter.ids`. If `ids` becomes empty, reset `TagFilter` to `.All`. |
| **Deleting a parent tag while filtering by a child tag** | Deleting a parent deletes its entire subtree (§4.2), so the child tag is also removed from `TagFilter.ids` (reverting to `.All` if empty). |
| **Dragging a tag onto itself or its own descendant** | Forbidden; show no drop highlight, reject drop, no-op. |
| **Moving a to-do from Area A (tag `Work`) to Area B (tag `Home`)** | Effective tags update instantaneously (`Work` lost, `Home` gained); direct `todo.tags` remain untouched. |
| **Assigning a tag to a to-do that already inherits that tag from its project/area** | Allowed (stores the tag ID directly on `todo.tags`, renders as a direct pill on the to-do, and survives if the to-do is later moved out of that project/area). |
| **Duplicating a to-do (`⌘D`) or project (`P-24`)** | Copies direct `tags` verbatim (`todo.tags` / `list.tags`). |
| **Converting a to-do to a project (`P-26`)** | Transfers `todo.tags` onto the new project's `list.tags`. |
| **Repeating template (`Chunk 12`)** | Template stores `tags`; each generated occurrence copies the template's `tags`. Deleting a tag from `book.tags` also prunes it from `book.templates`. |
| **Pasting multi-line text into title with `#words`** | `#word` extraction runs on commit (§2.1.3), respecting `opens`/`word_end` so pasted URLs with `#anchors` or mid-word symbols like `C#` stay untouched; any standalone `#word` token in the first line is extracted per Decision 6, and pressing `⌘Z` immediately reverts the extraction atomically. |
| **Tag with emoji or non-Latin script (e.g. `🔥 Urgent`, `仕事`, `Büro`)** | Fully supported in Tags window, Tags popover, and Tag Filter Bar. In `#word` title entry, non-Latin letters (e.g., `#Büro`, `#仕事`) pass `is_alphabetic` and extract cleanly; emoji-only tokens (`#🔥`) have no alphabetic scalar and stay in the title. |

### 8.3 Empty States

| Surface | Condition | Presentation |
| --- | --- | --- |
| **Tags window (`P-44`)** | `book.tags.is_empty()` | Centered muted copy `"No Tags"` + secondary line `"Press + or ⌘N to create a tag, or type #tag in any title."` |
| **Tags popover (`P-51`)** | `book.tags.is_empty()` and `query == ""` | Centered muted copy `"Type a name to create your first tag."` |
| **Tag Filter Bar (`P-48`)** | Multi-tag AND intersection matches 0 items (or last matching item lost its tag) | Centered calm empty message `"No matching items"` + secondary button **`Clear Filter`** (tooltip `⌃Esc`). Filter bar remains visible so the user can toggle off a pill. |
| **Cross-List Tag View (`P-53`)** | Tag has 0 open items (and optionally N logged items) | Centered muted copy `"No open items with “<TagName>”"`. If logged items exist, the `"Show <N> logged items"` toggle remains visible below. |

### 8.4 Undo / Redo Expectations

Every data mutation registers a single, descriptive undo entry on Zonu's undo stack:
- Create tag (`"New Tag"`)
- Rename tag (`"Rename Tag"`)
- Delete tag / subtree (`"Delete Tag"` — restores tag(s), parent links, sibling position, shortcut key, and every item reference across to-dos, projects, areas, trash, and templates!)
- Reorder / nest / unnest tag (`"Move Tag"`)
- Assign / clear tag shortcut (`"Change Tag Shortcut"`)
- Tags popover session (`"Edit Tags"` — all checkbox toggles made during one popover open-to-close coalesce into 1 undo step)
- `⌃<key>` toggle or drag-and-drop tag assignment (`"Add Tag"` / `"Remove Tag"`)
- Inline pill deletion (`"Remove Tag"`)
- `#word` title commit extraction (`"Edit Title"` — restores title text, item `tags`, and removes any auto-created tag in 1 step)

Filter bar state (`TagFilter`) and Tags window disclosure-triangle collapse state are view state and do **not** enter the undo stack.

### 8.5 Accessibility (VoiceOver & Keyboard)

- **Tags Window:** Outline view exposes tree roles, nesting level (`AXDisclosureLevel`), expanded/collapsed state (`AXExpanded`), row label `"<TagName>, shortcut Control <Key>, <N> items"`, and actions for Rename/Delete.
- **Tags Popover:** Announces popover open (`"Tags"`), auto-focuses search input, announces filtered result count when typing stops, and announces roving row focus with tri-state checkbox value (`"Errand, checked"` / `"Important, mixed"` / `"Home, unchecked"`).
- **Tag Filter Bar:** Exposed as a toolbar/group (`"Filter by tag"`). Each pill exposes toggle button semantics (`SELECTED` when active) and announces `"<TagName>, filter active"` / `"All, filter active"` / `"No Tag, filter active"`.
- **Inline Tag Pills (`P-52`):** Each pill exposes label `"Tag <Name>"` and hint `"Press Delete to remove"`.
- **Reduced Motion & High Contrast:** All pill/bar/row animations collapse to `0 ms` when `reduce_motion` is true; high-contrast mode (`a.colors.contrast`) adds a `1.5 pt` high-contrast border around active filter pills and selected inline pills.

---

## 9. Visual & Spatial Direction (Words & Measurements Only)

*No copied Things 3 artwork, icons, or trademarks. All symbols drawn by Zonu (`view/symbols.blood`); all colors defined as light/dark/high-contrast tokens in `view/look.blood`.*

- **Semantic tokens to add to `view/look.blood`:**
  - `tag_pill_bg` / `tag_pill_hover` / `tag_pill_ink`: calm warm-neutral surface tint for unselected pills on the page and inside cards.
  - `tag_active_bg` / `tag_active_ink`: Zonu's purple accent (Decision 8) for active Tag Filter Bar pills and selected inline removable pills.
  - `tag_understood`: Zonu's purple accent for recognized `#word` tokens during title typing (replacing `a.colors.blue()` in `view/title.blood:116`).
  - `tag_keycap_bg` / `tag_keycap_ink`: subtle recessed keycap surface for `⌃H` badges in the Tags window and Tags popover.
- **Filter Bar geometry:** `32 pt` total row height, `22 pt` capsule pills (`radius: 11.0`), `6 pt` horizontal gap, `8 pt` top/bottom breathing room separating page title from first section/row.
- **Inline Tag Pills (open card & project/area header):** `20 pt` height, `10 pt` capsule radius, `8 pt` horizontal padding, `5 pt` gap, `11.5 pt` medium label; wraps cleanly onto a second line inside the open card if an item has many tags.
- **Closed row tag pills:** Subtle compact chips (`18 pt` height, `11 pt` regular, muted ink, `1 pt` hairline or faint neutral fill) placed neatly between title and right-side date/signs; cap visible pills on narrow rows with `+N` overflow badge so the title always retains at least `140 pt`.
- **Motion budget:** Bar reveal/dismiss `130 ms` (`QUICK.enter` / `110 ms` `QUICK.exit`), row filter fade `110 ms`, pill state transition `100 ms`. Zero animations over `200 ms`; opening `Place.Tag { id }` is `0 ms` instant.

---

## 10. Parked & Out-of-Scope Items

| Item | Reason / Target Chunk |
| --- | --- |
| **Filtered link URL (`M-46a`)** | Owned by **Chunk 18** (URL scheme `zonu:///show?id=...&filter=...`); uses Chunk 11's `TagFilter` API. |
| **AppleScript tag properties & commands** | Owned by **Chunk 19**. |
| **Apple Shortcuts / App Intents ("Find Items by Tag"), Siri & Widgets** | **Parked (`apple`)** — requires Apple Developer Account + Swift/Xcode. Chunk 11 itself needs no Apple Developer Account and ships fully locally under ad hoc signing. |
| **Sync field IDs for `tags`** | Handled in separate sync track (`docs/sync.md`, field mappings in `sync/observe.blood` / `sync/project.blood`). |
| **iOS / iPadOS tag grouping UI & widgets** | Parked (`Needs: iOS`). |

---

## 11. Verified Sources

- Cultured Code — *Using Tags* (starter tags, Tags window, nesting, inheritance, filter bar, multi-tag `⌘-click`, keyboard shortcuts, dragging tags, removing tags, viewing all items with a tag): https://culturedcode.com/things/support/articles/2803581/
- Cultured Code — *How to Prioritize To-Dos in Things* (filtering & Quick Find tag views): https://culturedcode.com/things/support/articles/3289315/
- Cultured Code — *Using Areas* (area tags & inheritance to projects and to-dos): https://culturedcode.com/things/support/articles/6037627/
- Cultured Code — *Keyboard Shortcuts for Mac* (`⌃⌘T`, `⇧⌘T`, `⌃<key>`, `⌃⌥<key>`, `⌘-click`, `⌃Esc`): https://culturedcode.com/things/support/articles/2785159/
- Cultured Code — *Things for Mac Release Notes* (3.0.3 reserved tag keys blocked; 3.8.1 filter cleared on revealing hidden item; 3.13.8 forgiving substring tag search; 3.13.9 creating new tags in Tags popover; 3.15.2 `⌥Space` toggle & non-destructive first press on mixed multi-selection; 3.15.7 filter cleared on switching lists; 3.20.7 Control-click sidebar project Tags; 3.21 Control-click area header Tags): https://culturedcode.com/things/support/articles/1100684/
- Cultured Code Blog — *Things 3.5* (`No Tag` filter & broadened nested-tag search/filtering): https://culturedcode.com/things/blog/2018/04/things-3-5/
- MacStories — *Things 3.5 Brings UI Refinements, Tagging and Automation Improvements*: https://www.macstories.net/news/things-3-5-brings-ui-refinements-tagging-and-automation-improvements-clipboard-integration/
- Zonu project sources: `docs/parity/things3.md`, `core/tags.blood`, `core/search.blood`, `core/model.blood`, `core/pop.blood`, `core/app.blood`, `view/hints.blood`, `view/title.blood`, `view/page.blood`, `view/look.blood`, `host.blood`, `store.blood`.
