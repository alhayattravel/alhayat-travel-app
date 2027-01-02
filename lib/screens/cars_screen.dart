import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../car_models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/calendar.dart';
import '../widgets/car_pickers.dart';
import '../widgets/common.dart';
import 'car_results_screen.dart';
import 'listing_results_screen.dart';

class CarsScreen extends StatefulWidget {
  const CarsScreen({super.key});
  @override
  State<CarsScreen> createState() => _CarsScreenState();
}

class _CarsScreenState extends State<CarsScreen> {
  CarLoc? pu, dof;
  bool diff = false, over25 = true, info = false;
  DateTime? from, to;
  String pt = '10:00', dt = '10:00';
  String? fallback;
  final _age = TextEditingController(text: '30');
  String? error;

  @override
  void initState() {
    super.initState();
    // قادم من بحث طيران: وجهة الرحلة وتواريخها
    final t = context.read<AppState>().trip;
    if (t != null) {
      final code = '${t['d']}';
      final name = '${t['dName'] ?? code}';
      pu = CarLoc(name: name, type: 'airport', loc: {'iata': code}, iata: code);
      fallback = name;
      final st = tripStayDates(t);
      if (st != null) {
        from = st.$1;
        to = st.$2;
      }
    }
  }

  @override
  void dispose() {
    _age.dispose();
    super.dispose();
  }

  Future<void> _dates() async {
    final r = await pickTripDates(context, dep: from, ret: to, round: true);
    if (r == null || !mounted) return;
    setState(() {
      from = r.dep;
      to = r.ret ?? r.dep.add(const Duration(days: 3));
    });
  }

  void _search() {
    final s = context.read<AppState>();
    var age = 30;
    if (!over25) {
      age = int.tryParse(_age.text.trim()) ?? 0;
      if (age < 18 || age > 99) return setState(() => error = s.t('cx_vAge'));
    }
    if (pu == null) return setState(() => error = s.t('cx_vPu'));
    if (diff && dof == null) return setState(() => error = s.t('cx_vDo'));
    if (from == null || to == null) return setState(() => error = s.t('cx_pickDates'));
    final a = from!.add(Duration(hours: int.parse(pt.substring(0, 2)), minutes: int.parse(pt.substring(3))));
    final b = to!.add(Duration(hours: int.parse(dt.substring(0, 2)), minutes: int.parse(dt.substring(3))));
    if (!b.isAfter(a)) return setState(() => error = s.t('cx_vD2'));
    setState(() => error = null);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CarResultsScreen(
          search: CarSearch(pu: pu!, dof: diff ? dof : null, from: from!, to: to!, pt: pt, dt: dt, age: age, fallbackTerm: fallback),
        ),
      ),
    );
  }

  Widget _time(AppState s, String label, String v, ValueChanged<String> on) => SizedBox(
        width: 92,
        child: PickField(
          label: label,
          value: v,
          icon: FontAwesomeIcons.clock,
          onTap: () async {
            final r = await pickCarTime(context, v);
            if (r != null && mounted) on(r);
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('cars_title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(
          gold: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PickField(
              label: s.t('cx_puL'),
              value: pu == null ? null : '${pu!.emoji} ${pu!.name}',
              placeholder: s.t('cx_puPh'),
              icon: FontAwesomeIcons.locationDot,
              onTap: () async {
                final c = await pickCarLocation(context);
                if (c != null && mounted) {
                  setState(() {
                    pu = c;
                    fallback = null;
                  });
                }
              },
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: kGold,
              checkColor: kNavy,
              value: diff,
              onChanged: (v) => setState(() => diff = v ?? false),
              title: Text(s.t('cx_diff'), style: const TextStyle(fontSize: 13, color: Color(0xFFCBD5E1))),
            ),
            if (diff) ...[
              PickField(
                label: s.t('cx_doL'),
                value: dof == null ? null : '${dof!.emoji} ${dof!.name}',
                placeholder: s.t('cx_puPh'),
                icon: FontAwesomeIcons.locationDot,
                onTap: () async {
                  final c = await pickCarLocation(context);
                  if (c != null && mounted) setState(() => dof = c);
                },
              ),
              const SizedBox(height: 12),
            ],
            PickField(
              label: '${s.t('cx_pd')} — ${s.t('cx_dd')}',
              value: from == null || to == null ? null : '${s.dateLabel(from!)}  →  ${s.dateLabel(to!)}',
              placeholder: s.t('cx_pickDates'),
              icon: FontAwesomeIcons.calendarDays,
              onTap: _dates,
            ),
            const SizedBox(height: 12),
            Row(children: [
              _time(s, '${s.t('cx_pd')} • ${s.t('cx_time')}', pt, (v) => setState(() => pt = v)),
              const SizedBox(width: 10),
              _time(s, '${s.t('cx_dd')} • ${s.t('cx_time')}', dt, (v) => setState(() => dt = v)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Checkbox(value: over25, activeColor: kGold, checkColor: kNavy, visualDensity: VisualDensity.compact, onChanged: (v) => setState(() => over25 = v ?? true)),
              Expanded(child: Text(s.t('cx_over'), style: const TextStyle(fontSize: 13, color: Color(0xFFCBD5E1)))),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'info',
                onPressed: () => setState(() => info = !info),
                icon: const FaIcon(FontAwesomeIcons.circleInfo, size: 16, color: kGold),
              ),
            ]),
            if (info)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(16), border: Border.all(color: kLine)),
                child: Text(s.t('cx_info'), style: const TextStyle(fontSize: 12, color: kMuted, height: 1.6)),
              ),
            if (!over25)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: _age,
                  keyboardType: TextInputType.number,
                  maxLength: 2,
                  decoration: InputDecoration(labelText: s.t('cx_age'), counterText: ''),
                ),
              ),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 4, bottom: 4), child: Text(error!, style: const TextStyle(color: Color(0xFFFBBF24)))),
            const SizedBox(height: 8),
            GoldButton(label: s.t('cx_search'), icon: FontAwesomeIcons.magnifyingGlass, onPressed: _search),
          ]),
        ),
      ]),
    );
  }
}
