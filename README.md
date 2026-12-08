<p align="center">
  <img src="assets/banner.png" alt="Testslots - GUI tests from Claude Code run in Docker, not on your desktop" width="100%">
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-5ec48c"></a>
  <img alt="Claude Code plugin" src="https://img.shields.io/badge/Claude%20Code-plugin-1c2e4a">
  <img alt="Needs Docker Desktop" src="https://img.shields.io/badge/needs-Docker%20Desktop-46628c">
  <img alt="Playwright and Electron" src="https://img.shields.io/badge/Playwright%20%C2%B7%20Electron-supported-46628c">
</p>

---

**Testslots** runs the GUI, Electron and Playwright tests that Claude Code starts in local Docker containers on a
virtual display, instead of on your desktop. No app window pops up while you work, and up to ten Claude Code
sessions, for example one per Git worktree, can test at the same time, each in its own slot.

> **Claude Code only.** Testslots needs a local shell and Docker Desktop. It does nothing in Claude chat or Cowork.

## Before and after

| | Without Testslots | With Testslots |
| :- | :- | :- |
| **Your desktop** | The app under test opens its windows and grabs focus | Nothing opens, you keep working |
| **Several sessions** | Tests fight over ports, profiles and the screen | Each session gets its own slot with its own network |
| **Where tests run** | On your Mac | In a Linux container on a virtual display (Xvfb) |
| **Mac-only tests** | Run as usual | Still possible: put `CDT_LOCAL=1` in front of the command |

## How it works

```mermaid
flowchart LR
    subgraph mac["Your Mac"]
        direction TB
        s1["Claude Code<br/>worktree issue-85"]
        s2["Claude Code<br/>worktree issue-91"]
        s3["Claude Code<br/>..."]
        run["run.sh<br/>picks the first free slot"]
    end
    subgraph docker["Docker Desktop"]
        direction TB
        d1["Slot 1<br/>virtual display + app"]
        d2["Slot 2<br/>virtual display + app"]
        d3["Slot 10<br/>virtual display + app"]
    end
    s1 --> run
    s2 --> run
    s3 --> run
    run --> d1
    run --> d2
    run --> d3
```

What happens when Claude wants to run a test:

```mermaid
sequenceDiagram
    autonumber
    participant C as Claude Code
    participant H as Testslots hook
    participant R as run.sh
    participant D as Docker slot
    C->>H: playwright test ...
    H-->>C: declined - use run.sh in this project
    C->>R: run.sh playwright test ...
    R->>R: lock the first free slot (1-10)
    R->>D: start the container, mount the worktree at the same path
    D->>D: install node_modules if the lock files changed
    D->>D: run the tests on the virtual display
    D-->>R: output and exit code
    R-->>C: results, GPU and D-Bus noise filtered out
    R->>R: release the slot
```

- **Per-project opt-in:** a `.docker-tests.json` file in the Git root switches Testslots on. Without it, the plugin does nothing.
- **At session start** Claude learns that GUI tests in this project run in Docker, and with which command.
- **Before each shell command** a hook checks whether it is a GUI test (`intercept`). If so, the direct call is declined and Claude is pointed to `run.sh`.
- **`run.sh`** builds the container image for the project's Playwright version the first time it is needed, mounts the worktree into the container, and runs the test command there. Each slot keeps its own Linux `node_modules` in a Docker volume.
- **Quiet output:** without a GPU in the container (always the case with Docker Desktop on a Mac), GPU and D-Bus noise is filtered out. `CDT_VERBOSE=1` shows everything.

## Watch tests live

While a test runs, you can watch the app inside its container in your browser. At the start of every run,
`run.sh` prints a line such as:

```
[testslots] zuschauen: http://localhost:6082/vnc.html?autoconnect=true&resize=scale&view_only=true
```

Open it and you see the virtual display of that slot: slot 1 on port 6081, slot 2 on 6082, and so on. The view is
**read-only**, so a click can't disturb the test, and it is only reachable from your own computer. When the test ends,
the container is removed and the view closes. Claude passes the link on to you when it starts a run.

```mermaid
flowchart LR
    b["Your browser<br/>localhost:6082"] -- "view only" --> v["noVNC in slot 2"] --> x["virtual display<br/>app under test"]
```

## Quick start

**1. Install Docker Desktop** and give it enough memory under *Settings → Resources* (about 4 GB per slot that should run at the same time).

**2. Install the plugin** in your shell:

```
claude plugin install testslots --marketplace Wolkenschmiede/claude-docker-tests
```

Or inside Claude Code: `/plugin` → **Marketplaces** → add `Wolkenschmiede/claude-docker-tests` → **Discover** → **Testslots** → **Install**.

**3. Switch it on in your project.** Testslots only acts in projects that contain a file named `.docker-tests.json`
in the Git root (the folder that holds `.git`). Two ways to create it:

- **Let Claude do it:** open Claude Code in the project and type `/testslots:setup`. Claude finds the right folder and writes the file.
- **Or by hand**, depending on where your `package.json` lies:

<table>
<tr><th>Your repository looks like this</th><th>Put this in <code>.docker-tests.json</code></th></tr>
<tr><td>

```
my-app/
├── .git
├── package.json
└── tests/
```

</td><td>

```json
{}
```

All defaults fit: the app is in the Git root.

</td></tr>
<tr><td>

```
my-repo/
├── .git
├── docs/
└── app/
    ├── package.json
    └── tests/
```

</td><td>

```json
{ "appDir": "app" }
```

`appDir` is the folder with the `package.json`.

</td></tr>
</table>

Then commit the file, so every clone and every worktree has it:

```
git add .docker-tests.json && git commit -m "Run GUI tests in Docker (Testslots)"
```

The other keys are optional, see [Settings](#settings). The most common one is `intercept`: by default, commands
containing `playwright test` or `test:playwright` go to Docker. If your project starts its GUI tests differently
(for example `npm run e2e`), add that: `{ "intercept": ["playwright test", "npm run e2e"] }`.

**4. Restart your Claude Code sessions** in that project and ask Claude to run your tests. The first run takes a few
minutes: it builds the image and installs the slot's `node_modules`. After that it is fast.

## Settings

| Key | Default | What it does |
| :- | :- | :- |
| `appDir` | `.` | Folder (relative to the Git root) whose `package.json` holds Playwright. Test commands run there. |
| `install` | `npm ci --no-audit --no-fund` | How the container installs the project's dependencies |
| `lockFiles` | `["package-lock.json"]` | Files or folders in `appDir`. When they change, the slot reinstalls. |
| `intercept` | `["playwright test", "test:playwright"]` | Regular expressions for commands that must run in Docker |
| `playwright` | detected | Playwright version for the image, read from `node_modules` or `package-lock.json` |
| `slots` | `10` | How many tests may run at the same time on this computer |
| `memory` | `4g` | Memory limit per container |
| `viewPortBase` | `6080` | Live view of slot *n* is on port `viewPortBase + n` |

| Environment variable | Effect |
| :- | :- |
| `CDT_LOCAL=1` | Run this command on the desktop as before, e.g. for tests that need macOS hardware |
| `CDT_VERBOSE=1` | Show the full container output, including GPU and D-Bus messages |
| `CDT_NO_VIEW=1` | Start this run without the live view |
| `CDT_SLOTS`, `CDT_MEM` | Override `slots` and `memory` for one run |

You can also start a run yourself from anywhere inside the project:

```
<plugin folder>/scripts/run.sh playwright test --config <your config>
<plugin folder>/scripts/run.sh bash        # a shell inside the container
```

## What it runs, downloads and stores

Everything runs on your own machine. Testslots sends no data anywhere and collects nothing.

- **Docker image:** `mcr.microsoft.com/playwright:v<version>-noble` from Microsoft's container registry, plus the Ubuntu packages `build-essential`, `python3`, `git`, `xauth`, `dbus-x11`, `x11vnc`, `novnc` and `python3-websockify`, built locally as `testslots:pw-<version>-r2`.
- **Your project's dependencies:** installed inside the container with the project's own install command, from the registry your project uses, into one Docker volume per project and slot (`cdt-<project>-slot-<n>`).
- **Your files:** the worktree is mounted into the container read-write, so the tests can run and write their results as they would on the desktop.
- **Network:** during a run, the live view listens on `127.0.0.1:6081`-`6090` (one port per slot), reachable only from your own computer. If a port is taken, that run starts without a live view.
- **Local state:** slot locks in `$TMPDIR/testslots-slots`.

To clean up, remove the `testslots:pw-*` images and the `cdt-*` volumes in Docker Desktop.

## Limits

- The tests run against the **Linux build** of your app. Anything platform-specific (a packaged macOS app, video or audio hardware, the macOS menu bar) still needs a run on the desktop with `CDT_LOCAL=1`.
- **No GPU** in the container: the app renders in software. Functional tests are unaffected; screenshot comparisons need their own reference images from the container.
- **Performance tests** measure the container, not your Mac.

## Kurz auf Deutsch

Testslots lässt GUI-, Electron- und Playwright-Tests, die Claude Code startet, in Docker-Containern auf einem virtuellen
Bildschirm laufen statt auf deinem Desktop: Kein Fenster springt auf, und bis zu zehn Sessions testen parallel, jede in
ihrem eigenen Slot. Während ein Test läuft, kannst du im Browser live zuschauen (Slot 1: `localhost:6081`, Slot 2:
`localhost:6082` usw.). Eingeschaltet wird es pro Projekt mit `.docker-tests.json`. Mit `CDT_LOCAL=1` vor einem Befehl läuft
ein Test wie bisher auf dem Desktop.

## License

[MIT](LICENSE) © Wolkenschmiede
