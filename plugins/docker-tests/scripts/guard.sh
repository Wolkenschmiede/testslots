#!/usr/bin/env bash
# PreToolUse(Bash): In Projekten mit .docker-tests.json werden GUI-Testbefehle nicht direkt ausgeführt,
# sondern Claude wird auf run.sh verwiesen. In allen anderen Projekten tut der Hook nichts.
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/find-config.sh"
cdt_find_config "${CLAUDE_PROJECT_DIR:-$PWD}"
[ -n "$CONF" ] || exit 0
command -v node >/dev/null 2>&1 || exit 0
exec node "$HERE/guard.js" "$CONF" "$HERE"
