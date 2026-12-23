import 'package:flutter/material.dart';

import 'sales_admin_widget.dart';
import 'sales_common.dart';

/// Onglet Partenaires (administrateur seulement) : comptes de suivi en
/// lecture seule du module commercial. Un partenaire voit toutes les
/// opérations des commerciaux mais ne peut rien modifier.
class SalesPartnersTab extends StatefulWidget {
  const SalesPartnersTab({super.key});

  @override
  State<SalesPartnersTab> createState() => _SalesPartnersTabState();
}

class _SalesPartnersTabState extends State<SalesPartnersTab> {
  late Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load() =>
      salesCall('kitungaListSalesPartners', const {});

  void _reload() => setState(() {
        _future = _load();
      });

  Future<void> _create() async {
    final ok = await showDialog<bool>(
        context: context, builder: (_) => const _PartnerForm());
    if (ok == true) _reload();
  }

  Future<void> _setStatus(Map<String, dynamic> partner, String status) async {
    var reason = '';
    if (status == 'suspended') {
      final r = await askText(context, 'Suspendre ${partner['displayName']}',
          hint: 'Le partenaire ne pourra plus se connecter.');
      if (r == null) return;
      reason = r;
    }
    if (!mounted) return;
    final done = await runSalesAction(
        context,
        () => salesCall('kitungaSetSalesPartnerStatus', {
              'partnerUid': partner['uid'],
              'status': status,
              'reason': reason,
            }),
        status == 'active' ? 'Partenaire réactivé.' : 'Partenaire suspendu.');
    if (done) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return SalesPage(
      onRefresh: () async => _reload(),
      children: [
        Row(
          children: [
            Expanded(
                child: Text(
                    'Comptes de suivi : ils consultent toutes les opérations '
                    'des commerciaux, sans pouvoir rien modifier.',
                    style: salesBody())),
            const SizedBox(width: 12.0),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: kSalesRed),
              onPressed: _create,
              icon: const Icon(Icons.handshake_outlined),
              label: const Text('Nouveau partenaire'),
            ),
          ],
        ),
        const SizedBox(height: 16.0),
        SalesLoader(
          future: _future,
          onRetry: _reload,
          builder: (data) {
            final partners = listOf(data['partners']);
            if (partners.isEmpty) {
              return const SalesEmpty(
                icon: Icons.handshake_outlined,
                title: 'Aucun partenaire',
                text: 'Créez un compte partenaire pour lui donner accès au '
                    'suivi des commerciaux.',
              );
            }
            return Column(
              children: [
                for (final p in partners) ...[
                  _PartnerCard(partner: p, onStatus: (s) => _setStatus(p, s)),
                  const SizedBox(height: 10.0),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PartnerCard extends StatelessWidget {
  const _PartnerCard({required this.partner, required this.onStatus});

  final Map<String, dynamic> partner;
  final ValueChanged<String> onStatus;

  @override
  Widget build(BuildContext context) {
    final status = partner['status'] as String?;
    final name = (partner['displayName'] as String?) ?? '';
    final phone = (partner['phone'] as String?) ?? '';
    return SalesCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: kSalesRed.withValues(alpha: 0.12),
            child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: salesTitle(16.0).copyWith(color: kSalesRed)),
          ),
          const SizedBox(width: 14.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(name, style: salesTitle()),
                    StatusChip(agentStatus[status]),
                  ],
                ),
                const SizedBox(height: 4.0),
                Text('${partner['email']}${phone.isEmpty ? '' : ' · +$phone'}',
                    style: salesBody()),
                if (partner['createdAt'] != null)
                  Text('Créé le ${dateFr(partner['createdAt'] as String?)}',
                      style: salesBody()),
                if (partner['statusReason'] != null)
                  Text('Motif : ${partner['statusReason']}',
                      style: salesBody()),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Actions',
            onSelected: onStatus,
            itemBuilder: (_) => [
              if (status == 'active')
                const PopupMenuItem(
                    value: 'suspended', child: Text('Suspendre')),
              if (status != 'active')
                const PopupMenuItem(value: 'active', child: Text('Réactiver')),
            ],
          ),
        ],
      ),
    );
  }
}

/// Création d'un compte partenaire.
class _PartnerForm extends StatefulWidget {
  const _PartnerForm();

  @override
  State<_PartnerForm> createState() => _PartnerFormState();
}

class _PartnerFormState extends State<_PartnerForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final ok = await runSalesAction(
        context,
        () => salesCall('kitungaCreateSalesPartner', {
              'displayName': _name.text.trim(),
              'email': _email.text.trim(),
              'password': _password.text,
              'phone': _phone.text.trim(),
            }),
        'Partenaire créé.');
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context, true);
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nouveau partenaire'),
      content: SizedBox(
        width: 460.0,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                    controller: _name,
                    style: salesFieldStyle(),
                    decoration: salesInput('Nom du partenaire',
                        hint: 'Nom de l\'entreprise'),
                    validator: _required),
                const SizedBox(height: 12.0),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  style: salesFieldStyle(),
                  decoration: salesInput('Adresse e-mail de connexion'),
                  validator: _required,
                ),
                const SizedBox(height: 12.0),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  style: salesFieldStyle(),
                  decoration: salesInput('Mot de passe provisoire',
                      helper: '8 caractères minimum. À transmettre au '
                          'partenaire, qui pourra le changer.'),
                  validator: (v) =>
                      (v ?? '').length < 8 ? '8 caractères minimum' : null,
                ),
                const SizedBox(height: 12.0),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  style: salesFieldStyle(),
                  decoration: salesInput('Téléphone (facultatif)',
                      hint: '06 XXX XX XX'),
                ),
                const SizedBox(height: 14.0),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.visibility_outlined,
                        size: 18.0, color: kSalesMuted),
                    const SizedBox(width: 8.0),
                    Expanded(
                      child: Text(
                          'Accès en lecture seule : commerciaux, campagnes, '
                          'clients, commissions, versements et historique. '
                          'Les coordonnées de paiement des commerciaux sont '
                          'masquées.',
                          style: salesBody(size: 12.5)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Annuler')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kSalesRed),
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Création…' : 'Créer le compte'),
        ),
      ],
    );
  }
}

/// Rattache un commercial ([kind] = 'agent') ou un livreur ([kind] =
/// 'deliverer') à un partenaire, ou le détache. true si modifié.
Future<bool> showAssignPartnerDialog(
  BuildContext context, {
  required String kind,
  required String targetUid,
  required String name,
  String? currentPartnerUid,
}) async {
  final done = await showDialog<bool>(
    context: context,
    builder: (_) => _AssignPartnerDialog(
        kind: kind,
        targetUid: targetUid,
        name: name,
        currentPartnerUid: currentPartnerUid),
  );
  return done == true;
}

class _AssignPartnerDialog extends StatefulWidget {
  const _AssignPartnerDialog({
    required this.kind,
    required this.targetUid,
    required this.name,
    this.currentPartnerUid,
  });

  final String kind;
  final String targetUid;
  final String name;
  final String? currentPartnerUid;

  @override
  State<_AssignPartnerDialog> createState() => _AssignPartnerDialogState();
}

class _AssignPartnerDialogState extends State<_AssignPartnerDialog> {
  late final Future<Map<String, dynamic>> _partners =
      salesCall('kitungaListSalesPartners', const {});
  late String _selected = widget.currentPartnerUid ?? '';
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await runSalesAction(
        context,
        () => salesCall('kitungaAssignToPartner', {
              'kind': widget.kind,
              'targetUid': widget.targetUid,
              'partnerUid': _selected,
            }),
        _selected.isEmpty ? 'Rattachement retiré.' : 'Rattaché au partenaire.');
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Partenaire de ${widget.name}'),
      content: SizedBox(
        width: 380.0,
        child: FutureBuilder<Map<String, dynamic>>(
          future: _partners,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const SizedBox(
                  height: 80.0,
                  child: Center(
                      child: CircularProgressIndicator(color: kSalesRed)));
            }
            if (snap.hasError) {
              return Text('${snap.error}', style: salesBody());
            }
            final partners = listOf(snap.data!['partners'])
                .where((p) => p['status'] == 'active' || p['uid'] == _selected)
                .toList();
            final known = partners.any((p) => p['uid'] == _selected);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    widget.kind == 'agent'
                        ? 'Le partenaire pourra suivre ce commercial et le '
                            'suspendre ou le réactiver.'
                        : 'Le partenaire pourra suivre ce livreur et le '
                            'suspendre ou le réactiver.',
                    style: salesBody(size: 12.5)),
                const SizedBox(height: 14.0),
                DropdownButtonFormField<String>(
                  initialValue: known ? _selected : '',
                  isExpanded: true,
                  decoration: const InputDecoration(
                      labelText: 'Partenaire', border: OutlineInputBorder()),
                  items: [
                    const DropdownMenuItem(
                        value: '', child: Text('Aucun (Kitunga)')),
                    for (final p in partners)
                      DropdownMenuItem(
                          value: p['uid'] as String,
                          child: Text('${p['displayName']}')),
                  ],
                  onChanged: _saving
                      ? null
                      : (v) => setState(() => _selected = v ?? ''),
                ),
                if (partners.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10.0),
                    child: Text(
                        'Aucun partenaire actif : créez-en un dans '
                        '« Suivi des partenaires ».',
                        style: salesBody(size: 12.5)),
                  ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context, false),
            child: const Text('Annuler')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kSalesRed),
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
        ),
      ],
    );
  }
}
