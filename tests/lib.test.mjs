// Unit tests for plugin/opencode-projects/lib.js.
// Run with: node --test tests/

import test from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import path from "node:path";
import { fileURLToPath } from "node:url";

const require = createRequire(import.meta.url);
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const lib = require(path.join(root, "plugin", "opencode-projects", "lib.js"));

const F = (id, name) => ({ id, name });

test("normalizeServer folds sidecar and empty values into local", () => {
    assert.equal(lib.normalizeServer("sidecar"), "local");
    assert.equal(lib.normalizeServer(""), "local");
    assert.equal(lib.normalizeServer(undefined), "local");
    assert.equal(lib.normalizeServer("local"), "local");
    assert.equal(lib.normalizeServer(" remote "), "remote");
});

test("assignment keys normalize legacy server prefixes", () => {
    assert.equal(lib.assignmentKey("sidecar", "ses_1"), "local\u0000ses_1");
    assert.equal(lib.assignmentKey("local", "ses_1"), "local\u0000ses_1");
    assert.deepEqual(lib.parseAssignmentKey("sidecar\u0000ses_1"), { server: "local", sessionId: "ses_1" });
    assert.deepEqual(lib.parseAssignmentKey("local\u0000ses_1"), { server: "local", sessionId: "ses_1" });
    assert.deepEqual(lib.parseAssignmentKey("ses_bare"), { server: "local", sessionId: "ses_bare" });
    assert.equal(lib.stripLegacyServerPrefix("sidecar\u0000x"), "local\u0000x");
    assert.equal(lib.stripLegacyServerPrefix("local\u0000x"), "local\u0000x");
});

test("normalizeFolders cleans names, truncates and de-duplicates", () => {
    const long = "  " + "x".repeat(120) + "  ";
    const folders = lib.normalizeFolders([
        { id: "vp:1", name: "  Alpha   beta " },
        { id: "vp:1", name: "Duplicate" },
        { id: "vp:2", name: long },
        { id: "vp:3", name: "   " },
        { id: "", name: "No id" },
        null,
    ]);
    assert.deepEqual(folders, [
        F("vp:1", "Alpha beta"),
        F("vp:2", "x".repeat(80)),
    ]);
    assert.deepEqual(lib.normalizeFolders("nope"), []);
});

test("normalizeAssignments normalizes sidecar, prefers canonical keys and drops unknown folders", () => {
    const folders = [F("vp:a", "A"), F("vp:b", "B")];
    const out = lib.normalizeAssignments(
        {
            ["sidecar\u0000ses_1"]: "vp:a",
            ["local\u0000ses_1"]: "vp:b",
            ["sidecar\u0000ses_2"]: "vp:a",
            ["local\u0000ses_3"]: "vp:deleted",
            ["local\u0000ses_4"]: "vp:a",
            ["local\u0000"]: "vp:a",
        },
        folders
    );
    assert.deepEqual(out, {
        ["local\u0000ses_1"]: "vp:b",
        ["local\u0000ses_2"]: "vp:a",
        ["local\u0000ses_4"]: "vp:a",
    });
});

test("normalizeCollapsed strips legacy project: prefixes", () => {
    const out = lib.normalizeCollapsed({
        ["project:vp:a"]: true,
        ["project:vp:b"]: false,
        ["project:__unassigned"]: false,
        ["__unassigned"]: true,
        ["vp:c"]: true,
        ["other:vp:d"]: true,
        ["random"]: true,
    });
    assert.deepEqual(out, {
        "vp:a": true,
        "vp:b": false,
        __unassigned: true,
        "vp:c": true,
    });
});

test("folder CRUD helpers", () => {
    let folders = lib.addFolder([], "vp:1", " One ");
    folders = lib.addFolder(folders, "vp:2", "Two");
    assert.equal(lib.folderExists(folders, "vp:1"), true);
    assert.equal(lib.folderExists(folders, "vp:9"), false);
    // Adding an existing id is a no-op.
    assert.deepEqual(lib.addFolder(folders, "vp:1", "Changed"), folders);
    folders = lib.renameFolder(folders, "vp:2", "  Second  ");
    assert.deepEqual(folders, [F("vp:1", "One"), F("vp:2", "Second")]);
    // An empty rename keeps the old name.
    assert.deepEqual(lib.renameFolder(folders, "vp:1", "   "), folders);

    let assignments = lib.setAssignment({}, "sidecar", "ses_1", "vp:1");
    assignments = lib.setAssignment(assignments, "local", "ses_2", "vp:2");
    assignments = lib.setAssignment(assignments, "local", "ses_3", "vp:2");
    assert.deepEqual(assignments, {
        ["local\u0000ses_1"]: "vp:1",
        ["local\u0000ses_2"]: "vp:2",
        ["local\u0000ses_3"]: "vp:2",
    });
    assignments = lib.setAssignment(assignments, "local", "ses_2", "");
    assert.equal(assignments["local\u0000ses_2"], undefined);

    const removed = lib.removeFolder(
        folders,
        assignments,
        { "vp:2": true, __unassigned: false },
        "vp:2"
    );
    assert.deepEqual(removed.folders, [F("vp:1", "One")]);
    assert.deepEqual(removed.assignments, { ["local\u0000ses_1"]: "vp:1" });
    assert.deepEqual(removed.collapsed, { __unassigned: false });
});

function legacyFixture() {
    const folders = [
        F("vp:a", "Alpha"),
        F("vp:b", "Beta"),
        F("vp:c", "Gamma"),
        F("vp:d", "Delta"),
        F("vp:e", "Epsilon"),
    ];
    const raw = {
        ["sidecar\u0000ses_1"]: "vp:a",
        ["sidecar\u0000ses_2"]: "vp:b",
        ["sidecar\u0000ses_3"]: "vp:b",
        ["sidecar\u0000ses_4"]: "vp:b",
        ["sidecar\u0000ses_5"]: "vp:b",
        ["sidecar\u0000ses_6"]: "vp:b",
        ["sidecar\u0000ses_7"]: "vp:b",
        ["sidecar\u0000ses_8"]: "vp:b",
        ["sidecar\u0000ses_9"]: "vp:b",
        ["sidecar\u0000ses_10"]: "vp:b",
        ["sidecar\u0000ses_11"]: "vp:b",
        ["sidecar\u0000ses_12"]: "vp:c",
        ["sidecar\u0000ses_13"]: "vp:d",
        ["sidecar\u0000ses_missing1"]: "vp:d",
        ["sidecar\u0000ses_14"]: "vp:e",
        ["sidecar\u0000ses_missing2"]: "vp:e",
        ["sidecar\u0000ses_missing3"]: "vp:e",
        ["sidecar\u0000ses_missing4"]: "vp:e",
        ["sidecar\u0000ses_missing5"]: "vp:e",
    };
    const present = [];
    const missing = [];
    for (const k of Object.keys(raw)) {
        const norm = lib.assignmentKey("sidecar", lib.parseAssignmentKey(k).sessionId);
        if (lib.parseAssignmentKey(k).sessionId.includes("missing")) missing.push(norm);
        else present.push(norm);
    }
    return {
        schema: 1,
        folders,
        assignments: raw,
        collapsed: { "vp:a": true, "vp:b": false, "vp:c": true, "vp:d": true, "vp:e": true },
        report: { folders: 5, assignments: 19, present, missing },
    };
}

test("mergeLegacy imports legacy data, normalizes keys and is idempotent", () => {
    const first = lib.mergeLegacy({ folders: [], assignments: {}, collapsed: {} }, legacyFixture());
    assert.equal(first.folders.length, 5);
    assert.equal(Object.keys(first.assignments).length, 19);
    assert.equal(Object.keys(first.assignments).some((k) => k.startsWith("sidecar")), false);
    assert.equal(first.assignments["local\u0000ses_1"], "vp:a");
    assert.equal(first.assignments["local\u0000ses_missing1"], "vp:d");
    assert.equal(first.stats.foldersAdded, 5);
    assert.equal(first.stats.assignmentsAdded, 19);
    assert.equal(first.stats.collapsedAdded, 5);
    assert.equal(first.stats.present, 14);
    assert.equal(first.stats.missing, 5);
    assert.equal(first.stats.dangling, 5);
    assert.equal(first.stats.orphanAssignments, 0);
    assert.equal(first.collapsed["vp:a"], true);
    assert.equal(first.collapsed["vp:b"], false);

    const second = lib.mergeLegacy(first, legacyFixture());
    assert.deepEqual(second.folders, first.folders);
    assert.deepEqual(second.assignments, first.assignments);
    assert.deepEqual(second.collapsed, first.collapsed);
    assert.equal(second.stats.foldersAdded, 0);
    assert.equal(second.stats.assignmentsAdded, 0);
    assert.equal(second.stats.collapsedAdded, 0);
});

test("mergeLegacy keeps existing user data and canonical assignments", () => {
    const base = {
        folders: [F("vp:a", "My Alpha"), F("vp:user", "User")],
        assignments: {
            ["local\u0000ses_1"]: "vp:user",
            ["local\u0000ses_2"]: "vp:user",
        },
        collapsed: { "vp:a": false },
    };
    const result = lib.mergeLegacy(base, legacyFixture());
    assert.equal(result.folders.find((f) => f.id === "vp:a").name, "My Alpha");
    assert.equal(lib.folderExists(result.folders, "vp:user"), true);
    assert.equal(result.assignments["local\u0000ses_1"], "vp:user");
    assert.equal(result.assignments["local\u0000ses_2"], "vp:user");
    assert.equal(result.assignments["local\u0000ses_3"], "vp:b");
    assert.equal(result.collapsed["vp:a"], false);
    assert.equal(result.collapsed["vp:b"], false);
    assert.equal(result.stats.foldersAdded, 4);
    assert.equal(result.stats.assignmentsAdded, 17);
    assert.equal(result.stats.collapsedAdded, 4);
});

test("mergeLegacy counts assignments to unknown folders as orphans", () => {
    const legacy = legacyFixture();
    legacy.folders = legacy.folders.filter((f) => f.id !== "vp:e");
    const result = lib.mergeLegacy({}, legacy);
    assert.equal(result.folders.length, 4);
    assert.equal(Object.keys(result.assignments).length, 14);
    assert.equal(result.stats.orphanAssignments, 5);
    assert.equal(result.stats.present, 13);
    assert.equal(result.stats.missing, 1);
});

function session(id, extra) {
    return Object.assign(
        {
            id,
            serverId: "local",
            title: "Session " + id,
            updated: 1000,
            busy: false,
        },
        extra || {}
    );
}

test("buildViewModel assigns present sessions, counts dangling and excludes subagents", () => {
    const legacy = legacyFixture();
    const merged = lib.mergeLegacy({}, legacy);
    const sessions = [];
    for (let i = 1; i <= 14; i++) {
        sessions.push(session("ses_" + i, { updated: 1000 + i }));
    }
    // A subagent session linked to an existing assigned id must be ignored.
    sessions.push(session("ses_3", { parentId: "ses_2", updated: 5000 }));
    // An unassigned session.
    sessions.push(session("ses_free", { title: "Free", updated: 2000 }));

    const vm = lib.buildViewModel({
        folders: merged.folders,
        assignments: merged.assignments,
        collapsed: merged.collapsed,
        sessions,
        routedKey: "local\u0000ses_5",
    });

    assert.equal(vm.folders.length, 5);
    const byId = {};
    for (const f of vm.folders) byId[f.id] = f;

    assert.equal(byId["vp:a"].sessions.length, 1);
    assert.equal(byId["vp:a"].sessions[0].id, "ses_1");
    assert.equal(byId["vp:a"].sessions[0]._key, "local\u0000ses_1");
    assert.equal(byId["vp:a"].missingCount, 0);
    assert.equal(byId["vp:a"].collapsed, true);

    assert.equal(byId["vp:b"].sessions.length, 10);
    assert.equal(byId["vp:b"].collapsed, false);
    assert.equal(byId["vp:b"].missingCount, 0);
    // Sorted by updated descending.
    assert.equal(byId["vp:b"].sessions[0].id, "ses_11");
    assert.equal(byId["vp:b"].sessions[byId["vp:b"].sessions.length - 1].id, "ses_2");

    assert.equal(byId["vp:c"].sessions.length, 1);
    assert.equal(byId["vp:d"].sessions.length, 1);
    assert.equal(byId["vp:d"].missingCount, 1);
    assert.equal(byId["vp:e"].sessions.length, 1);
    assert.equal(byId["vp:e"].missingCount, 4);

    // "No project" is collapsed by default and excludes assigned sessions.
    assert.equal(vm.unassigned.collapsed, true);
    assert.deepEqual(
        vm.unassigned.sessions.map((s) => s.id),
        ["ses_free"]
    );
    assert.equal(vm.routedKey, "local\u0000ses_5");
    assert.deepEqual(vm.counts, {
        folders: 5,
        sessions: 15,
        assigned: 14,
        unassigned: 1,
        dangling: 5,
    });
});

test("buildViewModel expands No project when collapsed flag is false", () => {
    const vm = lib.buildViewModel({
        folders: [],
        assignments: {},
        collapsed: { __unassigned: false },
        sessions: [session("ses_1"), session("ses_2", { parentId: "ses_1" })],
    });
    assert.equal(vm.unassigned.collapsed, false);
    assert.equal(vm.unassigned.sessions.length, 1);
    assert.equal(vm.counts.dangling, 0);
});

test("buildViewModel falls back to No project for assignments to deleted folders", () => {
    const vm = lib.buildViewModel({
        folders: [F("vp:a", "A")],
        assignments: {
            ["sidecar\u0000ses_1"]: "vp:a",
            ["local\u0000ses_2"]: "vp:deleted",
        },
        collapsed: { __unassigned: false },
        sessions: [session("ses_1"), session("ses_2")],
    });
    assert.equal(vm.folders[0].sessions.length, 1);
    assert.deepEqual(
        vm.unassigned.sessions.map((s) => s.id),
        ["ses_2"]
    );
    assert.equal(vm.counts.dangling, 0);
});

test("buildViewModel matches sessions whose serverId is reported as sidecar", () => {
    const vm = lib.buildViewModel({
        folders: [F("vp:a", "A")],
        assignments: { ["local\u0000ses_1"]: "vp:a" },
        collapsed: {},
        sessions: [session("ses_1", { serverId: "sidecar" })],
    });
    assert.equal(vm.folders[0].sessions.length, 1);
    assert.equal(vm.counts.unassigned, 0);
    assert.equal(vm.counts.dangling, 0);
});
