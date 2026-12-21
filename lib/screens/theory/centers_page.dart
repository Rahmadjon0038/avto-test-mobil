import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_colors.dart';
import 'theory_common.dart';

/// Toshkent vaqti (UTC+5) bo'yicha hozir ochiqmi. `days`: 0 = yakshanba.
bool isCenterOpen(Map<String, dynamic> schedule, [DateTime? now]) {
  final tashkent = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 5));
  final days = (schedule['days'] as List?) ?? const [];
  int minutes(dynamic value) {
    final parts = value.toString().split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  final current = tashkent.hour * 60 + tashkent.minute;
  return days.contains(tashkent.weekday % 7) && current >= minutes(schedule['open']) && current < minutes(schedule['close']);
}

String _formatPhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  final match = RegExp(r'^998(\d{2})(\d{3})(\d{2})(\d{2})$').firstMatch(digits);
  return match == null ? phone : '+998 ${match[1]} ${match[2]} ${match[3]} ${match[4]}';
}

class CentersPage extends StatefulWidget {
  const CentersPage({super.key});

  @override
  State<CentersPage> createState() => _CentersPageState();
}

class _CentersPageState extends State<CentersPage> {
  String _query = '';
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    // "Hozir ochiq / yopiq" belgisi yangilanib tursin.
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _open(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // qurilmada mos ilova yo'q
    }
  }

  @override
  Widget build(BuildContext context) {
    return TheoryScaffold(
      title: tr('centers.title'),
      body: TheoryLoader(
        name: 'centers',
        builder: (context, data) {
          final query = normalizeSearch(_query);
          final list = maps(data['centers'])
              .where((c) => query.isEmpty || normalizeSearch('${pick(c['name'])} ${pick(c['address'])}').contains(query))
              .toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: TheorySearchField(hint: tr('centers.search'), onChanged: (value) => setState(() => _query = value)),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(12, 0, 12, 16 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    if (list.isEmpty) TheoryEmpty(tr('centers.empty')),
                    for (final center in list) _buildCenter(center),
                    TheoryNote(tr('centers.note')),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCenter(Map<String, dynamic> center) {
    final open = isCenterOpen(Map<String, dynamic>.from(center['schedule'] as Map));
    final phones = ((center['phones'] as List?) ?? const []).map((p) => p.toString()).toList();
    final howTo = pick(center['howTo']);
    final lat = center['lat'];
    final lng = center['lng'];

    Widget line(IconData icon, Widget child) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textSoft),
          const SizedBox(width: 8),
          Expanded(child: child),
        ],
      ),
    );
    final style = TextStyle(fontSize: 12.5, height: 1.35, color: AppColors.text);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: theoryCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(pick(center['name']), style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.text)),
          const SizedBox(height: 2),
          Text(pick(center['address']), style: TextStyle(fontSize: 12.5, height: 1.3, color: AppColors.textMuted)),
          line(
            Icons.schedule_rounded,
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${pick(center['hours'])}  '),
                  TextSpan(
                    text: tr(open ? 'centers.openNow' : 'centers.closedNow'),
                    style: TextStyle(fontWeight: FontWeight.w800, color: open ? const Color(0xFF16A34A) : AppColors.danger),
                  ),
                ],
              ),
              style: style,
            ),
          ),
          if (phones.isNotEmpty)
            line(
              Icons.phone_rounded,
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  for (final phone in phones)
                    InkWell(
                      onTap: () => _open(Uri(scheme: 'tel', path: phone)),
                      child: Text(_formatPhone(phone), style: style.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ),
          if (howTo.isNotEmpty) line(Icons.directions_bus_rounded, Text(howTo, style: style)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _open(Uri.parse('https://yandex.uz/maps/?rtext=~$lat,$lng&rtt=auto')),
                  icon: const Icon(Icons.navigation_rounded, size: 16),
                  label: FittedBox(child: Text(tr('centers.route'))),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _open(Uri.parse('https://yandex.uz/maps/?pt=$lng,$lat&z=16&l=map')),
                  icon: const Icon(Icons.map_rounded, size: 16),
                  label: FittedBox(child: Text(tr('centers.map'))),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
