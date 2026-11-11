# Wiring and connectivity fixes — 11 November 2026

Implemented:
- Firebase, Vercel and standalone HTTP entry points now share the backend app, settings middleware, media delivery and webhook handling. Standalone startup retains its live-database guard and attaches Socket.IO event handlers.
- Invalid request bodies propagate parser errors and return an HTTP error instead of HTTP 200. Liveness routes run before settings middleware.
- Flutter and landing defaults, Android release origins, App Links proxies and web build helpers use the responding https://youpeak-api.vercel.app API. API_BASE_URL/VITE_API_BASE_URL overrides remain available; the custom API origin remains allowed for Android releases.
- Updated the ignored local admin API URL to the responding origin. Admin base URLs are normalized with a trailing slash for concatenated fetch paths.
- Flutter waits for the initial connectivity result before plugins inspect it. Connectivity initialization reuses its listener.
- Shell web builds include routing configuration in build/web and align App Links proxies with the chosen API override.
- Added scripts/check-online.cjs. Run `node scripts/check-online.cjs` for parallel read-only public checks. It exits nonzero for HTTP failures, invalid API responses or HTML pages served as JavaScript.

Validation:
- Backend: 36/36 tests pass, including three new entry point and malformed-body regression tests.
- Admin: 4/4 tests pass; production build passes after URL changes.
- Landing: production client/SSR builds and SEO verification pass after API changes.
- Flutter: 13/13 build configuration and emulator isolation tests pass.
- Full lib Dart analysis: no ERROR diagnostics; 80 warnings and 780 info diagnostics remain (unused imports, deprecated APIs and style findings). This is not a clean analyzer result.
- No mobile device build or live gateway/storage transactions were performed.

Public online observations:
| Endpoint | Result |
| --- | --- |
| https://youpeak-api.vercel.app/api/ping | 200, valid API liveness JSON; dependencies not checked |
| https://api.youpeak.app/api/ping | 404 |
| https://admin.youpeak.app/ | 404 |
| https://youpeak.app/ | redirects to www.youpeak.app and returns application/javascript instead of HTML |
| https://www.youpeak.org/ | 200 HTML |

Remaining hosted work:
- Repair API/admin custom domain assignments and consumer output/routing in Vercel, then deploy and rerun online checks. Source changes alone do not alter existing hosted deployments.
- Ensure hosted client environment overrides do not retain the failing API custom domain.
- Live Firebase, Cloudflare, payment, notifications, ads and Zego readiness require configured server credentials and service-specific end-to-end checks. Liveness does not prove these integrations ready. The backend local env currently supplies payment variables but does not supply the required core auth/Firebase/storage configuration.
- Socket.IO handlers are attached for the standalone server. Persistent sockets still require a long-running host; the Vercel HTTP entry point does not host Socket.IO.

Concurrent edits to functions/api/index.js and functions/vercel.json appeared during this work and were preserved. The final backend suite passed with them present. No deployment was performed.
