// Position du commerce (quartier proche, Pointe-Noire) et notification d'installation.
const assert = require("assert");
const {nearestZone} = require(__dirname + "/seller_pro");
const {notifyAgentOfInstall} = require(__dirname + "/notifications");

// Quartiers les plus proches, dans la bonne ville.
assert.strictEqual(nearestZone({lat: -4.2685, lng: 15.2830}), "Centre-ville");
assert.strictEqual(nearestZone({lat: -4.779, lng: 11.863}), "Pointe-Noire Centre");
assert.strictEqual(nearestZone({lat: -4.9, lng: 12.0}), null, "trop loin de tout quartier");

const store = new Map();
const added = [];
const snap = (path) => ({exists: store.has(path), id: path.split("/").pop(),
  ref: {update: async () => {}}, get: (f) => (store.get(path) || {})[f]});
const db = {doc: (p) => ({get: async () => snap(p)}),
  collection: () => ({add: async (d) => { added.push(d); }})};
const pushes = [];
const messaging = {sendEachForMulticast: async (m) => {
  pushes.push(m);
  return {successCount: m.tokens.length, responses: m.tokens.map(() => ({success: true}))};
}};

(async () => {
  store.set("User/toto", {role: "Commercial", fcm_tokens: ["t1"]});
  store.set("User/client", {role: "User"});
  store.set("acquisition_touches/inst1", {agent_uid: "toto", code: "KTG001-FWD6"});
  store.set("acquisition_touches/inst2", {agent_uid: "client"});
  store.set("acquisition_touches/inst3", {});
  await notifyAgentOfInstall({db, messaging, installation: "inst1"});
  assert.strictEqual(added.length, 1);
  assert.strictEqual(added[0].kind, "sales_install");
  assert.strictEqual(added[0].user_uid, "toto");
  assert.ok(added[0].body.includes("KTG001-FWD6"));
  assert.strictEqual(pushes.length, 1);
  assert.strictEqual(pushes[0].notification.title, "Nouvelle installation");
  // Rien sans lien, pour un compte non commercial ou une installation inconnue.
  await notifyAgentOfInstall({db, messaging, installation: "inst2"});
  await notifyAgentOfInstall({db, messaging, installation: "inst3"});
  await notifyAgentOfInstall({db, messaging, installation: "absent"});
  assert.strictEqual(added.length, 1);
  console.log("OK : quartier proche et notification d'installation");
})().catch((e) => { console.error(e); process.exit(1); });
