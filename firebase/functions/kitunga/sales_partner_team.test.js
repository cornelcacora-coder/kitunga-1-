// Équipe d'un partenaire : rattachement, vue limitée aux siens, suspension.
// Fausse base en mémoire : ne demande pas l'émulateur Firestore.
const assert = require("assert");
const sp = require(__dirname + "/acquisition/sales_partners");

const store = new Map();
const docSnap = (path) => ({
  exists: store.has(path),
  id: path.split("/").pop(),
  ref: {path},
  data: () => store.get(path),
  get: (f) => (store.get(path) || {})[f],
});
const query = (name, filters = []) => ({
  where: (f, op, v) => query(name, [...filters, [f, v]]),
  limit: () => query(name, filters),
  orderBy: () => query(name, filters),
  get: async () => {
    const docs = [...store.entries()].filter(([p, d]) =>
      p.startsWith(name + "/") && filters.every(([f, v]) => d[f] === v))
        .map(([p]) => docSnap(p));
    return {docs, size: docs.length};
  },
  count: () => ({get: async () => {
    const r = await query(name, filters).get();
    return {data: () => ({count: r.size})};
  }}),
});
const apply = (path, c) => store.set(path, {...store.get(path), ...c});
const db = {
  doc: (path) => ({path, get: async () => docSnap(path),
    update: async (c) => apply(path, c)}),
  collection: (name) => ({...query(name),
    doc: () => ({path: `${name}/auto${store.size}`})}),
  runTransaction: async (fn) => fn({
    get: async (ref) => docSnap(ref.path),
    create: (ref, d) => store.set(ref.path, d),
    set: (ref, d) => apply(ref.path, d),
    update: (ref, c) => apply(ref.path, c),
  }),
};
const authUsers = {};
let nextUid = 0;
const auth = {
  createUser: async () => ({uid: "nouveau" + (++nextUid)}),
  deleteUser: async (uid) => { store.delete("deleted/" + uid); },
  updateUser: async (uid, c) => { authUsers[uid] = {...authUsers[uid], ...c}; },
  revokeRefreshTokens: async () => {},
};
const rejects = async (fn, code) => {
  try { await fn(); } catch (e) { assert.strictEqual(e.code, code, e.message); return; }
  assert.fail("devait échouer : " + code);
};

(async () => {
  store.set("User/admin1", {role: "Admin"});
  store.set("User/items", {role: "Partner"});
  store.set("User/autre", {role: "Partner"});
  store.set("User/client1", {role: "User"});
  store.set("sales_agents/a1", {display_name: "Ada", phone: "242060000001",
    status: "active", agent_code: "KA1"});
  store.set("sales_agents/a2", {display_name: "Bob", status: "active"});
  store.set("User/l1", {role: "Deliver", display_name: "Jo"});
  store.set("User/l2", {role: "Deliver", display_name: "Kim"});
  store.set("commission_transactions/c1", {agent_uid: "a1", status: "paid",
    amount: 1000});
  store.set("commission_transactions/c2", {agent_uid: "a1", status: "pending",
    amount: 500});
  store.set("acquisition_events/e1", {agent_uid: "a1", type: "signup"});
  store.set("Orders/o1", {deliverer_ref: "l1", status: "Livrer"});
  store.set("Orders/o2", {deliverer_ref: "l1", status: "Annulée"});
  store.set("Ledger/g1", {account_uid: "l1", amount: 1500});

  // Rattachement : admin seulement, partenaire existant, bonne cible.
  const a = (uid, data) => sp.assignToPartner({db, uid, data});
  await rejects(() => a("items", {kind: "agent", targetUid: "a1",
    partnerUid: "items"}), "permission-denied");
  await rejects(() => a("admin1", {kind: "agent", targetUid: "a1",
    partnerUid: "client1"}), "not-found");
  await rejects(() => a("admin1", {kind: "deliverer", targetUid: "client1",
    partnerUid: "items"}), "not-found");
  await rejects(() => a("admin1", {kind: "autre", targetUid: "a1"}),
      "invalid-argument");
  await a("admin1", {kind: "agent", targetUid: "a1", partnerUid: "items"});
  await a("admin1", {kind: "deliverer", targetUid: "l1", partnerUid: "items"});
  await a("admin1", {kind: "deliverer", targetUid: "l2", partnerUid: "autre"});
  assert.strictEqual(store.get("sales_agents/a1").partner_uid, "items");

  // Vue : seulement les siens, avec l'activité.
  await rejects(() => sp.partnerTeam({db, uid: "admin1"}), "permission-denied");
  await rejects(() => sp.partnerTeam({db, uid: "client1"}), "permission-denied");
  const team = await sp.partnerTeam({db, uid: "items"});
  assert.deepStrictEqual(team.agents.map((x) => x.uid), ["a1"]);
  assert.strictEqual(team.agents[0].signups, 1);
  assert.strictEqual(team.agents[0].commissions.paid, 1000);
  assert.strictEqual(team.agents[0].commissions.pending, 500);
  assert.deepStrictEqual(team.deliverers.map((x) => x.uid), ["l1"]);
  assert.strictEqual(team.deliverers[0].delivered, 1);
  assert.strictEqual(team.deliverers[0].balance, 1500);
  assert.ok(!JSON.stringify(team).includes("payout"), "pas de moyen de paiement");

  // Suspension : seulement les siens, motif obligatoire.
  const s = (uid, data) => sp.partnerSetMemberStatus({db, auth, uid, data});
  await rejects(() => s("items", {kind: "agent", targetUid: "a1",
    status: "suspended"}), "invalid-argument");
  await rejects(() => s("items", {kind: "deliverer", targetUid: "l2",
    status: "suspended", reason: "x"}), "permission-denied");
  await rejects(() => s("items", {kind: "agent", targetUid: "a2",
    status: "suspended", reason: "x"}), "permission-denied");
  await rejects(() => s("admin1", {kind: "agent", targetUid: "a1",
    status: "suspended", reason: "x"}), "permission-denied");
  await s("items", {kind: "agent", targetUid: "a1", status: "suspended",
    reason: "Absences"});
  assert.strictEqual(store.get("sales_agents/a1").status, "suspended");
  await s("items", {kind: "agent", targetUid: "a1", status: "active"});
  assert.strictEqual(store.get("sales_agents/a1").status, "active");
  await s("items", {kind: "deliverer", targetUid: "l1", status: "suspended",
    reason: "Retards"});
  assert.strictEqual(store.get("User/l1").account_status, "suspended");
  assert.strictEqual(authUsers.l1.disabled, true);
  await s("items", {kind: "deliverer", targetUid: "l1", status: "active"});
  assert.strictEqual(authUsers.l1.disabled, false);

  // Un commercial archivé par l'admin reste archivé.
  store.set("sales_agents/a1", {...store.get("sales_agents/a1"),
    status: "archived"});
  await rejects(() => s("items", {kind: "agent", targetUid: "a1",
    status: "active"}), "failed-precondition");

  // Création d'un commercial déjà rattaché à un partenaire.
  const agents = require(__dirname + "/acquisition/agents");
  const mk = (extra) => agents.createSalesAgent({db, auth, uid: "admin1",
    identitySecret: "0123456789abcdef0123456789abcdef", data: {email: "c@x.com", password: "motdepasse1",
      displayName: "Nouveau", phone: "242066000009", ...extra}});
  await rejects(() => mk({partnerUid: "client1"}), "not-found");
  const created = await mk({partnerUid: "autre"});
  assert.strictEqual(store.get("sales_agents/" + created.uid).partner_uid,
      "autre");

  // Partenaire suspendu : plus d'accès.
  store.set("User/items", {role: "Partner", account_status: "suspended"});
  await rejects(() => sp.partnerTeam({db, uid: "items"}), "permission-denied");

  // Détachement.
  await a("admin1", {kind: "deliverer", targetUid: "l1", partnerUid: ""});
  assert.strictEqual(store.get("User/l1").partner_uid, null);
  console.log("OK : équipe du partenaire (rattachement, vue, suspension)");
})().catch((e) => { console.error(e); process.exit(1); });
