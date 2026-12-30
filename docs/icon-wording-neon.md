# Wording check: Settings icon picker (PR #34)

Reviewed `origin/t3/zonu-icon-choices-build` (`d2ea357`: `core/words.blood`, `view/icon_picker.blood`, `view/settings.blood`, `CHANGELOG.md`) against `main` (`docs/zonu/copy.md`, `core/words.blood`, `core/words_tests.blood`, `CHANGELOG.md`) and the rendered screenshots on `origin/t3/zonu-icon-choices-shots` (`settings-en-sail.png`, `settings-de-sail.png`, `settings-de-dark.png`).

**Verdict:** Approve the five icon names and the VoiceOver group label; update the tab title, the hint sentence, and the changelog line.

## Summary of changes

| String | Current | Suggested | Reason |
| --- | --- | --- | --- |
| `Lang.tab` (`.Icon`) | `"App icon"` / `"App-Symbol"` | `"Dock Icon"` / `"Dock-Symbol"` | Fixes English Title Case (matching `"Smart Lists"`), avoids promising a Finder/bundle icon change, and aligns with `Lang.dock_icon`. |
| `Lang.icon_name` | Night lake / See bei Nacht, Alpenglow / Alpenglühen, Sail / Segel, Paper / Papier, Graphite / Graphit | *Keep as is* | Matches `Lang.scene`, natural Swiss German with no `ß`, and fits under every tile in both light and dark screenshots. |
| `Lang.dock_icon` | `"Dock icon"` / `"Dock-Symbol"` | *Keep as is* | Used as the VoiceOver group label (`describe_label`); matches sentence case of `Lang.ax_*`, short, accurate, and natural. |
| `Lang.about_icon` (EN) | `"Your choice appears in the Dock while Zonu is open,\nand Finder keeps the original icon."` | `"Shown in the Dock while Zonu is running.\nThe Finder keeps the original icon."` | Matches `"while $app is running"` (`Lang.about_reminders`) and `"the Finder"` (`core/words.blood`), stays true when the window is closed, and breaks cleanly between two short sentences. |
| `Lang.about_icon` (DE) | `"Deine Wahl erscheint im Dock, solange Zonu geöffnet ist,\nund der Finder behält das ursprüngliche Symbol."` | `"Erscheint im Dock, solange Zonu läuft.\nIm Finder bleibt das ursprüngliche Symbol."` | Rewrites translationese (*«Deine Wahl erscheint»*, *«geöffnet ist»*, *«der Finder behält»*) into natural Swiss German matching `Lang.about_reminders` (*«solange $app läuft»*). |
| `CHANGELOG.md` | `Choose from five icons in Settings → App icon for the Dock while Zonu is open. Finder keeps the original icon.` | `Choose from five Dock icons in Settings → Dock Icon. Your choice shows while Zonu is running, and the Finder keeps the original icon.` | Updates the tab path to `Dock Icon`, untangles the stacked trailing phrases, and matches `"running"` and `"the Finder"` across the changelog. |

## Ready-to-use strings

In `core/words.blood`:

```blood
pub fn Lang.tab(l: zonu.Lang, tab: zonu.Tab) -> str {
    match tab {
        .General => l.say("General", "Allgemein")
        .Shortcuts => l.say("Shortcuts", "Tastenkürzel")
        .SmartLists => l.say("Smart Lists", "Intelligente Listen")
        .Notifications => l.say("Notifications", "Mitteilungen")
        .Icon => l.say("Dock Icon", "Dock-Symbol")
        .About => l.say("About", "Info")
    }
}
pub fn Lang.icon_name(l: zonu.Lang, which: zonu.icon.Choice) -> str {
    match which {
        .Lake => l.say("Night lake", "See bei Nacht")
        .Alpenglow => l.say("Alpenglow", "Alpenglühen")
        .Sail => l.say("Sail", "Segel")
        .Paper => l.say("Paper", "Papier")
        .Graphite => l.say("Graphite", "Graphit")
    }
}
pub fn Lang.dock_icon(l: zonu.Lang) -> str { l.say("Dock icon", "Dock-Symbol") }
pub fn Lang.about_icon(l: zonu.Lang) -> str {
    l.say("Shown in the Dock while Zonu is running.\nThe Finder keeps the original icon.", "Erscheint im Dock, solange Zonu läuft.\nIm Finder bleibt das ursprüngliche Symbol.")
}
```

In `CHANGELOG.md`:

```markdown
- Choose from five Dock icons in Settings → Dock Icon. Your choice shows while Zonu is running, and the Finder keeps
  the original icon.
```

## Notes

- **If “App” is preferred in the tab title** (because Settings → About also displays the chosen icon and the tab glyph is `app.dashed`), English still needs Title Case (`"App Icon"`, matching `"Smart Lists"` and `Settings → App Icon` in `CHANGELOG.md`), while `"App-Symbol"` is already well-formed German.
- **Line breaks & fit:** `Lang.about_icon` is the only string in `core/words.blood` with a manual `\n`, used to balance two centred lines inside the 480 pt picker (`view/icon_picker.blood`). Breaking at the period gives balanced lines in both languages (40 / 35 chars in English; 38 / 42 chars in German — both shorter than the current 51 / 35 and 56 / 47) with no mid-sentence break or orphan wrap.
- **Checks passed:** No `ß`, no `Sie`/`Ihr`, matching trailing `.`, and naming `"Zonu"` directly (rather than `$app`) is accurate because Zonu Nightly hides and ignores the icon picker (`view/settings.blood`, `core/dock_icon.blood`).
