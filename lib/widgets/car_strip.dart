import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../car_models.dart';
import '../models.dart';
import '../screens/car_results_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'car_widgets.dart';

CarSearch carSearchForTrip(Airport dest, DateTime from, DateTime to) => CarSearch(
      pu: CarLoc(name: dest.title, type: 'airport', loc: {'iata': dest.code}, iata: dest.code),
      from: from,
      to: to,
      fallbackTerm: dest.city.isNotEmpty ? dest.city : dest.code,
    );

void openCarsForTrip(BuildContext context, Airport dest, DateTime from, DateTime to) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => CarResultsScreen(search: carSearchForTrip(dest, from, to))));

/// قسم "تأجير السيارات في [الوصول]" داخل نتائج الطيران: يجلب أفضل السيارات بصمت دون تعطيل الشاشة.
/// عند الفشل أو عدم وجود سيارات لا يعرض شيئاً (يبقى زر السيارات الذي يفتح البديل).
class CarsStrip extends StatefulWidget {
  const CarsStrip({super.key, required this.dest, required this.from, required this.to, this.startCollapsed = false});
  final Airport dest;
  final DateTime from, to;
  final bool startCollapsed;
  @override
  State<CarsStrip> createState() => _CarsStripState();
}

class _CarsStripState extends State<CarsStrip> {
  List<CarOffer> top = [];
  int total = 0;
  String state = 'load';
  late bool collapsed = widget.startCollapsed;
  String _key = '';
  String _cur = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(CarsStrip old) {
    super.didUpdateWidget(old);
    if (old.dest.code != widget.dest.code || old.from != widget.from || old.to != widget.to) _load();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    final k = '${widget.dest.code}|${widget.from}|${widget.to}|${s.currency}';
    if (k == _key) return;
    _key = k;
    _cur = s.currency;
    setState(() => state = 'load');
    try {
      final all = await s.api.carSearch(carSearchForTrip(widget.dest, widget.from, widget.to), s.currency, s.lang);
      if (!mounted || k != _key) return;
      if (all.isEmpty) return setState(() => state = 'none');
      all.sort((a, b) => a.score.compareTo(b.score));
      final seen = <String>{};
      final t = <CarOffer>[];
      for (final o in all) {
        if (t.length < 6 && seen.add(o.key)) t.add(o);
      }
      setState(() {
        top = t;
        total = all.length;
        state = 'ok';
      });
    } catch (_) {
      if (mounted && k == _key) setState(() => state = 'none');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (_cur != s.currency && state != 'load') WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _load() : null);
    if (state == 'none') return const SizedBox.shrink();
    final place = widget.dest.city.isNotEmpty ? widget.dest.city : widget.dest.title;
    final from = state == 'ok' ? top.map((o) => o.total).reduce((a, b) => a < b ? a : b) : null;
    return Container(
      decoration: const BoxDecoration(color: kCard, border: Border(top: BorderSide(color: kLine))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        InkWell(
          onTap: state == 'ok' ? () => setState(() => collapsed = !collapsed) : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Row(children: [
              const FaIcon(FontAwesomeIcons.car, size: 14, color: Color(0xFF34D399)),
              const SizedBox(width: 10),
              Expanded(
                child: Text('${s.t('cx_carsIn')} $place${from != null && collapsed ? '  •  ${s.t('cx_from')} ${top.first.currency} ${s.number(from)}' : ''}',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
              ),
              if (state == 'ok') Icon(collapsed ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: kGold),
            ]),
          ),
        ),
        if (!collapsed)
          if (state == 'load')
            SizedBox(
              height: 190,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: 3,
                itemBuilder: (_, __) => Container(width: 250, margin: const EdgeInsetsDirectional.only(end: 10, bottom: 12), decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(18))),
              ),
            )
          else ...[
            SizedBox(
              height: 292,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: top.length,
                itemBuilder: (_, i) => MiniCarCard(o: top[i], s: s, place: place),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
              child: OutlinedButton(
                onPressed: () => openCarsForTrip(context, widget.dest, widget.from, widget.to),
                style: OutlinedButton.styleFrom(foregroundColor: kGold, side: const BorderSide(color: kGold), minimumSize: const Size(double.infinity, 44)),
                child: Text('${s.t('cx_viewAll')} $place ($total)', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
              ),
            ),
          ],
      ]),
    );
  }
}
