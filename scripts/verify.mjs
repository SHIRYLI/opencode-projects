#!/usr/bin/env node
// Verification for OpenCode Projects v0.2.0.
//
// Checks the plugin manifest, JavaScript syntax, locale parity, migration script
// behavior on synthetic databases, repository hygiene (no personal data in the
// stub legacy-data.js, no databases or secrets in tracked sources), and runs the
// unit tests. Exit code 0 means every check passed.
//
// Usage: node scripts/verify.mjs [--skip-tests]

import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";

const require = createRequire(import.meta.url);
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "..");
const pluginDir = path.join(root, "plugin", "opencode-projects");
const skipTests = process.argv.includes("--skip-tests");

const results = [];
function record(name, ok, detail) {
    results.push({ name, ok: !!ok, detail: detail || "" });
}
function check(name, fn) {
    try {
        const detail = fn();
        record(name, true, typeof detail === "string" ? detail : "");
    } catch (err) {
        record(name, false, err && err.message ? err.message : String(err));
    }
}
function assert(cond, message) {
    if (!cond) throw new Error(message);
}
function sha256(file) {
    const { createHash } = require("node:crypto");
    return createHash("sha256").update(fs.readFileSync(file)).digest("hex");
}
function walk(dir, out, filter) {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (filter && !filter(full, entry)) continue;
        if (entry.isDirectory()) walk(full, out, filter);
        else if (entry.isFile()) out.push(full);
    }
    return out;
}

// ---------------------------------------------------------------------------
// 1. Manifest and layout
// ---------------------------------------------------------------------------
let manifestVersion = "";
check("plugin manifest and layout", () => {
    const tomlPath = path.join(pluginDir, "plugin.toml");
    assert(fs.existsSync(tomlPath), "plugin.toml is missing");
    const toml = fs.readFileSync(tomlPath, "utf8");
    const field = (name) => {
        const m = toml.match(new RegExp("^\\s*" + name + "\\s*=\\s*\"([^\"]+)\"\\s*$", "m"));
        return m ? m[1] : "";
    };
    assert(field("id") === "opencode-projects", "id must be opencode-projects");
    assert(/^\d+\.\d+\.\d+$/.test(field("version")), "version must be semver");
    manifestVersion = field("version");
    assert(field("contract") === "1.21", "contract must be 1.21");
    assert(field("entry") === "init.js", "entry must be init.js");
    const capLine = toml.match(/^\s*capabilities\s*=\s*(.*)$/m);
    assert(
        !capLine || /^\[\s*\]\s*(#.*)?$/.test(capLine[1].trim()),
        "capabilities must be omitted or empty"
    );
    const stores = Array.from(toml.matchAll(/\[\[stores\]\]\s*\r?\n\s*name\s*=\s*"([^"]+)"/g)).map((m) => m[1]);
    assert(
        ["folders", "assignments", "collapsed", "meta"].every((s) => stores.includes(s)),
        "missing stores: " + stores.join(", ")
    );
    for (const rel of ["init.js", "lib.js", "legacy-data.js", "locales/en.json", "locales/ru.json"]) {
        assert(fs.existsSync(path.join(pluginDir, rel)), "missing " + rel);
    }
    return "v" + manifestVersion + ", contract 1.21, stores: " + stores.join(", ") + ", no capabilities";
});

// ---------------------------------------------------------------------------
// 2. JavaScript syntax
// ---------------------------------------------------------------------------
check("JavaScript syntax", () => {
    const files = [
        path.join(pluginDir, "init.js"),
        path.join(pluginDir, "lib.js"),
        path.join(pluginDir, "legacy-data.js"),
        path.join(here, "migrate-v0.1.mjs"),
        path.join(here, "verify.mjs"),
    ];
    for (const file of files) {
        const r = spawnSync(process.execPath, ["--check", file], { encoding: "utf8" });
        assert(r.status === 0, path.relative(root, file) + ": " + (r.stderr || "").trim());
    }
    return files.length + " files checked";
});

// ---------------------------------------------------------------------------
// 3. Locale parity
// ---------------------------------------------------------------------------
check("locale parity (en/ru)", () => {
    const en = JSON.parse(fs.readFileSync(path.join(pluginDir, "locales", "en.json"), "utf8"));
    const ru = JSON.parse(fs.readFileSync(path.join(pluginDir, "locales", "ru.json"), "utf8"));
    const enKeys = Object.keys(en).sort();
    const ruKeys = Object.keys(ru).sort();
    assert(JSON.stringify(enKeys) === JSON.stringify(ruKeys), "key sets differ");
    const placeholders = (text) => Array.from(String(text).matchAll(/\{\{(\w+)\}\}/g)).map((m) => m[1]).sort().join(",");
    for (const key of enKeys) {
        assert(String(en[key]).trim().length > 0, "empty en value: " + key);
        assert(String(ru[key]).trim().length > 0, "empty ru value: " + key);
        assert(
            placeholders(en[key]) === placeholders(ru[key]),
            "placeholder mismatch for " + key + ": " + placeholders(en[key]) + " vs " + placeholders(ru[key])
        );
    }
    return enKeys.length + " keys in both locales";
});

// ---------------------------------------------------------------------------
// 4. Migration script smoke test on synthetic databases
// ---------------------------------------------------------------------------
check("migration script (synthetic databases)", () => {
    let DatabaseSync;
    try {
        ({ DatabaseSync } = require("node:sqlite"));
    } catch (err) {
        throw new Error("node:sqlite is unavailable in Node " + process.version + " (need 22.5+)");
    }
    const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "opencode-projects-verify-"));
    try {
        const draftsPath = path.join(tmp, "drafts.sqlite");
        const serverPath = path.join(tmp, "opencode.db");
        const outPath = path.join(tmp, "legacy-data.js");

        const drafts = new DatabaseSync(draftsPath);
        drafts.exec("CREATE TABLE state (name TEXT, key TEXT, value TEXT)");
        const vp = {
            folders: [
                { id: "vp:one", name: "One" },
                { id: "vp:two", name: "Two" },
            ],
            assignments: {
                ["sidecar\u0000ses_present_1"]: "vp:one",
                ["sidecar\u0000ses_present_2"]: "vp:one",
                ["sidecar\u0000ses_missing_1"]: "vp:two",
                ["sidecar\u0000ses_orphan_1"]: "vp:gone",
            },
        };
        const view = {
            collapsed: { "project:vp:one": true, "project:vp:two": false, "other:vp:x": true },
        };
        drafts.prepare("INSERT INTO state (name, key, value) VALUES (?, ?, ?)").run(
            "opencode.global.dat",
            "virtual-projects",
            JSON.stringify(vp)
        );
        drafts.prepare("INSERT INTO state (name, key, value) VALUES (?, ?, ?)").run(
            "opencode.global.dat",
            "sidebar.view",
            JSON.stringify(view)
        );
        drafts.close();

        const server = new DatabaseSync(serverPath);
        server.exec("CREATE TABLE session_v2 (id TEXT)");
        const ins = server.prepare("INSERT INTO session_v2 (id) VALUES (?)");
        ins.run("ses_present_1");
        ins.run("ses_present_2");
        server.close();

        const r = spawnSync(
            process.execPath,
            [path.join(here, "migrate-v0.1.mjs"), "--drafts", draftsPath, "--server-db", serverPath, "--out", outPath, "--json"],
            { encoding: "utf8" }
        );
        assert(r.status === 0, "migrate exited " + r.status + ": " + (r.stderr || "").trim());
        const data = JSON.parse(r.stdout);
        assert(data.folders.length === 2, "expected 2 folders, got " + data.folders.length);
        const keys = Object.keys(data.assignments);
        assert(keys.length === 3, "expected 3 kept assignments, got " + keys.length);
        assert(keys.every((k) => k.startsWith("local\u0000")), "legacy sidecar keys were not normalized");
        assert(data.assignments["local\u0000ses_missing_1"] === "vp:two", "missing session was not kept");
        assert(data.report.present.length === 2, "present count mismatch");
        assert(data.report.missing.length === 1, "missing count mismatch");
        assert(data.report.orphanAssignments === 1, "orphan count mismatch");
        assert(data.collapsed["vp:one"] === true && data.collapsed["vp:two"] === false, "collapsed flags mismatch");
        assert(!Object.prototype.hasOwnProperty.call(data.collapsed, "other:vp:x"), "unexpected collapsed key");
        assert(fs.existsSync(outPath), "output file was not written");
        return "2 folders, 3 kept assignments (2 present, 1 missing, 1 orphan dropped)";
    } finally {
        fs.rmSync(tmp, { recursive: true, force: true });
    }
});

// ---------------------------------------------------------------------------
// 5. Repository hygiene
// ---------------------------------------------------------------------------
check("repository legacy-data.js is an empty stub", () => {
    const legacyPath = path.join(pluginDir, "legacy-data.js");
    delete require.cache[require.resolve(legacyPath)];
    const data = require(legacyPath);
    assert(Array.isArray(data.folders) && data.folders.length === 0, "legacy-data.js must not contain folders");
    assert(
        data.assignments && Object.keys(data.assignments).length === 0,
        "legacy-data.js must not contain assignments"
    );
    assert(data.collapsed && Object.keys(data.collapsed).length === 0, "legacy-data.js must not contain collapsed flags");
    return "folders: 0, assignments: 0, collapsed: 0";
});

check("no databases, secrets or personal session ids in repository files", () => {
    const skipDirs = new Set([".git", "legacy", "release", "node_modules"]);
    const files = walk(root, [], (full, entry) => {
        if (entry.isDirectory()) return !skipDirs.has(entry.name);
        return true;
    });
    const forbiddenExt = [".sqlite", ".sqlite3", ".db", ".db-wal", ".db-shm", ".env"];
    const forbiddenNames = new Set(["opencode.json", "drafts.sqlite", "opencode.db", "opencode.sqlite"]);
    const textExt = [".js", ".mjs", ".json", ".md", ".toml", ".yml", ".yaml", ".ps1", ".txt"];
    const longSessionId = /ses_[A-Za-z0-9]{16,}/g;
    const secrets = [
        /sk-[A-Za-z0-9_-]{20,}/,
        /AIza[0-9A-Za-z_-]{30,}/,
        /ghp_[A-Za-z0-9]{30,}/,
    ];
    let scanned = 0;
    for (const file of files) {
        const base = path.basename(file).toLowerCase();
        const ext = path.extname(base);
        const rel = path.relative(root, file);
        assert(!forbiddenNames.has(base), "forbidden file: " + rel);
        assert(!forbiddenExt.includes(ext), "forbidden database/secret file: " + rel);
        if (!textExt.includes(ext)) continue;
        if (rel === path.join("plugin", "opencode-projects", "legacy-data.js")) continue;
        const text = fs.readFileSync(file, "utf8");
        scanned++;
        const idMatch = text.match(longSessionId);
        assert(!idMatch, "possible personal session id in " + rel);
        for (const re of secrets) {
            assert(!re.test(text), "possible secret in " + rel);
        }
    }
    return scanned + " text files scanned";
});

// ---------------------------------------------------------------------------
// 6. Unit tests
// ---------------------------------------------------------------------------
if (!skipTests) {
    check("unit tests (node --test tests/)", () => {
        const r = spawnSync(process.execPath, ["--test", "tests/"], { cwd: root, encoding: "utf8" });
        if (r.status !== 0) {
            const tail = ((r.stdout || "") + "\n" + (r.stderr || "")).trim().split(/\r?\n/).slice(-12).join("\n");
            throw new Error("node --test failed with exit code " + r.status + "\n" + tail);
        }
        const passMatch = (r.stdout || "").match(/\bpass (\d+)\b/);
        const failMatch = (r.stdout || "").match(/\bfail (\d+)\b/);
        assert(!failMatch || Number(failMatch[1]) === 0, "unit tests reported failures");
        return passMatch ? passMatch[1] + " tests passed" : "passed";
    });
}

// ---------------------------------------------------------------------------
// Report
// ---------------------------------------------------------------------------
let failed = 0;
for (const result of results) {
    if (!result.ok) failed++;
    const mark = result.ok ? "PASS" : "FAIL";
    console.log(`${mark}  ${result.name}${result.detail ? " - " + result.detail : ""}`);
}
console.log("");
if (failed > 0) {
    console.log(`Verification FAILED: ${failed} of ${results.length} checks failed.`);
    process.exit(1);
}
console.log(`Verification passed: ${results.length} checks. Plugin version: ${manifestVersion || "unknown"}.`);
