# Add to Zonu from Alfred

Run `./mac/alfred/build.sh` from the repository root. Open `build/Zonu.alfredworkflow`
in Alfred with the Powerpack. The workflow sends one [AppleScript command](../../docs/applescript.md)
to Zonu (stable). macOS may ask whether to allow Alfred to control Zonu.

Type `+ Buy bread` in Alfred and press Return. For a project called Kitchen, try
`+ Buy bread #shopping [Kitchen] ::Rye >+2`. The deadline is two days from today.
If Alfred reports an error, check Zonu before trying again. The workflow never retries.

## Aus Alfred zu Zonu hinzufügen

Führ im Hauptordner des Repositorys `./mac/alfred/build.sh` aus und öffne
`build/Zonu.alfredworkflow` in Alfred mit dem Powerpack. Der Workflow schickt einen
AppleScript-Befehl an die stabile Version von Zonu. macOS fragt womöglich, ob Alfred Zonu steuern darf.

Gib in Alfred `+ Brot kaufen` ein und drück die Eingabetaste. Für ein Projekt namens Küche
geht auch `+ Brot kaufen #Einkauf [Küche] ::Roggen >+2`. Die Frist ist in zwei Tagen.
Falls Alfred einen Fehler meldet, prüf zuerst Zonu. Der Workflow wiederholt den Befehl nie von sich aus.
