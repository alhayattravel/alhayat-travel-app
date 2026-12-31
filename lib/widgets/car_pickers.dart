import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../car_models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// آخر مواقع السيارات (محفوظة محلياً).
class CarRecents {
  static const _k = 'car_recent';
  static Future<List<CarLoc>> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final l = jsonDecode(p.getString(_k) ?? '[]') as List;
      return l.map((e) => CarLoc.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> add(CarLoc c) async {
    try {
      final p = await SharedPreferences.getInstance();
      final cur = await load();
      final out = [c, ...cur.where((x) => x.name != c.name)].take(6).toList();
      await p.setString(_k, jsonEncode(out.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }
}

typedef _Pop = ({String ar, String en, String tr, String sa, String se, String st, String type, Map<String, dynamic> loc});

const List<_Pop> _popular = [
  (ar: 'مطار دبي الدولي (DXB)', en: 'Dubai International Airport (DXB)', tr: 'Dubai Uluslararası Havalimanı (DXB)', sa: 'الإمارات', se: 'United Arab Emirates', st: 'Birleşik Arap Emirlikleri', type: 'airport', loc: {'iata': 'DXB'}),
  (ar: 'مطار الملكة علياء (AMM)', en: 'Queen Alia International Airport (AMM)', tr: 'Kraliçe Alia Havalimanı (AMM)', sa: 'الأردن', se: 'Jordan', st: 'Ürdün', type: 'airport', loc: {'iata': 'AMM'}),
  (ar: 'مطار هيثرو (LHR)', en: 'London Heathrow Airport (LHR)', tr: 'Londra Heathrow (LHR)', sa: 'المملكة المتحدة', se: 'United Kingdom', st: 'Birleşik Krallık', type: 'airport', loc: {'iata': 'LHR'}),
  (ar: 'مطار القاهرة الدولي (CAI)', en: 'Cairo International Airport (CAI)', tr: 'Kahire Havalimanı (CAI)', sa: 'مصر', se: 'Egypt', st: 'Mısır', type: 'airport', loc: {'iata': 'CAI'}),
  (ar: 'مطار إسطنبول (IST)', en: 'Istanbul Airport (IST)', tr: 'İstanbul Havalimanı (IST)', sa: 'تركيا', se: 'Türkiye', st: 'Türkiye', type: 'airport', loc: {'iata': 'IST'}),
  (ar: 'دبي', en: 'Dubai', tr: 'Dubai', sa: 'الإمارات', se: 'United Arab Emirates', st: 'Birleşik Arap Emirlikleri', type: 'city', loc: {'lat': 25.2048, 'lng': 55.2708}),
  (ar: 'أبوظبي', en: 'Abu Dhabi', tr: 'Abu Dabi', sa: 'الإمارات', se: 'United Arab Emirates', st: 'Birleşik Arap Emirlikleri', type: 'city', loc: {'lat': 24.4539, 'lng': 54.3773}),
  (ar: 'إسطنبول', en: 'Istanbul', tr: 'İstanbul', sa: 'تركيا', se: 'Türkiye', st: 'Türkiye', type: 'city', loc: {'lat': 41.0082, 'lng': 28.9784}),
];

Future<CarLoc?> pickCarLocation(BuildContext context) => goldSheet<CarLoc>(context, const _CarLocSheet(), tall: true);

class _CarLocSheet extends StatefulWidget {
  const _CarLocSheet();
  @override
  State<_CarLocSheet> createState() => _CarLocSheetState();
}

class _CarLocSheetState extends State<_CarLocSheet> {
  final _q = TextEditingController();
  Timer? _t;
  List<CarLoc> _res = [];
  List<CarLoc> _recent = [];
  bool _busy = false, _err = false;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    CarRecents.load().then((r) {
      if (mounted) setState(() => _recent = r);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _t?.cancel();
    final term = v.trim();
    if (term.length < 2) {
      setState(() {
        _res = [];
        _busy = false;
        _err = false;
      });
      return;
    }
    _t = Timer(const Duration(milliseconds: 260), () => _search(term));
  }

  Future<void> _search(String term) async {
    final s = context.read<AppState>();
    final id = ++_seq;
    setState(() {
      _busy = true;
      _err = false;
    });
    try {
      final r = await s.api.carLocations(term, s.lang);
      if (!mounted || id != _seq) return;
      setState(() {
        _res = r.results;
        _busy = false;
      });
    } catch (_) {
      if (mounted && id == _seq) setState(() {
        _busy = false;
        _err = true;
      });
    }
  }

  void _done(CarLoc c) {
    CarRecents.add(c);
    Navigator.pop(context, c);
  }

  Future<void> _mine() async {
    final s = context.read<AppState>();
    setState(() {
      _busy = true;
      _err = false;
    });
    try {
      final g = (await s.api.carLocations('', s.lang)).geo;
      if (g.city.isEmpty) throw 0;
      final r = (await s.api.carLocations(g.city, s.lang)).results;
      if (r.isEmpty) throw 0;
      if (!mounted) return;
      _done(r.firstWhere((x) => x.type == 'city', orElse: () => r.first));
    } catch (_) {
      if (mounted) setState(() {
        _busy = false;
        _err = true;
      });
    }
  }

  Widget _row(CarLoc c) => ListTile(
        dense: true,
        leading: Text(c.emoji, style: const TextStyle(fontSize: 20)),
        title: Text(c.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        subtitle: c.sub.isEmpty ? null : Text(c.sub, style: const TextStyle(fontSize: 11.5, color: kMuted)),
        onTap: () => _done(c),
      );

  Widget _sec(String t) => Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 4), child: Text(t, style: const TextStyle(color: kGold, fontSize: 11.5, fontWeight: FontWeight.w800)));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final typing = _q.text.trim().length >= 2;
    final pops = _popular.map((p) {
      final n = s.lang == 'ar' ? p.ar : (s.lang == 'tr' ? p.tr : p.en);
      final sub = s.lang == 'ar' ? p.sa : (s.lang == 'tr' ? p.st : p.se);
      return CarLoc(name: n, sub: sub, type: p.type, loc: p.loc, iata: p.type == 'airport' ? '${p.loc['iata']}' : '');
    }).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        child: TextField(
          controller: _q,
          autofocus: true,
          onChanged: (v) {
            setState(() {});
            _onChanged(v);
          },
          decoration: InputDecoration(
            hintText: s.t('cx_typing'),
            prefixIcon: const Icon(Icons.search, color: kGold),
            suffixIcon: _busy ? const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: kGold))) : null,
          ),
        ),
      ),
      Expanded(
        child: ListView(children: [
          if (_err) Padding(padding: const EdgeInsets.all(16), child: Text(s.t('cx_geoFail'), style: const TextStyle(color: Color(0xFFFBBF24), fontSize: 13))),
          if (typing) ...[
            if (_res.isNotEmpty) _sec(s.t('cx_res')),
            ..._res.map(_row),
            if (_res.isEmpty && !_busy && !_err) Padding(padding: const EdgeInsets.all(16), child: Text(s.t('cx_none'), style: const TextStyle(color: kMuted))),
          ] else ...[
            ListTile(
              leading: const FaIcon(FontAwesomeIcons.locationCrosshairs, color: kGold, size: 18),
              title: Text(s.t('cx_cur'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              subtitle: Text(s.t('cx_curS'), style: const TextStyle(fontSize: 11.5, color: kMuted)),
              onTap: _busy ? null : _mine,
            ),
            if (_recent.isNotEmpty) _sec(s.t('cx_rec')),
            ..._recent.map(_row),
            _sec(s.t('cx_pop')),
            ...pops.map(_row),
          ],
        ]),
      ),
    ]);
  }
}

/// قائمة أوقات كل 30 دقيقة.
Future<String?> pickCarTime(BuildContext context, String current) {
  final times = [for (var h = 0; h < 24; h++) for (final m in ['00', '30']) '${h.toString().padLeft(2, '0')}:$m'];
  return goldSheet<String>(
    context,
    SizedBox(
      height: MediaQuery.of(context).size.height * .6,
      child: ListView.builder(
        itemCount: times.length,
        itemBuilder: (_, i) => ListTile(
          dense: true,
          title: Text(times[i], textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: times[i] == current ? kGold : Colors.white)),
          onTap: () => Navigator.pop(context, times[i]),
        ),
      ),
    ),
  );
}
