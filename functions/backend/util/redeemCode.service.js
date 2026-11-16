/**
 * Redeem Codes (Gift Cards) — admin-issued codes worth a fixed number of coins,
 * printed/distributed outside the app and redeemed once inside it.
 *
 * Model
 * ─────
 *   - `redeemCodeBatches/{batchId}`: one row per "generate N codes worth X coins" admin action.
 *   - `redeemCodes/{code}`: one row per code. The document id IS the compact code (e.g. "YP4K9QXM2WAB"),
 *     so redemption is a direct doc lookup — no query/index needed on the hot path.
 *     `status`: "ACTIVE" | "REDEEMED" | "DISABLED".
 *
 * Redemption is a single Firestore transaction: flips the code to REDEEMED, credits the user's coin
 * balance (FieldValue.increment, so a concurrent credit elsewhere can never be lost), bumps the batch's
 * redeemed counter, and writes a `histories` row — all or nothing. A code can only ever be consumed once:
 * two concurrent attempts on the same code race the transaction itself (Firestore retries the loser, which
 * then sees status already REDEEMED), not a client-side check.
 */
"use strict";

const crypto = require("node:crypto");
const db = require("./connection");
const firebaseAdmin = require("./firebaseAdmin");
const { HISTORY_TYPE } = require("../types/constant");

const REDEEM_CODES = "redeemCodes";
const REDEEM_BATCHES = "redeemCodeBatches";

// Excludes 0/O, 1/I/L — never ambiguous when printed on a physical card.
const CODE_ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";
const CODE_RANDOM_LENGTH = 12;
const CODE_PREFIX = "YP";

const MIN_AMOUNT_COINS = 1;
const MAX_AMOUNT_COINS = 1000000;
const MIN_QUANTITY = 1;
const MAX_QUANTITY = 500;
const GENERATE_CHUNK_SIZE = 20;
const MAX_CODE_CREATE_ATTEMPTS = 5;

function coded(message, code, statusCode) {
  const err = new Error(message);
  err.code = code;
  if (statusCode) err.statusCode = statusCode;
  return err;
}

function invalid(message) {
  return coded(message, "INVALID_PARAMETERS", 400);
}

/** Integer in [min, max] from a number or a plain integer string; never clamped — bad input is rejected. */
function parseBoundedInt(raw, { name, min, max }) {
  const n = typeof raw === "number" ? raw : typeof raw === "string" && /^\d{1,9}$/.test(raw.trim()) ? Number(raw.trim()) : NaN;
  if (!Number.isInteger(n) || n < min || n > max) {
    throw invalid(`${name} must be a whole number between ${min} and ${max}.`);
  }
  return n;
}

function randomCompactCode() {
  const bytes = crypto.randomBytes(CODE_RANDOM_LENGTH);
  let out = CODE_PREFIX;
  for (let i = 0; i < CODE_RANDOM_LENGTH; i++) {
    out += CODE_ALPHABET[bytes[i] % CODE_ALPHABET.length];
  }
  return out;
}

/** "YP4K9QXM2WAB" -> "YP-4K9Q-XM2W-AB" (cosmetic grouping for printing/display only). */
function toDisplayCode(compact) {
  const rand = compact.slice(CODE_PREFIX.length);
  const groups = [];
  for (let i = 0; i < rand.length; i += 4) groups.push(rand.slice(i, i + 4));
  return `${CODE_PREFIX}-${groups.join("-")}`;
}

/** Accepts any casing/spacing/dashes a person might type or paste; returns the canonical doc id or null. */
function normalizeCode(raw) {
  const stripped = String(raw || "").trim().toUpperCase().replace(/[^A-Z0-9]/g, "");
  if (!/^[A-Z0-9]{6,32}$/.test(stripped)) return null;
  return stripped;
}

async function createUniqueCode(fields) {
  for (let attempt = 0; attempt < MAX_CODE_CREATE_ATTEMPTS; attempt++) {
    const code = randomCompactCode();
    const { created, doc } = await db.createOnce(REDEEM_CODES, code, {
      ...fields,
      code,
      displayCode: toDisplayCode(code),
    });
    if (created) return doc;
  }
  throw coded("Could not generate a unique code after several attempts. Please try again.", "CODE_GENERATION_FAILED", 500);
}

/**
 * Generates `quantity` codes, each worth `amountCoins`, under one new batch.
 * Runs in small concurrent chunks to stay well inside the function's time budget; each code is created
 * independently (createOnce), so a mid-run failure leaves whatever was already created intact and the
 * batch's own `totalCount` records exactly how many codes exist, never more than it could confirm.
 */
async function generateBatch({ amountCoins, quantity, label, createdByAdminId, createdByAdminName }) {
  const amount = parseBoundedInt(amountCoins, { name: "amountCoins", min: MIN_AMOUNT_COINS, max: MAX_AMOUNT_COINS });
  const qty = parseBoundedInt(quantity, { name: "quantity", min: MIN_QUANTITY, max: MAX_QUANTITY });
  const batchLabel = label === undefined || label === null ? "" : String(label).trim().slice(0, 120);

  const batchId = `rc_batch_${crypto.randomUUID()}`;
  const nowIso = new Date().toISOString();

  const codes = [];
  for (let start = 0; start < qty; start += GENERATE_CHUNK_SIZE) {
    const chunkSize = Math.min(GENERATE_CHUNK_SIZE, qty - start);
    const chunk = await Promise.all(
      Array.from({ length: chunkSize }, () =>
        createUniqueCode({
          amountCoins: amount,
          batchId,
          batchLabel,
          status: "ACTIVE",
          createdBy: createdByAdminId || null,
          redeemedByUserId: null,
          redeemedByUserName: null,
          redeemedAt: null,
        })
      )
    );
    codes.push(...chunk);
  }

  const batch = await db.create(
    REDEEM_BATCHES,
    {
      label: batchLabel,
      amountCoins: amount,
      requestedQuantity: qty,
      totalCount: codes.length,
      redeemedCount: 0,
      disabledCount: 0,
      totalValueCoins: amount * codes.length,
      createdBy: createdByAdminId || null,
      createdByName: createdByAdminName || "",
      createdAt: nowIso,
    },
    batchId
  );

  return { batch, codes };
}

async function listBatches({ limit = 50 } = {}) {
  const lim = parseBoundedInt(limit, { name: "limit", min: 1, max: 200 });
  const rows = await db.find(REDEEM_BATCHES, {}, { sort: { createdAt: -1 }, limit: lim });
  return rows;
}

async function listCodes({ batchId, status, limit = 1000 } = {}) {
  if (!batchId || typeof batchId !== "string") {
    throw invalid("batchId is required.");
  }
  if (status !== undefined && status !== null && status !== "" && !["ACTIVE", "REDEEMED", "DISABLED"].includes(status)) {
    throw invalid("status must be ACTIVE, REDEEMED or DISABLED.");
  }
  const lim = parseBoundedInt(limit, { name: "limit", min: 1, max: 2000 });
  const query = { batchId };
  if (status) query.status = status;
  const rows = await db.find(REDEEM_CODES, query, { sort: { createdAt: 1 }, limit: lim });
  return rows;
}

/** Voids an unredeemed code (e.g. a misprint, or a card reported lost before it was given out). */
async function disableCode({ code }) {
  const normalized = normalizeCode(code);
  if (!normalized) throw invalid("Enter a valid code.");

  const firestore = db.getDb();
  const codeRef = firestore.collection(REDEEM_CODES).doc(normalized);
  const batchCountersRef = (batchId) => firestore.collection(REDEEM_BATCHES).doc(String(batchId));

  return db.withTimeout(
    firestore.runTransaction(async (tx) => {
      const snap = await tx.get(codeRef);
      if (!snap.exists) throw coded("This code does not exist.", "CODE_NOT_FOUND", 404);
      const data = snap.data();
      if (data.status === "REDEEMED") throw coded("This code has already been redeemed and can't be disabled.", "CODE_ALREADY_REDEEMED", 409);
      if (data.status === "DISABLED") return { alreadyDisabled: true, code: normalized };

      const nowIso = new Date().toISOString();
      tx.update(codeRef, { status: "DISABLED", disabledAt: nowIso, updatedAt: nowIso });
      if (data.batchId) {
        tx.set(batchCountersRef(data.batchId), { disabledCount: firebaseAdmin.firestore.FieldValue.increment(1), updatedAt: nowIso }, { merge: true });
      }
      return { alreadyDisabled: false, code: normalized };
    })
  );
}

/**
 * Redeems a code for the authenticated user: credits their coin balance by the code's face value exactly
 * once. All-or-nothing — the code flip, the coin credit, the batch counter and the history row commit
 * together in one transaction.
 */
async function redeemCode({ userId, code }) {
  const uid = String(userId || "").trim();
  if (!uid) throw coded("Please sign in to redeem a code.", "AUTH_REQUIRED", 401);
  const normalized = normalizeCode(code);
  if (!normalized) throw coded("Enter a valid redeem code.", "INVALID_CODE", 400);

  const firestore = db.getDb();
  const codeRef = firestore.collection(REDEEM_CODES).doc(normalized);
  const userRef = firestore.collection("users").doc(uid);
  const historyId = `hist_redeem_${normalized}`;
  const histRef = firestore.collection("histories").doc(historyId);

  return db.withTimeout(
    firestore.runTransaction(async (tx) => {
      const [codeSnap, userSnap, histSnap] = await Promise.all([tx.get(codeRef), tx.get(userRef), tx.get(histRef)]);

      if (!codeSnap.exists) throw coded("This code is not valid.", "CODE_NOT_FOUND", 404);
      if (!userSnap.exists) throw coded("User not found.", "USER_NOT_FOUND", 404);
      const userData = userSnap.data();
      if (userData.isBlock) throw coded("You are blocked by the admin.", "USER_BLOCKED", 403);

      const codeData = codeSnap.data();

      // A history row already exists for this code: it was redeemed before (by this same transaction
      // retrying after its writes actually committed, or — impossible under the checks below, but kept
      // as a last-resort guard — a prior run). Never credit twice; answer with what already happened.
      if (histSnap.exists) {
        const h = histSnap.data();
        return { replayed: true, amountCoins: Number(h.coin) || 0, balanceAfter: Number(userData.coin) || 0 };
      }

      if (codeData.status === "REDEEMED") throw coded("This code has already been redeemed.", "CODE_ALREADY_REDEEMED", 409);
      if (codeData.status === "DISABLED") throw coded("This code is no longer valid.", "CODE_DISABLED", 410);
      if (codeData.status !== "ACTIVE") throw coded("This code is not valid.", "CODE_NOT_FOUND", 404);

      const amountCoins = Number(codeData.amountCoins);
      if (!Number.isFinite(amountCoins) || amountCoins <= 0) throw coded("This code is not valid.", "CODE_NOT_FOUND", 404);

      const nowIso = new Date().toISOString();
      const balanceAfter = (Number(userData.coin) || 0) + amountCoins;

      tx.update(codeRef, {
        status: "REDEEMED",
        redeemedByUserId: uid,
        redeemedByUserName: userData.fullName || userData.userName || "",
        redeemedAt: nowIso,
        updatedAt: nowIso,
      });

      tx.set(
        userRef,
        {
          coin: firebaseAdmin.firestore.FieldValue.increment(amountCoins),
          totalRewardCoin: firebaseAdmin.firestore.FieldValue.increment(amountCoins),
          updatedAt: nowIso,
        },
        { merge: true }
      );

      if (codeData.batchId) {
        tx.set(
          firestore.collection(REDEEM_BATCHES).doc(String(codeData.batchId)),
          { redeemedCount: firebaseAdmin.firestore.FieldValue.increment(1), updatedAt: nowIso },
          { merge: true }
        );
      }

      tx.create(histRef, {
        _id: historyId,
        id: historyId,
        userId: uid,
        type: HISTORY_TYPE.GIFT_CARD_REDEEM,
        coin: amountCoins,
        isIncome: true,
        uniqueId: normalized,
        date: nowIso,
        createdAt: nowIso,
        updatedAt: nowIso,
      });

      return { replayed: false, amountCoins, balanceAfter, code: codeData.displayCode || normalized };
    })
  );
}

module.exports = {
  MIN_AMOUNT_COINS,
  MAX_AMOUNT_COINS,
  MIN_QUANTITY,
  MAX_QUANTITY,
  normalizeCode,
  generateBatch,
  listBatches,
  listCodes,
  disableCode,
  redeemCode,
};
