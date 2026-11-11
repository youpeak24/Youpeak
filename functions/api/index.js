// Vercel Serverless Function entrypoint with diagnostic error logging
// Browsers hide the real status of a response without CORS headers and report
// "blocked by CORS policy" instead, so every response produced here (including
// a failed backend load) must carry them.
function applyCors(req, res) {
  const origin = req.headers && req.headers.origin;
  res.setHeader("Access-Control-Allow-Origin", origin || "*");
  if (origin) {
    res.setHeader("Access-Control-Allow-Credentials", "true");
    res.setHeader("Vary", "Origin");
  }
  res.setHeader("Access-Control-Allow-Methods", "GET,HEAD,PUT,PATCH,POST,DELETE,OPTIONS");
  res.setHeader(
    "Access-Control-Allow-Headers",
    (req.headers && req.headers["access-control-request-headers"]) || "Content-Type, Authorization, key, token"
  );
  res.setHeader("Access-Control-Max-Age", "86400");
}

module.exports = (req, res) => {
  applyCors(req, res);
  if (req.method === "OPTIONS") {
    return res.status(204).end();
  }
  // Domain liveness only: no Firebase initialisation or database requests.
  const pathname = String(req.url || "").split("?")[0];
  if ((req.method === "GET" || req.method === "HEAD") &&
      (pathname === "/api/ping" || pathname === "/ping" || pathname === "/health")) {
    res.setHeader("Cache-Control", "no-store");
    return res.status(200).json({ status: true, service: "youpeak-api", dependenciesChecked: false });
  }
  try {
    const app = require("../backend/index");
    return app(req, res);
  } catch (err) {
    console.error("Vercel Serverless Function Error:", err);
    res.setHeader("Content-Type", "application/json");
    return res.status(500).json({
      status: false,
      error: "Vercel Function Error",
      message: "The service is temporarily unavailable. Please try again.",
    });
  }
};
