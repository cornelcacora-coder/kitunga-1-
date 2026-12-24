import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kitunga/noc/sales/sales_common.dart';
import 'package:kitunga/noc/sales/sales_signups_tab.dart';

/// Onglet « Inscriptions » : clients inscrits par commercial, par jour,
/// semaine et mois (admin et partenaire).
void main() {
  final calls = <String>[];
  Map<String, dynamic> signups() => {
        'starts': {
          'today': '2026-12-22T23:00:00Z',
          'week': '2026-12-20T23:00:00Z',
          'month': '2026-11-30T23:00:00Z',
        },
        'totals': {'today': 2, 'week': 3, 'month': 4, 'total': 5},
        'installTotals': {'today': 3, 'week': 4, 'month': 6, 'total': 7},
        'subscribedTotals': {'today': 0, 'week': 1, 'month': 1, 'total': 1},
        'days': [
          for (var i = 0; i < 14; i++)
            {
              'day': '2026-12-${(23 - i).toString().padLeft(2, '0')}',
              'count': i == 0 ? 2 : 0
            },
        ],
        'agents': [
          {
            'uid': 'a1',
            'agentCode': 'KTG001',
            'displayName': 'Alice Mabiala',
            'status': 'active',
            'counts': {'today': 1, 'week': 2, 'month': 3, 'total': 4},
            'installs': {'today': 2, 'week': 3, 'month': 4, 'total': 5},
            'subscribed': {'today': 0, 'week': 1, 'month': 1, 'total': 1},
            'pending': [
              {
                'at': '2026-12-23T09:30:00Z',
                'source': 'install_referrer',
                'registered': false
              },
              {
                'at': '2026-12-10T09:30:00Z',
                'source': 'manual',
                'registered': false
              },
            ],
            'clients': [
              {
                'name': 'Jo L.',
                'signedUpAt': '2026-12-23T08:00:00Z',
                'subscribed': false
              },
              {
                'name': 'Ann M.',
                'signedUpAt': '2026-12-21T08:00:00Z',
                'subscribed': true
              },
              {
                'name': 'Old K.',
                'signedUpAt': '2026-12-02T08:00:00Z',
                'subscribed': false
              },
              {
                'name': 'Prev P.',
                'signedUpAt': '2026-11-20T08:00:00Z',
                'subscribed': false
              },
            ]
          },
          {
            'uid': 'a2',
            'agentCode': 'KTG002',
            'displayName': 'Bob',
            'status': 'active',
            'counts': {'today': 1, 'week': 1, 'month': 1, 'total': 1},
            'clients': [
              {
                'name': 'Zed Z.',
                'signedUpAt': '2026-12-23T09:00:00Z',
                'subscribed': false
              },
            ]
          },
        ],
        'truncated': false,
      };

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('fr');
    salesBackendOverride = (function, data) async {
      calls.add(function);
      return data['view'] == 'signups' ? signups() : {};
    };
  });

  test('clients d\'une période', () {
    final clients = [
      {'name': 'a', 'signedUpAt': '2026-12-23T08:00:00Z'},
      {'name': 'b', 'signedUpAt': '2026-12-01T08:00:00Z'},
    ];
    expect(signupsInPeriod(clients, DateTime.utc(2026, 12, 22, 23)).length, 1);
    expect(signupsInPeriod(clients, null).length, 2);
  });

  testWidgets('chaque commercial avec ses clients, par période',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('fr'),
      supportedLocales: [Locale('fr')],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: SalesSignupsTab()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Alice Mabiala'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);
    // Par défaut : ce mois. Entonnoir : installés, inscrits, abonnés.
    String t(String k) =>
        tester.widget<Text>(find.byKey(ValueKey(k))).data ?? '';
    expect(t('funnel-installs'), '6');
    expect(t('funnel-signups'), '4');
    expect(t('funnel-subscribed'), '1');
    expect(find.text('Installés 4 · Inscrits 3 · Abonnés 1'), findsOneWidget);
    expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('signups-count-a1')))
            .data,
        '3');
    expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('signups-total-today')))
            .data,
        '2');
    await tester.tap(find.byKey(const ValueKey('signups-period-today')));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('signups-count-a1')))
            .data,
        '1');
    // Déplier : seuls les clients du jour.
    await tester.tap(find.text('Alice Mabiala'));
    await tester.pumpAndSettle();
    expect(find.text('Jo L.'), findsOneWidget);
    expect(find.text('Ann M.'), findsNothing);
    // Installés pas encore inscrits : seulement ceux du jour.
    expect(find.byKey(const ValueKey('pending-install')), findsOneWidget);
    expect(find.textContaining('via le lien (Google Play)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('signups-period-all')));
    await tester.pumpAndSettle();
    expect(find.text('Prev P.'), findsOneWidget);
    expect(find.byKey(const ValueKey('pending-install')), findsNWidgets(2));
    expect(find.textContaining('code saisi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('partenaire : fonction dédiée à ses commerciaux', (tester) async {
    calls.clear();
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('fr'),
      supportedLocales: [Locale('fr')],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: SalesSignupsTab(forPartner: true)),
    ));
    await tester.pumpAndSettle();
    expect(calls, ['kitungaPartnerTeam']);
    expect(find.text('Alice Mabiala'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
