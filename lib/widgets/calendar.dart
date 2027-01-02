import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../links.dart';
import '../state/app_state.dart';
import '../theme.dart';

class TripDates {
  const TripDates(this.dep, this.ret);
  final DateTime dep;
  final DateTime? ret; // null = ذهاب فقط
  bool get round => ret != null;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime _parse(String s) => DateTime(int.parse(s.substring(0, 4)), int.parse(s.substring(5, 7)), int.parse(s.substring(8, 10)));

/// تقويم الموقع بالكامل: تبويب "التواريخ المحددة / المرنة"، 12 شهراً مع الأسعار تحت الأيام،
/// تمييز أرخص الأيام (الربع الأدنى) بالأخضر، تحديد الذهاب والعودة، "أرخص شهر" و"ابحث في أي وقت".
Future<TripDates?> pickTripDates(
  BuildContext context, {
  DateTime? dep,
  DateTime? ret,
  bool round = true,
  bool single = false,
  bool startOnReturn = false,
  String? origin,
  String? destination,
  DateTime? min,
}) =>
    Navigator.push<TripDates>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CalendarScreen(dep: dep, ret: ret, round: round, single: single, startOnReturn: startOnReturn, origin: origin, destination: destination, min: min),
      ),
    );

/// اختيار يوم واحد (تواريخ الفنادق/السيارات والمراحل المتعددة).
Future<DateTime?> pickDate(BuildContext context, {DateTime? selected, DateTime? first, String? origin, String? destination}) async {
  final r = await pickTripDates(context, dep: selected, round: false, single: true, origin: origin, destination: destination, min: first);
  return r?.dep;
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, this.dep, this.ret, this.round = true, this.single = false, this.startOnReturn = false, this.origin, this.destination, this.min});
  final DateTime? dep, ret, min;
  final bool round, single, startOnReturn;
  final String? origin, destination;
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _bg = Color(0xFF0B1220);
  static const _green = Color(0xFF4ADE80);
  String tab = 'dates';
  late bool round;
  DateTime? dep, ret;
  String act = 'dep';
  String fm = '';
  String status = '';
  int _tok = 0;
  final Map<String, Map<String, double>> cache = {};
  final Map<String, GlobalKey> _keys = {};
  late final DateTime today;
  late final List<DateTime> months;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    today = DateTime(n.year, n.month, n.day);
    months = [for (var i = 0; i < 12; i++) DateTime(n.year, n.month + i, 1)];
    round = widget.round && !widget.single;
    dep = widget.dep == null ? null : _day(widget.dep!);
    ret = round && widget.ret != null ? _day(widget.ret!) : null;
    act = round && widget.startOnReturn && dep != null ? 'ret' : 'dep';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAll();
      final target = act == 'ret' && ret != null ? ret! : dep;
      if (target != null) {
        final k = _keys[_ym(DateTime(target.year, target.month))]?.currentContext;
        if (k != null) Scrollable.ensureVisible(k, duration: const Duration(milliseconds: 1), alignment: .1);
      }
    });
  }

  String _ym(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

  DateTime get minDate {
    if (act == 'ret' && dep != null) return dep!;
    final m = widget.min;
    return m != null && m.isAfter(today) ? _day(m) : today;
  }

  (String, String)? get _route {
    final o = widget.origin, d = widget.destination;
    if (o == null || d == null || o.isEmpty || d.isEmpty) return null;
    return act == 'ret' ? (d, o) : (o, d);
  }

  String _ck((String, String) r, String ym, AppState s) => '${r.$1}-${r.$2}-$ym-${s.currency}';

  Future<void> _loadAll() async {
    final s = context.read<AppState>();
    final rt = _route;
    if (rt == null) return;
    final tok = ++_tok;
    var i = 0, fail = 0;
    Future<void> worker() async {
      while (i < months.length) {
        final m = months[i++];
        final ym = _ym(m);
        final k = _ck(rt, ym, s);
        if (cache.containsKey(k)) continue;
        try {
          final r = await s.api.calendar(rt.$1, rt.$2, ym, s.currency, s.lang);
          cache[k] = r;
        } catch (_) {
          fail++;
        }
        if (!mounted || tok != _tok) return;
        setState(() {});
      }
    }

    await Future.wait([worker(), worker(), worker()]);
    if (!mounted || tok != _tok) return;
    final any = months.any((m) => (cache[_ck(rt, _ym(m), s)] ?? const {}).isNotEmpty);
    setState(() => status = any ? '' : (fail >= months.length ? 'err' : 'none'));
  }

  Map<String, double>? _prices(String ym, AppState s, {bool forward = false}) {
    final rt = widget.origin == null || widget.destination == null ? null : (forward ? (widget.origin!, widget.destination!) : _route);
    return rt == null ? null : cache[_ck(rt, ym, s)];
  }

  void _tapDay(DateTime d) {
    setState(() {
      if (!round) {
        dep = d;
        ret = null;
        act = 'dep';
      } else if (act == 'ret' && dep != null && !d.isBefore(dep!)) {
        ret = d;
      } else {
        dep = d;
        if (ret != null && ret!.isBefore(d)) ret = null;
        act = 'ret';
      }
    });
    _loadAll();
  }

  DateTime? _cheapestIn(String ym, AppState s) {
    final pr = _prices(ym, s, forward: true) ?? const {};
    DateTime? best;
    var bv = double.infinity;
    final mn = minDate;
    pr.forEach((k, v) {
      final d = _parse(k);
      if (!d.isBefore(mn) && v < bv) {
        bv = v;
        best = d;
      }
    });
    if (best != null) return best;
    final first = DateTime(int.parse(ym.substring(0, 4)), int.parse(ym.substring(5, 7)), 1);
    if (!first.isBefore(mn)) return first;
    if (_ym(mn) == ym) return mn;
    return null;
  }

  void _finish(DateTime d, AppState s) => Navigator.pop(context, TripDates(d, round ? d.add(const Duration(days: 7)) : null));

  void _continue(AppState s) {
    if (tab == 'dates') {
      if (dep != null && (!round || ret != null)) Navigator.pop(context, TripDates(dep!, round ? ret : null));
      return;
    }
    if (fm.isEmpty) return;
    final d = _cheapestIn(fm, s);
    if (d != null) _finish(d, s);
  }

  void _anytime(AppState s) {
    DateTime? best;
    var bv = double.infinity;
    for (final m in months) {
      (_prices(_ym(m), s, forward: true) ?? const <String, double>{}).forEach((k, v) {
        final d = _parse(k);
        if (!d.isBefore(minDate) && v < bv) {
          bv = v;
          best = d;
        }
      });
    }
    best ??= _cheapestIn(_ym(months.first), s) ?? today;
    _finish(best!, s);
  }

  String _money(double v, AppState s) {
    final n = v >= 10000 ? NumberFormat.compact(locale: 'en').format(v) : NumberFormat('#,###', 'en').format(v.round());
    return '${s.currency} $n';
  }

  String _dt(DateTime d, AppState s) => DateFormat('EEE d MMM', s.lang).format(d);

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final ar = s.lang == 'ar';
    String T(String a, String e, [String? t]) => s.lang == 'ar' ? a : (s.lang == 'tr' ? (t ?? e) : e);
    final hasRoute = _route != null;
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 4),
            child: Row(children: [
              Expanded(child: Text(T('التواريخ', 'Dates', 'Tarihler'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
              IconButton(style: IconButton.styleFrom(backgroundColor: const Color(0xFF1E293B)), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, size: 20)),
            ]),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: const Color(0xFF0F172A), border: Border.all(color: const Color(0xFF1E293B)), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              for (final x in [('dates', T('التواريخ المحددة', 'Specific dates', 'Belirli tarihler')), ('flex', T('التواريخ المرنة', 'Flexible dates', 'Esnek tarihler'))])
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => tab = x.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        gradient: tab == x.$1 ? const LinearGradient(colors: [Color(0xFF00B4D8), Color(0xFF0284C7)]) : null,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(x.$2, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: tab == x.$1 ? Colors.white : const Color(0xFF94A3B8))),
                    ),
                  ),
                ),
            ]),
          ),
          if (!widget.single)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(color: const Color(0xFF0F172A), border: Border.all(color: const Color(0xFF334155)), borderRadius: BorderRadius.circular(11)),
                  child: DropdownButton<bool>(
                    value: round,
                    dropdownColor: const Color(0xFF0F172A),
                    underline: const SizedBox.shrink(),
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white),
                    items: [
                      DropdownMenuItem(value: false, child: Text(T('ذهاب فقط', 'One way', 'Tek yön'))),
                      DropdownMenuItem(value: true, child: Text(T('ذهاب وعودة', 'Round trip', 'Gidiş-dönüş'))),
                    ],
                    onChanged: (v) => setState(() {
                      round = v ?? true;
                      if (!round) {
                        ret = null;
                        act = 'dep';
                      }
                    }),
                  ),
                ),
              ),
            ),
          if (tab == 'dates') ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(children: [
                _field('dep', T('الذهاب', 'Departure', 'Gidiş'), dep, s),
                if (round) ...[const SizedBox(width: 8), _field('ret', T('العودة', 'Return', 'Dönüş'), ret, s)],
              ]),
            ),
            _weekdays(s),
          ],
          Expanded(child: tab == 'dates' ? _datesView(s, hasRoute, T) : _flexView(s, hasRoute, T)),
          _bar(s, T),
        ]),
      ),
    );
  }

  Widget _field(String k, String label, DateTime? v, AppState s) => Expanded(
        child: GestureDetector(
          onTap: () {
            if (k == 'ret' && dep == null) return;
            setState(() => act = k);
            _loadAll();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              border: Border.all(color: act == k ? const Color(0xFF38BDF8) : const Color(0xFF334155), width: 1.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              Expanded(
                child: Text(v == null ? label : _dt(v, s), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: v == null ? FontWeight.w500 : FontWeight.w700, color: v == null ? const Color(0xFF64748B) : Colors.white)),
              ),
              if (v != null)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      if (k == 'dep') {
                        dep = null;
                        ret = null;
                        act = 'dep';
                      } else {
                        ret = null;
                        act = 'ret';
                      }
                    });
                    _loadAll();
                  },
                  child: const Padding(padding: EdgeInsets.only(left: 4, right: 4), child: Icon(Icons.close, size: 15, color: Color(0xFF94A3B8))),
                ),
            ]),
          ),
        ),
      );

  Widget _weekdays(AppState s) {
    final ml = MaterialLocalizations.of(context);
    final start = ml.firstDayOfWeekIndex;
    final fmt = DateFormat.E(s.lang);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: const BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: Color(0xFF1E293B)))),
      child: Row(children: [
        for (var i = 0; i < 7; i++)
          Expanded(child: Text(fmt.format(DateTime(2023, 1, 1 + (start + i) % 7)), textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8), fontWeight: FontWeight.w700))),
      ]),
    );
  }

  Widget _note(String t) => Padding(padding: const EdgeInsets.all(14), child: Text(t, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), height: 1.6)));

  Widget _datesView(AppState s, bool hasRoute, String Function(String, String, [String?]) T) {
    final ml = MaterialLocalizations.of(context);
    final start = ml.firstDayOfWeekIndex;
    return ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
      if (!hasRoute) _note(T('اختر مطار الانطلاق والوجهة أولاً لعرض الأسعار — ويمكنك اختيار التاريخ الآن', 'Select origin and destination first to see prices — you can still pick a date now')),
      if (status == 'err') _note(T('تعذّر تحميل الأسعار الآن — يمكنك اختيار التاريخ والبحث كالمعتاد', 'Could not load prices right now — you can still pick a date and search')),
      if (status == 'none') _note(T('لا تتوفر أسعار لهذا المسار حالياً — يمكنك اختيار التاريخ والبحث كالمعتاد', 'No prices available for this route right now — you can still pick a date and search')),
      for (final m in months) _month(m, s, start),
      const SizedBox(height: 16),
    ]);
  }

  Widget _month(DateTime m, AppState s, int start) {
    final ym = _ym(m);
    final pr = _prices(ym, s) ?? const <String, double>{};
    final vals = pr.values.toList()..sort();
    final cut = vals.isEmpty ? 0.0 : vals[((vals.length - 1) * .25).floor()];
    final first = (DateTime(m.year, m.month, 1).weekday % 7 - start + 7) % 7;
    final days = DateTime(m.year, m.month + 1, 0).day;
    final key = _keys.putIfAbsent(ym, () => GlobalKey());
    return Column(key: key, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(DateFormat.yMMMM(s.lang).format(m), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
      ),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: .78,
        mainAxisSpacing: 4,
        children: [
          for (var i = 0; i < first; i++) const SizedBox.shrink(),
          for (var d = 1; d <= days; d++) _cell(DateTime(m.year, m.month, d), pr[ymd(DateTime(m.year, m.month, d))], cut, s),
        ],
      ),
    ]);
  }

  Widget _cell(DateTime d, double? p, double cut, AppState s) {
    final disabled = d.isBefore(today) || (act == 'ret' && dep != null && d.isBefore(dep!));
    final sel = (dep != null && d == dep) || (round && ret != null && d == ret);
    final inR = round && dep != null && ret != null && d.isAfter(dep!) && d.isBefore(ret!);
    final lo = p != null && p <= cut;
    return Opacity(
      opacity: disabled ? .28 : 1,
      child: InkWell(
        onTap: disabled ? null : () => _tapDay(d),
        child: Container(
          color: inR ? const Color(0xFF0EA5E9).withValues(alpha: .14) : null,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: sel ? const Color(0xFF0EA5E9) : (lo ? _green.withValues(alpha: .16) : null)),
              child: Text('${d.day}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: sel ? const Color(0xFF020617) : Colors.white)),
            ),
            if (p != null)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(_money(p, s), style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: sel ? const Color(0xFF7DD3FC) : (lo ? _green : const Color(0xFF94A3B8)))),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _flexView(AppState s, bool hasRoute, String Function(String, String, [String?]) T) {
    final mins = [
      for (final m in months)
        () {
          final v = (_prices(_ym(m), s, forward: true) ?? const <String, double>{}).values;
          return v.isEmpty ? 0.0 : v.reduce((a, b) => a < b ? a : b);
        }()
    ];
    final pos = mins.where((x) => x > 0).toList();
    final best = pos.isEmpty ? 0.0 : pos.reduce((a, b) => a < b ? a : b);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        Expanded(child: Text(T('الشهر', 'Month', 'Ay'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
        TextButton(onPressed: () => _anytime(s), child: Text(T('ابحث في أي وقت', 'Search anytime', 'Her zaman ara'), style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.w800, decoration: TextDecoration.underline))),
      ]),
      if (!hasRoute) _note(T('اختر مطار الانطلاق والوجهة أولاً لعرض أسعار الأشهر', 'Select origin and destination first to see monthly prices'))
      else
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
          children: [
            for (var i = 0; i < months.length; i++)
              () {
                final m = months[i], ym = _ym(m), v = mins[i];
                final isBest = v > 0 && v == best;
                final sel = fm == ym;
                return GestureDetector(
                  onTap: () => setState(() => fm = ym),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                      decoration: BoxDecoration(
                        color: sel ? const Color(0xFF0EA5E9).withValues(alpha: .12) : const Color(0xFF0F172A),
                        border: Border.all(color: sel ? const Color(0xFF38BDF8) : (isBest ? const Color(0xFF22C55E) : const Color(0xFF334155)), width: 1.5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Stack(children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${m.year}', style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.w700)),
                          Text(DateFormat.MMMM(s.lang).format(m), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text(v > 0 ? '${T('من ', 'from ', '')}${_money(v, s)}' : '—', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF38BDF8))),
                        ]),
                        if (isBest)
                          Positioned(
                            left: -12,
                            right: -12,
                            bottom: 0,
                            child: Container(color: const Color(0xFF16A34A), padding: const EdgeInsets.symmetric(vertical: 3), child: Text(T('أرخص شهر', 'Cheapest month', 'En ucuz ay'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800))),
                          ),
                      ]),
                    ),
                  ),
                );
              }(),
          ],
        ),
    ]);
  }

  Widget _bar(AppState s, String Function(String, String, [String?]) T) {
    double price = 0;
    var ok = false;
    if (tab == 'dates') {
      if (dep != null) price = (_prices(_ym(dep!), s, forward: true) ?? const {})[ymd(dep!)] ?? 0;
      ok = dep != null && (!round || ret != null);
    } else {
      final v = fm.isEmpty ? <double>[] : (_prices(fm, s, forward: true) ?? const <String, double>{}).values.toList();
      price = v.isEmpty ? 0 : v.reduce((a, b) => a < b ? a : b);
      ok = fm.isNotEmpty;
    }
    final label = round ? T('ذهاب وعودة', 'Round trip', 'Gidiş-dönüş') : T('ذهاب فقط', 'One way', 'Tek yön');
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(color: Color(0xFF0F172A), border: Border(top: BorderSide(color: Color(0xFF1E293B)))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$label${price > 0 ? ' ${T('من', 'from', '')} ${_money(price, s)}' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            Text(T('الأسعار تقديرية وقد تتغير', 'Prices are estimates and may change', 'Fiyatlar tahminidir'), style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8))),
          ]),
        ),
        const SizedBox(width: 12),
        FilledButton(
          onPressed: ok ? () => _continue(s) : null,
          style: FilledButton.styleFrom(backgroundColor: kSky, foregroundColor: kNavy, minimumSize: const Size(120, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          child: Text(T('متابعة', 'Continue', 'Devam'), style: const TextStyle(fontWeight: FontWeight.w900)),
        ),
      ]),
    );
  }
}
