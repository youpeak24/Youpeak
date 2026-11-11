// Standalone entry point. Keep HTTP behavior identical to deployed functions.
const path = require("path");
require("dotenv").config({ path: path.join(__dirname, ".env") });
require("./util/localServerGuard")();

const app = require("./index");
const server = require("http").createServer(app);
global.io = require("socket.io")(server, {
  cors: { origin: true, credentials: true, methods: ["GET", "POST"] },
});
require("./socket")(global.io);

const PORT = process.env.PORT || 5001;
server.listen(PORT, () => {
  console.log(`YouPeak API listening on http://localhost:${PORT}`);
});

module.exports = app;
