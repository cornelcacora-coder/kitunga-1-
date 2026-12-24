import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/flutter_flow_util.dart';

/// Visiteur qui commande sans créer de compte : le commerçant et le livreur
/// ont besoin de son nom et de son téléphone. Enregistrés sur son profil
/// invité (User.display_name, User.phone_number).

/// Numéro congolais normalisé « +242… », ou null s'il est invalide.
String? kitungaNormalizePhone(String raw) {
  var p = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (p.startsWith('00242')) p = p.substring(2);
  if (!p.startsWith('242')) {
    if (p.startsWith('0') && p.length == 9) {
      p = '242$p';
    } else if (p.length == 8) {
      p = '2420$p';
    } else if (p.isNotEmpty) {
      p = '242$p';
    }
  }
  return p.length >= 11 && p.length <= 13 ? '+$p' : null;
}

/// Vrai si le visiteur doit encore donner nom et téléphone.
bool kitungaGuestNeedsContact() {
  final role = valueOrDefault(currentUserDocument?.role, '');
  if (role != 'Guest') return false;
  return currentUserDisplayName.trim().isEmpty ||
      valueOrDefault(currentUserDocument?.phoneNumber, '').trim().isEmpty;
}

/// Demande nom et téléphone au visiteur (une seule fois) et les enregistre.
/// Renvoie faux s'il renonce.
Future<bool> kitungaEnsureGuestContact(BuildContext context) async {
  if (!kitungaGuestNeedsContact()) return true;
  final name = TextEditingController(text: currentUserDisplayName.trim());
  final phone = TextEditingController(
      text: valueOrDefault(currentUserDocument?.phoneNumber, ''));
  final form = GlobalKey<FormState>();
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Vos coordonnées',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
      content: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Sans compte, le commerçant et le livreur ont besoin '
                'de votre nom et de votre numéro pour vous joindre.'),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('guest-name'),
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Votre nom'),
              validator: (v) =>
                  (v ?? '').trim().length < 2 ? 'Indiquez votre nom' : null,
            ),
            TextFormField(
              key: const ValueKey('guest-phone'),
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  labelText: 'Votre téléphone', hintText: '06 123 45 67'),
              validator: (v) => kitungaNormalizePhone(v ?? '') == null
                  ? 'Numéro invalide'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Annuler')),
        FilledButton(
          key: const ValueKey('guest-save'),
          onPressed: () {
            if (form.currentState!.validate()) Navigator.pop(c, true);
          },
          child: const Text('Continuer'),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  await currentUserReference!.update({
    'display_name': name.text.trim(),
    'phone_number': kitungaNormalizePhone(phone.text)!,
  });
  return true;
}
