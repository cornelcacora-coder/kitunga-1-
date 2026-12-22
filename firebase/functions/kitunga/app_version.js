/**
 * Version de l'application : informe les clients qu'une mise à jour est
 * disponible (le téléphone compare sa version à celles ci-dessous).
 *
 * Réglée par l'équipe dans le document Firestore Settings/app_version :
 *   android_latest : dernière version publiée sur Google Play (ex. "2.1.0")
 *   android_min    : version minimale ; en dessous, la mise à jour est exigée
 *   android_url    : lien Google Play (par défaut : la fiche Kitunga)
 *   ios_latest, ios_min, ios_url : idem pour l'App Store (par défaut : la
 *                    fiche Kitunga, id6837400352)
 *   message        : texte affiché au client (facultatif)
 *
 * Sans « latest » pour une plateforme, aucune notification n'est affichée.
 */

const DEFAULT_ANDROID_URL =
  "https://play.google.com/store/apps/details?id=com.ntemoconsulting.kitunga";

const DEFAULT_IOS_URL = "https://apps.apple.com/us/app/kitunga/id6837400352";

const VERSION = /^\d+(\.\d+){0,2}$/;

const version = (v) => {
  const s = String(v || "").trim();
  return VERSION.test(s) ? s : "";
};

/** Lien https uniquement (jamais un schéma exotique). */
const url = (v, fallback = "") => {
  const s = String(v || "").trim();
  return /^https:\/\/[^\s]+$/.test(s) ? s : fallback;
};

/** Lecture publique par l'application (sans connexion). */
async function publicAppVersion({db}) {
  const snap = await db.doc("Settings/app_version").get();
  const d = snap.exists ? snap.data() : {};
  return {
    android: {
      latest: version(d.android_latest),
      min: version(d.android_min),
      url: url(d.android_url, DEFAULT_ANDROID_URL),
    },
    ios: {
      latest: version(d.ios_latest),
      min: version(d.ios_min),
      url: url(d.ios_url, DEFAULT_IOS_URL),
    },
    message: String(d.message || "").trim().slice(0, 300),
  };
}

module.exports = {
  publicAppVersion, version, url, DEFAULT_ANDROID_URL, DEFAULT_IOS_URL,
};
