import 'package:flutter/foundation.dart' show kDebugMode;

/// Mode « administration seulement » du site web (voir [kWebAdminOnly]) : la
/// partie client est réservée à l'application mobile et toute adresse qui
/// n'est pas une page d'administration renvoie vers la connexion admin
/// (/admin). Par défaut, le site sert aussi les clients.
///
/// Ne s'applique qu'au web (voir createRouter) : l'application mobile n'est
/// pas concernée. La page de paiement d'abonnement (abonnement.html) et les
/// liens commerciaux (/r/…) sont servis par l'hébergement, hors application.
const kWebAdminHome = '/admin';

/// Le site web sert aussi la partie CLIENT (catalogue, panier, commandes…),
/// comme l'application mobile ; l'administration reste sur /admin.
///
/// Pour revenir à un site réservé à l'administration, compiler avec
/// `--dart-define=KITUNGA_WEB_ADMIN_ONLY=true`.
const kWebAdminOnly = bool.fromEnvironment('KITUNGA_WEB_ADMIN_ONLY');

/// Vrai quand l'application web affiche la partie client : site public
/// (réglage par défaut) ou lancement local en développement.
const kWebMobilePreview = kDebugMode || !kWebAdminOnly;

/// Pages d'administration autorisées sur le web.
const _webAdminPaths = {
  '/admin',
  '/supervisionDashboard',
  '/commercial',
  '/partenaires',
  '/gestion',
  '/categories',
  '/publicites',
  '/produits',
  '/commercants',
  '/livreurs',
  '/clients',
  '/commandes',
  '/livraisons',
  '/alertes',
  '/zones',
  '/tarif-livraison',
  '/support',
  '/finances',
  '/supervision',
  '/messages',
  '/forgotPassword',
  '/forgotPasswordLink',
};

/// Vrai pour une page de l'administration (écran large, jamais encadrée) ;
/// faux pour le site client et les pages communes (mot de passe oublié).
bool isWebAdminPath(String path) =>
    _webAdminPaths.contains(path) && !path.startsWith('/forgotPassword');

/// Adresse à ouvrir à la place de [uri] sur le web, ou null si elle est permise.
String? webAdminRedirect(Uri uri) {
  final path = uri.path.isEmpty ? '/' : uri.path;
  if (_webAdminPaths.contains(path)) return null;
  // Création d'un partenaire par l'admin (formulaire réservé, gardé par rôle).
  if (path == '/sign' && uri.queryParameters['accessibility'] == 'Admin') {
    return null;
  }
  // Logo et couverture d'un partenaire, juste après sa création.
  if (path == '/addProfile' &&
      (uri.queryParameters['partnerRef'] ?? '').isNotEmpty) {
    return null;
  }
  return kWebAdminHome;
}
