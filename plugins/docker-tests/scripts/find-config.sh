# Wird von den anderen Skripten eingebunden: findet Projektwurzel (Git-Worktree) und Einstellungsdatei.
# Setzt TOP (Worktree-Wurzel) und CONF (Pfad oder leer).
cdt_find_config() {
    local start="${1:-$PWD}"
    TOP="$(git -C "$start" rev-parse --show-toplevel 2>/dev/null || echo "$start")"
    CONF=""
    for candidate in "$TOP/.docker-tests.json" "$TOP/.claude/docker-tests.json"; do
        if [ -f "$candidate" ]; then CONF="$candidate"; break; fi
    done
}
