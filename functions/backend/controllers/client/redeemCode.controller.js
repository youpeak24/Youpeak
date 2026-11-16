/**
 * Client Controller for Redeem Codes (Gift Cards).
 * Mounted behind requireAppUser() — the user id always comes from req.appUserId (the verified Firebase
 * session), never from the request body.
 */
"use strict";

const redeemCodeService = require("../../util/redeemCode.service");

const ERROR_STATUS = {
  AUTH_REQUIRED: 401,
  INVALID_CODE: 400,
  CODE_NOT_FOUND: 404,
  CODE_ALREADY_REDEEMED: 409,
  CODE_DISABLED: 410,
  USER_NOT_FOUND: 404,
  USER_BLOCKED: 403,
};

// POST /client/redeemCode/redeem  { code }
exports.redeem = async (req, res) => {
  try {
    const userId = req.appUserId;
    const code = (req.body || {}).code;
    const result = await redeemCodeService.redeemCode({ userId, code });

    return res.status(200).json({
      status: true,
      message: result.replayed
        ? "This code was already redeemed."
        : `🎉 ${result.amountCoins} coins added to your wallet!`,
      coinsEarned: result.replayed ? 0 : result.amountCoins,
      totalCoins: result.balanceAfter,
    });
  } catch (error) {
    const status = ERROR_STATUS[error && error.code] || 500;
    if (status === 500) console.error("client redeemCode.redeem error:", error && error.message);
    return res.status(status).json({
      status: false,
      code: (error && error.code) || "INTERNAL_ERROR",
      message: status === 500 ? "Something went wrong. Please try again." : error.message,
    });
  }
};
