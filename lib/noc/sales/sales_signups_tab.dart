import 'package:flutter/material.dart';

import 'sales_admin_widget.dart';
import 'sales_common.dart';

/// Onglet « Inscriptions » (admin et partenaire, lecture seule) : pour chaque
/// commercial, les clients inscrits avec son code, par jour, semaine et mois.
class SalesSignupsTab extends StatefulWidget {
  const SalesSignupsTab({super.key, this.forPartner = false});

  /// Espace du partenaire : seulement SES commerciaux (fonction dédiée).
  final bool forPartner;

  @override
  State<SalesSignupsTab> createState() => _SalesSignupsTabState();
}

class _SalesSignupsTabState extends State<SalesSignupsTab> {
  Future<Map<String, dynamic>> _load() => widget.forPartner
      ? salesCall('kitungaPartnerTeam', const {'view': 'signups'})
      : salesQuery('signups');

  late Future<Map<String, dynamic>> _future = _load();
  String _period = 'month'; // today | week | month | all

  void _reload() => setState(() {
        _future = _load();
      });

  static const _labels = {
    'today': 'Aujourd\'hui',
    'week': 'Cette semaine',
    'month': 'Ce mois',
    'all': 'Depuis le début',
  };

  @override
  Widget build(BuildContext context) {
    return SalesPage(
      onRefresh: () async => _reload(),
      children: [
        Text('Clients inscrits avec le code de chaque commercial',
            style: salesBody()),
        const SizedBox(height: 12.0),
        Wrap(spacing: 8.0, runSpacing: 8.0, children: [
          for (final e in _labels.entries)
            ChoiceChip(
              key: ValueKey('signups-period-${e.key}'),
              label: Text(e.value),
              selected: _period == e.key,
              selectedColor: kSalesRed.withValues(alpha: 0.14),
              onSelected: (_) => setState(() => _period = e.key),
            ),
        ]),
        const SizedBox(height: 16.0),
        SalesLoader(
          future: _future,
          onRetry: _reload,
          builder: (data) {
            final agents = listOf(data['agents']);
            if (agents.isEmpty) {
              return const SalesEmpty(
                icon: Icons.group_add_outlined,
                title: 'Aucun commercial',
                text: 'Les inscriptions apparaîtront ici dès qu\'un commercial '
                    'aura des clients.',
              );
            }
            return _Content(data: data, agents: agents, period: _period);
          },
        ),
      ],
    );
  }
}

/// Clients de la période choisie (null = tous).
List<Map<String, dynamic>> signupsInPeriod(
    List<Map<String, dynamic>> clients, DateTime? from,
    {String key = 'signedUpAt'}) {
  if (from == null) return clients;
  return [
    for (final c in clients)
      if ((DateTime.tryParse('${c[key]}') ?? DateTime(1970))
          .isAfter(from.subtract(const Duration(milliseconds: 1))))
        c,
  ];
}

class _Content extends StatelessWidget {
  const _Content(
      {required this.data, required this.agents, required this.period});

  final Map<String, dynamic> data;
  final List<Map<String, dynamic>> agents;
  final String period;

  @override
  Widget build(BuildContext context) {
    final totals = Map<String, dynamic>.from(data['totals'] as Map? ?? {});
    final starts = Map<String, dynamic>.from(data['starts'] as Map? ?? {});
    final from = period == 'all'
        ? null
        : DateTime.tryParse('${starts[period]}')?.toUtc();
    final installs =
        Map<String, dynamic>.from(data['installTotals'] as Map? ?? {});
    final subs =
        Map<String, dynamic>.from(data['subscribedTotals'] as Map? ?? {});
    final pk = period == 'all' ? 'total' : period;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_SalesSignupsTabState._labels[period]!, style: salesTitle(14.0)),
        const SizedBox(height: 8.0),
        Row(children: [
          for (final e in [
            ('installs', 'Installés', installs[pk]),
            ('signups', 'Inscrits', totals[pk]),
            ('subscribed', 'Abonnés', subs[pk]),
          ]) ...[
            Expanded(
              child: SalesCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.$2, style: salesBody()),
                    const SizedBox(height: 4.0),
                    Text('${e.$3 ?? 0}',
                        key: ValueKey('funnel-${e.$1}'),
                        style: salesTitle(26.0)),
                  ],
                ),
              ),
            ),
            if (e.$1 != 'subscribed') const SizedBox(width: 10.0),
          ],
        ]),
        const SizedBox(height: 12.0),
        Text('Inscrits par période', style: salesTitle(14.0)),
        const SizedBox(height: 8.0),
        Row(children: [
          for (final k in const ['today', 'week', 'month']) ...[
            Expanded(
              child: SalesCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_SalesSignupsTabState._labels[k]!, style: salesBody()),
                    const SizedBox(height: 4.0),
                    Text('${totals[k] ?? 0}',
                        key: ValueKey('signups-total-$k'),
                        style: salesTitle(26.0)),
                  ],
                ),
              ),
            ),
            if (k != 'month') const SizedBox(width: 10.0),
          ],
        ]),
        const SizedBox(height: 12.0),
        _Days(days: listOf(data['days'])),
        const SizedBox(height: 16.0),
        for (final a in agents) ...[
          _AgentSignups(agent: a, from: from, period: period),
          const SizedBox(height: 10.0),
        ],
        if (data['truncated'] == true)
          Text('Liste limitée aux 5 000 inscriptions les plus récentes.',
              style: salesBody()),
      ],
    );
  }
}

/// Inscriptions des 14 derniers jours (le plus récent à gauche).
class _Days extends StatelessWidget {
  const _Days({required this.days});

  final List<Map<String, dynamic>> days;

  @override
  Widget build(BuildContext context) {
    final max = days.fold<int>(
        1,
        (m, d) => ((d['count'] as num?)?.toInt() ?? 0) > m
            ? (d['count'] as num).toInt()
            : m);
    return SalesCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('14 derniers jours', style: salesTitle(14.0)),
          const SizedBox(height: 10.0),
          SizedBox(
            height: 92.0,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final d in days)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('${d['count']}', style: salesBody(size: 10.5)),
                          const SizedBox(height: 2.0),
                          Container(
                            height:
                                4.0 + 50.0 * ((d['count'] as num? ?? 0) / max),
                            decoration: BoxDecoration(
                                color: ((d['count'] as num?) ?? 0) > 0
                                    ? kSalesRed
                                    : kSalesMuted.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(3.0)),
                          ),
                          const SizedBox(height: 4.0),
                          Text('${d['day']}'.substring(8),
                              style: salesBody(size: 10.5)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AgentSignups extends StatelessWidget {
  const _AgentSignups(
      {required this.agent, required this.from, required this.period});

  final Map<String, dynamic> agent;
  final DateTime? from;
  final String period;

  @override
  Widget build(BuildContext context) {
    final counts = Map<String, dynamic>.from(agent['counts'] as Map? ?? {});
    final clients = signupsInPeriod(listOf(agent['clients']), from);
    final pending = signupsInPeriod(listOf(agent['pending']), from, key: 'at');
    final pk = period == 'all' ? 'total' : period;
    final inPeriod = counts[pk];
    final inst = Map<String, dynamic>.from(agent['installs'] as Map? ?? {});
    final subs = Map<String, dynamic>.from(agent['subscribed'] as Map? ?? {});
    return SalesCard(
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey('signups-${agent['uid']}'),
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(top: 6.0),
          title: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${agent['displayName']}', style: salesTitle(15.0)),
                    Text(
                        'Code ${agent['agentCode']} · Auj. ${counts['today']} · '
                        'Sem. ${counts['week']} · Mois ${counts['month']} · '
                        'Total ${counts['total']}',
                        style: salesBody(size: 12.0)),
                    Text(
                        'Installés ${inst[pk] ?? 0} · Inscrits ${counts[pk] ?? 0} · '
                        'Abonnés ${subs[pk] ?? 0}',
                        key: ValueKey('funnel-${agent['uid']}'),
                        style: salesBody(size: 12.0, color: kSalesRed)),
                  ],
                ),
              ),
              Text('$inPeriod',
                  key: ValueKey('signups-count-${agent['uid']}'),
                  style: salesTitle(24.0)),
            ],
          ),
          children: [
            _Header('Inscrits (${clients.length})'),
            if (clients.isEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Text('Aucun client inscrit sur cette période.',
                      style: salesBody()),
                ),
              ),
            for (final c in clients)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5.0),
                child: Row(children: [
                  Icon(
                      c['subscribed'] == true
                          ? Icons.workspace_premium_rounded
                          : Icons.person_outline_rounded,
                      size: 20.0,
                      color: c['subscribed'] == true ? kSalesRed : kSalesMuted),
                  const SizedBox(width: 10.0),
                  Expanded(
                      child: Text('${c['name']}', style: salesTitle(14.0))),
                  Text(
                      '${dateFr('${c['signedUpAt']}', withTime: true)} · '
                      '${c['subscribed'] == true ? 'abonné' : 'pas abonné'}',
                      style: salesBody(size: 12.0)),
                ]),
              ),
            _Header('Installés, pas encore inscrits (${pending.length})'),
            if (pending.isEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Text(
                      'Aucune installation en attente sur cette période.',
                      style: salesBody()),
                ),
              ),
            for (final p in pending)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5.0),
                child: Row(children: [
                  Icon(Icons.download_done_rounded,
                      size: 20.0, color: kSalesMuted),
                  const SizedBox(width: 10.0),
                  Expanded(
                      child: Text('Application installée',
                          key: const ValueKey('pending-install'),
                          style: salesTitle(14.0))),
                  Text(
                      '${dateFr('${p['at']}', withTime: true)} · '
                      '${_sourceLabel['${p['source']}'] ?? 'lien'}',
                      style: salesBody(size: 12.0)),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

const _sourceLabel = {
  'install_referrer': 'via le lien (Google Play)',
  'link': 'via le lien',
  'manual': 'code saisi',
};

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6.0, bottom: 4.0),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(text, style: salesTitle(13.0)),
        ),
      );
}
