import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kitunga/sales/referral_qr.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('le QR imprimable se génère en PDF valide', () async {
    final bytes =
        await buildReferralQrPdf(code: 'KTG001-X7P9', agentName: 'Jean Mpassi');
    expect(bytes.length, greaterThan(5000));
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  test('sans nom de commercial', () async {
    final bytes = await buildReferralQrPdf(code: 'KTG001-X7P9');
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });
}
