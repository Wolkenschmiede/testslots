// Entscheidet für einen Bash-Aufruf von Claude, ob er ein GUI-Test ist, der in Docker laufen soll.
// Ja: ablehnen mit Begründung, die Claude sagt, wie es richtig geht. Nein: nichts ausgeben (normaler Ablauf).
const fs = require("fs")
const { execFileSync } = require("child_process")
const [conf, here] = process.argv.slice(2)

let input = ""
process.stdin.on("data", (chunk) => (input += chunk))
process.stdin.on("end", () => {
    let command = ""
    try {
        command = JSON.parse(input)?.tool_input?.command || ""
    } catch {
        return
    }
    let config = {}
    try {
        config = JSON.parse(fs.readFileSync(conf, "utf8"))
    } catch {
        return
    }
    if (!command || command.includes("/scripts/run.sh")) return
    const patterns = (config.intercept && config.intercept.length ? config.intercept : ["playwright test", "test:playwright"]).map((source) => new RegExp(source))
    if (!patterns.some((pattern) => pattern.test(command))) return

    // Auf dem Desktop testen nur mit Zustimmung des Nutzers: CDT_LOCAL=1 löst immer eine Rückfrage aus
    if (/\bCDT_LOCAL=1\b/.test(command)) {
        const ask = `Dieser Test soll auf dem Desktop laufen statt in Docker (Testslots) - dabei öffnen sich Fenster auf dem Bildschirm. Nur erlauben, wenn er wirklich den Mac braucht (z. B. NDI, Blackmagic, Audio-Geräte, das gepackte Mac-Programm).`
        process.stdout.write(JSON.stringify({ hookSpecificOutput: { hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: ask } }))
        return
    }

    const run = `"${here}/run.sh"`
    const appDir = config.appDir || "."
    let reason
    try {
        execFileSync("docker", ["info"], { stdio: "ignore", timeout: 8000 })
        reason =
            `In diesem Projekt laufen GUI-Tests in Docker (Plugin testslots), damit sich auf dem Desktop kein Fenster öffnet und mehrere Sessions parallel testen können. ` +
            `Führe den Test stattdessen so aus (von irgendwo im Projekt/Worktree; der Befehl läuft im App-Ordner "${appDir}"): ${run} <testbefehl>, also derselbe Testbefehl, nur mit ${run} davor; mehrere Befehle: ${run} bash -c "… && …" (kein cd in den App-Ordner nötig). ` +
            `Nur wenn der Test wirklich den Mac braucht (NDI, Blackmagic, Audio-Geräte, gepacktes .app): den ursprünglichen Befehl mit CDT_LOCAL=1 davor ausführen - der Nutzer wird dann gefragt und muss zustimmen. Sag ihm vorher kurz, warum.`
    } catch {
        reason = `Docker läuft nicht - GUI-Tests sollen in diesem Projekt in Docker laufen (Plugin testslots). Bitte den Nutzer, Docker Desktop zu starten, und dann ${run} <testbefehl> verwenden. Nur wenn der Nutzer ausdrücklich einen Lauf auf dem Desktop will: CDT_LOCAL=1 vor den Befehl (er wird dann noch einmal gefragt).`
    }
    process.stdout.write(JSON.stringify({ hookSpecificOutput: { hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: reason } }))
})
