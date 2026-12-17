#!/usr/bin/env node
// Read a copy of the v0.1.x drafts.sqlite (and the server's opencode.db) and
// generate plugin/opencode-projects/legacy-data.js for OpenCode Projects v0.2.0.
//
// The original databases are never opened for writing: each file (with its
// -wal/-shm companions when present) is copied into a temporary folder and the
// copy is opened read-only. Nothing outside the output file is modified.

import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";
import { DatabaseSync } from "node:sqlite";

const require = createRequire(import.meta.url);
const here = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(here, "..");
const lib = require(path.join(repoRoot, "plugin", "opencode-projects", "lib.js"));

function defaultDraftsPath() {
    if (process.platform === "win32") {
        const appData = process.env.APPDATA || path.join(os.homedir(), "AppData", "Roaming");
        return path.join(appData, "ai.opencode.desktop", "drafts.sqlite");
    }
    if (process.platform === "darwin") {
        return path.join(os.homedir(), "Library", "Application Support", "ai.opencode.desktop", "drafts.sqlite");
    }
    const config = process.env.XDG_CONFIG_HOME || path.join(os.homedir(), ".config");
    return path.join(config, "ai.opencode.desktop", "drafts.sqlite");
}

function defaultServerDbPath() {
    return path.join(os.homedir(), ".local", "share", "opencode", "opencode.db");
}

function defaultOutPath() {
    return path.join(repoRoot, "plugin", "opencode-projects", "legacy-data.js");
}

function usage() {
    console.log(`Usage: node scripts/migrate-v0.1.mjs [options]

Options:
  --drafts <path>      v0.1.x drafts.sqlite (default: ${defaultDraftsPath()})
  --server-db <path>   OpenCode server database (default: ${defaultServerDbPath()})
  --out <path>         Output legacy-data.js file or folder
                       (default: ${defaultOutPath()})
  --dry-run            Validate and report, do not write the output file
  --json               Print the generated data summary as JSON (ids only)
  -h, --help           Show this help

The source databases are only copied to a temporary folder and opened
read-only. Legacy "sidecar" assignment keys are normalized to "local".`);
}

function parseArgs(argv) {
    const opts = {
        drafts: defaultDraftsPath(),
        serverDb: defaultServerDbPath(),
        out: defaultOutPath(),
        dryRun: false,
        json: false,
    };
    for (let i = 0; i < argv.length; i++) {
        const arg = argv[i];
        if (arg === "-h" || arg === "--help") {
            usage();
            process.exit(0);
        } else if (arg === "--dry-run") {
            opts.dryRun = true;
        } else if (arg === "--json") {
            opts.json = true;
        } else if (arg === "--drafts" || arg === "--server-db" || arg === "--out") {
            const value = argv[++i];
            if (!value) throw new Error(`Missing value for ${arg}`);
            if (arg === "--drafts") opts.drafts = value;
            else if (arg === "--server-db") opts.serverDb = value;
            else opts.out = value;
        } else {
            throw new Error(`Unknown argument: ${arg}`);
        }
    }
    return opts;
}

function copyDatabase(source, tempDir, name) {
    const stat = fs.statSync(source);
    if (!stat.isFile()) throw new Error(`Not a file: ${source}`);
    const target = path.join(tempDir, name + ".sqlite");
    fs.copyFileSync(source, target);
    for (const suffix of ["-wal", "-shm"]) {
        if (fs.existsSync(source + suffix)) {
            fs.copyFileSync(source + suffix, target + suffix);
        }
    }
    return target;
}

function readDrafts(draftsCopy) {
    const db = new DatabaseSync(draftsCopy, { readOnly: true });
    try {
        const rows = db
            .prepare(
                "SELECT key, value FROM state WHERE name = 'opencode.global.dat' AND key IN ('virtual-projects', 'sidebar.view')"
            )
            .all();
        const out = { virtualProjects: null, sidebarView: null };
        for (const row of rows) {
            let parsed = null;
            try {
                parsed = JSON.parse(String(row.value));
            } catch (err) {
                throw new Error(`Cannot parse ${row.key}: ${err.message}`);
            }
            if (row.key === "virtual-projects") out.virtualProjects = parsed;
            else if (row.key === "sidebar.view") out.sidebarView = parsed;
        }
        return out;
    } finally {
        db.close();
    }
}

function readPresentSessions(serverCopy) {
    const db = new DatabaseSync(serverCopy, { readOnly: true });
    try {
        const tables = new Set(
            db
                .prepare("SELECT name FROM sqlite_master WHERE type = 'table'")
                .all()
                .map((r) => String(r.name))
        );
        const ids = new Set();
        for (const table of ["session_v2", "session"]) {
            if (!tables.has(table)) continue;
            for (const row of db.prepare(`SELECT id FROM ${table}`).all()) {
                if (row && row.id != null) ids.add(String(row.id));
            }
        }
        return ids;
    } finally {
        db.close();
    }
}

function buildLegacyData(drafts, presentIds) {
    const state = drafts.virtualProjects && typeof drafts.virtualProjects === "object" ? drafts.virtualProjects : {};
    const folders = lib.normalizeFolders(state.folders);
    const assignments = lib.normalizeAssignments(state.assignments, folders);
    const folderIds = new Set(folders.map((f) => f.id));

    const present = [];
    const missing = [];
    const perFolder = {};
    for (const folder of folders) perFolder[folder.id] = { present: 0, missing: 0 };

    for (const key of Object.keys(assignments)) {
        const parsed = lib.parseAssignmentKey(key);
        const folderId = assignments[key];
        const sessionPresent = presentIds.has(parsed.sessionId);
        if (sessionPresent) {
            present.push(key);
            if (perFolder[folderId]) perFolder[folderId].present++;
        } else {
            missing.push(key);
            if (perFolder[folderId]) perFolder[folderId].missing++;
        }
    }

    // Keep only collapse flags that belong to folders that exist (plus the
    // plugin's own "No project" key), without legacy `project:` prefixes.
    const rawCollapsed =
        drafts.sidebarView && drafts.sidebarView.collapsed && typeof drafts.sidebarView.collapsed === "object"
            ? drafts.sidebarView.collapsed
            : {};
    const normalizedCollapsed = lib.normalizeCollapsed(rawCollapsed);
    const collapsed = {};
    for (const key of Object.keys(normalizedCollapsed)) {
        if (key === lib.UNASSIGNED_KEY || folderIds.has(key)) collapsed[key] = !!normalizedCollapsed[key];
    }

    // Count legacy assignments to folders that did not survive normalization
    // (kept for diagnostics; never turned into folders).
    const rawAssignments = state.assignments && typeof state.assignments === "object" ? state.assignments : {};
    const rawFolderIds = new Set(
        (Array.isArray(state.folders) ? state.folders : [])
            .map((f) => (f && f.id != null ? String(f.id).trim() : ""))
            .filter(Boolean)
    );
    let orphanAssignments = 0;
    for (const rawKey of Object.keys(rawAssignments)) {
        const folderId = String(rawAssignments[rawKey] == null ? "" : rawAssignments[rawKey]);
        if (folderId && !folderIds.has(folderId)) orphanAssignments++;
    }

    return {
        schema: 1,
        source: "v0.1.x",
        exportedAt: new Date().toISOString(),
        folders,
        assignments,
        collapsed,
        report: {
            folders: folders.length,
            assignments: Object.keys(assignments).length,
            present,
            missing,
            perFolder,
            orphanAssignments,
            unusedFolders: Array.from(rawFolderIds).filter((id) => !folderIds.has(id)).length,
        },
    };
}

function main() {
    let opts;
    try {
        opts = parseArgs(process.argv.slice(2));
    } catch (err) {
        console.error(err.message);
        usage();
        process.exit(2);
    }

    const draftsPath = path.resolve(opts.drafts);
    const serverDbPath = path.resolve(opts.serverDb);
    if (!fs.existsSync(draftsPath)) {
        console.error(`drafts.sqlite not found: ${draftsPath}`);
        console.error("Pass --drafts <path>. The source file is only read via a temporary copy.");
        process.exit(1);
    }
    if (!fs.existsSync(serverDbPath)) {
        console.error(`Server database not found: ${serverDbPath}`);
        console.error("Pass --server-db <path> (usually ~/.local/share/opencode/opencode.db).");
        process.exit(1);
    }

    const tempDir = fs.mkdtempSync(path.join(os.tmpdir(), "opencode-projects-migrate-"));
    try {
        const draftsCopy = copyDatabase(draftsPath, tempDir, "drafts");
        const serverCopy = copyDatabase(serverDbPath, tempDir, "server");
        const drafts = readDrafts(draftsCopy);
        const presentIds = readPresentSessions(serverCopy);
        const data = buildLegacyData(drafts, presentIds);
        const body =
            "// Generated by scripts/migrate-v0.1.mjs from a copy of the v0.1.x profile.\n" +
            "// Legacy `sidecar` keys were normalized to `local`; missing sessions are kept\n" +
            "// as dangling assignments and are never shown or opened.\n" +
            "module.exports = " +
            JSON.stringify(data, null, 4) +
            ";\n";

        let outPath = path.resolve(opts.out);
        try {
            if (fs.existsSync(outPath) && fs.statSync(outPath).isDirectory()) {
                outPath = path.join(outPath, "legacy-data.js");
            }
        } catch (err) {
            // Treat an unreadable/nonexistent path as a file path.
        }

        // With --json, stdout carries only the JSON document; progress goes to stderr.
        const log = opts.json ? console.error : console.log;
        if (opts.json) {
            // Printed below, after the summary lines on stderr.
        } else {
            log(`Folders: ${data.report.folders}`);
            log(
                `Assignments: ${data.report.assignments} (present: ${data.report.present.length}, missing: ${data.report.missing.length})`
            );
            log(`Collapsed flags: ${Object.keys(data.collapsed).length}`);
            if (data.report.orphanAssignments) {
                log(`Assignments to unknown folders (dropped): ${data.report.orphanAssignments}`);
            }
            log(`Normalized server keys: sidecar -> local`);
        }

        if (opts.dryRun) {
            log("Dry run: output file not written.");
            if (opts.json) console.log(JSON.stringify(data, null, 2));
            return;
        }
        fs.mkdirSync(path.dirname(outPath), { recursive: true });
        const tmpOut = outPath + ".tmp";
        fs.writeFileSync(tmpOut, body, "utf8");
        fs.renameSync(tmpOut, outPath);
        log(`Wrote ${outPath}`);
        if (opts.json) console.log(JSON.stringify(data, null, 2));
    } finally {
        fs.rmSync(tempDir, { recursive: true, force: true });
    }
}

try {
    main();
} catch (err) {
    console.error(`Migration failed: ${err && err.message ? err.message : err}`);
    process.exit(1);
}
