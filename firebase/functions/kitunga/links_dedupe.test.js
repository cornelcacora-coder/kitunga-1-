// Un même téléphone ne compte qu'un clic par code et par jour (fausse base).
const assert = require("assert");
const links = require(__dirname + "/acquisition/links");

const store = new Map();
const snap = (p) => ({exists: store.has(p), id: p.split("/").pop(),
  data: () => store.get(p), get: (f) => (store.get(p) || {})[f]});
let n = 0;
const db = {
  doc: (p) => ({path: p, get: async () => snap(p)}),
  collection: (c) => ({doc: () => ({path: `${c}/e${++n}`, id: `e${n}`})}),
  runTransaction: async (fn) => fn({
    get: async (r) => snap(r.path),
    set: (r, d) => store.set(r.path, {...store.get(r.path), ...d}),
    create: (r, d) => store.set(r.path, d),
  }),
};
const at = new Date("2026-12-22T12:00:00Z");
const later = (h) => new Date(at.getTime() + h * 3600000);
store.set("referral_codes/KTG001-ABCD", {status: "active", campaign_id: "c1",
  agent_uid: "a1", assignment_id: "as1",
  valid_from: new Date("2026-12-01"), valid_until: new Date("2027-07-31")});
store.set("acquisition_campaigns/c1", {status: "active"});
store.set("sales_agents/a1", {status: "active"});

const ANDROID = "Mozilla/5.0 (Linux; Android 14; SM-A15) Chrome/120 Mobile";
const click = async ({ua = ANDROID, ip = "41.0.0.1", clock = () => at} = {}) => {
  const res = {headers: {}, set(k, v) { this.headers[k] = v; return this; },
    redirect(code, url) { this.location = url; }, status() { return this; },
    type() { return this; }, send() {}};
  await links.handleReferralClick({method: "GET", path: "/r/KTG001-ABCD", ip,
    get: (h) => ({"user-agent": ua})[h.toLowerCase()] || ""},
  res, {db, secret: "0123456789abcdef0123456789abcdef", clock});
  return res;
};
const clicks = () => [...store.entries()].filter(([p, d]) =>
  p.startsWith("acquisition_events/") && d.type === "click").length;

(async () => {
  const first = await click();
  for (let i = 0; i < 4; i++) {
    const again = await click();
    assert.strictEqual(again.location, first.location, "même suivi d'installation");
  }
  assert.strictEqual(clicks(), 1, "un seul clic pour le même téléphone");
  assert.ok(first.location.includes("referrer"), "le code est transmis à Play");

  // Autre modèle de téléphone, même adresse : compté à part.
  await click({ua: ANDROID.replace("SM-A15", "Pixel 8")});
  assert.strictEqual(clicks(), 2);
  // Autre adresse : compté à part.
  await click({ip: "41.0.0.2"});
  assert.strictEqual(clicks(), 3);
  // Le lendemain, le même téléphone recompte une fois.
  await click({clock: () => later(24)});
  assert.strictEqual(clicks(), 4);
  console.log("OK : un clic par téléphone, code et jour");
})().catch((e) => { console.error(e); process.exit(1); });
