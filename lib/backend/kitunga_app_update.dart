import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '/backend/server_payment.dart';

/// Notification de mise à jour : compare la version installée à celles que
/// l'équipe publie (fonction kitungaAppVersion) et propose d'ouvrir Google
/// Play ou l'App Store.

/// Vrai si la version [a] est strictement plus ancienne que [b]
/// (« 2.0.5+9 » : le numéro de build est ignoré ; version illisible = pas
/// plus ancienne).
bool kitungaVersionIsOlder(String a, String b) {
  List<int>? parse(String v) {
    final core = v.trim().split('+').first;
    if (!RegExp(r'^\d+(\.\d+){0,2}$').hasMatch(core)) return null;
    final p = core.split('.').map(int.parse).toList();
    while (p.length < 3) {
      p.add(0);
    }
    return p;
  }

  final x = parse(a);
  final y = parse(b);
  if (x == null || y == null) return false;
  for (var i = 0; i < 3; i++) {
    if (x[i] != y[i]) return x[i] < y[i];
  }
  return false;
}

class KitungaAppUpdate {
  KitungaAppUpdate._();

  /// Une seule vérification par lancement de l'application.
  static bool _checked = false;

  /// Remplace le serveur dans les tests.
  @visibleForTesting
  static Future<Map<String, dynamic>> Function()? fetchOverride;

  static const _askedKey = 'kitunga_update_asked';

  /// À appeler après l'ouverture de l'accueil : n'affiche rien si l'app est
  /// à jour, sur le web ou sans réseau.
  static Future<void> checkAndPrompt(BuildContext context) async {
    if (_checked || kIsWeb) return;
    _checked = true;
    try {
      final android = defaultTargetPlatform == TargetPlatform.android;
      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      if (!android && !ios) return;

      final current = (await PackageInfo.fromPlatform()).version;
      final res = await (fetchOverride?.call() ??
          kitungaCallPublicFunction('kitungaAppVersion', const {}));
      final store =
          Map<String, dynamic>.from((res[android ? 'android' : 'ios'] ?? {}) as Map);
      final latest = '${store['latest'] ?? ''}';
      final min = '${store['min'] ?? ''}';
      final link = '${store['url'] ?? ''}';
      final message = '${res['message'] ?? ''}'.trim();

      final forced = min.isNotEmpty && kitungaVersionIsOlder(current, min);
      final available =
          latest.isNotEmpty && kitungaVersionIsOlder(current, latest);
      if (!forced && !available) return;

      // Mise à jour facultative : une seule fois par jour et par version.
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final stamp = '$latest|$today';
      if (!forced && prefs.getString(_askedKey) == stamp) return;
      if (!context.mounted) return;
      if (!forced) await prefs.setString(_askedKey, stamp);

      await showDialog<void>(
        context: context,
        barrierDismissible: !forced,
        builder: (ctx) => PopScope(
          canPop: !forced,
          child: AlertDialog(
            title: Text(forced
                ? 'Mise à jour nécessaire'
                : 'Nouvelle version disponible'),
            content: Text(message.isNotEmpty
                ? message
                : forced
                    ? 'Cette version de Kitunga n\'est plus prise en charge. '
                        'Mettez l\'application à jour pour continuer.'
                    : 'La version $latest de Kitunga est disponible, avec '
                        'des améliorations et des corrections.'),
            actions: [
              if (!forced)
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Plus tard'),
                ),
              if (link.isNotEmpty)
                FilledButton(
                  onPressed: () async {
                    await launchUrl(Uri.parse(link),
                        mode: LaunchMode.externalApplication);
                    if (!forced && ctx.mounted) Navigator.pop(ctx);
                  },
                  style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE51A1A)),
                  child: Text(android ? 'Ouvrir Google Play' : 'Ouvrir l\'App Store'),
                ),
            ],
          ),
        ),
      );
    } catch (_) {
      // Hors ligne ou service indisponible : on réessaiera au prochain lancement.
    }
  }
}
