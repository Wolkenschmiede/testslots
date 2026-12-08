// Liest einen Wert aus der Projekt-Einstellung (.docker-tests.json). Aufruf: node cfg.js <datei|""> <schlüssel> [vorgabe]
// Listen werden zeilenweise ausgegeben. Fehlt die Datei oder der Schlüssel, kommt die Vorgabe.
const fs = require("fs")
const [file, key, fallback = ""] = process.argv.slice(2)
let conf = {}
try {
    if (file) conf = JSON.parse(fs.readFileSync(file, "utf8"))
} catch (error) {
    console.error(`[docker-tests] ${file} ist kein gültiges JSON: ${error.message}`)
    process.exit(4)
}
const value = conf[key]
if (value === undefined || value === null || value === "") process.stdout.write(String(fallback))
else process.stdout.write(Array.isArray(value) ? value.join("\n") : String(value))
