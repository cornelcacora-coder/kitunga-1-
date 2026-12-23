import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '/backend/schema/user_record.dart';
import '/noc/admin/brazzaville_zones.dart'
    show cityOfZone, kCities, kCityBrazzaville, zonesOfCity;

/// Ville (et, facultativement, quartier) du client, choisies depuis l'accueil
/// et mémorisées sur l'appareil. Elles servent à présenter d'abord les
/// commerces proches : ceux du même quartier, puis ceux de la même ville.
///
/// La ville d'un commerce se déduit de son quartier (`shop_zone`).
class KitungaLocationStore extends ChangeNotifier {
  KitungaLocationStore._();
  static final instance = KitungaLocationStore._();

  static const _cityKey = 'kitunga_home_city';
  static const _zoneKey = 'kitunga_home_zone';

  String? _city;
  String? _zone;
  bool _loaded = false;

  /// Ville choisie, ou null (« Toutes les villes »).
  String? get city => _city;

  /// Quartier choisi dans cette ville, ou null (toute la ville).
  String? get zone => _zone;

  /// Villes proposées : Brazzaville et Pointe-Noire en premier.
  static List<String> get cities => kCities;

  /// Quartiers d'une ville, triés par nom.
  static List<String> zonesIn(String city) => zonesOfCity(city);

  /// Charge la position mémorisée (une seule fois).
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final zone = prefs.getString(_zoneKey);
      final city = prefs.getString(_cityKey) ?? cityOfZone(zone);
      if (city != null && kCities.contains(city)) {
        _city = city;
        _zone = cityOfZone(zone) == city ? zone : null;
        notifyListeners();
      }
    } catch (_) {
      // Stockage indisponible : on continue sans position mémorisée.
    }
  }

  /// Enregistre la position. [city] null = toutes les villes ; [zone] doit
  /// appartenir à [city].
  Future<void> setLocation(String? city, [String? zone]) async {
    final nextCity = city != null && kCities.contains(city) ? city : null;
    final nextZone =
        nextCity != null && cityOfZone(zone) == nextCity ? zone : null;
    if (nextCity == _city && nextZone == _zone) return;
    _city = nextCity;
    _zone = nextZone;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (nextCity == null) {
        await prefs.remove(_cityKey);
      } else {
        await prefs.setString(_cityKey, nextCity);
      }
      if (nextZone == null) {
        await prefs.remove(_zoneKey);
      } else {
        await prefs.setString(_zoneKey, nextZone);
      }
    } catch (_) {}
  }

  /// Texte de la puce de l'accueil.
  String get label => _zone != null
      ? '$_city · $_zone'
      : (_city ?? 'Choisir ma ville');
}

/// Quartier d'un commerce ('' si le vendeur ne l'a pas renseigné).
String kitungaShopZone(UserRecord shop) =>
    '${shop.snapshotData['shop_zone'] ?? ''}'.trim();

/// Ville d'un commerce, déduite de son quartier. Un commerce sans quartier
/// est considéré à Brazzaville (ancien comportement de l'application).
String kitungaShopCity(UserRecord shop) =>
    cityOfZone(kitungaShopZone(shop)) ?? kCityBrazzaville;

/// Le commerce est-il dans la ville choisie ?
bool kitungaInCity(UserRecord shop, String? city) =>
    city != null && kitungaShopCity(shop) == city;

/// 2 : même quartier, 1 : même ville, 0 : ailleurs (ou aucun choix).
int kitungaProximity(UserRecord shop, String? city, String? zone) {
  if (city == null) return 0;
  if (zone != null && kitungaShopZone(shop) == zone) return 2;
  return kitungaShopCity(shop) == city ? 1 : 0;
}

/// Même liste, commerces les plus proches en premier : quartier du client,
/// puis sa ville, puis le reste. L'ordre d'origine est conservé à
/// l'intérieur de chaque groupe.
List<UserRecord> kitungaNearbyFirst(
    List<UserRecord> shops, String? city, String? zone) {
  if (city == null) return shops;
  return [
    for (final level in const [2, 1, 0])
      ...shops.where((s) => kitungaProximity(s, city, zone) == level),
  ];
}
