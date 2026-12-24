/**
 * Comptes « Partenaire » du module commercial.
 *
 * Un partenaire (ex. ITEMS) suit toutes les opérations des commerciaux en
 * LECTURE SEULE : commerciaux, campagnes, clients, commissions, versements
 * et historique. Il ne peut rien créer, valider, payer ni modifier : toutes
 * les actions du module restent réservées aux administrateurs (requireAdmin),
 * et la lecture (kitungaSalesAdminQuery) masque les coordonnées de paiement
 * des commerciaux pour ce rôle.
 *
 * Seul un administrateur crée, suspend ou réactive un partenaire. Chaque
 * action est journalisée dans audit_logs.
 */
const admin = require("firebase-admin");
const {normalizePhone} = require("../momo");
const {COLLECTIONS, AcquisitionError} = require("./model");
const {audit} = require("./store");
const {requireAdmin, requireAdminOrPartner} = require("./agents");

const PARTNER_ROLE = "Partner";
const now = () => admin.firestore.FieldValue.serverTimestamp();
const text = (v, max = 80) =>
  (typeof v === "string" ? v.trim().slice(0, max) : "");

const authError = (e) => {
  const known = {
    "auth/email-already-exists": ["already-exists",
      "Cette adresse email est déjà associée à un compte existant."],
    "auth/invalid-email": ["invalid-argument", "Adresse email invalide."],
    "auth/invalid-password": ["invalid-argument", "Mot de passe invalide."],
  };
  const k = known[e && e.code];
  return k ? new AcquisitionError(k[0], k[1]) : e;
};

/** Crée le compte de connexion et le profil d'un partenaire. */
async function createSalesPartner({db, auth, uid, data}) {
  const adminUid = await requireAdmin(db, uid);
  const email = text(data.email, 120).toLowerCase();
  const password = typeof data.password === "string" ? data.password : "";
  const displayName = text(data.displayName);
  if (!email) {
    throw new AcquisitionError("invalid-argument",
        "Veuillez renseigner l'adresse email.");
  }
  if (password.length < 8) {
    throw new AcquisitionError("invalid-argument",
        "Le mot de passe doit comporter au moins 8 caractères.");
  }
  if (!displayName) {
    throw new AcquisitionError("invalid-argument",
        "Veuillez renseigner le nom du partenaire.");
  }
  // Téléphone facultatif, mais valide s'il est donné.
  let phone = "";
  if (text(data.phone, 30)) {
    phone = normalizePhone(data.phone);
    if (!phone) {
      throw new AcquisitionError("invalid-argument",
          "Numéro de téléphone invalide.");
    }
  }

  let created;
  try {
    created = await auth.createUser({email, password, displayName});
  } catch (e) {
    throw authError(e);
  }
  try {
    await db.runTransaction(async (tx) => {
      tx.create(db.doc(`User/${created.uid}`), {
        uid: created.uid,
        created_time: now(),
        role: PARTNER_ROLE,
        email,
        display_name: displayName,
        ...(phone ? {phone_number: phone} : {}),
        created_by: adminUid,
      });
      audit(tx, db, {actorUid: adminUid, actorRole: "Admin",
        action: "partner.create", target: `User/${created.uid}`, details: {}});
    });
    return {uid: created.uid};
  } catch (e) {
    // Pas de compte de connexion sans profil.
    await auth.deleteUser(created.uid).catch(() => {});
    throw e;
  }
}

/** Liste des partenaires (admin). */
async function listSalesPartners({db, uid}) {
  await requireAdmin(db, uid);
  const snap = await db.collection("User").where("role", "==", PARTNER_ROLE)
      .limit(200).get();
  const toIso = (v) => (v && v.toDate ? v.toDate().toISOString() : null);
  const partners = snap.docs.map((d) => {
    const u = d.data();
    return {uid: d.id, displayName: u.display_name || "", email: u.email || "",
      phone: u.phone_number || "",
      status: u.account_status === "suspended" ? "suspended" : "active",
      statusReason: u.account_status_reason || null,
      createdAt: toIso(u.created_time)};
  });
  partners.sort((a, b) =>
    String(b.createdAt || "").localeCompare(String(a.createdAt || "")));
  return {partners};
}

/**
 * Suspend (connexion bloquée, sessions fermées) ou réactive un partenaire.
 * Les comptes d'un autre rôle ne se gèrent pas ici.
 */
async function setSalesPartnerStatus({db, auth, uid, data}) {
  const adminUid = await requireAdmin(db, uid);
  const partnerUid = text(data.partnerUid, 128);
  const status = text(data.status, 20);
  const reason = text(data.reason, 300);
  if (!partnerUid) {
    throw new AcquisitionError("invalid-argument", "Partenaire manquant.");
  }
  if (!["active", "suspended"].includes(status)) {
    throw new AcquisitionError("invalid-argument", "Statut inconnu.");
  }
  if (status === "suspended" && !reason) {
    throw new AcquisitionError("invalid-argument",
        "Indiquez le motif de la suspension.");
  }
  const ref = db.doc(`User/${partnerUid}`);
  const u = await ref.get();
  if (!u.exists || u.get("role") !== PARTNER_ROLE) {
    throw new AcquisitionError("not-found", "Partenaire introuvable.");
  }
  // D'abord la connexion, puis le profil : un échec laisse le compte tel quel.
  await auth.updateUser(partnerUid, {disabled: status === "suspended"});
  if (status === "suspended") await auth.revokeRefreshTokens(partnerUid);
  await db.runTransaction(async (tx) => {
    tx.update(ref, {account_status: status,
      account_status_reason: status === "suspended" ? reason : null,
      account_status_updated_at: now()});
    audit(tx, db, {actorUid: adminUid, actorRole: "Admin",
      action: `partner.${status}`, target: ref.path, details: {reason}});
  });
  return {ok: true};
}

// ── Équipe d'un partenaire : ses commerciaux et ses livreurs ─────────────
//
// Un commercial (sales_agents) ou un livreur (User, rôle Deliver) est
// rattaché à un partenaire par le champ partner_uid, posé par un
// administrateur. Le partenaire ne voit et ne gère QUE les siens.

const KINDS = ["agent", "deliverer"];

const iso = (v) => (v && v.toDate ? v.toDate().toISOString() : null);

/** Rattache (ou détache, partnerUid vide) un commercial ou un livreur. */
async function assignToPartner({db, uid, data}) {
  const adminUid = await requireAdmin(db, uid);
  const kind = text(data.kind, 20);
  const targetUid = text(data.targetUid, 128);
  const partnerUid = text(data.partnerUid, 128);
  if (!KINDS.includes(kind) || !targetUid) {
    throw new AcquisitionError("invalid-argument", "Demande incomplète.");
  }
  await db.runTransaction(async (tx) => {
    if (partnerUid) {
      const p = await tx.get(db.doc(`User/${partnerUid}`));
      if (!p.exists || p.get("role") !== PARTNER_ROLE) {
        throw new AcquisitionError("not-found", "Partenaire introuvable.");
      }
    }
    const ref = kind === "agent" ?
      db.doc(`${COLLECTIONS.agents}/${targetUid}`) :
      db.doc(`User/${targetUid}`);
    const t = await tx.get(ref);
    const ok = t.exists && (kind === "agent" || t.get("role") === "Deliver");
    if (!ok) {
      throw new AcquisitionError("not-found", kind === "agent" ?
        "Commercial introuvable." : "Livreur introuvable.");
    }
    tx.update(ref, {partner_uid: partnerUid || null});
    audit(tx, db, {actorUid: adminUid, actorRole: "Admin",
      action: partnerUid ? "partner.assign" : "partner.unassign",
      target: ref.path, details: {partnerUid: partnerUid || null}});
  });
  return {ok: true};
}

/** Le partenaire connecté (jamais suspendu). */
async function requirePartner(db, uid) {
  const caller = await requireAdminOrPartner(db, uid);
  if (caller.role !== PARTNER_ROLE) {
    throw new AcquisitionError("permission-denied",
        "Cet espace est réservé aux partenaires.");
  }
  return caller.uid;
}

/** Commerciaux et livreurs du partenaire, avec leur activité. */
async function partnerTeam({db, uid, data = {}, clock = () => new Date()}) {
  const partnerUid = await requirePartner(db, uid);
  // Inscriptions de SES commerciaux, par jour, semaine et mois.
  if (data && data.view === "signups") {
    return require("./admin_query").signupsByAgent(db, clock(), {partnerUid});
  }
  const [agentDocs, delivererDocs] = await Promise.all([
    db.collection(COLLECTIONS.agents).where("partner_uid", "==", partnerUid)
        .limit(200).get(),
    db.collection("User").where("partner_uid", "==", partnerUid)
        .where("role", "==", "Deliver").limit(200).get(),
  ]);
  const agents = await Promise.all(agentDocs.docs.map(async (d) => {
    const [commissions, signups] = await Promise.all([
      db.collection(COLLECTIONS.commissions).where("agent_uid", "==", d.id)
          .limit(2000).get(),
      db.collection(COLLECTIONS.events).where("agent_uid", "==", d.id)
          .where("type", "==", "signup").count().get(),
    ]);
    const totals = {pending: 0, approved: 0, reserved: 0, paid: 0};
    for (const c of commissions.docs) {
      const s = c.get("status");
      if (s in totals) totals[s] += c.get("amount") || 0;
    }
    const a = d.data();
    return {uid: d.id, agentCode: a.agent_code || "",
      displayName: a.display_name || "", phone: a.phone || "",
      status: a.status || "active", statusReason: a.status_reason || null,
      signups: signups.data().count, commissions: totals,
      createdAt: iso(a.created_at)};
  }));
  const deliverers = await Promise.all(delivererDocs.docs.map(async (d) => {
    const [orders, ledger] = await Promise.all([
      db.collection("Orders").where("deliverer_ref", "==", d.id).get(),
      db.collection("Ledger").where("account_uid", "==", d.id).get(),
    ]);
    const delivered = orders.docs.filter((o) =>
      ["Livrer", "Reçu"].includes(o.get("status"))).length;
    const balance = ledger.docs.reduce((s, e) =>
      s + (Number(e.get("amount")) || 0), 0);
    const u = d.data();
    return {uid: d.id, displayName: u.display_name || "",
      phone: u.phone_number || "",
      status: u.account_status === "suspended" ? "suspended" : "active",
      statusReason: u.account_status_reason || null,
      delivered, balance, createdAt: iso(u.created_time)};
  }));
  const byName = (a, b) => a.displayName.localeCompare(b.displayName, "fr");
  return {agents: agents.sort(byName), deliverers: deliverers.sort(byName)};
}

/**
 * Le partenaire suspend ou réactive un des SIENS (jamais l'archivage, qui
 * reste à l'administrateur). Un commercial suspendu perd l'accès à son
 * espace ; un livreur suspendu ne peut plus se connecter.
 */
async function partnerSetMemberStatus({db, auth, uid, data}) {
  const partnerUid = await requirePartner(db, uid);
  const kind = text(data.kind, 20);
  const targetUid = text(data.targetUid, 128);
  const status = text(data.status, 20);
  const reason = text(data.reason, 300);
  if (!KINDS.includes(kind) || !targetUid) {
    throw new AcquisitionError("invalid-argument", "Demande incomplète.");
  }
  if (!["active", "suspended"].includes(status)) {
    throw new AcquisitionError("invalid-argument", "Statut inconnu.");
  }
  if (status === "suspended" && !reason) {
    throw new AcquisitionError("invalid-argument",
        "Indiquez le motif de la suspension.");
  }
  const agent = kind === "agent";
  const ref = agent ? db.doc(`${COLLECTIONS.agents}/${targetUid}`) :
    db.doc(`User/${targetUid}`);
  const t = await ref.get();
  const mine = t.exists && t.get("partner_uid") === partnerUid &&
    (agent || t.get("role") === "Deliver");
  if (!mine) {
    throw new AcquisitionError("permission-denied",
        "Ce compte ne fait pas partie de votre équipe.");
  }
  if (agent) {
    if (t.get("status") === "archived") {
      throw new AcquisitionError("failed-precondition",
          "Ce commercial est archivé par l'administrateur.");
    }
  } else {
    // D'abord la connexion, puis le profil.
    await auth.updateUser(targetUid, {disabled: status === "suspended"});
    if (status === "suspended") await auth.revokeRefreshTokens(targetUid);
  }
  await db.runTransaction(async (tx) => {
    tx.update(ref, agent ?
      {status, status_reason: status === "suspended" ? reason : null,
        status_updated_at: now(), updated_at: now()} :
      {account_status: status,
        account_status_reason: status === "suspended" ? reason : null,
        account_status_updated_at: now()});
    audit(tx, db, {actorUid: partnerUid, actorRole: PARTNER_ROLE,
      action: `partner.member.${status}`, target: ref.path,
      details: {kind, reason}});
  });
  return {ok: true};
}

module.exports = {PARTNER_ROLE, createSalesPartner, listSalesPartners,
  setSalesPartnerStatus, assignToPartner, partnerTeam, partnerSetMemberStatus,
  COLLECTIONS};
