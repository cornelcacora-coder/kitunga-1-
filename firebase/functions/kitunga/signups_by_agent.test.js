const assert = require("assert");
const {signupsByAgent} = require("./acquisition/admin_query");

const doc = (id, data) => ({id, data: () => data});
const at = (iso) => ({toDate: () => new Date(iso)});
const mk = (agent, name, iso, sub) => doc(name, {agent_uid: agent,
  status: "confirmed", source: "link",
  client_summary: {name, signed_up_at: at(iso), subscribed: sub}});
const ALICE = doc("a1", {agent_code: "KTG001", display_name: "Alice",
  status: "active"});
const BOB = doc("a2", {agent_code: "KTG002", display_name: "Bob",
  status: "active"});
const ATTRIBUTIONS = [
  mk("a1", "Jo L.", "2026-12-23T08:00:00Z", false), // aujourd'hui
  mk("a1", "Ann M.", "2026-12-21T08:00:00Z", true), // cette semaine (lundi 21)
  mk("a1", "Old K.", "2026-12-02T08:00:00Z", false), // ce mois
  mk("a1", "Prev P.", "2026-11-20T08:00:00Z", false), // avant
  mk("a2", "Zed Z.", "2026-12-23T09:00:00Z", false),
];
const touch = (id, agent, iso, source, status) => doc(id, {agent_uid: agent,
  touched_at_server: at(iso), source, status});
const TOUCHES = [
  touch("i1", "a1", "2026-12-23T07:00:00Z", "install_referrer", "confirmed"),
  touch("i2", "a1", "2026-12-23T09:30:00Z", "install_referrer", "provisional"),
  touch("i3", "a1", "2026-12-10T09:30:00Z", "manual", "provisional"),
  touch("i4", "a2", "2026-12-23T10:00:00Z", "link", "provisional"),
];
const result = (docs) => ({get: async () => ({size: docs.length, docs})});
const db = {
  collection: (name) => ({
    limit: () => {
      if (name === "acquisition_touches") return result(TOUCHES);
      assert.strictEqual(name, "sales_agents");
      return result([ALICE, BOB]);
    },
    where: (field) => ({limit: () => {
      if (field === "partner_uid") {
        assert.strictEqual(name, "sales_agents");
        return result([BOB]);
      }
      assert.strictEqual(name, "acquisition_attributions");
      return result(ATTRIBUTIONS);
    }}),
  }),
};

(async () => {
  const now = new Date("2026-12-23T15:00:00Z"); // mercredi
  const r = await signupsByAgent(db, now);
  const alice = r.agents.find((a) => a.uid === "a1");
  const bob = r.agents.find((a) => a.uid === "a2");
  assert.deepStrictEqual(alice.counts, {today: 1, week: 2, month: 3, total: 4});
  assert.deepStrictEqual(bob.counts, {today: 1, week: 1, month: 1, total: 1});
  assert.strictEqual(alice.clients[0].name, "Jo L."); // plus récent d'abord
  assert.deepStrictEqual(r.totals, {today: 2, week: 3, month: 4, total: 5});
  assert.strictEqual(r.agents[0].uid, "a1"); // le plus actif ce mois d'abord
  assert.strictEqual(r.days.length, 14);
  assert.strictEqual(r.days[0].day, "2026-12-23");
  assert.strictEqual(r.days[0].count, 2);
  assert.ok(!JSON.stringify(r).includes("@"));
  // Installations et abonnés.
  assert.deepStrictEqual(alice.installs, {today: 2, week: 2, month: 3, total: 3});
  assert.deepStrictEqual(alice.subscribed, {today: 0, week: 1, month: 1, total: 1});
  assert.strictEqual(alice.pending.length, 2); // i2 et i3 pas encore inscrits
  assert.strictEqual(alice.pending[0].source, "install_referrer");
  assert.deepStrictEqual(r.installTotals, {today: 3, week: 3, month: 4, total: 4});
  assert.deepStrictEqual(r.subscribedTotals, {today: 0, week: 1, month: 1, total: 1});
  // Partenaire : seulement SES commerciaux.
  const p = await signupsByAgent(db, now, {partnerUid: "p1"});
  assert.deepStrictEqual(p.agents.map((a) => a.uid), ["a2"]);
  assert.deepStrictEqual(p.totals, {today: 1, week: 1, month: 1, total: 1});
  console.log("signups_by_agent ok");
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
