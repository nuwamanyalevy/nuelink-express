// One-time sandbox setup: creates the API user and API key and saves them in .env
// Usage: node momo-setup.js   (MOMO_SUBSCRIPTION_KEY must already be in .env)
require('dotenv').config();
const crypto = require('crypto');
const fs = require('fs');

const BASE = process.env.MOMO_BASE_URL || 'https://sandbox.momodeveloper.mtn.com';
const key = process.env.MOMO_SUBSCRIPTION_KEY;
if (!key) { console.error('Add MOMO_SUBSCRIPTION_KEY to .env first'); process.exit(1); }
if (/^MOMO_API_USER=/m.test(fs.readFileSync('.env', 'utf8'))) {
  console.log('Already set up: MOMO_API_USER is in .env'); process.exit(0);
}

(async () => {
  const user = crypto.randomUUID();
  let res = await fetch(`${BASE}/v1_0/apiuser`, {
    method: 'POST',
    headers: { 'X-Reference-Id': user, 'Ocp-Apim-Subscription-Key': key, 'Content-Type': 'application/json' },
    body: JSON.stringify({ providerCallbackHost: 'localhost' }),
  });
  if (res.status !== 201) { console.error('Creating the API user failed:', res.status, await res.text()); process.exit(1); }

  res = await fetch(`${BASE}/v1_0/apiuser/${user}/apikey`, {
    method: 'POST',
    headers: { 'Ocp-Apim-Subscription-Key': key },
  });
  if (!res.ok) { console.error('Creating the API key failed:', res.status, await res.text()); process.exit(1); }

  const { apiKey } = await res.json();
  fs.appendFileSync('.env', `\nMOMO_API_USER=${user}\nMOMO_API_KEY=${apiKey}\n`);
  console.log('Done. MOMO_API_USER and MOMO_API_KEY were added to .env');
})();
