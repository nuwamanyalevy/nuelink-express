// Chooses how a payment is made.
// PAYMENT_MODE=mock     everything simulated (default)
// PAYMENT_MODE=sandbox  MTN numbers go to MTN's sandbox; Airtel numbers stay simulated
//                       until Airtel credentials exist
const mock = require('./mock');

const mode = (process.env.PAYMENT_MODE || 'mock').toLowerCase();
console.log(`Payments: ${mode} mode`);

function requestPayment(order) {
  if (mode === 'sandbox' && order.network === 'mtn') {
    return require('./momo').requestPayment(order);
  }
  return mock.requestPayment(order);
}

module.exports = { requestPayment, mode };
