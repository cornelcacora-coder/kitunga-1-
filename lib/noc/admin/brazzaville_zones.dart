import 'package:latlong2/latlong.dart';

/// Position approximative (centre du quartier) des zones de livraison de
/// Kitunga, pour la carte de l'administration. Les noms sont ceux proposés
/// au client dans l'application (voir pricing.js / cart_last_widget.dart).
///
/// Les commandes n'enregistrent pas de coordonnées GPS : la carte place
/// donc chaque commande au centre de son quartier. Pour corriger une
/// position, modifier la valeur ci-dessous (latitude, longitude).
const kBrazzavilleCenter = LatLng(-4.2550, 15.2650);

const Map<String, LatLng> kBrazzavilleZones = {
  // Zone à 1 000 F (sud et centre)
  'Makélékélé': LatLng(-4.2905, 15.2345),
  'Centre sportif': LatLng(-4.2840, 15.2420),
  'Kinsoundi': LatLng(-4.3045, 15.2255),
  'Diata': LatLng(-4.2720, 15.2195),
  'Kingouari': LatLng(-4.2950, 15.2455),
  'Moukoundzi-Ngouaka': LatLng(-4.2880, 15.2205),
  "Château d'eau": LatLng(-4.2745, 15.2340),
  'Barrage': LatLng(-4.2975, 15.2215),
  'Bacongo': LatLng(-4.2805, 15.2560),
  'Mpissa': LatLng(-4.2660, 15.2495),
  'Poto-Poto': LatLng(-4.2560, 15.2720),
  'Centre-ville': LatLng(-4.2685, 15.2830),
  'Moungali': LatLng(-4.2485, 15.2620),
  'O.C.H': LatLng(-4.2425, 15.2560),
  'Plateau des 15 ans': LatLng(-4.2565, 15.2560),
  'Batignolles': LatLng(-4.2425, 15.2705),
  'Moukondo': LatLng(-4.2385, 15.2500),
  'Avenue de la Paix': LatLng(-4.2505, 15.2650),
  'Marché Moungali': LatLng(-4.2470, 15.2600),
  'Académie': LatLng(-4.2600, 15.2780),
  // Zone à 1 500 F (nord)
  'Ouenzé': LatLng(-4.2300, 15.2650),
  'Mapassi': LatLng(-4.2285, 15.2550),
  'Mpila': LatLng(-4.2400, 15.2950),
  'La Tsiémé': LatLng(-4.2250, 15.2795),
  'Talangaï': LatLng(-4.2080, 15.2800),
  'Mikalou': LatLng(-4.2050, 15.2650),
  'Ngamakosso': LatLng(-4.1950, 15.2900),
  'Ma-Mboualé': LatLng(-4.2150, 15.2705),
  'Kanga Mbandz': LatLng(-4.2005, 15.2750),
  'Mfilou': LatLng(-4.2550, 15.2050),
  'Sadelmi': LatLng(-4.2350, 15.2400),
  'La Base': LatLng(-4.2450, 15.2450),
  'Mazala': LatLng(-4.2200, 15.2600),
  'Cité des 17': LatLng(-4.2300, 15.2350),
  'Soprogie': LatLng(-4.2380, 15.2895),
  // Zone à 2 000 F (périphérie)
  'Madibou': LatLng(-4.3100, 15.2050),
  'Mansimou': LatLng(-4.3150, 15.2200),
  'Mafouta': LatLng(-4.2850, 15.1950),
  'Massissia': LatLng(-4.3300, 15.2000),
  'Djiri': LatLng(-4.1700, 15.2700),
  'Ndjiri': LatLng(-4.1700, 15.2700),
  'Massengo': LatLng(-4.1600, 15.2650),
  'Kombo': LatLng(-4.3060, 15.2150),
  'Kintélé': LatLng(-4.1250, 15.3200),
  'Makabandilou': LatLng(-4.1500, 15.2750),
  // Zone à 2 500 F (éloignée)
  'Mayanga': LatLng(-4.3400, 15.1900),
  'Moussosso': LatLng(-4.3350, 15.2100),
  'Mbouono': LatLng(-4.3000, 15.1850),
  'Kombé': LatLng(-4.3500, 15.2000),
  'Kibina': LatLng(-4.3250, 15.1950),
  'Nganga-Lingolo': LatLng(-4.3700, 15.1700),
};

const kPointeNoireCenter = LatLng(-4.7761, 11.8635);

/// Quartiers de Pointe-Noire (centres approximatifs, comme ci-dessus). Doit
/// rester identique à firebase/functions/kitunga/cities.js.
const Map<String, LatLng> kPointeNoireZones = {
  // Zone à 1 000 F (centre)
  'Pointe-Noire Centre': LatLng(-4.7790, 11.8630),
  'Mpita': LatLng(-4.7700, 11.8520),
  'Rex': LatLng(-4.7780, 11.8590),
  'Mbota': LatLng(-4.7870, 11.8590),
  'Songolo': LatLng(-4.7810, 11.8580),
  'Tié-Tié': LatLng(-4.7840, 11.8700),
  'Fond Tié-Tié': LatLng(-4.7890, 11.8660),
  'Foire': LatLng(-4.7960, 11.8640),
  'Mvou-Mvou': LatLng(-4.7950, 11.8700),
  'Lumumba': LatLng(-4.7650, 11.8700),
  // Zone à 1 500 F
  'Loandjili': LatLng(-4.7600, 11.8800),
  'Mongo-Mpoukou': LatLng(-4.7500, 11.8700),
  'Mongo-Kamba': LatLng(-4.7450, 11.8650),
  'Siafoumou': LatLng(-4.7550, 11.8850),
  'Tchimbamba': LatLng(-4.8000, 11.8800),
  'Aéroport': LatLng(-4.8160, 11.8870),
  // Zone à 2 000 F (périphérie)
  'Ngoyo': LatLng(-4.7250, 11.8350),
  'Vindoulou': LatLng(-4.7150, 11.8450),
  'Côte Matève': LatLng(-4.8100, 11.8400),
};

const kCityBrazzaville = 'Brazzaville';
const kCityPointeNoire = 'Pointe-Noire';

/// Villes desservies, dans l'ordre d'affichage (les deux premières mises en
/// avant). Il n'y a pas de champ « ville » en base : elle se déduit du
/// quartier (voir [cityOfZone]).
const kCities = [kCityBrazzaville, kCityPointeNoire];

/// Tous les quartiers, Brazzaville puis Pointe-Noire.
const Map<String, LatLng> kAllZones = {
  ...kBrazzavilleZones,
  ...kPointeNoireZones,
};

/// Ville d'un quartier, ou null si le quartier est vide ou inconnu.
String? cityOfZone(String? zone) {
  if (zone == null) return null;
  if (kPointeNoireZones.containsKey(zone)) return kCityPointeNoire;
  if (kBrazzavilleZones.containsKey(zone)) return kCityBrazzaville;
  return null;
}

/// Quartiers d'une ville, triés par nom.
List<String> zonesOfCity(String? city) {
  final zones = switch (city) {
    kCityPointeNoire => kPointeNoireZones,
    kCityBrazzaville => kBrazzavilleZones,
    _ => kAllZones,
  };
  return zones.keys.toList()..sort();
}

/// Centre d'une ville (Brazzaville par défaut).
LatLng cityCenter(String? city) =>
    city == kCityPointeNoire ? kPointeNoireCenter : kBrazzavilleCenter;

/// Nom comparable : minuscules, sans accents ni ponctuation.
String zoneKey(String v) => v
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ùûü]'), 'u')
    .replaceAll('ç', 'c')
    .replaceAll(RegExp('[^a-z0-9]'), '');

final Map<String, ({String name, LatLng point})> _byKey = {
  for (final e in kAllZones.entries)
    zoneKey(e.key): (name: e.key, point: e.value),
};

/// Position d'une zone saisie (null si inconnue).
({String name, LatLng point})? zonePosition(String zone) =>
    _byKey[zoneKey(zone)];

/// Ville où se trouve une position GPS (null hors Brazzaville et
/// Pointe-Noire). Mêmes limites que le serveur (`cities.js`).
String? cityOfLatLng(double lat, double lng) {
  if (lat >= -4.6 && lat <= -3.9 && lng >= 14.9 && lng <= 15.6) {
    return kCityBrazzaville;
  }
  if (lat >= -5.0 && lat <= -4.5 && lng >= 11.6 && lng <= 12.1) {
    return kCityPointeNoire;
  }
  return null;
}

/// Quartier le plus proche d'une position GPS, dans la même ville, à
/// [maxKm] au plus (6 km comme le serveur). Null si aucun.
String? nearestZoneOf(double lat, double lng, {double maxKm = 6}) {
  final city = cityOfLatLng(lat, lng);
  if (city == null) return null;
  const dist = Distance();
  final here = LatLng(lat, lng);
  String? best;
  var bestKm = double.infinity;
  for (final e in kAllZones.entries) {
    if (cityOfZone(e.key) != city) continue;
    final km = dist.as(LengthUnit.Meter, here, e.value) / 1000;
    if (km < bestKm) {
      best = e.key;
      bestKm = km;
    }
  }
  return bestKm <= maxKm ? best : null;
}
