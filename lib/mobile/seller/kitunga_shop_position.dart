import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/backend/backend.dart';
import '/backend/server_payment.dart' show ServerPaymentException;
import '/flutter_flow/flutter_flow_theme.dart';
import '/mobile/components/delivery/kitunga_exact_point.dart'
    show readExactPoint;
import 'kitunga_seller_actions.dart' show sellerCall;

/// Position du commerce : demandée au vendeur tant qu'elle n'est pas
/// enregistrée. Elle sert à calculer la distance de livraison, donc le prix,
/// et indique aux livreurs où collecter les commandes.

/// Le commerce a-t-il une position exacte ?
bool shopHasPoint(UserRecord shop) {
  final p = shop.snapshotData['shop_point'];
  return p is Map && p['lat'] is num && p['lng'] is num;
}

/// Lit la position du téléphone (le vendeur est dans son commerce) et
/// l'enregistre. Renvoie un message d'erreur, ou null si c'est fait.
Future<String?> saveShopPositionFromPhone() async {
  final r = await readExactPoint();
  if (r.point == null) return r.error ?? 'Position introuvable.';
  try {
    await sellerCall('kitungaSellerSetLocation', r.point!);
    return null;
  } on ServerPaymentException catch (e) {
    return e.message;
  } catch (_) {
    return 'Connexion impossible. Réessayez.';
  }
}

/// Une seule fenêtre par ouverture de l'application.
bool _askedThisSession = false;

/// Encadré de l'accueil vendeur : « Enregistrez la position de votre
/// commerce ». S'ouvre aussi en fenêtre à la première visite de la session.
class ShopPositionCard extends StatefulWidget {
  const ShopPositionCard({super.key});

  @override
  State<ShopPositionCard> createState() => _ShopPositionCardState();
}

class _ShopPositionCardState extends State<ShopPositionCard> {
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_askedThisSession) return;
    _askedThisSession = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Où se trouve votre commerce ?',
              style: GoogleFonts.poppins(
                  fontSize: 17, fontWeight: FontWeight.w600)),
          content: Text(
              'Placez-vous dans votre commerce, puis enregistrez votre '
              'position. Elle sert à calculer la distance de livraison, donc '
              'le prix pour vos clients, et indique aux livreurs où collecter '
              'les commandes.',
              style: GoogleFonts.poppins(fontSize: 13.5, height: 1.45)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Plus tard')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFE51A1A)),
                child: const Text('Enregistrer ma position')),
          ],
        ),
      );
      if (go == true && mounted) await _save();
    });
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await saveShopPositionFromPhone();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
    if (err == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Position du commerce enregistrée.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    const orange = Color(0xFFE8821A);
    return Container(
      key: const ValueKey('shop-position-card'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: orange.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: orange.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.location_on_rounded, color: orange),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Enregistrez la position de votre commerce',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: theme.primaryText)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(
              'Sans elle, le prix de livraison n\'est qu\'une estimation et les '
              'livreurs ne savent pas où collecter. Faites-le depuis votre '
              'commerce.',
              style: GoogleFonts.poppins(
                  fontSize: 12.5, color: theme.secondaryText, height: 1.4)),
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(_error!,
                style: GoogleFonts.poppins(fontSize: 12.5, color: theme.error)),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _busy ? null : _save,
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE51A1A),
                  padding: const EdgeInsets.symmetric(vertical: 12)),
              icon: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.my_location_rounded, size: 18),
              label: const Text('Enregistrer ma position'),
            ),
          ),
        ],
      ),
    );
  }
}
