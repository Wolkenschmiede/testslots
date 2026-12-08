// Welche Playwright-Version das Projekt benutzt: installiert, sonst aus package-lock.json. Aufruf: node playwright-version.js <app-ordner>
const fs = require("fs")
const path = require("path")
const app = process.argv[2]
const read = (file) => {
    try {
        return JSON.parse(fs.readFileSync(path.join(app, file), "utf8"))
    } catch {
        return null
    }
}
for (const name of ["playwright", "@playwright/test", "playwright-core"]) {
    const installed = read(`node_modules/${name}/package.json`)
    if (installed?.version) return void process.stdout.write(installed.version)
}
const lock = read("package-lock.json")
for (const name of ["playwright", "@playwright/test", "playwright-core"]) {
    const version = lock?.packages?.[`node_modules/${name}`]?.version
    if (version) return void process.stdout.write(version)
}
