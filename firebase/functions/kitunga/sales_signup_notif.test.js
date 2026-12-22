// Notification au commercial à chaque inscription rattachée à lui.
const assert = require("assert");
const {notifyAgentOfSignup} = require(__dirname + "/notifications");

const store = new Map();
const added = [];
const snap = (path) => ({
  exists: store.has(path), id: path.split("/").pop(), ref: {update: async () => {}},
  get: (f) => (store.get(path) || {})[f],
});
const db = {
  doc: (p) => ({get: async () => snap(p)}),
  collection: () => ({add: async (d) => { added.push(d); }}),
};
const pushes = [];
const messaging = {sendEachForMulticast: async (m) => {
  pushes.push(m);
  return {successCount: m.tokens.length, responses: m.tokens.map(() => ({success: true}))};
}};

(async () => {
  store.set("User/toto", {role: "Commercial", fcm_tokens: ["t1"]});
  store.set("User/client", {role: "User"});
  const ok = {status: "confirmed", agent_uid: "toto", code: "KTG001-5NMC"};
  await notifyAgentOfSignup({db, messaging, attribution: ok});
  assert.strictEqual(added.length, 1);
  assert.strictEqual(added[0].user_uid, "toto");
  assert.strictEqual(added[0].kind, "sales_signup");
  assert.ok(added[0].body.includes("KTG001-5NMC"));
  assert.strictEqual(pushes.length, 1);
  assert.strictEqual(pushes[0].notification.title, "Nouvelle inscription");
  assert.ok(!JSON.stringify(added[0]).includes("client"), "pas de donnée du client");

  // Rien pour une attribution rejetée, ni pour un compte qui n'est pas commercial.
  await notifyAgentOfSignup({db, messaging, attribution: {...ok, status: "rejected"}});
  await notifyAgentOfSignup({db, messaging, attribution: {...ok, agent_uid: "client"}});
  await notifyAgentOfSignup({db, messaging, attribution: {...ok, agent_uid: "inconnu"}});
  await notifyAgentOfSignup({db, messaging, attribution: null});
  assert.strictEqual(added.length, 1);
  assert.strictEqual(pushes.length, 1);
  console.log("OK : notification d'inscription au commercial");
})().catch((e) => { console.error(e); process.exit(1); });
