"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.srbsAiChat = exports.sweepStaleTrips = exports.onLocationWrite = exports.onTripWrite = exports.sendAnnouncement = exports.setAccountActive = exports.assignDriverToBus = exports.assignUserToBus = exports.provisionUser = void 0;
/**
 * NEVER MISS BUS — privileged backend.
 *
 * Everything security-critical lives here, running with the Admin SDK:
 *  - account provisioning + custom-claim management (roles, bus binding)
 *  - assignment changes with refresh-token revocation
 *  - account enable/disable
 *  - notification fan-out to explicit FCM tokens (no topics)
 *  - geofence "bus approaching / reached stop / reached school" alerts
 *  - stale-trip sweeper (driver phone died mid-trip)
 *  - tamper-proof audit logging
 *
 * No secrets are embedded: the Admin SDK uses the runtime service account.
 */
const admin = __importStar(require("firebase-admin"));
const https_1 = require("firebase-functions/v2/https");
const firestore_1 = require("firebase-functions/v2/firestore");
const database_1 = require("firebase-functions/v2/database");
const scheduler_1 = require("firebase-functions/v2/scheduler");
const params_1 = require("firebase-functions/params");
admin.initializeApp();
const db = admin.firestore();
const rtdb = admin.database();
const geminiApiKey = (0, params_1.defineSecret)("GEMINI_API_KEY");
const GEMINI_MODEL = "gemini-4-hydrogen";
const AI_DAILY_LIMIT = 30;
const AI_MAX_QUESTION = 4000;
// ─────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────
/** Rejects unless the caller's verified ID token carries the admin claim. */
function requireAdmin(req) {
    const auth = req.auth;
    if (!auth)
        throw new https_1.HttpsError("unauthenticated", "Sign in required.");
    if (auth.token.role !== "admin" || auth.token.active !== true) {
        throw new https_1.HttpsError("permission-denied", "Admin access required.");
    }
    return auth.uid;
}
function requireString(v, field, maxLen = 200) {
    if (typeof v !== "string" || v.trim().length === 0 || v.length > maxLen) {
        throw new https_1.HttpsError("invalid-argument", `Invalid ${field}.`);
    }
    return v.trim();
}
function optionalString(v, field, maxLen = 200) {
    if (v === undefined || v === null || v === "")
        return null;
    return requireString(v, field, maxLen);
}
async function audit(actorUid, actorRole, action, target, details = {}) {
    await db.collection("auditLogs").add({
        actorUid,
        actorRole,
        action,
        target,
        details,
        at: admin.firestore.FieldValue.serverTimestamp(),
    });
}
/** Sends a push to explicit tokens and writes per-user inbox copies. */
async function notifyUsers(uids, payload) {
    if (uids.length === 0)
        return;
    const userDocs = await Promise.all(uids.map((uid) => db.collection("users").doc(uid).get()));
    const tokens = [];
    const batch = db.batch();
    const now = admin.firestore.FieldValue.serverTimestamp();
    for (const doc of userDocs) {
        if (!doc.exists)
            continue;
        const data = doc.data();
        if (data.isActive === false)
            continue;
        // Per-user inbox copy (private; readable only by that user).
        const inboxRef = db
            .collection("users").doc(doc.id)
            .collection("inbox").doc();
        batch.set(inboxRef, { ...payload, read: false, receivedAt: now });
        const fcmTokens = data.fcmTokens;
        if (fcmTokens)
            tokens.push(...Object.keys(fcmTokens));
    }
    await batch.commit();
    // FCM allows 500 tokens per multicast call.
    for (let i = 0; i < tokens.length; i += 500) {
        const chunk = tokens.slice(i, i + 500);
        try {
            const res = await admin.messaging().sendEachForMulticast({
                tokens: chunk,
                notification: { title: payload.title, body: payload.body },
                data: { type: payload.type },
                android: { priority: "high" },
                apns: { payload: { aps: { sound: "default" } } },
            });
            // Prune dead tokens.
            const dead = [];
            res.responses.forEach((r, idx) => {
                if (!r.success &&
                    (r.error?.code === "messaging/registration-token-not-registered" ||
                        r.error?.code === "messaging/invalid-registration-token")) {
                    dead.push(chunk[idx]);
                }
            });
            if (dead.length > 0) {
                for (const doc of userDocs) {
                    if (!doc.exists)
                        continue;
                    const updates = {};
                    for (const t of dead) {
                        if ((doc.data().fcmTokens ?? {})[t] !== undefined) {
                            updates[`fcmTokens.${t}`] = admin.firestore.FieldValue.delete();
                        }
                    }
                    if (Object.keys(updates).length > 0)
                        await doc.ref.update(updates);
                }
            }
        }
        catch (e) {
            console.error("FCM multicast failed", e);
        }
    }
}
async function studentsOfBus(busId) {
    const snap = await db
        .collection("users")
        .where("role", "==", "student")
        .where("busId", "==", busId)
        .get();
    return snap.docs.map((d) => d.id);
}
// ─────────────────────────────────────────────────────────────────────
// 1. provisionUser — admin creates student/driver/admin accounts
// ─────────────────────────────────────────────────────────────────────
exports.provisionUser = (0, https_1.onCall)(async (req) => {
    const adminUid = requireAdmin(req);
    const email = requireString(req.data.email, "email");
    const fullName = requireString(req.data.fullName, "fullName");
    const role = requireString(req.data.role, "role");
    const password = requireString(req.data.temporaryPassword, "password", 128);
    const busId = optionalString(req.data.busId, "busId");
    const stopId = optionalString(req.data.stopId, "stopId");
    const classSection = optionalString(req.data.classSection, "classSection", 20);
    const phone = optionalString(req.data.phone, "phone", 20);
    if (!["student", "driver", "admin"].includes(role)) {
        throw new https_1.HttpsError("invalid-argument", "Invalid role.");
    }
    if (password.length < 10) {
        throw new https_1.HttpsError("invalid-argument", "Password must be ≥10 characters.");
    }
    if (busId) {
        const bus = await db.collection("buses").doc(busId).get();
        if (!bus.exists)
            throw new https_1.HttpsError("invalid-argument", "Bus not found.");
    }
    const user = await admin.auth().createUser({
        email,
        password,
        displayName: fullName,
    });
    const claims = { role, active: true };
    if (busId)
        claims.busId = busId;
    await admin.auth().setCustomUserClaims(user.uid, claims);
    await db.collection("users").doc(user.uid).set({
        role,
        fullName,
        email,
        busId: busId ?? null,
        stopId: role === "student" ? stopId ?? null : null,
        classSection: role === "student" ? classSection ?? null : null,
        phone: role !== "student" ? phone ?? null : null,
        isActive: true,
        fcmTokens: {},
        settings: {},
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    await audit(adminUid, "admin", "USER_PROVISIONED", { type: "user", id: user.uid }, { role, busId });
    return { uid: user.uid };
});
// ─────────────────────────────────────────────────────────────────────
// 2. assignUserToBus — student re-assignment (claims + doc + revocation)
// ─────────────────────────────────────────────────────────────────────
exports.assignUserToBus = (0, https_1.onCall)(async (req) => {
    const adminUid = requireAdmin(req);
    const uid = requireString(req.data.uid, "uid");
    const busId = optionalString(req.data.busId, "busId");
    const stopId = optionalString(req.data.stopId, "stopId");
    const userDoc = await db.collection("users").doc(uid).get();
    if (!userDoc.exists)
        throw new https_1.HttpsError("not-found", "User not found.");
    const role = userDoc.data().role;
    if (role !== "student") {
        throw new https_1.HttpsError("invalid-argument", "Use assignDriverToBus for drivers.");
    }
    if (busId) {
        const bus = await db.collection("buses").doc(busId).get();
        if (!bus.exists)
            throw new https_1.HttpsError("invalid-argument", "Bus not found.");
    }
    if (stopId) {
        const stop = await db.collection("stops").doc(stopId).get();
        if (!stop.exists || stop.data().busId !== busId) {
            throw new https_1.HttpsError("invalid-argument", "Stop does not belong to that bus.");
        }
    }
    const existing = (await admin.auth().getUser(uid)).customClaims ?? {};
    await admin.auth().setCustomUserClaims(uid, {
        ...existing,
        role: "student",
        busId: busId ?? null,
    });
    await db.collection("users").doc(uid).update({
        busId: busId ?? null,
        stopId: stopId ?? null,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    // Old ID tokens (with old busId claim) die now.
    await admin.auth().revokeRefreshTokens(uid);
    await audit(adminUid, "admin", "STUDENT_BUS_REASSIGNED", { type: "user", id: uid }, { busId, stopId });
    return { ok: true };
});
// ─────────────────────────────────────────────────────────────────────
// 3. assignDriverToBus — one driver per bus, enforced transactionally
// ─────────────────────────────────────────────────────────────────────
exports.assignDriverToBus = (0, https_1.onCall)(async (req) => {
    const adminUid = requireAdmin(req);
    const uid = requireString(req.data.uid, "uid");
    const busId = optionalString(req.data.busId, "busId");
    const userDoc = await db.collection("users").doc(uid).get();
    if (!userDoc.exists || userDoc.data().role !== "driver") {
        throw new https_1.HttpsError("invalid-argument", "Driver account not found.");
    }
    await db.runTransaction(async (tx) => {
        if (busId) {
            const busRef = db.collection("buses").doc(busId);
            const bus = await tx.get(busRef);
            if (!bus.exists)
                throw new https_1.HttpsError("invalid-argument", "Bus not found.");
            const currentDriver = bus.data().driverId;
            if (currentDriver && currentDriver !== uid) {
                // Unassign previous driver's doc; claims fixed below via revocation.
                tx.update(db.collection("users").doc(currentDriver), { busId: null });
            }
            tx.update(busRef, { driverId: uid });
        }
        // Clear driver from any bus that previously pointed at them.
        const previous = await db
            .collection("buses").where("driverId", "==", uid).get();
        previous.docs.forEach((d) => {
            if (d.id !== busId)
                tx.update(d.ref, { driverId: null });
        });
        tx.update(db.collection("users").doc(uid), {
            busId: busId ?? null,
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
    });
    const existing = (await admin.auth().getUser(uid)).customClaims ?? {};
    await admin.auth().setCustomUserClaims(uid, {
        ...existing,
        role: "driver",
        busId: busId ?? null,
    });
    await admin.auth().revokeRefreshTokens(uid);
    await audit(adminUid, "admin", "DRIVER_BUS_REASSIGNED", { type: "user", id: uid }, { busId });
    return { ok: true };
});
// ─────────────────────────────────────────────────────────────────────
// 4. setAccountActive — enable/disable with immediate effect
// ─────────────────────────────────────────────────────────────────────
exports.setAccountActive = (0, https_1.onCall)(async (req) => {
    const adminUid = requireAdmin(req);
    const uid = requireString(req.data.uid, "uid");
    const active = req.data.active === true;
    if (uid === adminUid && !active) {
        throw new https_1.HttpsError("failed-precondition", "You cannot disable your own account.");
    }
    const existing = (await admin.auth().getUser(uid)).customClaims ?? {};
    await admin.auth().updateUser(uid, { disabled: !active });
    await admin.auth().setCustomUserClaims(uid, { ...existing, active });
    await admin.auth().revokeRefreshTokens(uid);
    await db.collection("users").doc(uid).update({
        isActive: active,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    await audit(adminUid, "admin", active ? "ACCOUNT_ENABLED" : "ACCOUNT_DISABLED", { type: "user", id: uid });
    return { ok: true };
});
// ─────────────────────────────────────────────────────────────────────
// 5. sendAnnouncement — audience resolved SERVER-side
// ─────────────────────────────────────────────────────────────────────
exports.sendAnnouncement = (0, https_1.onCall)(async (req) => {
    const adminUid = requireAdmin(req);
    const title = requireString(req.data.title, "title", 80);
    const body = requireString(req.data.body, "body", 400);
    const scope = requireString(req.data.scope, "scope", 10);
    let uids = [];
    if (scope === "all") {
        const snap = await db.collection("users")
            .where("isActive", "==", true).get();
        uids = snap.docs.map((d) => d.id);
    }
    else if (scope === "bus") {
        const busId = requireString(req.data.busId, "busId");
        uids = await studentsOfBus(busId);
        const bus = await db.collection("buses").doc(busId).get();
        const driverId = bus.data()?.driverId;
        if (driverId)
            uids.push(driverId);
    }
    else if (scope === "class") {
        const classSection = requireString(req.data.classSection, "classSection");
        const snap = await db.collection("users")
            .where("isActive", "==", true)
            .where("role", "==", "student")
            .where("classSection", "==", classSection).get();
        uids = snap.docs.map((d) => d.id);
    }
    else if (scope === "user") {
        uids = [requireString(req.data.uid, "uid")];
    }
    else {
        throw new https_1.HttpsError("invalid-argument", "Invalid scope.");
    }
    await db.collection("notifications").add({
        type: "announcement", title, body,
        audience: {
            scope,
            busId: req.data.busId ?? null,
            classSection: req.data.classSection ?? null,
            uid: req.data.uid ?? null,
        },
        createdBy: adminUid,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    await notifyUsers(uids, { type: "announcement", title, body });
    await audit(adminUid, "admin", "ANNOUNCEMENT_SENT", { type: "notification", id: scope }, { title });
    return { ok: true };
});
// ─────────────────────────────────────────────────────────────────────
// 6. onTripWrite — trip started/ended notifications + audit
// ─────────────────────────────────────────────────────────────────────
exports.onTripWrite = (0, firestore_1.onDocumentWritten)("trips/{tripId}", async (event) => {
    const before = event.data?.before?.data();
    const after = event.data?.after?.data();
    if (!after)
        return;
    const busId = after.busId;
    const direction = after.direction === "drop" ? "drop-off" : "pickup";
    // Trip started.
    if (!before && after.status === "active") {
        const uids = await studentsOfBus(busId);
        await notifyUsers(uids, {
            type: "tripStarted",
            title: "Bus trip started 🚌",
            body: `Your bus has started its ${direction} trip. Track it live now!`,
        });
        await audit(after.driverId, "driver", "TRIP_STARTED", { type: "trip", id: event.params.tripId }, { busId });
        return;
    }
    // Trip ended.
    if (before?.status === "active" && after.status !== "active") {
        // Defensive cleanup: remove live node even if the client failed to.
        await rtdb.ref(`liveLocations/${busId}`).remove().catch(() => undefined);
        await audit(after.driverId ?? "system", after.status === "autoClosed" ? "system" : "driver", after.status === "autoClosed" ? "TRIP_AUTO_CLOSED" : "TRIP_ENDED", { type: "trip", id: event.params.tripId }, { busId });
    }
});
// ─────────────────────────────────────────────────────────────────────
// 7. onLocationWrite — geofence alerts (approaching / reached / school)
// ─────────────────────────────────────────────────────────────────────
const APPROACH_METERS = 800;
const REACHED_METERS = 120;
function haversine(aLat, aLng, bLat, bLng) {
    const R = 6371000;
    const dLat = ((bLat - aLat) * Math.PI) / 180;
    const dLng = ((bLng - aLng) * Math.PI) / 180;
    const s = Math.sin(dLat / 2) ** 2 +
        Math.cos((aLat * Math.PI) / 180) *
            Math.cos((bLat * Math.PI) / 180) *
            Math.sin(dLng / 2) ** 2;
    return 2 * R * Math.atan2(Math.sqrt(s), Math.sqrt(1 - s));
}
exports.onLocationWrite = (0, database_1.onValueWritten)({ ref: "/liveLocations/{busId}" }, async (event) => {
    const after = event.data.after.val();
    if (!after)
        return;
    const busId = event.params.busId;
    const { lat, lng, tripId } = after;
    if (typeof lat !== "number" || typeof lng !== "number" || !tripId)
        return;
    const tripRef = db.collection("trips").doc(tripId);
    const trip = await tripRef.get();
    if (!trip.exists || trip.data().status !== "active")
        return;
    const alreadyNotified = trip.data().geofenceState ?? {};
    const stopsSnap = await db
        .collection("stops")
        .where("busId", "==", busId)
        .where("isActive", "==", true)
        .get();
    const updates = {};
    for (const stopDoc of stopsSnap.docs) {
        const stop = stopDoc.data();
        const dist = haversine(lat, lng, stop.location.lat, stop.location.lng);
        const state = alreadyNotified[stopDoc.id];
        if (dist <= REACHED_METERS && state !== "reached") {
            updates[stopDoc.id] = "reached";
            const students = await db
                .collection("users")
                .where("role", "==", "student")
                .where("stopId", "==", stopDoc.id)
                .get();
            await notifyUsers(students.docs.map((d) => d.id), {
                type: "busReachedStop",
                title: "Bus at your stop 📍",
                body: `The bus has reached ${stop.name}.`,
            });
        }
        else if (dist <= APPROACH_METERS && !state) {
            updates[stopDoc.id] = "approaching";
            const students = await db
                .collection("users")
                .where("role", "==", "student")
                .where("stopId", "==", stopDoc.id)
                .get();
            await notifyUsers(students.docs.map((d) => d.id), {
                type: "busApproaching",
                title: "Bus approaching 🚌",
                body: `Your bus is close to ${stop.name}. Please be ready!`,
            });
        }
    }
    // School arrival (pickup trips).
    const routeSnap = await db
        .collection("routes")
        .where("busId", "==", busId)
        .where("isActive", "==", true)
        .limit(1)
        .get();
    if (!routeSnap.empty && !alreadyNotified["__school"]) {
        const school = routeSnap.docs[0].data().schoolLocation;
        if (school &&
            haversine(lat, lng, school.lat, school.lng) <= REACHED_METERS &&
            trip.data().direction === "pickup") {
            updates["__school"] = "reached";
            const uids = await studentsOfBus(busId);
            await notifyUsers(uids, {
                type: "busReachedSchool",
                title: "Bus reached school 🏫",
                body: "The bus has arrived at SRBS International School.",
            });
        }
    }
    if (Object.keys(updates).length > 0) {
        const merged = { ...alreadyNotified, ...updates };
        await tripRef.update({ geofenceState: merged });
    }
});
// ─────────────────────────────────────────────────────────────────────
// 8. sweepStaleTrips — driver phone died / app killed mid-trip
// ─────────────────────────────────────────────────────────────────────
exports.sweepStaleTrips = (0, scheduler_1.onSchedule)("every 5 minutes", async () => {
    const STALE_MS = 15 * 60 * 1000;
    const active = await db
        .collection("trips").where("status", "==", "active").get();
    for (const tripDoc of active.docs) {
        const busId = tripDoc.data().busId;
        const snap = await rtdb.ref(`liveLocations/${busId}`).get();
        const last = snap.exists() ? snap.val().updatedAt : 0;
        const startedAt = tripDoc.data().startedAt
            ?.toMillis() ?? 0;
        const reference = Math.max(last, startedAt);
        if (Date.now() - reference > STALE_MS) {
            await tripDoc.ref.update({
                status: "autoClosed",
                endedAt: admin.firestore.FieldValue.serverTimestamp(),
            });
            await rtdb.ref(`liveLocations/${busId}`).remove().catch(() => undefined);
            const uids = await studentsOfBus(busId);
            await notifyUsers(uids, {
                type: "trackingUnavailable",
                title: "Tracking unavailable",
                body: "We lost contact with the bus and tracking has been paused. " +
                    "Please contact the school if you need help.",
            });
        }
    }
});
// ─────────────────────────────────────────────────────────────────────
// 9. srbsAiChat — authenticated school AI gateway
// ─────────────────────────────────────────────────────────────────────
// The provider key is available only to this server function. The Flutter
// client sends a Firebase ID token and never receives the provider secret.
function bearerToken(header) {
    if (!header || !header.startsWith("Bearer ")) {
        throw new https_1.HttpsError("unauthenticated", "Sign in required.");
    }
    return header.substring("Bearer ".length).trim();
}
function requestString(value, field, maxLen) {
    if (typeof value !== "string" || value.trim().length === 0 || value.length > maxLen) {
        throw new https_1.HttpsError("invalid-argument", `Invalid ${field}.`);
    }
    return value.trim();
}
function safeRequestId(uid, messageId) {
    return `${uid}_${messageId}`.replace(/[^A-Za-z0-9_-]/g, "_").slice(0, 140);
}
function todayKey() {
    return new Date().toISOString().slice(0, 10);
}
function responseText(value) {
    if (typeof value === "object" && value !== null) {
        const record = value;
        if (typeof record.output_text === "string")
            return record.output_text.trim();
        if (typeof record.text === "string")
            return record.text.trim();
        const output = record.output;
        if (Array.isArray(output)) {
            const parts = output
                .map((item) => responseText(item))
                .filter((item) => item.length > 0);
            if (parts.length > 0)
                return parts.join("\n").trim();
        }
        const content = record.content;
        if (Array.isArray(content)) {
            const parts = content
                .map((item) => responseText(item))
                .filter((item) => item.length > 0);
            if (parts.length > 0)
                return parts.join("\n").trim();
        }
    }
    return "";
}
exports.srbsAiChat = (0, https_1.onRequest)({ region: "us-central1", timeoutSeconds: 60, memory: "512MiB", secrets: [geminiApiKey] }, async (req, res) => {
    res.set("Access-Control-Allow-Origin", "*");
    res.set("Access-Control-Allow-Headers", "Content-Type, Authorization, X-SRBS-Client-Version");
    if (req.method === "OPTIONS") {
        res.status(204).send("");
        return;
    }
    if (req.method !== "POST") {
        res.status(405).json({ code: "METHOD_NOT_ALLOWED", message: "POST required." });
        return;
    }
    try {
        const decoded = await admin.auth().verifyIdToken(bearerToken(req.header("Authorization")));
        const uid = decoded.uid;
        const userSnap = await db.collection("users").doc(uid).get();
        const user = userSnap.data();
        if (!userSnap.exists || !user || user.isActive !== true || user.role !== "student") {
            res.status(403).json({ code: "STUDENT_ACCESS_REQUIRED", message: "Student access required." });
            return;
        }
        const body = (req.body ?? {});
        const conversationId = requestString(body.conversationId, "conversationId", 120);
        const messageId = requestString(body.messageId, "messageId", 160);
        const question = typeof body.question === "string" ? body.question.trim() : "";
        const language = body.language === "hi" ? "hi" : "en";
        if (question.length > AI_MAX_QUESTION) {
            res.status(400).json({ code: "QUESTION_TOO_LONG", message: "Question is too long." });
            return;
        }
        const attachment = body.image;
        if (!question && !attachment) {
            res.status(400).json({ code: "EMPTY_MESSAGE", message: "Write a question or attach an image." });
            return;
        }
        if (attachment) {
            const contentType = attachment.contentType;
            const storagePath = attachment.storagePath;
            if (typeof contentType !== "string" ||
                !["image/jpeg", "image/png", "image/webp"].includes(contentType) ||
                typeof storagePath !== "string" ||
                !storagePath.startsWith(`aiAttachments/${uid}/${conversationId}/`)) {
                res.status(400).json({ code: "INVALID_IMAGE", message: "Invalid image attachment." });
                return;
            }
        }
        const threadRef = db.collection("aiConversations").doc(uid).collection("threads").doc(conversationId);
        const threadSnap = await threadRef.get();
        if (!threadSnap.exists || threadSnap.data()?.ownerUid !== uid) {
            res.status(403).json({ code: "THREAD_ACCESS_DENIED", message: "Conversation access denied." });
            return;
        }
        const requestRef = db.collection("aiRequests").doc(safeRequestId(uid, messageId));
        const usageRef = db.collection("aiUsage").doc(uid).collection("days").doc(todayKey());
        let remainingToday = 0;
        await db.runTransaction(async (tx) => {
            const [requestSnap, usageSnap] = await Promise.all([tx.get(requestRef), tx.get(usageRef)]);
            if (requestSnap.exists)
                throw new https_1.HttpsError("already-exists", "Message already processed.");
            const count = usageSnap.data()?.count ?? 0;
            if (count >= AI_DAILY_LIMIT)
                throw new https_1.HttpsError("resource-exhausted", "Today’s AI limit has been reached.");
            remainingToday = AI_DAILY_LIMIT - count - 1;
            tx.set(requestRef, { uid, messageId, conversationId, createdAt: admin.firestore.FieldValue.serverTimestamp() });
            tx.set(usageRef, { uid, date: todayKey(), count: count + 1, updatedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
        });
        const recent = await threadRef.collection("messages").orderBy("createdAt", "desc").limit(12).get();
        const history = recent.docs.reverse().map((doc) => {
            const data = doc.data();
            return `${data.sender === "assistant" ? "SRBS AI" : "Student"}: ${String(data.text ?? "")}`;
        }).join("\n");
        const firstName = typeof user.fullName === "string" ? user.fullName.trim().split(/\s+/)[0] : "Student";
        const classSection = typeof user.classSection === "string" ? user.classSection : "";
        const imageNote = attachment ? "\nThe student attached an image. Explain that image-based analysis is requested and use the attachment context if supported by the model." : "";
        const input = [
            "You are SRBS AI, a friendly school study assistant for SRBS International School.",
            `Reply in ${language === "hi" ? "Hindi" : "English"}. Keep the answer student-friendly, accurate and concise. Never claim to change school records or operate buses.`,
            `Student first name: ${firstName}. Class: ${classSection || "not provided"}.`,
            history ? `Recent conversation:\n${history}` : "",
            `Student question: ${question || "Please analyze the attached homework image."}${imageNote}`,
        ].filter((part) => part.length > 0).join("\n\n");
        const providerResponse = await fetch("https://generativelanguage.googleapis.com/v1beta/interactions", {
            method: "POST",
            headers: { "Content-Type": "application/json", "x-goog-api-key": geminiApiKey.value() },
            body: JSON.stringify({ model: GEMINI_MODEL, input }),
        });
        const providerBody = await providerResponse.json();
        if (!providerResponse.ok) {
            console.error("Gemini provider error", providerResponse.status);
            res.status(502).json({ code: "PROVIDER_ERROR", message: "The school AI is temporarily unavailable." });
            return;
        }
        const answer = responseText(providerBody);
        if (!answer) {
            res.status(502).json({ code: "EMPTY_PROVIDER_ANSWER", message: "The school AI returned no answer." });
            return;
        }
        await threadRef.collection("messages").add({
            sender: "assistant",
            text: answer,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            expiresAt: admin.firestore.Timestamp.fromDate(new Date(Date.now() + 7 * 24 * 60 * 60 * 1000)),
        });
        await threadRef.set({ updatedAt: admin.firestore.FieldValue.serverTimestamp(), messageCount: admin.firestore.FieldValue.increment(1) }, { merge: true });
        res.status(200).json({ answer, remainingToday, usage: { model: GEMINI_MODEL } });
    }
    catch (error) {
        if (error instanceof https_1.HttpsError) {
            const status = error.code === "unauthenticated" ? 401 : error.code === "permission-denied" ? 403 : error.code === "resource-exhausted" ? 429 : error.code === "already-exists" ? 409 : 400;
            res.status(status).json({ code: error.code, message: error.message, remainingToday: status === 429 ? 0 : undefined });
            return;
        }
        console.error("SRBS AI request failed", error instanceof Error ? error.message : "unknown error");
        res.status(500).json({ code: "INTERNAL_ERROR", message: "The school AI is temporarily unavailable." });
    }
});
//# sourceMappingURL=index.js.map