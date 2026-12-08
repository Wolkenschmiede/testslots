#!/usr/bin/env bash
# testslots: führt einen Testbefehl in einem freien Docker-Slot aus - GUI-Tests laufen auf einem
# virtuellen Bildschirm (Xvfb), auf dem Desktop öffnet sich kein Fenster. Bis zu CDT_SLOTS Läufe parallel.
#
#   run.sh <testbefehl …>             (von irgendwo im Projekt bzw. Worktree aus)
#   run.sh bash                        Shell im Container
#   CDT_VERBOSE=1 run.sh …             alle Meldungen, auch GPU/D-Bus-Rauschen
#   CDT_NO_VIEW=1 run.sh …             ohne Live-Ansicht im Browser
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/find-config.sh"
say() { echo "[testslots] $*" >&2; }

[ $# -gt 0 ] || { say "Aufruf: run.sh <testbefehl …>  (wird im App-Ordner des Projekts ausgeführt)"; exit 2; }
command -v docker >/dev/null 2>&1 || { say "docker nicht gefunden - Docker Desktop installieren"; exit 3; }
command -v node >/dev/null 2>&1 || { say "node nicht gefunden"; exit 3; }
docker info >/dev/null 2>&1 || { say "Docker läuft nicht - bitte Docker Desktop starten"; exit 3; }

cdt_find_config "$PWD"
cfg() { node "$HERE/cfg.js" "$CONF" "$@"; }

APP_DIR="$(cfg appDir .)"
APP="$(cd "$TOP/$APP_DIR" && pwd)"
[ -f "$APP/package.json" ] || { say "$APP/package.json fehlt - appDir in ${CONF:-.docker-tests.json} prüfen"; exit 2; }

PW="$(cfg playwright "")"
[ -n "$PW" ] || PW="$(node "$HERE/playwright-version.js" "$APP")"
[ -n "$PW" ] || { say "Playwright-Version nicht erkennbar - \"playwright\": \"1.x.y\" in .docker-tests.json eintragen"; exit 2; }

INSTALL="$(cfg install "npm ci --no-audit --no-fund")"
LOCKS="$(cfg lockFiles "package-lock.json" | tr '\n' ':')"
SLOTS="${CDT_SLOTS:-$(cfg slots 10)}"
MEM="${CDT_MEM:-$(cfg memory 4g)}"

# Projektname: der Hauptordner des Repos (alle Worktrees teilen ihn) - trennt die node_modules verschiedener Projekte
COMMON="$(git -C "$TOP" rev-parse --git-common-dir 2>/dev/null || true)"
if [ -n "$COMMON" ]; then COMMON="$(cd "$TOP" && cd "$COMMON" && pwd)"; fi
case "$COMMON" in */.git) BASE="$(dirname "$COMMON")" ;; *) BASE="$TOP" ;; esac
PROJECT="$(basename "$BASE" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9_.\n-' '-')"

# Image für diese Playwright-Version - beim ersten Mal automatisch bauen
# r2: Live-Ansicht (x11vnc/noVNC) - bei Änderungen am Dockerfile hochzählen, dann wird neu gebaut
IMAGE="testslots:pw-$PW-r2"
if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
    say "baue Image $IMAGE (einmalig, ein paar Minuten) ..."
    docker build --build-arg PW="$PW" -t "$IMAGE" "$HERE/../docker" >&2
fi

# freien Slot suchen und sperren (mkdir ist atomar); Slots gelten für den ganzen Rechner
LOCKROOT="${TMPDIR:-/tmp}/testslots-slots"
mkdir -p "$LOCKROOT"
slot=""
while [ -z "$slot" ]; do
    for i in $(seq 1 "$SLOTS"); do
        d="$LOCKROOT/slot-$i"
        if mkdir "$d" 2>/dev/null; then echo $$ > "$d/pid"; slot=$i; break; fi
        pid="$(cat "$d/pid" 2>/dev/null || true)"
        if [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; then rm -rf "$d"; fi   # verwaiste Sperre
    done
    [ -n "$slot" ] || { say "alle $SLOTS Slots belegt - warte ..."; sleep 5; }
done
name="testslots-slot-$slot"
trap 'docker rm -f "$name" >/dev/null 2>&1 || true; rm -rf "$LOCKROOT/slot-$slot"' EXIT
docker rm -f "$name" >/dev/null 2>&1 || true

say "Slot $slot | $PROJECT | $APP | $*"

# Live-Ansicht: pro Slot ein Port (6081 = Slot 1 ...), nur von diesem Rechner aus erreichbar
VIEW=""; ports=()
if [ -z "${CDT_NO_VIEW:-}" ]; then
    VIEW_PORT=$(( ${CDT_VIEW_BASE:-$(cfg viewPortBase 6080)} + slot ))
    if (exec 3<>"/dev/tcp/127.0.0.1/$VIEW_PORT") 2>/dev/null; then
        say "Live-Ansicht aus: Port $VIEW_PORT ist schon belegt"
    else
        VIEW=1; ports=(-p "127.0.0.1:$VIEW_PORT:6080")
        say "zuschauen: http://localhost:$VIEW_PORT/vnc.html?autoconnect=true&resize=scale&view_only=true"
    fi
fi

# Pfade im Container = Pfade auf dem Rechner, damit git (Worktree -> .git) und absolute Pfade stimmen
mounts=(-v "$TOP:$TOP" -v "$HERE:/cdt:ro" -v "cdt-$PROJECT-slot-$slot:$APP/node_modules")
case "$COMMON" in "" | "$TOP"/*) ;; *) mounts+=(-v "$COMMON:$COMMON") ;; esac
tty=(); [ -t 0 ] && [ -t 1 ] && tty=(-it)

CDT_APP_DIR="$APP" CDT_INSTALL="$INSTALL" CDT_LOCKS="$LOCKS" CDT_VERBOSE="${CDT_VERBOSE:-}" CDT_VIEW="$VIEW" \
docker run --rm ${tty[@]+"${tty[@]}"} --name "$name" --init --ipc=host --memory "$MEM" ${ports[@]+"${ports[@]}"} \
    "${mounts[@]}" -w "$APP" -e CDT_APP_DIR -e CDT_INSTALL -e CDT_LOCKS -e CDT_VERBOSE -e CDT_VIEW -e HOME=/root \
    "$IMAGE" /cdt/entry.sh "$@"
