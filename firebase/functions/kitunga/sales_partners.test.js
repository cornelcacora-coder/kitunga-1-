// Module Partenaire (lecture seule) : droits, création, suspension, masquage.
// Fausse base en mémoire : ne demande pas l'émulateur Firestore.
const root = __dirname + "/";
const assert = require("assert");
const sp = require(root + "acquisition/sales_partners");
const aq = require(root + "acquisition/admin_query");

const store = new Map();
const docSnap = (path) => ({
  exists: store.has(path),
  id: path.split("/").pop(),
  ref: {path, update: async (c) => store.set(path, {...store.get(path), ...c})},
  data: () => store.get(path),
  get: (f) => (store.get(path) || {})[f],
});
let autoId = 0;
const db = {
  doc: (path) => ({path, get: async () => docSnap(path),
    update: async (c) => store.set(path, {...store.get(path), ...c})}),
  collection: (name) => ({
    doc: () => ({path: `${name}/auto${autoId++}`}),
    where: (field, op, val) => ({limit: () => ({get: async () => {
      const docs = [...store.entries()].filter(([p, d]) =>
        p.startsWith(name + "/") && d[field] === val).map(([p]) => docSnap(p));
      return {docs, size: docs.length};
    }})}),
  }),
  runTransaction: async (fn) => fn({
    create: (ref, d) => {
      if (store.has(ref.path)) throw new Error("exists " + ref.path);
      store.set(ref.path, d);
    },
    update: (ref, c) => store.set(ref.path, {...store.get(ref.path), ...c}),
  }),
};
const authUsers = new Map();
const auth = {
  createUser: async ({email}) => {
    if ([...authUsers.values()].some((u) => u.email === email)) {
      const e = new Error("dup"); e.code = "auth/email-already-exists"; throw e;
    }
    const uid = "p" + (authUsers.size + 1);
    authUsers.set(uid, {email, disabled: false});
    return {uid};
  },
  deleteUser: async (uid) => authUsers.delete(uid),
  updateUser: async (uid, c) => Object.assign(authUsers.get(uid), c),
  revokeRefreshTokens: async () => {},
};

const rejects = async (fn, code) => {
  try { await fn(); } catch (e) { assert.strictEqual(e.code, code, e.message); return; }
  assert.fail("devait échouer : " + code);
};

(async () => {
  store.set("User/admin1", {role: "Admin"});
  store.set("User/client1", {role: "User"});
  store.set("User/agent1", {role: "Commercial"});

  // Création : réservée à l'admin.
  const data = {email: "Items@Exemple.com", password: "motdepasse1",
    displayName: "ITEMS", phone: ""};
  await rejects(() => sp.createSalesPartner({db, auth, uid: "client1", data}),
      "permission-denied");
  await rejects(() => sp.createSalesPartner({db, auth, uid: "agent1", data}),
      "permission-denied");
  await rejects(() => sp.createSalesPartner({db, auth, uid: "admin1",
    data: {...data, password: "court"}}), "invalid-argument");
  const r = await sp.createSalesPartner({db, auth, uid: "admin1", data});
  assert.strictEqual(store.get(`User/${r.uid}`).role, "Partner");
  assert.strictEqual(store.get(`User/${r.uid}`).email, "items@exemple.com");
  await rejects(() => sp.createSalesPartner({db, auth, uid: "admin1", data}),
      "already-exists");

  // Liste.
  const list = await sp.listSalesPartners({db, uid: "admin1"});
  assert.strictEqual(list.partners.length, 1);
  await rejects(() => sp.listSalesPartners({db, uid: r.uid}),
      "permission-denied");

  // Suspension : motif obligatoire, connexion coupée, réactivation.
  await rejects(() => sp.setSalesPartnerStatus({db, auth, uid: "admin1",
    data: {partnerUid: r.uid, status: "suspended"}}), "invalid-argument");
  await sp.setSalesPartnerStatus({db, auth, uid: "admin1",
    data: {partnerUid: r.uid, status: "suspended", reason: "Fin de contrat"}});
  assert.strictEqual(authUsers.get(r.uid).disabled, true);
  assert.strictEqual(store.get(`User/${r.uid}`).account_status, "suspended");
  await sp.setSalesPartnerStatus({db, auth, uid: "admin1",
    data: {partnerUid: r.uid, status: "active"}});
  assert.strictEqual(authUsers.get(r.uid).disabled, false);
  // Ne gère pas un autre rôle.
  await rejects(() => sp.setSalesPartnerStatus({db, auth, uid: "admin1",
    data: {partnerUid: "client1", status: "suspended", reason: "x"}}),
  "not-found");

  // Lecture du module : partenaire autorisé, client refusé, suspendu refusé.
  const q = (uid, view) => aq.salesAdminQuery({db: dbWithData, uid,
    data: {view}});
  const dbWithData = {...db, collection: (name) => {
    const base = db.collection(name);
    const mk = () => ({orderBy: () => mk(), limit: () => mk(),
      where: () => mk(), get: async () => ({docs: name === "sales_agents" ?
        [{id: "agent1", data: () => ({agent_code: "KTG001", display_name: "Jean",
          email: "j@x.cg", phone: "242060000000", status: "active",
          payout_method: {type: "bank", bank_name: "BCI",
            account_number: "12345 67890"}}), get: () => null}] : [],
      size: 0})});
    return {...base, ...mk()};
  }};
  const partnerView = await q(r.uid, "agents");
  assert.deepStrictEqual(partnerView.agents[0].payoutMethod, {type: "hidden"});
  assert.strictEqual(partnerView.agents[0].displayName, "Jean");
  const adminView = await q("admin1", "agents");
  assert.strictEqual(adminView.agents[0].payoutMethod.account_number,
      "12345 67890");
  await rejects(() => q("client1", "agents"), "permission-denied");
  await rejects(() => q("agent1", "agents"), "permission-denied");
  store.get(`User/${r.uid}`).account_status = "suspended";
  await rejects(() => q(r.uid, "agents"), "permission-denied");

  console.log("OK : tous les contrôles du module partenaire passent");
})().catch((e) => { console.error("ÉCHEC", e); process.exit(1); });
