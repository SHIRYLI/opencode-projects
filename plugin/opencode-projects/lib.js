// Pure data logic for OpenCode Projects v0.2.0.
// Shared by the Psychoscript plugin (init.js) and the Node.js migration script/tests.
// No host APIs are used here so the file can run both inside OpenCode and under Node.

const SEP = "\u0000";
const UNASSIGNED_KEY = "__unassigned";
const LEGACY_SERVER = "sidecar";
const LOCAL_SERVER = "local";
const MAX_NAME_LENGTH = 80;

function normalizeServer(server) {
    const value = String(server == null ? "" : server).trim();
    if (!value || value === LEGACY_SERVER) return LOCAL_SERVER;
    return value;
}

function assignmentKey(server, sessionId) {
    return normalizeServer(server) + SEP + String(sessionId == null ? "" : sessionId);
}

function parseAssignmentKey(key) {
    const text = String(key == null ? "" : key);
    const at = text.indexOf(SEP);
    if (at < 0) return { server: LOCAL_SERVER, sessionId: text };
    return {
        server: normalizeServer(text.slice(0, at)),
        sessionId: text.slice(at + 1),
    };
}

function stripLegacyServerPrefix(text) {
    const prefix = LEGACY_SERVER + SEP;
    if (String(text).indexOf(prefix) === 0) return LOCAL_SERVER + SEP + String(text).slice(prefix.length);
    return String(text);
}

function cleanName(name) {
    return String(name == null ? "" : name).replace(/\s+/g, " ").trim().slice(0, MAX_NAME_LENGTH);
}

function newFolderId() {
    let out = "";
    for (let i = 0; i < 32; i++) {
        out += Math.floor(Math.random() * 16).toString(16);
    }
    return "vp:" + out.slice(0, 8) + "-" + out.slice(8, 12) + "-" + out.slice(12, 16) + "-" + out.slice(16, 20) + "-" + out.slice(20);
}

function normalizeFolders(input) {
    const out = [];
    const seen = {};
    if (!Array.isArray(input)) return out;
    for (const item of input) {
        if (!item || typeof item !== "object") continue;
        const id = String(item.id == null ? "" : item.id).trim();
        const name = cleanName(item.name);
        if (!id || !name || seen[id]) continue;
        seen[id] = true;
        out.push({ id: id, name: name });
    }
    return out;
}

function normalizeAssignments(input, folders) {
    const out = {};
    const allowed = {};
    if (folders) {
        for (const f of folders) allowed[f.id] = true;
    }
    if (!input || typeof input !== "object") return out;
    const keys = Object.keys(input);
    // Prefer a canonical key over a duplicate legacy `sidecar` key.
    const canonicalFirst = keys.slice().sort((a, b) => {
        const aLegacy = String(a).indexOf(LEGACY_SERVER + SEP) === 0 ? 1 : 0;
        const bLegacy = String(b).indexOf(LEGACY_SERVER + SEP) === 0 ? 1 : 0;
        return aLegacy - bLegacy;
    });
    for (const rawKey of canonicalFirst) {
        const folderId = String(input[rawKey] == null ? "" : input[rawKey]);
        if (!folderId) continue;
        if (folders && !allowed[folderId]) continue;
        const parsed = parseAssignmentKey(rawKey);
        if (!parsed.sessionId) continue;
        const key = assignmentKey(parsed.server, parsed.sessionId);
        if (out[key]) continue;
        out[key] = folderId;
    }
    return out;
}

function normalizeCollapsed(input) {
    const out = {};
    if (!input || typeof input !== "object") return out;
    for (const rawKey of Object.keys(input)) {
        let key = String(rawKey);
        if (key.indexOf("project:vp:") === 0) key = key.slice("project:".length);
        else if (key === "project:" + UNASSIGNED_KEY) key = UNASSIGNED_KEY;
        if (key !== UNASSIGNED_KEY && key.indexOf("vp:") !== 0) continue;
        out[key] = !!input[rawKey];
    }
    return out;
}

function folderExists(folders, id) {
    for (const f of folders) {
        if (f.id === id) return true;
    }
    return false;
}

function addFolder(folders, id, name) {
    const clean = cleanName(name);
    if (!clean || !id) return folders.slice();
    const next = normalizeFolders(folders);
    if (folderExists(next, id)) return next;
    next.push({ id: String(id), name: clean });
    return next;
}

function renameFolder(folders, id, name) {
    const clean = cleanName(name);
    if (!clean) return normalizeFolders(folders);
    return normalizeFolders(folders).map((f) => (f.id === id ? { id: f.id, name: clean } : f));
}

function setAssignment(assignments, server, sessionId, folderId) {
    const out = Object.assign({}, assignments || {});
    const key = assignmentKey(server, sessionId);
    if (folderId) out[key] = String(folderId);
    else delete out[key];
    return out;
}

function removeFolder(folders, assignments, collapsed, folderId) {
    const nextFolders = normalizeFolders(folders).filter((f) => f.id !== folderId);
    const nextAssignments = {};
    const source = assignments || {};
    for (const key of Object.keys(source)) {
        if (String(source[key]) !== folderId) nextAssignments[key] = source[key];
    }
    const nextCollapsed = Object.assign({}, collapsed || {});
    delete nextCollapsed[folderId];
    return { folders: nextFolders, assignments: nextAssignments, collapsed: nextCollapsed };
}

// Merge legacy v0.1.x data into the plugin's stores without overwriting existing user data.
function mergeLegacy(base, legacy) {
    const current = base || {};
    const source = legacy || {};
    let folders = normalizeFolders(current.folders);
    const stats = { foldersAdded: 0, assignmentsAdded: 0, collapsedAdded: 0, orphanAssignments: 0, present: 0, missing: 0, dangling: 0 };

    const legacyFolders = normalizeFolders(source.folders);
    for (const folder of legacyFolders) {
        if (folderExists(folders, folder.id)) continue;
        folders.push(folder);
        stats.foldersAdded++;
    }

    // Both the current and legacy assignments are canonicalized against the merged
    // folder list: legacy `sidecar\0...` keys become `local\0...`, unknown folders drop.
    const assignments = normalizeAssignments(current.assignments, folders);
    const legacyAssignments = normalizeAssignments(source.assignments, folders);
    const rawLegacy = source.assignments && typeof source.assignments === "object" ? source.assignments : {};
    for (const rawKey of Object.keys(rawLegacy)) {
        const folderId = String(rawLegacy[rawKey] == null ? "" : rawLegacy[rawKey]);
        if (folderId && !folderExists(folders, folderId)) stats.orphanAssignments++;
    }
    for (const key of Object.keys(legacyAssignments)) {
        if (assignments[key]) continue;
        assignments[key] = legacyAssignments[key];
        stats.assignmentsAdded++;
    }

    const collapsed = Object.assign({}, current.collapsed || {});
    const legacyCollapsed = normalizeCollapsed(source.collapsed);
    for (const key of Object.keys(legacyCollapsed)) {
        if (Object.prototype.hasOwnProperty.call(collapsed, key)) continue;
        collapsed[key] = legacyCollapsed[key];
        stats.collapsedAdded++;
    }

    // Present/missing are counted over the legacy assignments that actually
    // survived normalization, so the toast never reports dropped orphans.
    const keptKeys = Object.keys(legacyAssignments);
    if (source.report && Array.isArray(source.report.missing)) {
        const missingSet = {};
        for (const rawKey of source.report.missing) {
            const parsed = parseAssignmentKey(rawKey);
            missingSet[assignmentKey(parsed.server, parsed.sessionId)] = true;
        }
        let missingKept = 0;
        for (const key of keptKeys) {
            if (missingSet[key]) missingKept++;
        }
        stats.missing = missingKept;
        stats.present = keptKeys.length - missingKept;
    } else if (Array.isArray(source.missingSessionIds)) {
        const missingSet = {};
        for (const rawId of source.missingSessionIds) {
            missingSet[String(rawId)] = true;
        }
        let missingKept = 0;
        for (const key of keptKeys) {
            if (missingSet[key] || missingSet[parseAssignmentKey(key).sessionId]) missingKept++;
        }
        stats.missing = missingKept;
        stats.present = keptKeys.length - missingKept;
    } else {
        stats.present = keptKeys.length;
    }
    stats.dangling = stats.missing;

    return { folders: folders, assignments: assignments, collapsed: collapsed, stats: stats };
}

function sessionSort(a, b) {
    const au = Number(a.updated || 0);
    const bu = Number(b.updated || 0);
    if (au !== bu) return bu - au;
    const at = String(a.title || "");
    const bt = String(b.title || "");
    return at.localeCompare(bt);
}

// Build what the sidebar draws from stores + the host's session list.
function buildViewModel(input) {
    const folders = normalizeFolders(input && input.folders);
    const rawAssignments = (input && input.assignments) || {};
    const collapsed = (input && input.collapsed) || {};
    const sessions = Array.isArray(input && input.sessions)
        ? input.sessions.filter((s) => s && s.id && !s.parentId)
        : [];
    const routedKey = input && input.routedKey
        ? String(input.routedKey)
        : input && input.routedId
            ? assignmentKey(LOCAL_SERVER, input.routedId)
            : "";

    const folderIds = {};
    for (const f of folders) folderIds[f.id] = true;

    const byFolder = {};
    for (const f of folders) byFolder[f.id] = { present: {}, missing: 0 };
    const assignedFolders = {};

    // Canonicalize and de-duplicate assignments (prefer a canonical `local` key over
    // a legacy `sidecar` key); assignments to deleted/unknown folders fall back to
    // "No project". Unknown folders never cause a session to disappear.
    const normalizedAssignments = normalizeAssignments(rawAssignments, folders);
    for (const key of Object.keys(normalizedAssignments)) {
        const folderId = String(normalizedAssignments[key] || "");
        if (!folderIds[folderId]) continue;
        assignedFolders[key] = folderId;
    }

    const presentKeys = {};
    for (const s of sessions) {
        presentKeys[assignmentKey(s.serverId, s.id)] = true;
    }

    for (const key of Object.keys(assignedFolders)) {
        const folderId = assignedFolders[key];
        if (presentKeys[key]) byFolder[folderId].present[key] = true;
        else byFolder[folderId].missing++;
    }

    const viewFolders = folders.map((f) => {
        const entries = [];
        for (const s of sessions) {
            const key = assignmentKey(s.serverId, s.id);
            if (assignedFolders[key] !== f.id) continue;
            entries.push(Object.assign({}, s, { _key: key }));
        }
        entries.sort(sessionSort);
        return {
            id: f.id,
            name: f.name,
            collapsed: collapsed[f.id] === true,
            missingCount: byFolder[f.id].missing,
            sessions: entries,
        };
    });

    const unassignedEntries = [];
    for (const s of sessions) {
        if (s.parentId) continue;
        const key = assignmentKey(s.serverId, s.id);
        if (assignedFolders[key]) continue;
        unassignedEntries.push(Object.assign({}, s, { _key: key }));
    }
    unassignedEntries.sort(sessionSort);
    const unassignedCollapsed = collapsed[UNASSIGNED_KEY] !== false;

    let assignedCount = 0;
    let danglingCount = 0;
    for (const f of viewFolders) {
        assignedCount += f.sessions.length;
        danglingCount += f.missingCount;
    }

    return {
        folders: viewFolders,
        unassigned: { collapsed: unassignedCollapsed, sessions: unassignedEntries },
        routedKey: routedKey,
        counts: {
            folders: viewFolders.length,
            sessions: sessions.length,
            assigned: assignedCount,
            unassigned: unassignedEntries.length,
            dangling: danglingCount,
        },
    };
}

module.exports = {
    SEP: SEP,
    UNASSIGNED_KEY: UNASSIGNED_KEY,
    LOCAL_SERVER: LOCAL_SERVER,
    LEGACY_SERVER: LEGACY_SERVER,
    normalizeServer: normalizeServer,
    assignmentKey: assignmentKey,
    parseAssignmentKey: parseAssignmentKey,
    stripLegacyServerPrefix: stripLegacyServerPrefix,
    cleanName: cleanName,
    newFolderId: newFolderId,
    normalizeFolders: normalizeFolders,
    normalizeAssignments: normalizeAssignments,
    normalizeCollapsed: normalizeCollapsed,
    folderExists: folderExists,
    addFolder: addFolder,
    renameFolder: renameFolder,
    setAssignment: setAssignment,
    removeFolder: removeFolder,
    mergeLegacy: mergeLegacy,
    sessionSort: sessionSort,
    buildViewModel: buildViewModel,
};
