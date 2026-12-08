#!/usr/bin/env bash
# SessionStart: In Projekten mit .docker-tests.json erfährt Claude gleich zu Beginn, wie hier getestet wird.
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/find-config.sh"
cdt_find_config "${CLAUDE_PROJECT_DIR:-$PWD}"
[ -n "$CONF" ] || exit 0
echo "GUI-/Electron-/Playwright-Tests laufen in diesem Projekt in Docker (Plugin testslots, Einstellung: $CONF): \"$HERE/run.sh\" <testbefehl> - von irgendwo im Projekt/Worktree, der Befehl läuft im App-Ordner; mehrere Befehle mit bash -c \"… && …\". Mehrere Sessions bekommen automatisch eigene Slots. run.sh gibt zu Beginn eine Zeile \"zuschauen: http://localhost:608x/...\" aus - diese Adresse dem Nutzer nennen, dort sieht er den Test live im Browser. Direkte Aufrufe (z. B. playwright test) werden abgefangen. Auf dem Desktop testen nur, wenn ein Test wirklich den Mac braucht (NDI, Blackmagic, Audio-Geräte, gepacktes .app): CDT_LOCAL=1 vor den Befehl - der Nutzer muss dann zustimmen."
