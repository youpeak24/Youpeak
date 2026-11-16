const express = require("express");
const route = express.Router();
const requireAppUser = require("../../middleware/appUser.middleware");
const redeemCodeController = require("../../controllers/client/redeemCode.controller");

// This credits coins, so it goes behind requireAppUser() (Firebase-token identity), not the older
// shared-key + body-userId pattern — see middleware/appUser.middleware.js.
route.post("/redeem", requireAppUser(), redeemCodeController.redeem);

module.exports = route;
