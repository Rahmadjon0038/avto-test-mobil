import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import 'theory_common.dart';

const Map<String, (IconData, Color)> _categoryStyle = <String, (IconData, Color)>{
  'speed': (Icons.speed_rounded, Color(0xFFF97316)),
  'signals': (Icons.traffic_rounded, Color(0xFFCA8A04)),
  'manoeuvre': (Icons.alt_route_rounded, Color(0xFF8B5CF6)),
  'parking': (Icons.local_parking_rounded, Color(0xFF3B82F6)),
  'safety': (Icons.smartphone_rounded, Color(0xFF0891B2)),
  'alcohol': (Icons.wine_bar_rounded, Color(0xFFF43F5E)),
  'docs': (Icons.description_rounded, Color(0xFF10B981)),
  'vehicle': (Icons.directions_car_rounded, Color(0xFF0EA5E9)),
  'cargo': (Icons.local_shipping_rounded, Color(0xFFEA580C)),
  'accident': (Icons.car_crash_rounded, Color(0xFFEF4444)),
  'pedestrians': (Icons.pedal_bike_rounded, Color(0xFF16A34A)),
};

(IconData, Color) _styleOf(String key) => _categoryStyle[key] ?? (Icons.gavel_rounded, const Color(0xFF3B82F6));

String _money(num value) {
  final digits = value.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String _bhm(num value) {
  if ((value - 1 / 3).abs() < 0.001) return '1/3';
  if ((value - 0.5).abs() < 0.001) return '1/2';
  return value == value.roundToDouble() ? '${value.round()}' : '$value';
}

class FinesPage extends StatefulWidget {
  const FinesPage({super.key});

  @override
  State<FinesPage> createState() => _FinesPageState();
}

class _FinesPageState extends State<FinesPage> {
  String _query = '';
  String _category = '';
  String? _openId;

  @override
  Widget build(BuildContext context) {
    return TheoryScaffold(
      title: tr('fines.title'),
      body: TheoryLoader(name: 'fines', builder: _buildBody),
    );
  }

  Widget _buildBody(BuildContext context, Map<String, dynamic> data) {
    final bhm = data['bhm'] as Map<String, dynamic>;
    final amount = bhm['amount'] as num;
    final since = bhm['since'].toString().split('-').reversed.join('.');
    final currency = tr('fines.currency');
    final items = maps(data['items']);
    final categories = maps(data['categories']);
    final query = normalizeSearch(_query);
    final filtered = items.where((fine) {
      if (_category.isNotEmpty && fine['cat'] != _category) return false;
      if (query.isEmpty) return true;
      final text = [pick(fine['title']), pick(fine['article']), ...maps(fine['facts']).map((f) => pick(f['value']))].join(' ');
      return normalizeSearch(text).contains(query);
    }).toList();

    final rows = <Widget>[
      Container(
        padding: const EdgeInsets.all(10),
        decoration: theoryCard(color: AppColors.surfaceTint),
        child: Row(
          children: [
            Icon(Icons.balance_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                tr('fines.bhmLine', {'amount': '${_money(amount)} $currency', 'date': since}),
                style: TextStyle(fontSize: 12.5, height: 1.3, color: AppColors.text),
              ),
            ),
          ],
        ),
      ),
    ];

    for (final category in categories) {
      final key = category['key'].toString();
      final fines = filtered.where((fine) => fine['cat'] == key).toList();
      if (fines.isEmpty) continue;
      final (icon, color) = _styleOf(key);
      rows.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  pick(category['title']),
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.text),
                ),
              ),
            ],
          ),
        ),
      );
      for (final fine in fines) {
        rows.add(_buildFine(fine, amount, currency, color));
      }
    }
    if (filtered.isEmpty) rows.add(TheoryEmpty(tr('fines.empty')));
    final note = pick(data['note']);
    if (note.isNotEmpty) rows.add(TheoryNote(note));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: TheorySearchField(hint: tr('fines.search'), onChanged: (value) => setState(() => _query = value)),
        ),
        ChipRow(
          children: [
            TheoryChip(
              label: '${tr('fines.all')} ${items.length}',
              selected: _category.isEmpty,
              onTap: () => setState(() => _category = ''),
            ),
            for (final category in categories)
              TheoryChip(
                label: pick(category['title']),
                icon: _styleOf(category['key'].toString()).$1,
                selected: _category == category['key'],
                onTap: () => setState(
                  () => _category = _category == category['key'] ? '' : category['key'].toString(),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(12, 4, 12, 16 + MediaQuery.paddingOf(context).bottom),
            children: rows,
          ),
        ),
      ],
    );
  }

  Widget _buildFine(Map<String, dynamic> fine, num bhm, String currency, Color color) {
    final id = fine['id'].toString();
    final open = _openId == id;
    final min = fine['bhmMin'] as num;
    final max = (fine['bhmMax'] as num?) ?? min;
    final ranged = max != 0 && max != min;
    final money = ranged ? '${_money(min * bhm)} – ${_money(max * bhm)} $currency' : '${_money(min * bhm)} $currency';
    final article = pick(fine['article']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _openId = open ? null : id),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: theoryCard(border: open ? color : null),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pick(fine['title']),
                            style: TextStyle(fontSize: 13.5, height: 1.3, fontWeight: FontWeight.w600, color: AppColors.text),
                          ),
                          const SizedBox(height: 4),
                          Text(money, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: color)),
                        ],
                      ),
                    ),
                    Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppColors.textSoft),
                  ],
                ),
                if (open) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${_bhm(min)}${ranged ? '–${_bhm(max)}' : ''} ${tr('fines.bhm')}${article.isEmpty ? '' : '  ·  $article'}',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                  ),
                  for (final fact in maps(fine['facts']))
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '${pick(fact['label'])}: ', style: const TextStyle(fontWeight: FontWeight.w800)),
                            TextSpan(text: pick(fact['value'])),
                          ],
                        ),
                        style: TextStyle(fontSize: 12.5, height: 1.35, color: AppColors.text),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
