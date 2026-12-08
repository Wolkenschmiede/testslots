#!/usr/bin/env bash
# Läuft IM Container: hält die Linux-node_modules des Slots aktuell, startet den virtuellen Bildschirm
# (und auf Wunsch die Live-Ansicht) und führt den Befehl aus.
set -euo pipefail
cd "$CDT_APP_DIR"

hash=$(IFS=':'; for entry in $CDT_LOCKS; do [ -n "$entry" ] || continue; if [ -d "$entry" ]; then find "$entry" -type f | sort | xargs cat 2>/dev/null; else cat "$entry" 2>/dev/null; fi; done | sha256sum | cut -d' ' -f1)
if [ "$(cat node_modules/.cdt-lock-hash 2>/dev/null || true)" != "$hash" ]; then
    echo "[testslots] Linux-node_modules für diesen Slot werden (neu) installiert - beim ersten Mal ein paar Minuten ..."
    find node_modules -mindepth 1 -maxdepth 1 -exec rm -rf {} +
    bash -c "$CDT_INSTALL"
    echo "$hash" > node_modules/.cdt-lock-hash
fi

unset ELECTRON_RUN_AS_NODE
[ -t 1 ] && export FORCE_COLOR=1
if command -v dbus-launch >/dev/null 2>&1; then eval "$(dbus-launch --sh-syntax)" >/dev/null 2>&1 || true; fi

# virtueller Bildschirm
Xvfb :99 -screen 0 1920x1080x24 -nolisten tcp >/tmp/xvfb.log 2>&1 &
export DISPLAY=:99
for _ in $(seq 1 50); do [ -e /tmp/.X11-unix/X99 ] && break; sleep 0.1; done

# Live-Ansicht: x11vnc (nur im Container erreichbar, nur zuschauen) + noVNC im Browser auf Port 6080
if [ -n "${CDT_VIEW:-}" ] && command -v x11vnc >/dev/null 2>&1 && command -v websockify >/dev/null 2>&1; then
    x11vnc -display :99 -localhost -rfbport 5900 -forever -shared -viewonly -nopw -noxdamage -quiet -bg -o /tmp/x11vnc.log >/dev/null 2>&1 || true
    websockify --web /usr/share/novnc 6080 localhost:5900 >/tmp/websockify.log 2>&1 &
fi

# Ohne Grafikkarte (Docker Desktop auf dem Mac reicht nie eine durch) das Chromium-Rauschen ausblenden
if [ -n "${CDT_VERBOSE:-}" ] || [ -e /dev/dri/renderD128 ] || [ -e /dev/nvidia0 ]; then
    set +e; "$@"; exit $?
fi
echo "[testslots] keine Grafikkarte im Container - GPU-/D-Bus-Meldungen ausgeblendet (CDT_VERBOSE=1 zeigt alles)"
noise='ERROR:dbus/|ERROR:components/viz/|ERROR:gpu/|ERROR:ui/gl/|ERROR:gl_|Exiting GPU process|GPU process isn.t usable|Failed to connect to the bus'
set +e
"$@" 2>&1 | sed -u -E "\#$noise#d" | cat -s
exit "${PIPESTATUS[0]}"
