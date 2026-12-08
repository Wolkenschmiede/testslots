---
name: setup
description: Richtet docker-tests in einem Projekt ein - legt .docker-tests.json an, damit GUI-/Electron-/Playwright-Tests in Docker-Slots statt auf dem Desktop laufen. Nur auf ausdrücklichen Wunsch des Nutzers.
disable-model-invocation: true
---

# docker-tests in diesem Projekt einrichten

1. Den App-Ordner finden: der Ordner (relativ zur Git-Wurzel), dessen `package.json` Playwright (`playwright` oder `@playwright/test`) enthält. Meist `.`, bei VerseFlow `VerseFlow`.
2. `.docker-tests.json` in der Git-Wurzel anlegen:

```json
{
  "appDir": "VerseFlow",
  "install": "npm ci --no-audit --no-fund",
  "lockFiles": ["package-lock.json", "patches"],
  "intercept": ["playwright test", "test:playwright"]
}
```

   - `appDir`: App-Ordner aus Schritt 1
   - `install`: wie die Abhängigkeiten installiert werden (Standard `npm ci --no-audit --no-fund`)
   - `lockFiles`: Dateien/Ordner im App-Ordner, deren Änderung eine Neuinstallation im Slot auslöst (nur vorhandene eintragen)
   - `intercept`: reguläre Ausdrücke für Befehle, die in Docker laufen sollen
   - optional: `playwright` (Version, sonst automatisch), `slots` (Standard 10), `memory` (Standard `4g`)
3. Prüfen, dass `.docker-tests.json` nicht von `.gitignore` erfasst wird, und dem Nutzer sagen, dass er die Datei committen kann.
4. Dem Nutzer den ersten Lauf vorschlagen: das Skript `run.sh` aus diesem Plugin mit einem einzelnen Test. Der erste Lauf baut das Image und installiert die Linux-`node_modules` des Slots (einige Minuten).
