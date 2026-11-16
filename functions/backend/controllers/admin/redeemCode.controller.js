/**
 * Admin Controller for Redeem Codes (Gift Cards).
 *
 * Mounted behind AdminMiddleware + CheckScope. admin.middleware.js only allowlists specific paths for the
 * franchise/partner roles (AGENCY_ADMIN / DIGITAL_PARTNER_ADMIN); anything not in those allowlists —
 * including every /admin/redeemCode/* path here — is SUPER_ADMIN only.
 */
"use strict";

const redeemCodeService = require("../../util/redeemCode.service");

const ERROR_STATUS = {
  INVALID_PARAMETERS: 400,
  CODE_NOT_FOUND: 404,
  CODE_ALREADY_REDEEMED: 409,
  CODE_GENERATION_FAILED: 500,
};

function fail(res, error, fallbackMessage) {
  const status = (error && ERROR_STATUS[error.code]) || 500;
  if (status === 500) console.error("admin redeemCode error:", error && error.message);
  return res.status(status).json({
    status: false,
    code: (error && error.code) || "INTERNAL_ERROR",
    message: status === 500 ? fallbackMessage : error.message,
  });
}

// POST /admin/redeemCode/generate  { amountCoins, quantity, label }
exports.generate = async (req, res) => {
  try {
    const { amountCoins, quantity, label } = req.body || {};
    const admin = req.admin || {};
    const { batch, codes } = await redeemCodeService.generateBatch({
      amountCoins,
      quantity,
      label,
      createdByAdminId: admin._id || admin.id || null,
      createdByAdminName: admin.fullName || admin.userName || admin.email || "",
    });
    return res.status(200).json({
      status: true,
      message: `Generated ${codes.length} redeem code${codes.length === 1 ? "" : "s"} worth ${batch.amountCoins} coins each.`,
      batch,
      codes,
    });
  } catch (error) {
    return fail(res, error, "Failed to generate redeem codes.");
  }
};

// GET /admin/redeemCode/batches?limit=
exports.listBatches = async (req, res) => {
  try {
    const batches = await redeemCodeService.listBatches({ limit: req.query.limit });
    return res.status(200).json({ status: true, message: "Batches fetched successfully.", batches });
  } catch (error) {
    return fail(res, error, "Failed to fetch redeem code batches.");
  }
};

// GET /admin/redeemCode/codes?batchId=&status=&limit=
exports.listCodes = async (req, res) => {
  try {
    const codes = await redeemCodeService.listCodes({
      batchId: req.query.batchId,
      status: req.query.status,
      limit: req.query.limit,
    });
    return res.status(200).json({ status: true, message: "Codes fetched successfully.", codes });
  } catch (error) {
    return fail(res, error, "Failed to fetch redeem codes.");
  }
};

// POST /admin/redeemCode/disable  { code }
exports.disableCode = async (req, res) => {
  try {
    const result = await redeemCodeService.disableCode({ code: (req.body || {}).code });
    return res.status(200).json({
      status: true,
      message: result.alreadyDisabled ? "Code was already disabled." : "Code disabled.",
      ...result,
    });
  } catch (error) {
    return fail(res, error, "Failed to disable the code.");
  }
};
