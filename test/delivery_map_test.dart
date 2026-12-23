import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kitunga/mobile/components/delivery/kitunga_delivery_map.dart';
import 'package:latlong2/latlong.dart' as ll;

/// Carte de livraison du panier : commerce, client en direct, distance.
void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    deliveryMapTestMode = true;
  });

  test('distance à vol d\'oiseau', () {
    final km = straightKm(
        const ll.LatLng(-4.27, 15.27), const ll.LatLng(-4.27, 15.28));
    expect(km, closeTo(1.1, 0.1));
  });

  testWidgets('suit les déplacements du client et affiche la distance',
      (tester) async {
    final moves = StreamController<ll.LatLng>();
    deliveryMapPositionOverride = () => moves.stream;
    addTearDown(() {
      deliveryMapPositionOverride = null;
      moves.close();
    });
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: KitungaDeliveryMap(
      shopName: 'Chez Mado',
      shopPoint: ll.LatLng(-4.27, 15.27),
      deliveryZone: 'Bacongo',
      routeKm: 2.4,
    )))));
    // Avant toute position : distance depuis le centre du quartier choisi.
    expect(find.textContaining('Le point choisi est à'), findsOneWidget);
    moves.add(const ll.LatLng(-4.27, 15.28));
    await tester.pump();
    final text = tester
        .widget<Text>(find.byKey(const ValueKey('delivery-map-distance')))
        .data!;
    expect(text, contains('Vous êtes à 1,1 km de Chez Mado'));
    expect(text, contains('route 2,4 km'));
    // Il se déplace : la distance suit.
    moves.add(const ll.LatLng(-4.27, 15.2705));
    await tester.pump();
    await tester.pump();
    expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('delivery-map-distance')))
            .data!,
        contains('Vous êtes à 56 m'));
  });

  testWidgets('sans commerce localisable, rien n\'est affiché', (tester) async {
    deliveryMapPositionOverride = () => const Stream.empty();
    addTearDown(() => deliveryMapPositionOverride = null);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: KitungaDeliveryMap(shopName: '', shopZone: 'inconnu'))));
    expect(find.byKey(const ValueKey('delivery-map')), findsNothing);
  });
}
