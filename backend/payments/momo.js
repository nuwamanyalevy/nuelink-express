// MTN MoMo Collections: asks the customer's phone to approve a payment, then
// checks the result every few seconds. Starts with MTN's sandbox.
const crypto = require('crypto');
const db = require('../db');
const { markPaid, markFailed } = require('../orders-service');

const BASE = process.env.MOMO_BASE_URL || 'https://sandbox.momodeveloper.mtn.com';
const TARGET = process.env.MOMO_TARGET_ENV || 'sandbox';
const CURRENCY = process.env.MOMO_CURRENCY || 'EUR'; // the sandbox only accepts EUR

let cached = { token: null, expires: 0 };

async function getToken() {
  if (cached.token && Date.now() < cached.expires - 60000) return cached.token;
  const basic = Buffer.from(`${process.env.MOMO_API_USER}:${process.env.MOMO_API_KEY}`).toString('base64');
  const res = await fetch(`${BASE}/collection/token/`, {
    method: 'POST',
    headers: {
      Authorization: `Basic ${basic}`,
      'Ocp-Apim-Subscription-Key': process.env.MOMO_SUBSCRIPTION_KEY,
    },
  });
  if (!res.ok) throw new Error(`MTN token request failed (${res.status})`);
  const data = await res.json();
  cached = { token: data.access_token, expires: Date.now() + data.expires_in * 1000 };
  return cached.token;
}

function headers(token, extra = {}) {
  return {
    Authorization: `Bearer ${token}`,
    'X-Target-Environment': TARGET,
    'Ocp-Apim-Subscription-Key': process.env.MOMO_SUBSCRIPTION_KEY,
    'User-Agent': 'NueLinkExpress/1.0',
    ...extra,
  };
}

const REASONS = {
  PAYER_NOT_FOUND: 'That number is not registered for mobile money',
  APPROVAL_REJECTED: 'The payment was declined on the phone',
  EXPIRED: 'The payment request expired',
  NOT_ENOUGH_FUNDS: 'Not enough money in the wallet',
};

function reasonText(reason) {
  const code = typeof reason === 'string' ? reason : reason && (reason.code || reason.message);
  return REASONS[code] || (code ? `Payment not approved (${code})` : 'Payment not approved');
}

async function poll(orderId, ref, attempt) {
  const o = db.prepare('SELECT status FROM orders WHERE id = ?').get(orderId);
  if (!o || o.status !== 'pending') return; // cancelled or already finished
  if (attempt > 50) return markFailed(orderId, 'No response from MTN, please try again');
  try {
    const token = await getToken();
    const res = await fetch(`${BASE}/collection/v1_0/requesttopay/${ref}`, { headers: headers(token) });
    if (res.ok) {
      const data = await res.json();
      if (data.status === 'SUCCESSFUL') return markPaid(orderId);
      if (data.status === 'FAILED') return markFailed(orderId, reasonText(data.reason));
    }
  } catch (e) {
    console.error('MoMo status check failed:', e.message);
  }
  setTimeout(() => poll(orderId, ref, attempt + 1), 3000);
}

async function requestPayment(order) {
  const ref = crypto.randomUUID();
  try {
    const token = await getToken();
    const res = await fetch(`${BASE}/collection/v1_0/requesttopay`, {
      method: 'POST',
      headers: headers(token, { 'X-Reference-Id': ref, 'Content-Type': 'application/json' }),
      body: JSON.stringify({
        amount: String(order.total),
        currency: CURRENCY,
        externalId: String(order.id),
        payer: { partyIdType: 'MSISDN', partyId: process.env.MOMO_SANDBOX_PAYER || order.phone },
        payerMessage: `NueLink Express order ${order.id}`,
        payeeNote: `Order ${order.id}`,
      }),
    });
    if (res.status !== 202) throw new Error(`MTN rejected the request (${res.status}): ${await res.text()}`);
    db.prepare('UPDATE orders SET payment_ref = ? WHERE id = ?').run(ref, order.id);
    poll(order.id, ref, 0);
  } catch (e) {
    console.error('MoMo payment request failed:', e.message);
    markFailed(order.id, 'Could not reach MTN Mobile Money, please try again');
  }
}

module.exports = { requestPayment, getToken };
