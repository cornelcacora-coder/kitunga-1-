/**
 * Villes desservies par Kitunga : Brazzaville et Pointe-Noire.
 *
 * Il n'y a pas de champ « ville » en base : la ville se déduit du quartier
 * (shop_zone d'un commerce, delivery_zone d'une commande). Les quartiers de
 * Brazzaville sont dans pricing.js / delivery_pricing.js ; ceux de
 * Pointe-Noire sont ici. Les noms de quartiers sont uniques toutes villes
 * confondues.
 *
 * Les positions sont des centres approximatifs de quartier : pour en corriger
 * une, modifier [latitude, longitude] ci-dessous (et lib/noc/admin/
 * brazzaville_zones.dart, qui doit rester identique).
 */

const BRAZZAVILLE = "Brazzaville";
const POINTE_NOIRE = "Pointe-Noire";

/** Villes proposées, dans l'ordre d'affichage. */
const CITIES = [BRAZZAVILLE, POINTE_NOIRE];

/** Quartier → [latitude, longitude, frais de livraison de secours en F]. */
const POINTE_NOIRE_ZONES = {
  // 1 000 F (centre)
  "Pointe-Noire Centre": [-4.7790, 11.8630, 1000],
  "Mpita": [-4.7700, 11.8520, 1000],
  "Rex": [-4.7780, 11.8590, 1000],
  "Mbota": [-4.7870, 11.8590, 1000],
  "Songolo": [-4.7810, 11.8580, 1000],
  "Tié-Tié": [-4.7840, 11.8700, 1000],
  "Fond Tié-Tié": [-4.7890, 11.8660, 1000],
  "Foire": [-4.7960, 11.8640, 1000],
  "Mvou-Mvou": [-4.7950, 11.8700, 1000],
  "Lumumba": [-4.7650, 11.8700, 1000],
  // 1 500 F
  "Loandjili": [-4.7600, 11.8800, 1500],
  "Mongo-Mpoukou": [-4.7500, 11.8700, 1500],
  "Mongo-Kamba": [-4.7450, 11.8650, 1500],
  "Siafoumou": [-4.7550, 11.8850, 1500],
  "Tchimbamba": [-4.8000, 11.8800, 1500],
  "Aéroport": [-4.8160, 11.8870, 1500],
  // 2 000 F (périphérie)
  "Ngoyo": [-4.7250, 11.8350, 2000],
  "Vindoulou": [-4.7150, 11.8450, 2000],
  "Côte Matève": [-4.8100, 11.8400, 2000],
};

/** Cadre GPS de chaque agglomération (latitude, longitude). */
const BOUNDS = {
  [BRAZZAVILLE]: {lat: [-4.6, -3.9], lng: [14.9, 15.6]},
  [POINTE_NOIRE]: {lat: [-5.0, -4.5], lng: [11.6, 12.1]},
};

/** Ville d'un quartier ('' / inconnu : null ; tout quartier connu hors
 * Pointe-Noire est à Brazzaville). */
function cityOfZone(zone) {
  const z = String(zone || "").trim();
  if (!z) return null;
  return Object.prototype.hasOwnProperty.call(POINTE_NOIRE_ZONES, z) ?
    POINTE_NOIRE : BRAZZAVILLE;
}

/** Ville dont le cadre GPS contient ce point, ou null. */
function cityOfPoint(lat, lng) {
  for (const [city, b] of Object.entries(BOUNDS)) {
    if (lat >= b.lat[0] && lat <= b.lat[1] && lng >= b.lng[0] &&
        lng <= b.lng[1]) return city;
  }
  return null;
}

/**
 * Message d'erreur si le commerce et le client sont dans deux villes
 * différentes (livraison impossible), sinon null. Sans quartier connu d'un
 * côté, on ne bloque pas (ancien comportement).
 */
function crossCityMessage(shopZone, clientZone) {
  const a = cityOfZone(shopZone);
  const b = cityOfZone(clientZone);
  if (!a || !b || a === b) return null;
  return `Ce commerce est à ${a} : la livraison vers ${b} n'est pas ` +
    "possible. Choisissez un quartier de " + a + ".";
}

module.exports = {BRAZZAVILLE, POINTE_NOIRE, CITIES, POINTE_NOIRE_ZONES,
  BOUNDS, cityOfZone, cityOfPoint, crossCityMessage};
