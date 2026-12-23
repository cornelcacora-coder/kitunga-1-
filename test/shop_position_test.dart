import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kitunga/backend/backend.dart';
import 'package:kitunga/mobile/components/delivery/kitunga_exact_point.dart';
import 'package:kitunga/mobile/seller/kitunga_seller_actions.dart';
import 'package:kitunga/mobile/seller/kitunga_shop_position.dart';

// ignore: subtype_of_sealed_class
class _Ref extends Fake implements DocumentReference<Map<String, dynamic>> {
  @override
  String get path => 'User/shop';
  @override
  String get id => 'shop';
}

UserRecord _shop(Map<String, dynamic> extra) => UserRecord.getDocumentFromData(
    {'display_name': 'Chez Mado', 'role': 'Seller', ...extra}, _Ref());

/// Position du commerce : demandée à l'ouverture, enregistrée par le serveur.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('le commerce a-t-il une position ?', () {
    expect(shopHasPoint(_shop({})), isFalse);
    expect(
        shopHasPoint(_shop({
          'shop_point': {'lat': -4.27}
        })),
        isFalse);
    expect(
        shopHasPoint(_shop({
          'shop_point': {'lat': -4.27, 'lng': 15.27}
        })),
        isTrue);
  });

  testWidgets('demande à l\'ouverture, puis enregistre la position',
      (tester) async {
    final calls = <(String, Map<String, dynamic>)>[];
    sellerBackendOverride = (n, d) async {
      calls.add((n, d));
      return {'point': d};
    };
    exactPointOverride =
        () async => (lat: -4.2685, lng: 15.2830, accuracy: 9.0);
    addTearDown(() {
      sellerBackendOverride = null;
      exactPointOverride = null;
    });
    await tester.pumpWidget(const MaterialApp(
        home:
            Scaffold(body: SingleChildScrollView(child: ShopPositionCard()))));
    await tester.pumpAndSettle();
    // Fenêtre de demande.
    expect(find.text('Où se trouve votre commerce ?'), findsOneWidget);
    await tester
        .tap(find.widgetWithText(FilledButton, 'Enregistrer ma position').last);
    await tester.pumpAndSettle();
    expect(calls.length, 1);
    expect(calls.single.$1, 'kitungaSellerSetLocation');
    expect(calls.single.$2['lat'], -4.2685);
    expect(find.text('Position du commerce enregistrée.'), findsOneWidget);
  });

  testWidgets('position refusée ou hors zone : message, rien d\'enregistré',
      (tester) async {
    final calls = <String>[];
    sellerBackendOverride = (n, d) async {
      calls.add(n);
      return {};
    };
    exactPointOverride = () async => (lat: 48.85, lng: 2.35, accuracy: 5.0);
    addTearDown(() {
      sellerBackendOverride = null;
      exactPointOverride = null;
    });
    await tester.pumpWidget(const MaterialApp(
        home:
            Scaffold(body: SingleChildScrollView(child: ShopPositionCard()))));
    await tester.pumpAndSettle(); // pas de nouvelle fenêtre : déjà demandée
    await tester
        .tap(find.widgetWithText(FilledButton, 'Enregistrer ma position'));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    expect(find.textContaining('hors de Brazzaville'), findsOneWidget);
  });
}
