import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'web_admin_only.dart' show isWebAdminPath;

/// À partir de cette largeur, le site web passe en mise en page « ordinateur »
/// (barre de navigation en haut au lieu de la barre du bas du téléphone).
const kWideBreakpoint = 900.0;

/// Largeur maximale du contenu du site client sur grand écran.
const kContentMaxWidth = 1200.0;

/// Écran assez large pour la mise en page ordinateur.
bool kitungaWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kWideBreakpoint;

/// Cadre du site client sur très grand écran : le contenu garde une largeur
/// lisible, centré, avec un fond neutre de chaque côté. Sur téléphone, tablette
/// et petit ordinateur il ne change rien. L'administration (pages à écran
/// large) n'est jamais encadrée.
class KitungaWebFrame extends StatelessWidget {
  const KitungaWebFrame({
    super.key,
    required this.path,
    required this.child,
    this.enabled = kIsWeb,
  });

  /// Chemin de la page affichée (ex. /home, /admin).
  final String path;
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled || isWebAdminPath(path)) return child;
    final mq = MediaQuery.of(context);
    if (mq.size.width <= kContentMaxWidth + 48) return child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xFF0A0D10) : const Color(0xFFECECEC),
      child: Center(
        child: SizedBox(
          width: kContentMaxWidth,
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(dark ? 0.5 : 0.10),
                  blurRadius: 24,
                ),
              ],
            ),
            // Les pages mesurent la largeur du cadre, pas celle de la fenêtre.
            child: MediaQuery(
              data: mq.copyWith(size: Size(kContentMaxWidth, mq.size.height)),
              child: ClipRect(child: child),
            ),
          ),
        ),
      ),
    );
  }
}
