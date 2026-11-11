// Read-only public checks; no credentials, sign-ins, payments or data writes.
const targets = [
  ['API deployment', 'https://youpeak-api.vercel.app/api/ping', 'application/json'],
  ['API domain', 'https://api.youpeak.app/api/ping', 'application/json'],
  ['Admin domain', 'https://admin.youpeak.app/', 'text/html'],
  ['Consumer domain', 'https://youpeak.app/', 'text/html'],
  ['Marketing domain', 'https://www.youpeak.org/', 'text/html'],
];

async function check([name, url, expectedType]) {
  try {
    const response = await fetch(url, { signal: AbortSignal.timeout(15000) });
    const contentType = response.headers.get('content-type') || '';
    let ok = response.ok && contentType.includes(expectedType);
    if (ok && expectedType === 'application/json') {
      const data = await response.json();
      ok = data.status === true && data.service === 'youpeak-api';
    } else if (ok) {
      ok = /<!doctype html|<html/i.test(await response.text());
    }
    return { name, url, finalUrl: response.url, status: response.status, contentType, ok };
  } catch (error) {
    return { name, url, ok: false, error: error.cause?.code || error.message };
  }
}

Promise.all(targets.map(check)).then((results) => {
  console.log(JSON.stringify({ checkedAt: new Date().toISOString(), results }, null, 2));
  if (results.some((result) => !result.ok)) process.exitCode = 1;
}).catch((error) => { console.error(error.message); process.exitCode = 1; });
