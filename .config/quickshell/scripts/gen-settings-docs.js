#!/usr/bin/env node
// Generate docs/SETTINGS.md from SettingsCatalog.js, the single table that
// also drives defaults, validation and the settings rows.
//
//   node scripts/gen-settings-docs.js             # write docs/SETTINGS.md
//   node scripts/gen-settings-docs.js --check f   # validate a settings.json
//
// The checker prints the same diagnostics the shell logs on startup and exits
// non-zero when anything had to be repaired or ignored.

const fs = require("fs");
const path = require("path");

const root = path.resolve(__dirname, "..");
const catalogPath = path.join(root, "core", "SettingsCatalog.js");

const source = fs.readFileSync(catalogPath, "utf8");
const catalog = new Function(source + "\nreturn { entries, pages, sectionsForPage, catalogProblems, defaults, ranges, validateAll };")();

const problems = catalog.catalogProblems();
if (problems.length > 0) {
    for (const problem of problems)
        console.error("catalog: " + problem);
    process.exit(1);
}

const args = process.argv.slice(2);
const checkIndex = args.indexOf("--check");

if (checkIndex >= 0) {
    const file = args[checkIndex + 1];
    if (!file) {
        console.error("usage: gen-settings-docs.js --check <settings.json>");
        process.exit(2);
    }
    let data;
    try {
        data = JSON.parse(fs.readFileSync(path.resolve(file), "utf8"));
    } catch (error) {
        console.error(`${file}: ${error.message}`);
        process.exit(1);
    }
    const checked = catalog.validateAll(data);
    if (checked.diagnostics.length === 0) {
        console.log(`${file}: no problems`);
        process.exit(0);
    }
    for (const issue of checked.diagnostics)
        console.error(`${file}: ${issue.message}`);
    process.exit(1);
}

const outPath = path.resolve(args[0] || path.join(root, "docs", "SETTINGS.md"));

function escapeCell(value) {
    return String(value).replace(/\|/g, "\\|").replace(/\n/g, " ");
}

function displayDefault(entry) {
    const value = entry.default;
    if (Array.isArray(value))
        return "`[]`";
    if (value && typeof value === "object")
        return "`{}`";
    if (typeof value === "string")
        return value === "" ? "`\"\"`" : "`" + value + "`";
    return "`" + String(value) + "`";
}

function displayAllowed(entry) {
    if (entry.choices)
        return entry.choices.map((choice) => "`" + choice.value + "`").join(", ");
    if (entry.min !== undefined && entry.max !== undefined)
        return entry.min + " – " + entry.max;
    return "";
}

function displayType(entry) {
    if (entry.control)
        return entry.control;
    if (entry.type === "object")
        return "object";
    if (entry.type === "array")
        return "list";
    return entry.type;
}

const lines = [];
lines.push("# Settings");
lines.push("");
lines.push("`settings.json` is validated against `SettingsCatalog.js` on load.");
lines.push("Entries marked *secret* are stored in `secrets.json` in the shell data");
lines.push("directory (under `~/.local/share/quickshell/`) with owner-only permissions,");
lines.push("never in `settings.json`.");
lines.push("Unknown keys are ignored and reported, wrong types fall back to the");
lines.push("default, and out-of-range numbers are clamped. Problems appear at the");
lines.push("top of the settings window and in the shell log. This page is generated:");
lines.push("run `node scripts/gen-settings-docs.js` after editing the catalog.");
lines.push("");

for (const page of catalog.pages) {
    const sections = catalog.sectionsForPage(page.id);
    if (sections.length === 0)
        continue;
    lines.push(`## ${page.label}`);
    if (page.description) {
        lines.push("");
        lines.push(page.description);
    }
    for (const section of sections) {
        lines.push("");
        lines.push(`### ${section.title}`);
        lines.push("");
        lines.push("| Key | Type | Default | Allowed | Description |");
        lines.push("| --- | --- | --- | --- | --- |");
        for (const entry of section.items) {
            const notes = [];
            if (entry.secret)
                notes.push("secret");
            const description = [entry.label, entry.description, notes.join("; ")]
                .filter(Boolean).join(" — ");
            lines.push("| `" + entry.key + "` | " + displayType(entry)
                       + " | " + displayDefault(entry)
                       + " | " + displayAllowed(entry)
                       + " | " + escapeCell(description) + " |");
        }
    }
    lines.push("");
}

fs.mkdirSync(path.dirname(outPath), { recursive: true });
fs.writeFileSync(outPath, lines.join("\n"));
console.log(`wrote ${path.relative(process.cwd(), outPath)} (${catalog.entries.length} settings)`);
