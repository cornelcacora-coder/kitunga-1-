import 'package:flutter_test/flutter_test.dart';
import 'package:kitunga/backend/kitunga_guest_contact.dart';

/// Visiteur qui commande sans compte : numéro de téléphone normalisé.
void main() {
  test('numéros congolais normalisés', () {
    expect(kitungaNormalizePhone('06 123 45 67'), '+242061234567');
    expect(kitungaNormalizePhone('061234567'), '+242061234567');
    expect(kitungaNormalizePhone('61234567'), '+242061234567');
    expect(kitungaNormalizePhone('+242 06 123 45 67'), '+242061234567');
    expect(kitungaNormalizePhone('00242061234567'), '+242061234567');
  });

  test('numéros invalides refusés', () {
    expect(kitungaNormalizePhone(''), isNull);
    expect(kitungaNormalizePhone('123'), isNull);
    expect(kitungaNormalizePhone('abc'), isNull);
  });
}
