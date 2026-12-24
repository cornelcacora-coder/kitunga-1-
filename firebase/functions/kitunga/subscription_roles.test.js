const assert = require("assert");
const {subscriptionActive} = require("./subscriptions");

const user = (role, until) => ({exists: true,
  get: (k) => (k === "role" ? role : k === "subscribe_close_at" ?
    (until ? {toDate: () => until} : null) : null)});
const now = new Date("2026-12-24T10:00:00Z");
const future = new Date("2027-03-24T00:00:00Z");
const past = new Date("2026-12-01T00:00:00Z");

assert.strictEqual(subscriptionActive(user("User", future), now), true);
assert.strictEqual(subscriptionActive(user("User", past), now), false);
// Visiteur sans compte : abonné peut commander, sinon non.
assert.strictEqual(subscriptionActive(user("Guest", future), now), true);
assert.strictEqual(subscriptionActive(user("Guest", null), now), false);
assert.strictEqual(subscriptionActive(user("Guest", past), now), false);
// Rôles sans abonnement et rôles refusés.
assert.strictEqual(subscriptionActive(user("Seller", null), now), true);
assert.strictEqual(subscriptionActive(user("Commercial", future), now), false);
assert.strictEqual(subscriptionActive(user("Inconnu", future), now), false);
console.log("subscription_roles ok");
