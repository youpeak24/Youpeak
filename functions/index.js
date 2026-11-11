// All deployment targets share routing, settings and webhook body handling.
const functions = require("firebase-functions");
const app = require("./backend/index");

exports.api = functions.region("us-central1").https.onRequest(app);
exports.appApi = functions.region("us-central1").https.onRequest(app);
