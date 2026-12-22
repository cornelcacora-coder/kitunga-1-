const assert = require("assert");
const {cleanZone, deliveryFee, ZONES} = require("./pricing");
assert.strictEqual(cleanZone("  Mon   quartier <b>{x}</b> "), "Mon quartier b x /b");
assert.strictEqual(cleanZone(null), "");
assert.strictEqual(cleanZone("a".repeat(100)).length, 60);
assert.strictEqual(cleanZone(ZONES[0]), ZONES[0]);
assert.ok(deliveryFee("Quartier inconnu") > 0);
console.log("zone_custom OK");
