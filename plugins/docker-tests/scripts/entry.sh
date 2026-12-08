#!/usr/bin/env bash
# Läuft IM Container: hält die Linux-node_modules des Slots aktuell und startet den Befehl auf Xvfb.
set -euo pipefail
cd "$CDT_APP_DIR"

hash=$(IFS=':'; for entry in $CDT_LOCKS; do [ -n "$entry" ] || continue; if [ -d "$entry" ]; then find "$entry" -type f | sort | xargs cat 2>/dev/null; else cat "$entry" 2>/dev/null; fi; done | sha256sum | cut -d' ' -f1)
if [ "$(cat node_modules/.cdt-lock-hash 2>/dev/null || true)" != "$hash" ]; then
    echo "[docker-tests] Linux-node_modules für diesen Slot werden (neu) installiert - beim ersten Mal ein paar Minuten ..."
    find node_modules -mindepth 1 -maxdepth 1 -exec rm -rf {} +
    bash -c "$CDT_INSTALL"
    echo "$hash" > node_modules/.cdt-lock-hash
fi

unset ELECTRON_RUN_AS_NODE
[ -t 1 ] && export FORCE_COLOR=1
if command -v dbus-launch >/dev/null 2>&1; then eval "$(dbus-launch --sh-syntax)" >/dev/null 2>&1 || true; fi
XVFB=(xvfb-run -a -s "-screen 0 1920x1080x24")

# Ohne Grafikkarte (Docker Desktop auf dem Mac reicht nie eine durch) das Chromium-Rauschen ausblenden
if [ -n "${CDT_VERBOSE:-}" ] || [ -e /dev/dri/renderD128 ] || [ -e /dev/nvidia0 ]; then
    exec "${XVFB[@]}" "$@"
fi
echo "[docker-tests] keine Grafikkarte im Container - GPU-/D-Bus-Meldungen ausgeblendet (CDT_VERBOSE=1 zeigt alles)"
noise='ERROR:dbus/|ERROR:components/viz/|ERROR:gpu/|ERROR:ui/gl/|ERROR:gl_|Exiting GPU process|GPU process isn.t usable|Failed to connect to the bus'
set +e
"${XVFB[@]}" "$@" 2>&1 | sed -u -E "\#$noise#d" | cat -s
exit "${PIPESTATUS[0]}"
