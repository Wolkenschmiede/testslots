# Testslots - GUI tests in Docker for Claude Code

Testslots runs the GUI, Electron and Playwright tests that Claude Code starts in local Docker containers on a
virtual display (Xvfb) instead of on your desktop. No app window pops up while you work, and up to ten Claude Code
sessions - for example one per Git worktree - can test at the same time, each in its own slot.

**Claude Code only.** The plugin needs a local shell and Docker Desktop. It does nothing in Claude chat or Cowork.

## How it works

- **Per-project opt-in:** a `.docker-tests.json` file in the Git root switches the plugin on. Without it, the plugin does nothing.
- **Session start hook:** tells Claude that GUI tests in this project run in Docker and which command to use.
- **Pre-tool-use hook (Bash):** when Claude is about to run a command that matches `intercept` (for example `playwright test`),
  the hook declines it and points Claude to `scripts/run.sh`. Prefixing a command with `CDT_LOCAL=1` runs it on the desktop as before.
- **`scripts/run.sh`** takes a free slot (1-10, a lock folder in your temp directory), builds the container image for the
  project's Playwright version the first time it is needed, mounts the worktree into the container at the same path, and runs
  the test command there on Xvfb. Each slot keeps its own Linux `node_modules` in a Docker volume and reinstalls only when the
  project's lock files change.
- Without a GPU in the container (always the case with Docker Desktop on a Mac), GPU and D-Bus noise is filtered from the output;
  `CDT_VERBOSE=1` shows everything.

## What it runs, downloads and stores

Everything runs on your own machine. The plugin sends no data anywhere and collects nothing.

- **Docker image:** `mcr.microsoft.com/playwright:v<version>-noble` from Microsoft's container registry, plus Ubuntu packages
  (`build-essential`, `python3`, `git`, `xauth`, `dbus-x11`) from the Ubuntu package mirrors, built locally as `testslots:pw-<version>`.
- **Your project's dependencies:** installed inside the container with the project's own install command (default `npm ci`)
  from the registry your project uses, into a Docker volume per project and slot (`cdt-<project>-slot-<n>`).
- **Files:** your worktree is mounted into the container read-write so the tests can run and write their results, as they would on the desktop.
- **Local state:** slot locks in `$TMPDIR/testslots-slots`.

## Requirements

Docker Desktop (enough memory under *Resources*: about 4 GB per slot), Node.js and Git.

## Setup in a project

Run `/testslots:setup` in Claude Code, or create `.docker-tests.json` in the Git root yourself:

```json
{
  "appDir": "app",
  "install": "npm ci --no-audit --no-fund",
  "lockFiles": ["package-lock.json"],
  "intercept": ["playwright test", "test:playwright"]
}
```

Optional keys: `playwright` (version, detected automatically otherwise), `slots` (default 10), `memory` (default `4g`).

## Install

```
claude plugin install testslots --marketplace Wolkenschmiede/claude-docker-tests
```

## Limits

The tests run against the Linux build of your app. Anything platform-specific (a packaged macOS app, video or audio hardware,
the macOS menu bar) still needs a run on the desktop: prefix the command with `CDT_LOCAL=1`.

## Kurz auf Deutsch

Testslots lässt GUI-, Electron- und Playwright-Tests, die Claude Code startet, in Docker-Containern auf einem virtuellen
Bildschirm laufen statt auf deinem Desktop: kein Fenster springt auf, bis zu zehn Sessions testen parallel. Eingeschaltet wird es
pro Projekt mit `.docker-tests.json`; `CDT_LOCAL=1` vor einem Befehl testet wie bisher auf dem Desktop.
