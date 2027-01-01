import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../links.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/car_strip.dart';
import '../widgets/common.dart';
import '../widgets/login_gate.dart';
import 'flights_screen.dart';
import 'listing_results_screen.dart';
import 'web_screen.dart';

/// نتائج بحث الطيران أصلية بالكامل (تُحفظ في آخر عمليات البحث).
void openFlights(BuildContext context, Map<String, dynamic> search) {
  final s = context.read<AppState>();
  s.addRecent(search);
  s.trip = search;
  Navigator.push(context, MaterialPageRoute(builder: (_) => FlightResultsScreen(search: search)));
}

String fmtDuration(int min) {
  if (min <= 0) return '';
  final h = min ~/ 60, m = min % 60;
  return '${h}h ${m.toString().padLeft(2, '0')}m';
}

class FlightResultsScreen extends StatefulWidget {
  const FlightResultsScreen({super.key, required this.search});
  final Map<String, dynamic> search;
  @override
  State<FlightResultsScreen> createState() => _FlightResultsScreenState();
}

/// النتائج هي محرك البحث الحي نفسه (بفرزه وفلاتره الأصلية) داخل إطار نظيف.
class _FlightResultsScreenState extends State<FlightResultsScreen> {
  late Map<String, dynamic> search = Map<String, dynamic>.from(widget.search);

  List<Map<String, dynamic>> get _legs {
    final l = Links.legsOf(search);
    return l.length > 1 ? l : [];
  }

  /// نفس ترابط الموقع: فنادق وسيارات مدينة الوصول بتواريخ الرحلة دون إعادة إدخال.
  Widget _linked(AppState s) {
    final legs = _legs;
    final last = legs.isNotEmpty ? legs.last : search;
    final dest = Airport(code: '${last['d']}', city: '${search['dName'] ?? last['d']}');
    final stay = tripStayDates({'dep': legs.isNotEmpty ? legs.last['dep'] : search['dep'], 'ret': legs.isNotEmpty ? '' : search['ret']});
    if (stay == null) return const SizedBox.shrink();
    return Column(mainAxisSize: MainAxisSize.min, children: [
     CarsStrip(dest: dest, from: stay.$1, to: stay.$2, startCollapsed: true),
     Container(
      color: kNavy,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: SafeArea(
        top: false,
        child: Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: kGold, side: const BorderSide(color: kGold), minimumSize: const Size(0, 44)),
              onPressed: () => openHotelResults(context,
                  city: dest, cin: stay.$1, cout: stay.$2, adults: (search['a'] ?? 1) as int, children: (search['c'] ?? 0) as int),
              icon: const FaIcon(FontAwesomeIcons.bed, size: 14),
              label: Text('${s.t('tab_hotels')} • ${dest.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: kSky, side: const BorderSide(color: kSky), minimumSize: const Size(0, 44)),
              onPressed: () => openCarsForTrip(context, dest, stay.$1, stay.$2),
              icon: const FaIcon(FontAwesomeIcons.car, size: 14),
              label: Text('${s.t('tab_cars')} • ${dest.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
      ),
     ),
    ]);
  }

  String _route() {
    final legs = _legs;
    if (legs.isNotEmpty) return [legs.first['o'], ...legs.map((l) => l['d'])].join(' → ');
    return '${search['oName'] ?? search['o']} → ${search['dName'] ?? search['d']}';
  }

  String _dates(AppState s) {
    String f(dynamic v) {
      final d = DateTime.tryParse('${v ?? ''}');
      return d == null ? '' : s.dateLabel(d);
    }

    final legs = _legs;
    if (legs.isNotEmpty) return '${legs.length} ${s.t('multicity')} • ${f(legs.first['dep'])}';
    final r = f(search['ret']);
    return r.isEmpty ? f(search['dep']) : '${f(search['dep'])} – $r';
  }

  Future<void> _modify() => goldSheet(
        context,
        Builder(
          builder: (ctx) => Padding(
            padding: const EdgeInsets.all(16),
            child: FlightForm(
              initial: search,
              onSubmit: (m) {
                Navigator.pop(ctx);
                final s = context.read<AppState>();
                s.addRecent(m);
                s.trip = m;
                setState(() => search = m);
              },
            ),
          ),
        ),
      );

  Future<void> _alert() async {
    final s = context.read<AppState>();
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (s.hasAlert(search)) {
      s.removeAlert(search);
      messenger.showSnackBar(SnackBar(content: Text(s.t('ux_alert_off'))));
      return;
    }
    final m = Map<String, dynamic>.from(search);
    double? base;
    try {
      final dep = '${m['dep']}';
      final c = await s.api.calendar('${m['o']}', '${m['d']}', dep.substring(0, 7), s.currency, s.lang);
      base = c[dep];
    } catch (_) {}
    s.addAlert(m, base);
    messenger.showSnackBar(SnackBar(content: Text(s.t('ux_alert_on'))));
  }

  Future<void> _share(AppState s) async {
    await Clipboard.setData(ClipboardData(text: '${_route()}\n${Links.flightResults(search, s.currency, s.lang)}'));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('ux_link_copied'))));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final alert = s.hasAlert(search);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: _modify,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLine)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(_route(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
              Text(_dates(s), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: kMuted)),
            ]),
          ),
        ),
        actions: [
          IconButton(
            tooltip: s.t('ux_alerts'),
            visualDensity: VisualDensity.compact,
            icon: FaIcon(alert ? FontAwesomeIcons.solidBell : FontAwesomeIcons.bell, size: 17, color: kGold),
            onPressed: _alert,
          ),
          IconButton(
            tooltip: s.t('save'),
            visualDensity: VisualDensity.compact,
            icon: FaIcon(s.isSaved(search) ? FontAwesomeIcons.solidHeart : FontAwesomeIcons.heart, size: 17, color: const Color(0xFFF43F5E)),
            onPressed: () => s.toggleSaved(search),
          ),
          IconButton(
            tooltip: s.t('ux_share'),
            visualDensity: VisualDensity.compact,
            icon: const FaIcon(FontAwesomeIcons.shareNodes, size: 17),
            onPressed: () => _share(s),
          ),
        ],
      ),
      body: Column(children: [
        Expanded(child: WebPane(url: Links.flightResults(search, s.currency, s.lang), quiet: true)),
        _linked(s),
      ]),
    );
  }
}
