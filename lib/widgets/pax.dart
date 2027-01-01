import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// المسافرون: البالغون (18+) وأعمار الأطفال (0 = أقل من سنة) والدرجة.
/// محرك البحث يقبل: بالغ 12+، طفل 2–11، رضيع دون السنتين — فتُحوَّل الأعمار على هذا الأساس.
class Pax {
  Pax({this.adults = 1, List<int>? ages, this.cabin = 'economy'}) : ages = ages ?? [];
  int adults;
  final List<int> ages;
  String cabin;

  int get teens => ages.where((a) => a >= 12).length;
  int get kids => ages.where((a) => a >= 2 && a < 12).length;
  int get babies => ages.where((a) => a < 2).length;
  int get total => adults + ages.length;

  Map<String, dynamic> toSearch() => {'a': adults + teens, 'c': kids, 'i': babies, 'cls': cabin, 'ages': List<int>.of(ages)};

  factory Pax.fromSearch(Map<String, dynamic> m) {
    int n(String k, int d) => (m[k] as num?)?.toInt() ?? d;
    final raw = m['ages'];
    final ages = raw is List
        ? raw.whereType<num>().map((e) => e.toInt()).toList()
        : <int>[...List.filled(n('c', 0), 8), ...List.filled(n('i', 0), 0)];
    final adults = n('a', 1) - (raw is List ? ages.where((a) => a >= 12).length : 0);
    return Pax(adults: adults < 1 ? 1 : adults, ages: ages, cabin: '${m['cls'] ?? 'economy'}');
  }

  String summary(AppState s) => '$total ${s.t('pax_unit')} • ${s.t('class_$cabin')}';
}

Future<void> editPax(BuildContext context, Pax pax) => goldSheet(context, _PaxSheet(pax));

class _PaxSheet extends StatefulWidget {
  const _PaxSheet(this.pax);
  final Pax pax;
  @override
  State<_PaxSheet> createState() => _PaxSheetState();
}

class _PaxSheetState extends State<_PaxSheet> {
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = widget.pax;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final c in const ['economy', 'premium', 'business', 'first'])
            ChoiceChip(
              label: Text(s.t('class_$c')),
              selected: p.cabin == c,
              showCheckmark: false,
              selectedColor: kGold,
              backgroundColor: kField,
              labelStyle: TextStyle(color: p.cabin == c ? kNavy : Colors.white, fontWeight: FontWeight.w800),
              onSelected: (_) => setState(() => p.cabin = c),
            ),
        ]),
        const SizedBox(height: 10),
        Counter(label: s.t('adults'), hint: '18+', value: p.adults, min: 1, max: 9 - p.ages.length, onChanged: (v) => setState(() => p.adults = v)),
        Counter(
          label: s.t('children'),
          hint: '0–17',
          value: p.ages.length,
          max: 9 - p.adults,
          onChanged: (v) => setState(() {
            while (p.ages.length < v) {
              p.ages.add(8);
            }
            while (p.ages.length > v) {
              p.ages.removeLast();
            }
          }),
        ),
        for (var i = 0; i < p.ages.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Expanded(child: Text('${s.t('ux_child_age')} ${i + 1}', style: const TextStyle(color: kMuted))),
              DropdownButton<int>(
                value: p.ages[i],
                dropdownColor: kCard,
                items: [
                  for (var a = 0; a <= 17; a++) DropdownMenuItem(value: a, child: Text(a == 0 ? s.t('ux_under1') : '$a')),
                ],
                onChanged: (v) => setState(() => p.ages[i] = v ?? p.ages[i]),
              ),
            ]),
          ),
        if (p.ages.isNotEmpty) Text(s.t('ux_age_note'), style: const TextStyle(color: kMuted, fontSize: 11, height: 1.6)),
        if (p.babies > p.adults + p.teens)
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(s.t('ux_infants'), style: const TextStyle(color: Color(0xFFFBBF24)))),
        const SizedBox(height: 14),
        GoldButton(label: s.t('done'), onPressed: () => Navigator.pop(context)),
      ]),
    );
  }
}
