# docker-tests - Claude-Code-Plugin

GUI-, Electron- und Playwright-Tests, die Claude Code startet, laufen in Docker-Containern auf einem
virtuellen Bildschirm statt auf deinem Desktop. Kein Fenster springt auf, und bis zu 10 Sessions
(z. B. in getrennten Worktrees) testen gleichzeitig, jede in ihrem eigenen Slot.

## So funktioniert es

- **Einstellung pro Projekt:** `.docker-tests.json` in der Git-Wurzel. Ohne diese Datei tut das Plugin nichts.
- **Beim Start einer Session** erfährt Claude, dass hier in Docker getestet wird und mit welchem Befehl.
- **Vor jedem Shell-Befehl** prüft ein Hook, ob es ein GUI-Test ist (`intercept`). Wenn ja, wird der direkte
  Aufruf abgelehnt und Claude auf `run.sh` verwiesen. `CDT_LOCAL=1` vor dem Befehl erzwingt einen Lauf auf dem Desktop.
- **`run.sh`** sucht einen freien Slot (1-10), baut beim ersten Mal das Image passend zur Playwright-Version
  des Projekts, hängt den Worktree unter demselben Pfad in den Container und startet den Befehl auf Xvfb.
  Jeder Slot hat eigene Linux-`node_modules` (neu installiert nur, wenn sich die Lock-Dateien ändern).
- Ohne Grafikkarte (immer bei Docker Desktop auf dem Mac) werden GPU-/D-Bus-Meldungen ausgeblendet; `CDT_VERBOSE=1` zeigt alles.

## Voraussetzungen

Docker Desktop (unter *Resources* genug Speicher: pro Slot 4 GB), Node.js, Git.

## Ausprobieren ohne Installation

```
claude --plugin-dir /pfad/zu/claude-docker-tests/plugins/docker-tests
```

## Installieren (für alle)

```
/plugin marketplace add Wolkenschmiede/claude-docker-tests
/plugin install docker-tests@wolkenschmiede
```

Danach im Projekt `/docker-tests:setup` aufrufen oder `.docker-tests.json` selbst anlegen.

## Grenzen

Getestet wird die Linux-Version der App. Mac-spezifisches (gepacktes `.app`, NDI, Blackmagic, Audio-Hardware,
Menüleiste) braucht weiterhin einen Lauf auf dem Mac: `CDT_LOCAL=1`.
