const test = require('node:test');
const assert = require('node:assert/strict');
const express = require('express');
const load = require('./helpers/loadModule.cjs');

test('Firebase exports the shared HTTP app without opening a listener', () => {
  const app = () => {};
  const exported = load('index.js', {
    'firebase-functions': { region: (region) => {
      assert.equal(region, 'us-central1');
      return { https: { onRequest: (handler) => {
        assert.equal(handler, app);
        return handler;
      } } };
    } },
    './backend/index': app,
  });
  assert.equal(exported.api, app);
  assert.equal(exported.appApi, app);
});

test('standalone server attaches live socket handlers to its HTTP server', () => {
  const app = () => {};
  const server = { listen: (port) => assert.equal(port, 5001) };
  const io = {};
  let attached = false;
  const exported = load('backend/server.js', {
    dotenv: { config() {} },
    './util/localServerGuard': () => {},
    './index': app,
    http: { createServer: (handler) => {
      assert.equal(handler, app);
      return server;
    } },
    'socket.io': (httpServer) => {
      assert.equal(httpServer, server);
      return io;
    },
    './socket': (socketServer) => {
      assert.equal(socketServer, io);
      attached = true;
    },
  });
  assert.equal(exported, app);
  assert.equal(attached, true);
});

test('shared app reports malformed JSON as 400 and liveness skips settings', async (t) => {
  let settingsCalls = 0;
  const app = load('backend/index.js', {
    dotenv: { config() {} },
    './util/validateEnv': () => {},
    './util/connection': {},
    './setting': {},
    './util/loadSettings': {
      loadSettings: () => Promise.reject(new Error('No external services in test')),
      settingsMiddleware: (_req, _res, next) => { settingsCalls++; next(); },
    },
    './routes/index': express.Router(),
    './controllers/client/mediaDelivery.controller': { redirect: (_req, res) => res.sendStatus(404) },
    morgan: () => (_req, _res, next) => next(),
  });
  const server = app.listen(0, '127.0.0.1');
  await new Promise((resolve) => server.once('listening', resolve));
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;
  const ping = await fetch(`${base}/api/ping`);
  assert.equal(ping.status, 200);
  assert.equal((await ping.json()).dependenciesChecked, false);
  assert.equal(settingsCalls, 0);
  const malformed = await fetch(`${base}/client/example`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{invalid',
  });
  assert.equal(malformed.status, 400);
  assert.equal((await malformed.json()).status, false);
  assert.equal(settingsCalls, 0);
});
