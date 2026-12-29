import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../links.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// تقويم الموقع: يفتح فقط عند الضغط على حقل التاريخ، ويعرض الأسعار المخزنة إن توفرت.
Future<DateTime?> pickDate(BuildContext context, {DateTime? selected, DateTime? first, String? origin, String? destination}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final min = first != null && first.isAfter(today) ? first : today;
  return goldSheet<DateTime>(context, _Calendar(selected: selected, first: min, origin: origin, destination: destination));
}

class _Calendar extends StatefulWidget {
  const _Calendar({required this.first, this.selected, this.origin, this.destination});
  final DateTime first;
  final DateTime? selected;
  final String? origin, destination;
  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  late DateTime month;
  final Map<String, Map<String, double>> cache = {};

  @override
  void initState() {
    super.initState();
    final d = widget.selected != null && !widget.selected!.isBefore(widget.first) ? widget.selected! : widget.first;
    month = DateTime(d.year, d.month);
    _load();
  }

  String get key => '${month.year}-${month.month.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    final o = widget.origin, d = widget.destination;
    final ym = key;
    if (o == null || d == null || cache.containsKey(ym)) return;
    final s = context.read<AppState>();
    try {
      final r = await s.api.calendar(o, d, ym, s.currency, s.lang);
      if (mounted) setState(() => cache[ym] = r);
    } catch (_) {}
  }

  void _move(int n) {
    setState(() => month = DateTime(month.year, month.month + n));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final ml = MaterialLocalizations.of(context);
    final start = ml.firstDayOfWeekIndex; // 0 = الأحد
    final offset = (DateTime(month.year, month.month, 1).weekday % 7 - start + 7) % 7;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final prices = cache[key] ?? const <String, double>{};
    final canBack = month.isAfter(DateTime(widget.first.year, widget.first.month));
    final canNext = month.isBefore(DateTime(widget.first.year + 1, widget.first.month));
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          IconButton(onPressed: canBack ? () => _move(-1) : null, icon: const Icon(Icons.chevron_left), color: kGold),
          Expanded(child: Text(DateFormat.yMMMM(s.lang).format(month), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
          IconButton(onPressed: canNext ? () => _move(1) : null, icon: const Icon(Icons.chevron_right), color: kGold),
        ]),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: .85,
          children: [
            for (var i = 0; i < 7; i++) Center(child: Text(ml.narrowWeekdays[(start + i) % 7], style: const TextStyle(color: kMuted, fontSize: 12))),
            for (var i = 0; i < offset; i++) const SizedBox.shrink(),
            for (var n = 1; n <= days; n++) _day(DateTime(month.year, month.month, n), prices),
          ],
        ),
        if (widget.destination != null)
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(s.t('cached_note'), style: const TextStyle(color: kMuted, fontSize: 11), textAlign: TextAlign.center)),
      ]),
    );
  }

  Widget _day(DateTime d, Map<String, double> prices) {
    final off = d.isBefore(widget.first);
    final sel = widget.selected != null && ymd(d) == ymd(widget.selected!);
    final p = off ? null : prices[ymd(d)];
    return InkWell(
      onTap: off ? null : () => Navigator.pop(context, d),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(color: sel ? kGold : (off ? null : kField), borderRadius: BorderRadius.circular(10)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('${d.day}', style: TextStyle(fontWeight: FontWeight.w700, color: sel ? kNavy : (off ? Colors.white24 : Colors.white))),
          if (p != null) FittedBox(child: Text('${p.round()}', style: TextStyle(fontSize: 9, color: sel ? kNavy : kGold))),
        ]),
      ),
    );
  }
}
