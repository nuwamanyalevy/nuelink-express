// Simulated mobile money provider, so the whole flow can be tested without real money.
// Step 8 replaces this file with the real MTN MoMo / Airtel Money request.
// Test rule: a phone number ending in "00" is declined, any other number is approved.
const { markPaid, markFailed } = require('../orders-service');

function requestPayment(order) {
  const declined = order.phone.endsWith('00');
  setTimeout(() => {
    if (declined) markFailed(order.id, 'Payment declined (test number)');
    else markPaid(order.id);
  }, 8000);
}

module.exports = { requestPayment };
