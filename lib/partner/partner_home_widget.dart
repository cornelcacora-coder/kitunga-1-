import 'package:flutter/material.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/noc/sales/sales_common.dart';
import '/noc/sales/sales_signups_tab.dart';

/// Espace du partenaire (rôle Partner) : remplace l'accueil client.
/// Il suit et gère SES commerciaux et SES livreurs, ceux qu'il a fournis à
/// Kitunga. Toutes les données viennent du serveur (kitungaPartnerTeam), qui
/// ne renvoie que celles du partenaire connecté.
class PartnerHomeWidget extends StatefulWidget {
  const PartnerHomeWidget({super.key});

  @override
  State<PartnerHomeWidget> createState() => _PartnerHomeWidgetState();
}

class _PartnerHomeWidgetState extends State<PartnerHomeWidget> {
  late Future<Map<String, dynamic>> _team = _load();

  Future<Map<String, dynamic>> _load() =>
      salesCall('kitungaPartnerTeam', const {});

  void _reload() => setState(() {
        _team = _load();
      });

  Future<void> _signOut() async {
    GoRouter.of(context).prepareAuthEvent();
    await authManager.signOut();
    if (!mounted) return;
    GoRouter.of(context).clearRedirectLocation();
    context.goNamedAuth(IntroWidget.routeName, context.mounted);
  }

  Future<void> _setStatus(
      String kind, Map<String, dynamic> member, String status) async {
    var reason = '';
    if (status == 'suspended') {
      final r = await askText(context, 'Suspendre ${member['displayName']}',
          hint: kind == 'agent'
              ? 'Ses liens ne rapporteront plus de commission.'
              : 'Il ne pourra plus se connecter ni livrer.');
      if (r == null) return;
      reason = r;
    }
    if (!mounted) return;
    final done = await runSalesAction(
        context,
        () => salesCall('kitungaPartnerSetMemberStatus', {
              'kind': kind,
              'targetUid': member['uid'],
              'status': status,
              'reason': reason,
            }),
        status == 'active' ? 'Compte réactivé.' : 'Compte suspendu.');
    if (done) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final name = currentUserDisplayName.trim();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: kSalesSurface,
        appBar: AppBar(
          backgroundColor: kSalesRed,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Espace partenaire',
                  style: salesTitle(17.0).copyWith(color: Colors.white)),
              if (name.isNotEmpty)
                Text(name, style: salesBody(color: Colors.white70, size: 12.0)),
            ],
          ),
          actions: [
            IconButton(
                tooltip: 'Actualiser',
                onPressed: _reload,
                icon: const Icon(Icons.refresh_rounded)),
            IconButton(
                tooltip: 'Se déconnecter',
                onPressed: _signOut,
                icon: const Icon(Icons.logout_rounded)),
          ],
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(icon: Icon(Icons.badge_outlined), text: 'Commerciaux'),
              Tab(icon: Icon(Icons.group_add_outlined), text: 'Inscriptions'),
              Tab(icon: Icon(Icons.two_wheeler_rounded), text: 'Livreurs'),
            ],
          ),
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _team,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(
                  child: CircularProgressIndicator(color: kSalesRed));
            }
            if (snap.hasError) {
              return ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  SalesEmpty(
                    icon: Icons.cloud_off_rounded,
                    title: 'Chargement impossible',
                    text: '${snap.error}',
                    action: TextButton(
                        onPressed: _reload, child: const Text('Réessayer')),
                  ),
                ],
              );
            }
            final agents = listOf(snap.data!['agents']);
            final deliverers = listOf(snap.data!['deliverers']);
            return TabBarView(
              children: [
                _MemberList(
                  empty: const SalesEmpty(
                    icon: Icons.badge_outlined,
                    title: 'Aucun commercial',
                    text: 'Les commerciaux que vous avez fournis à Kitunga '
                        'apparaîtront ici, une fois rattachés à votre compte '
                        'par l\'administrateur.',
                  ),
                  onRefresh: () async => _reload(),
                  members: agents,
                  card: (m) => _AgentCard(
                      agent: m, onStatus: (s) => _setStatus('agent', m, s)),
                ),
                const SalesSignupsTab(forPartner: true),
                _MemberList(
                  empty: const SalesEmpty(
                    icon: Icons.two_wheeler_rounded,
                    title: 'Aucun livreur',
                    text: 'Les livreurs que vous avez fournis à Kitunga '
                        'apparaîtront ici, une fois rattachés à votre compte '
                        'par l\'administrateur.',
                  ),
                  onRefresh: () async => _reload(),
                  members: deliverers,
                  card: (m) => _DelivererCard(
                      deliverer: m,
                      onStatus: (s) => _setStatus('deliverer', m, s)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MemberList extends StatelessWidget {
  const _MemberList({
    required this.members,
    required this.card,
    required this.empty,
    required this.onRefresh,
  });

  final List<Map<String, dynamic>> members;
  final Widget Function(Map<String, dynamic>) card;
  final Widget empty;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: kSalesRed,
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 32.0),
        children: [
          Text(
              members.isEmpty
                  ? ''
                  : '${members.length} ${members.length > 1 ? 'personnes' : 'personne'}'
                      ' dans votre équipe',
              style: salesBody()),
          if (members.isNotEmpty) const SizedBox(height: 10.0),
          if (members.isEmpty) empty,
          for (final m in members) ...[
            card(m),
            const SizedBox(height: 10.0),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(value, style: salesTitle(15.0)),
            const SizedBox(height: 2.0),
            Text(label,
                textAlign: TextAlign.center, style: salesBody(size: 11.0)),
          ],
        ),
      );
}

/// Nom, téléphone, pastille de statut et bouton suspendre / réactiver.
class _MemberHeader extends StatelessWidget {
  const _MemberHeader({
    required this.name,
    required this.subtitle,
    required this.status,
    required this.reason,
    required this.onStatus,
    this.locked = false,
  });

  final String name;
  final String subtitle;
  final String? status;
  final String? reason;
  final ValueChanged<String> onStatus;

  /// Archivé par l'administrateur : le partenaire n'y touche plus.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              backgroundColor: kSalesRed.withValues(alpha: 0.12),
              child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: salesTitle(16.0).copyWith(color: kSalesRed)),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: salesTitle(15.0)),
                  if (subtitle.isNotEmpty)
                    Text(subtitle, style: salesBody(size: 12.0)),
                ],
              ),
            ),
            StatusChip(agentStatus[status]),
          ],
        ),
        if (status == 'suspended' && (reason ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6.0),
            child: Text('Motif : $reason', style: salesBody(size: 12.0)),
          ),
        if (!locked) ...[
          const SizedBox(height: 8.0),
          Align(
            alignment: Alignment.centerRight,
            child: status == 'suspended'
                ? TextButton.icon(
                    onPressed: () => onStatus('active'),
                    icon: const Icon(Icons.play_circle_outline_rounded),
                    label: const Text('Réactiver'))
                : TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: kSalesRed),
                    onPressed: () => onStatus('suspended'),
                    icon: const Icon(Icons.pause_circle_outline_rounded),
                    label: const Text('Suspendre')),
          ),
        ],
      ],
    );
  }
}

class _AgentCard extends StatelessWidget {
  const _AgentCard({required this.agent, required this.onStatus});

  final Map<String, dynamic> agent;
  final ValueChanged<String> onStatus;

  @override
  Widget build(BuildContext context) {
    final money =
        Map<String, dynamic>.from((agent['commissions'] as Map?) ?? const {});
    final waiting = ((money['pending'] as num?) ?? 0) +
        ((money['approved'] as num?) ?? 0) +
        ((money['reserved'] as num?) ?? 0);
    final phone = (agent['phone'] as String?) ?? '';
    final code = (agent['agentCode'] as String?) ?? '';
    return SalesCard(
      child: Column(
        children: [
          _MemberHeader(
            name: (agent['displayName'] as String?) ?? '',
            subtitle: [if (code.isNotEmpty) code, if (phone.isNotEmpty) phone]
                .join(' · '),
            status: agent['status'] as String?,
            reason: agent['statusReason'] as String?,
            locked: agent['status'] == 'archived',
            onStatus: onStatus,
          ),
          const Divider(height: 24.0),
          Row(
            children: [
              _Stat('Inscriptions', '${agent['signups'] ?? 0}'),
              _Stat('Commissions en attente', fcfa(waiting)),
              _Stat('Commissions payées', fcfa(money['paid'] as num?)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DelivererCard extends StatelessWidget {
  const _DelivererCard({required this.deliverer, required this.onStatus});

  final Map<String, dynamic> deliverer;
  final ValueChanged<String> onStatus;

  @override
  Widget build(BuildContext context) {
    return SalesCard(
      child: Column(
        children: [
          _MemberHeader(
            name: (deliverer['displayName'] as String?) ?? '',
            subtitle: (deliverer['phone'] as String?) ?? '',
            status: deliverer['status'] as String?,
            reason: deliverer['statusReason'] as String?,
            onStatus: onStatus,
          ),
          const Divider(height: 24.0),
          Row(
            children: [
              _Stat('Livraisons faites', '${deliverer['delivered'] ?? 0}'),
              _Stat('Solde', fcfa(deliverer['balance'] as num?)),
            ],
          ),
        ],
      ),
    );
  }
}
