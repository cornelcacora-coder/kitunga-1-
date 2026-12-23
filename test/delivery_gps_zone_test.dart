import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kitunga/mobile/components/delivery/kitunga_exact_point.dart';
import 'package:kitunga/noc/admin/brazzaville_zones.dart';

/// Le client donne sa position GPS : le quartier s'en déduit.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('quartier le plus proche d\'une position GPS', () {
    final bacongo = kBrazzavilleZones['Bacongo']!;
    expect(nearestZoneOf(bacongo.latitude, bacongo.longitude), 'Bacongo');
    final poto = kPointeNoireZones.entries.first;
    expect(nearestZoneOf(poto.value.latitude, poto.value.longitude), poto.key);
    expect(cityOfZone(nearestZoneOf(poto.value.latitude, poto.value.longitude)),
        kCityPointeNoire);
  });

  test('hors des villes desservies : aucun quartier', () {
    expect(nearestZoneOf(48.85, 2.35), isNull); // Paris
    expect(cityOfLatLng(48.85, 2.35), isNull);
    expect(cityOfLatLng(-4.27, 15.27), kCityBrazzaville);
    expect(cityOfLatLng(-4.78, 11.86), kCityPointeNoire);
    // Trop loin de tout quartier connu mais dans la ville : pas de quartier.
    expect(nearestZoneOf(-4.27, 15.27, maxKm: 0.001), isNull);
  });

  testWidgets('localisation automatique à l\'affichage', (tester) async {
    Map<String, double>? point;
    exactPointOverride = () async => (lat: -4.2930, lng: 15.2560, accuracy: 12.0);
    addTearDown(() => exactPointOverride = null);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (c, set) => KitungaExactPointButton(
              point: point,
              autoLocate: true,
              onChanged: (p) => set(() => point = p)),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(point, {'lat': -4.2930, 'lng': 15.2560});
    expect(find.text('Position exacte enregistrée'), findsOneWidget);
  });
}
