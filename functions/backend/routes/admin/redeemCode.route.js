const express = require("express");
const route = express.Router();
const redeemCodeAdminController = require("../../controllers/admin/redeemCode.controller");

route.post("/generate", redeemCodeAdminController.generate);
route.get("/batches", redeemCodeAdminController.listBatches);
route.get("/codes", redeemCodeAdminController.listCodes);
route.post("/disable", redeemCodeAdminController.disableCode);

module.exports = route;
