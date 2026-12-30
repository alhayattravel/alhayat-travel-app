import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart';

import '../data/content.dart';
import '../external.dart';
import '../links.dart';
import '../models.dart';
import '../services/api_service.dart';
import '../site_data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import 'flight_results_screen.dart';
import 'flights_screen.dart';

void push(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

const Map<String, List<String>> _extraNames = {
  'KHI': ['كراتشي', 'Karachi', 'Karaçi'],
  'LON': ['لندن', 'London', 'Londra'],
};

String nameOf(AppState s, String code) {
  final e = _extraNames[code];
  if (e != null && s.cityByCode(code) == null) return e[s.lang == 'ar' ? 0 : (s.lang == 'tr' ? 2 : 1)];
  return s.cityName(code);
}

Map<String, dynamic> searchFor(AppState s, String o, String d, String dep, String ret) => {
      'o': o,
      'd': d,
      'oName': nameOf(s, o),
      'dName': nameOf(s, d),
      'dep': dep,
      'ret': ret,
      'a': 1,
      'c': 0,
      'i': 0,
      'cls': 'economy',
    };

/// يبدأ البحث مباشرة داخل التطبيق بأرخص تاريخ مخزن، وإلا يفتح نموذج الطيران جاهزاً.
Future<void> openRoute(BuildContext context, String o, String d) async {
  final s = context.read<AppState>();
  PriceHit? hit;
  try {
    hit = await s.api.cheapest(o, d, s.currency, s.lang);
  } catch (_) {}
  if (!context.mounted) return;
  final dep = hit?.date ?? ymd(DateTime.now().add(const Duration(days: 14)));
  openFlights(context, searchFor(s, o, d, dep, ''));
}

// ======================= مسارات شائعة =======================
const List<(String, String)> kRoutes = [
  ('DXB', 'LON'), ('DXB', 'IST'), ('CAI', 'IST'), ('RUH', 'CAI'), ('DXB', 'DEL'), ('DXB', 'CAI'),
  ('LON', 'IST'), ('JED', 'KHI'), ('DOH', 'LON'), ('IST', 'PAR'), ('DXB', 'BKK'), ('CMN', 'PAR'),
  ('DXB', 'JED'), ('DXB', 'TBS'), ('DXB', 'BAK'), ('CAI', 'JED'), ('RUH', 'IST'), ('DXB', 'AMM'),
];

class PopularRoutesScreen extends StatelessWidget {
  const PopularRoutesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('popular_routes')), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(s.t('popular_routes_sub'), style: const TextStyle(color: kMuted, fontSize: 12)),
        const SizedBox(height: 14),
        for (final r in kRoutes) RouteTile(o: r.$1, d: r.$2),
      ]),
    );
  }
}

class RouteTile extends StatelessWidget {
  const RouteTile({super.key, required this.o, required this.d});
  final String o, d;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        padding: const EdgeInsets.all(12),
        onTap: () => push(context, RouteExplorerScreen(o: o, d: d)),
        child: Row(children: [
          SizedBox(
            width: 56,
            height: 56,
            child: ClipRRect(borderRadius: BorderRadius.circular(14), child: WikiImage(s.cityByCode(d)?.wiki ?? d)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${nameOf(s, o)} → ${nameOf(s, d)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
              FutureBuilder<PriceHit?>(
                future: s.api.cheapest(o, d, s.currency, s.lang),
                builder: (_, p) => Text(
                  p.data != null ? s.fromPrice(p.data!.price) : (p.connectionState == ConnectionState.done ? s.t('search_now') : '…'),
                  style: const TextStyle(color: kGold, fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ]),
          ),
          const FaIcon(FontAwesomeIcons.plane, size: 14, color: kSky),
        ]),
      ),
    );
  }
}

// ======================= وجهات مميزة =======================
class GuidesScreen extends StatefulWidget {
  const GuidesScreen({super.key});
  @override
  State<GuidesScreen> createState() => _FeaturedState();
}

class _FeaturedState extends State<GuidesScreen> {
  String region = 'all';
  late Future<List<Map<String, dynamic>>> _f;
  @override
  void initState() {
    super.initState();
    _f = Content.destinations();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('guides_title'), style: const TextStyle(fontSize: 15)), actions: const [HeaderActions()]),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _f,
        builder: (_, snap) {
          final all = snap.data;
          if (all == null) return const Padding(padding: EdgeInsets.all(16), child: ListSkeleton());
          final list = all.where((d) => region == 'all' || d['region'] == region).toList();
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text(s.t('guides_sub'), style: const TextStyle(color: kMuted, fontSize: 12)),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final r in const ['all', 'me', 'eu', 'as', 'tips'])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(s.t('reg_$r')),
                      selected: region == r,
                      selectedColor: kGold,
                      backgroundColor: kField,
                      labelStyle: TextStyle(color: region == r ? kNavy : Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                      onSelected: (_) => setState(() => region = r),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 14),
            for (final d in list) _DestCard(d: d, all: all),
          ]);
        },
      ),
    );
  }
}

class _DestCard extends StatelessWidget {
  const _DestCard({required this.d, required this.all});
  final Map<String, dynamic> d;
  final List<Map<String, dynamic>> all;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final tips = d['region'] == 'tips';
    final best = pick(s.lang, '${d['bestAr']}', '${d['bestEn']}');
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Panel(
        padding: EdgeInsets.zero,
        onTap: tips ? null : () => push(context, DestinationDetailScreen(d: d, all: all)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!tips)
            SizedBox(
              height: 170,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                child: Stack(fit: StackFit.expand, children: [
                  WikiImage('${d['wiki']}'),
                  const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
                  PositionedDirectional(
                    start: 14,
                    bottom: 10,
                    child: Text(pick(s.lang, '${d['ar']}', '${d['en']}'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                  ),
                ]),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (tips) Text('${d['emoji']} ${pick(s.lang, '${d['ar']}', '${d['en']}')}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              if (tips) const SizedBox(height: 6),
              Text(pick(s.lang, '${d['descAr']}', '${d['descEn']}'), style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12, height: 1.8)),
              if (best.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(best, style: const TextStyle(color: kGold, fontSize: 11, fontWeight: FontWeight.w800)),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

class DestinationDetailScreen extends StatelessWidget {
  const DestinationDetailScreen({super.key, required this.d, required this.all});
  final Map<String, dynamic> d;
  final List<Map<String, dynamic>> all;

  Widget _box(String title, IconData icon, String body) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [FaIcon(icon, size: 14, color: kSky), const SizedBox(width: 8), Text(title, style: const TextStyle(fontWeight: FontWeight.w900))]),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13, height: 1.9)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final l = s.lang;
    final info = d['info'] as Map<String, dynamic>?;
    final hl = (d['hl'] as List).cast<Map>();
    final tip = pick(l, '${d['tipAr']}', '${d['tipEn']}');
    final iata = '${d['iata']}';
    final others = all.where((x) => x['region'] != 'tips' && x['en'] != d['en']).take(6).toList();
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 240,
          backgroundColor: kNavy,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(pick(l, '${d['ar']}', '${d['en']}'), style: const TextStyle(fontWeight: FontWeight.w900)),
            background: Stack(fit: StackFit.expand, children: [
              WikiImage('${d['wiki']}'),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              if (pick(l, '${d['bestAr']}', '${d['bestEn']}').isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(20)),
                    child: Text(pick(l, '${d['bestAr']}', '${d['bestEn']}'), style: const TextStyle(color: kNavy, fontWeight: FontWeight.w900, fontSize: 11)),
                  ),
                ),
              if (info != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsetsDirectional.only(start: 14, top: 4, bottom: 4),
                  decoration: const BoxDecoration(border: BorderDirectional(start: BorderSide(color: kGold, width: 4))),
                  child: Text(pick(l, '${info['qAr']}', '${info['qEn']}'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, fontStyle: FontStyle.italic, color: Color(0xFFFDE68A), height: 1.8)),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(pick(l, '${info['iAr']}', '${info['iEn']}'), style: const TextStyle(fontSize: 13.5, height: 2, color: Color(0xFFE2E8F0))),
                ),
                SectionTitle(s.t('special'), FontAwesomeIcons.star),
                for (final x in (info['s'] as List))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Padding(padding: EdgeInsets.only(top: 6), child: FaIcon(FontAwesomeIcons.circleCheck, size: 12, color: Color(0xFF34D399))),
                      const SizedBox(width: 10),
                      Expanded(child: Text(pick(l, '${(x as List)[0]}', '${x[1]}'), style: const TextStyle(fontSize: 13, height: 1.8, color: Color(0xFFCBD5E1)))),
                    ]),
                  ),
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.2,
                  children: [
                    for (final f in (info['f'] as List))
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(14)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(pick(l, '${(f['k'] as List)[0]}', '${(f['k'] as List)[1]}'), style: const TextStyle(color: kMuted, fontSize: 10, fontWeight: FontWeight.w700)),
                          Expanded(child: Text(pick(l, '${(f['v'] as List)[0]}', '${(f['v'] as List)[1]}'), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800))),
                        ]),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _box(s.t('what_eat'), FontAwesomeIcons.utensils, pick(l, '${info['eAr']}', '${info['eEn']}')),
                _box(s.t('budget_tips'), FontAwesomeIcons.wallet, pick(l, '${info['bAr']}', '${info['bEn']}')),
              ] else
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(pick(l, '${d['descAr']}', '${d['descEn']}'), style: const TextStyle(fontSize: 13.5, height: 2, color: Color(0xFFE2E8F0))),
                ),
              if (hl.isNotEmpty) ...[
                SectionTitle(s.t('highlights'), FontAwesomeIcons.camera),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.3,
                  children: [
                    for (final h in hl)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(fit: StackFit.expand, children: [
                          WikiImage('${h['wiki']}'),
                          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
                          PositionedDirectional(start: 8, end: 8, bottom: 8, child: Text(pick(l, '${h['ar']}', '${h['en']}'), maxLines: 2, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800))),
                        ]),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              if (tip.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Panel(gold: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.t('insider_tip'), style: const TextStyle(color: kGold, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Text(tip, style: const TextStyle(fontSize: 13, height: 1.9, color: Color(0xFFCBD5E1))),
                  ])),
                ),
              if (iata.isNotEmpty) ...[
                GoldButton(label: s.t('flights_to'), icon: FontAwesomeIcons.plane, onPressed: () => openRoute(context, s.originCode == iata ? 'DXB' : s.originCode, iata)),
                const SizedBox(height: 18),
              ],
              SectionTitle(s.t('more_destinations'), FontAwesomeIcons.compass),
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: others.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => SizedBox(
                    width: 130,
                    child: ImageCard(
                      wiki: '${others[i]['wiki']}',
                      title: pick(l, '${others[i]['ar']}', '${others[i]['en']}'),
                      onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => DestinationDetailScreen(d: others[i], all: all))),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ======================= أدوات مشتركة للتدرج: دولة ← مدن ← تذاكر =======================
Future<PriceHit?> countryPrice(AppState s, Country c) async {
  final cs = c.cities.where((x) => x.code != s.originCode).take(2).toList();
  final r = await Future.wait(cs.map((x) => s.api.cheapest(s.originCode, x.code, s.currency, s.lang)));
  PriceHit? best;
  for (final h in r) {
    if (h != null && (best == null || h.price < best.price)) best = h;
  }
  return best;
}

Widget originButton(BuildContext context, AppState s) => Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: () async {
          final a = await pickAirport(context);
          if (a != null) s.setOrigin(a);
        },
        icon: const FaIcon(FontAwesomeIcons.planeDeparture, size: 13),
        label: Text('${s.t('from')}: ${s.cityName(s.originCode)}', style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    );

Widget _emptyNote(AppState s) => Padding(
      padding: const EdgeInsets.all(24),
      child: Text(s.t('no_prices_city'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.8)),
    );

// ======================= الوجهات المميزة: دول بأسعار من مدينتك =======================
class FeaturedDestinationsScreen extends StatelessWidget {
  const FeaturedDestinationsScreen({super.key});
  @override
  Widget build(BuildContext context) => const _CountriesScreen(mapStyle: false);
}

/// خريطة الأسعار: نفس التدرج بعرض صفوف.
class PriceMapScreen extends StatelessWidget {
  const PriceMapScreen({super.key});
  @override
  Widget build(BuildContext context) => const _CountriesScreen(mapStyle: true);
}

class _CountriesScreen extends StatelessWidget {
  const _CountriesScreen({required this.mapStyle});
  final bool mapStyle;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = kCountries.where((c) => c.cities.any((x) => x.code != s.originCode)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(s.t(mapStyle ? 'price_map' : 'featured')), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(s.t(mapStyle ? 'price_map_sub' : 'featured_sub'), style: const TextStyle(color: kMuted, fontSize: 12)),
        originButton(context, s),
        _CountryGrid(key: ValueKey('cg|${s.originCode}|${s.currency}|$mapStyle'), list: list, mapStyle: mapStyle),
      ]),
    );
  }
}

class _CountryGrid extends StatefulWidget {
  const _CountryGrid({super.key, required this.list, required this.mapStyle});
  final List<Country> list;
  final bool mapStyle;
  @override
  State<_CountryGrid> createState() => _CountryGridState();
}

class _CountryGridState extends State<_CountryGrid> {
  late final Future<List<(Country, PriceHit)>> _f;
  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    _f = () async {
      final out = <(Country, PriceHit)>[];
      var i = 0;
      final res = List<PriceHit?>.filled(widget.list.length, null);
      Future<void> worker() async {
        while (i < widget.list.length) {
          final k = i++;
          try {
            res[k] = await countryPrice(s, widget.list[k]);
          } catch (_) {}
        }
      }

      await Future.wait([for (var w = 0; w < 5; w++) worker()]);
      for (var k = 0; k < widget.list.length; k++) {
        if (res[k] != null) out.add((widget.list[k], res[k]!));
      }
      return out;
    }();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return FutureBuilder<List<(Country, PriceHit)>>(
      future: _f,
      builder: (_, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(padding: EdgeInsets.all(16), child: ListSkeleton());
        }
        final items = snap.data ?? const [];
        if (items.isEmpty) return _emptyNote(s);
        if (widget.mapStyle) {
          return Column(children: [
            for (final it in items)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Panel(
                  padding: const EdgeInsets.all(12),
                  onTap: () => push(context, CountryCitiesScreen(country: it.$1, mapStyle: true)),
                  child: Row(children: [
                    Text(it.$1.flag, style: const TextStyle(fontSize: 26)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(it.$1.name(s.lang), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14))),
                    Text(s.fromPrice(it.$2.price), style: const TextStyle(color: kGold, fontWeight: FontWeight.w900, fontSize: 12)),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right, color: kMuted),
                  ]),
                ),
              ),
          ]);
        }
        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: .95,
          padding: const EdgeInsets.only(top: 12),
          children: [
            for (final it in items)
              ImageCard(
                wiki: it.$1.cities.first.wiki,
                title: '${it.$1.flag} ${it.$1.name(s.lang)}',
                badge: s.fromPrice(it.$2.price),
                onTap: () => push(context, CountryCitiesScreen(country: it.$1)),
              ),
          ],
        );
      },
    );
  }
}

class CountryCitiesScreen extends StatelessWidget {
  const CountryCitiesScreen({super.key, required this.country, this.mapStyle = false});
  final Country country;
  final bool mapStyle;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cities = country.cities.where((x) => x.code != s.originCode).toList();
    return Scaffold(
      appBar: AppBar(title: Text('${country.flag} ${country.name(s.lang)}'), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${s.t('popular_cities')} • ${s.t('from')} ${s.cityName(s.originCode)}', style: const TextStyle(color: kMuted, fontSize: 12)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: .95,
          children: [
            for (final c in cities)
              ImageCard(
                key: ValueKey('cc|${c.code}|${s.originCode}|${s.currency}'),
                wiki: c.wiki,
                title: c.name(s.lang),
                subtitle: country.name(s.lang),
                price: s.api.cheapest(s.originCode, c.code, s.currency, s.lang),
                onTap: () => push(context, CityTicketsScreen(o: s.originCode, d: c.code, cityName: c.name(s.lang), wiki: c.wiki)),
              ),
          ],
        ),
      ]),
    );
  }
}

/// أرخص التذاكر من مدينة المستخدم إلى المدينة المختارة (نفس /flights بالشهر كما في الموقع).
class CityTicketsScreen extends StatefulWidget {
  const CityTicketsScreen({super.key, required this.o, required this.d, required this.cityName, this.wiki, this.dep, this.ret});
  final String o, d, cityName;
  final String? wiki, dep, ret; // dep/ret: تواريخ ثابتة (عطلة نهاية الأسبوع)
  @override
  State<CityTicketsScreen> createState() => _CityTicketsState();
}

class _CityTicketsState extends State<CityTicketsScreen> {
  late Future<List<(FlightOffer, String, String)>> _f;
  String _key = '';

  Future<List<(FlightOffer, String, String)>> _load(AppState s) async {
    if (widget.dep != null) {
      final r = await s.api.flights(o: widget.o, d: widget.d, dep: widget.dep!, ret: widget.ret ?? '', currency: s.currency, lang: s.lang);
      final l = [...r]..sort((a, b) => a.price.compareTo(b.price));
      return [for (final x in l.take(6)) (x, widget.dep!, widget.ret ?? '')];
    }
    final t = DateTime.now();
    final today = ymd(t);
    final ms = [for (var k = 0; k < 2; k++) DateTime(t.year, t.month + k, 1)];
    final parts = await Future.wait(ms.map((m) => s.api
        .flights(o: widget.o, d: widget.d, dep: '${m.year}-${m.month.toString().padLeft(2, '0')}', currency: s.currency, lang: s.lang)
        .catchError((_) => <FlightOffer>[])));
    final rows = parts.expand((x) => x).where((x) => x.price > 0 && x.departureAt.length >= 10 && x.departureAt.substring(0, 10).compareTo(today) > 0).toList()
      ..sort((a, b) => a.price.compareTo(b.price));
    final seen = <String>{};
    final out = <(FlightOffer, String, String)>[];
    for (final x in rows) {
      final day = x.departureAt.substring(0, 10);
      if (seen.add(day)) out.add((x, day, ''));
      if (out.length >= 6) break;
    }
    return out;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    final k = '${s.currency}|${s.lang}|${s.originCode}';
    if (k != _key) {
      _key = k;
      _f = _load(s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final from = s.cityName(widget.o);
    return Scaffold(
      appBar: AppBar(title: Text('${s.t('cheapest_to')} ${widget.cityName}', style: const TextStyle(fontSize: 15)), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (widget.wiki != null)
          SizedBox(height: 140, child: ClipRRect(borderRadius: BorderRadius.circular(18), child: WikiImage(widget.wiki!))),
        const SizedBox(height: 12),
        Text(widget.dep != null ? s.t('same_weekend_deals') : '${s.t('cheapest_upcoming')} $from', style: const TextStyle(color: kMuted, fontSize: 12)),
        const SizedBox(height: 10),
        FutureBuilder<List<(FlightOffer, String, String)>>(
          future: _f,
          builder: (_, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(padding: EdgeInsets.all(16), child: ListSkeleton());
            }
            final rows = snap.data ?? const [];
            if (rows.isEmpty) return _emptyNote(s);
            return Column(children: [
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Panel(
                    padding: const EdgeInsets.all(12),
                    onTap: () => openFlights(context, searchFor(s, widget.o, widget.d, r.$2, r.$3)),
                    child: Row(children: [
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: CachedNetworkImage(
                          imageUrl: 'https://pics.avs.io/80/80/${r.$1.airline}.png',
                          errorWidget: (_, __, ___) => Center(child: Text(r.$1.airline, style: const TextStyle(fontSize: 11, color: kMuted))),
                          placeholder: (_, __) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(
                            '${s.dateLabel(DateTime.parse(r.$2))}${r.$3.isNotEmpty ? ' – ${s.dateLabel(DateTime.parse(r.$3))}' : ''}',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                          Text(
                            [
                              if (r.$1.departureAt.length >= 16) r.$1.departureAt.substring(11, 16),
                              fmtDuration(r.$1.durationTo),
                              r.$1.transfers == 0 ? s.t('direct') : '${r.$1.transfers} ${s.t('stops')}',
                            ].where((e) => e.isNotEmpty).join(' · '),
                            style: const TextStyle(color: kMuted, fontSize: 11),
                          ),
                        ]),
                      ),
                      Text('${s.number(r.$1.price)} ${s.currency}', textDirection: TextDirection.ltr, style: const TextStyle(color: kGold, fontWeight: FontWeight.w900, fontSize: 14)),
                    ]),
                  ),
                ),
              Text(s.t('price_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 10, height: 1.7)),
            ]);
          },
        ),
        const SizedBox(height: 14),
        GoldButton(
          label: s.t('search_flights'),
          icon: FontAwesomeIcons.magnifyingGlass,
          onPressed: () => push(context, FlightsScreen(origin: Airport(code: widget.o, city: from), destination: Airport(code: widget.d, city: widget.cityName))),
        ),
        const SizedBox(height: 10),
        GoldButton(label: s.t('cheapest_months'), outlined: true, icon: FontAwesomeIcons.calendarDays, onPressed: () => push(context, RouteExplorerScreen(o: widget.o, d: widget.d))),
      ]),
    );
  }
}

// ======================= مسار: أرخص الأشهر ← أرخص الأيام ← بحث =======================
class RouteExplorerScreen extends StatefulWidget {
  const RouteExplorerScreen({super.key, required this.o, required this.d});
  final String o, d;
  @override
  State<RouteExplorerScreen> createState() => _RouteExplorerState();
}

class _RouteExplorerState extends State<RouteExplorerScreen> {
  late Future<List<(DateTime, Map<String, double>)>> _f;
  String _key = '';
  int? sel; // الشهر المختار

  Future<List<(DateTime, Map<String, double>)>> _load(AppState s) async {
    final now = DateTime.now();
    final ms = [for (var i = 0; i < 4; i++) DateTime(now.year, now.month + i, 1)];
    final res = await Future.wait(ms.map((m) async {
      try {
        return await s.api.calendar(widget.o, widget.d, '${m.year}-${m.month.toString().padLeft(2, '0')}', s.currency, s.lang);
      } catch (_) {
        return <String, double>{};
      }
    }));
    return [for (var i = 0; i < ms.length; i++) (ms[i], res[i])];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    final k = '${s.currency}|${s.lang}';
    if (k != _key) {
      _key = k;
      _f = _load(s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final today = ymd(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: Text('${nameOf(s, widget.o)} → ${nameOf(s, widget.d)}', style: const TextStyle(fontSize: 15)), actions: const [HeaderActions()]),
      body: FutureBuilder<List<(DateTime, Map<String, double>)>>(
        future: _f,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(16), child: ListSkeleton());
          final data = snap.data ?? const [];
          final months = <int, double>{};
          final all = <(String, double)>[];
          for (var i = 0; i < data.length; i++) {
            final v = data[i].$2.entries.where((e) => e.key.compareTo(today) >= 0).toList();
            if (v.isEmpty) continue;
            months[i] = v.map((e) => e.value).reduce((a, b) => a < b ? a : b);
            all.addAll(v.map((e) => (e.key, e.value)));
          }
          if (all.isEmpty) {
            return ListView(padding: const EdgeInsets.all(16), children: [
              _emptyNote(s),
              GoldButton(label: s.t('search_flights'), icon: FontAwesomeIcons.magnifyingGlass, onPressed: () => push(context, FlightsScreen(origin: Airport(code: widget.o, city: nameOf(s, widget.o)), destination: Airport(code: widget.d, city: nameOf(s, widget.d))))),
            ]);
          }
          final best = months.values.reduce((a, b) => a < b ? a : b);
          List<(String, double)> days;
          if (sel != null && data[sel!].$2.isNotEmpty) {
            days = data[sel!].$2.entries.where((e) => e.key.compareTo(today) >= 0).map((e) => (e.key, e.value)).toList();
          } else {
            days = [...all];
          }
          days.sort((a, b) {
            final c = a.$2.compareTo(b.$2);
            return c != 0 ? c : a.$1.compareTo(b.$1);
          });
          if (sel == null) days = days.take(6).toList();
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text(s.t('cheapest_months'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
            const SizedBox(height: 4),
            Text(s.t('tap_month'), style: const TextStyle(color: kMuted, fontSize: 11)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.1,
              children: [
                for (final e in months.entries)
                  GestureDetector(
                    onTap: () => setState(() => sel = sel == e.key ? null : e.key),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: sel == e.key ? kSky.withValues(alpha: .12) : kCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: sel == e.key ? kSky : (e.value == best ? const Color(0xFF22C55E) : Colors.white10), width: 1.5),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(DateFormat.yMMMM(s.lang).format(data[e.key].$1), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                        Text('${s.t('from_lc')} ${s.number(e.value)} ${s.currency}', style: const TextStyle(color: kSky, fontWeight: FontWeight.w800, fontSize: 12)),
                        if (e.value == best) Text(s.t('cheapest_month'), style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 10, fontWeight: FontWeight.w800)),
                      ]),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text(sel == null ? s.t('cheapest_days') : '${s.t('cheapest_days')} • ${DateFormat.yMMMM(s.lang).format(data[sel!].$1)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
            const SizedBox(height: 10),
            for (final x in days)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  onTap: () => openFlights(context, searchFor(s, widget.o, widget.d, x.$1, '')),
                  child: Row(children: [
                    Expanded(child: Text(s.dateLabel(DateTime.parse(x.$1)), style: const TextStyle(fontWeight: FontWeight.w800))),
                    Text('${s.number(x.$2)} ${s.currency}', textDirection: TextDirection.ltr, style: const TextStyle(color: kGold, fontWeight: FontWeight.w900)),
                    const SizedBox(width: 8),
                    const FaIcon(FontAwesomeIcons.magnifyingGlass, size: 13, color: kSky),
                  ]),
                ),
              ),
            Text(s.t('price_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 10, height: 1.7)),
          ]);
        },
      ),
    );
  }
}

// ======================= عروض نهاية الأسبوع =======================
class WeekendCard extends StatelessWidget {
  const WeekendCard({super.key, required this.deal, this.width = 190});
  final WeekendDeal deal;
  final double width;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final city = s.cityByCode(deal.code);
    return SizedBox(
      width: width,
      child: ImageCard(
        wiki: city?.wiki ?? deal.code,
        title: nameOf(s, deal.code),
        subtitle: '${deal.dep} → ${deal.ret}',
        badge: s.fromPrice(deal.price),
        onTap: () => push(context, CityTicketsScreen(o: s.originCode, d: deal.code, cityName: nameOf(s, deal.code), wiki: city?.wiki, dep: deal.dep, ret: deal.ret)),
      ),
    );
  }
}

/// شريط أفقي لكل العروض + بطاقة "المزيد من العروض".
class WeekendRow extends StatelessWidget {
  const WeekendRow({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return FutureBuilder<List<WeekendDeal>>(
      key: ValueKey('wk|${s.originCode}|${s.currency}'),
      future: s.api.weekendDeals(s.originCode, s.currency, s.lang, 0),
      builder: (_, snap) {
        final list = snap.data ?? const <WeekendDeal>[];
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox(height: 190, child: ListSkeleton(count: 1, height: 170));
        }
        if (list.isEmpty) return const SizedBox.shrink();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionTitle(s.t('weekend'), FontAwesomeIcons.suitcaseRolling),
          Text(s.t('weekend_sub'), style: const TextStyle(color: kMuted, fontSize: 11)),
          const SizedBox(height: 10),
          SizedBox(
            height: 190,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final d in list) Padding(padding: const EdgeInsetsDirectional.only(end: 10), child: WeekendCard(deal: d)),
              SizedBox(
                width: 120,
                child: Panel(
                  gold: true,
                  onTap: () => push(context, const WeekendDealsScreen()),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const FaIcon(FontAwesomeIcons.arrowRight, color: kGold),
                    const SizedBox(height: 8),
                    Text(s.t('more_deals'), textAlign: TextAlign.center, style: const TextStyle(color: kGold, fontWeight: FontWeight.w900, fontSize: 12)),
                  ]),
                ),
              ),
            ]),
          ),
        ]);
      },
    );
  }
}

class WeekendDealsScreen extends StatefulWidget {
  const WeekendDealsScreen({super.key});
  @override
  State<WeekendDealsScreen> createState() => _WeekendDealsState();
}

class _WeekendDealsState extends State<WeekendDealsScreen> {
  int weeks = 1; // عدد نهايات الأسبوع المعروضة

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('weekend')), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (var w = 0; w < weeks; w++)
          FutureBuilder<List<WeekendDeal>>(
            key: ValueKey('wkd|$w|${s.originCode}|${s.currency}'),
            future: s.api.weekendDeals(s.originCode, s.currency, s.lang, w),
            builder: (_, snap) {
              final list = snap.data;
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 10),
                  child: Text(w == 0 ? s.t('this_weekend') : '${s.t('weekend_n')} +$w', style: const TextStyle(color: kGold, fontWeight: FontWeight.w900, fontSize: 14)),
                ),
                if (list == null)
                  const Padding(padding: EdgeInsets.all(16), child: ListSkeleton())
                else if (list.isEmpty)
                  Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(s.t('no_deals'), style: const TextStyle(color: kMuted)))
                else
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: .95,
                    children: [for (final d in list) WeekendCard(deal: d, width: double.infinity)],
                  ),
              ]);
            },
          ),
        if (weeks < 4) Padding(padding: const EdgeInsets.only(top: 12), child: GoldButton(label: s.t('more_deals'), outlined: true, onPressed: () => setState(() => weeks++))),
      ]),
    );
  }
}

// ======================= صفحات ثابتة =======================
class PageScreen extends StatelessWidget {
  const PageScreen({super.key, required this.slug, required this.title});
  final String slug, title;
  @override
  Widget build(BuildContext context) {
    if (slug == 'why-us') return const WhyUsScreen();
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: const [HeaderActions()]),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: Content.page(s.lang, slug),
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(16), child: ListSkeleton());
          final p = snap.data;
          if (p == null) return Center(child: Text(s.t('page_missing')));
          final secs = (p['s'] as List? ?? const []).cast<Map>();
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text('${p['t']}', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: kGold)),
            const SizedBox(height: 14),
            for (final sec in secs)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${sec['h']}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5)),
                    const SizedBox(height: 8),
                    for (final para in (sec['p'] as List? ?? const []))
                      Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('$para', style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13, height: 1.9))),
                    for (final li in (sec['ul'] as List? ?? const []))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Padding(padding: EdgeInsets.only(top: 8), child: Icon(Icons.circle, size: 6, color: kGold)),
                          const SizedBox(width: 10),
                          Expanded(child: Text('$li', style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13, height: 1.9))),
                        ]),
                      ),
                  ]),
                ),
              ),
            if (slug == 'contact') GoldButton(label: s.t('chat_whatsapp'), icon: FontAwesomeIcons.whatsapp, onPressed: () => openExternal(context, Links.wa())),
          ]);
        },
      ),
    );
  }
}

class WhyUsScreen extends StatelessWidget {
  const WhyUsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final i = s.lang == 'ar' ? 0 : 1;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('why_us')), actions: const [HeaderActions()]),
      body: FutureBuilder<List<List<String>>>(
        future: Content.whyUs(),
        builder: (_, snap) {
          final p = snap.data;
          if (p == null) return const Padding(padding: EdgeInsets.all(16), child: ListSkeleton());
          // الأزواج: [عنوان، عنوان فرعي، (عنوان بطاقة، نص)...]
          final rows = <Widget>[];
          for (var k = 2; k + 1 < p.length; k += 2) {
            rows.add(Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p[k][i], style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                  const SizedBox(height: 6),
                  Text(p[k + 1][i], style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13, height: 1.9)),
                ]),
              ),
            ));
          }
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text(p[0][i], style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
            Text(p[1][i], style: const TextStyle(color: kSky, fontSize: 12)),
            const SizedBox(height: 14),
            ...rows,
          ]);
        },
      ),
    );
  }
}

// ======================= eSIM والجولات (الخطوة الأخيرة فقط خارجياً) =======================
class PartnerScreen extends StatelessWidget {
  const PartnerScreen({super.key, required this.kind});
  final String kind; // esim | tours
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final esim = kind == 'esim';
    return Scaffold(
      appBar: AppBar(title: Text(s.t(kind)), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(
          gold: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(child: FaIcon(esim ? FontAwesomeIcons.simCard : FontAwesomeIcons.ticket, size: 38, color: esim ? const Color(0xFFA78BFA) : const Color(0xFFF472B6))),
            const SizedBox(height: 14),
            Text(s.t(esim ? 'esim_sub' : 'tours_sub'), textAlign: TextAlign.center, style: const TextStyle(height: 1.8, fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            GoldButton(
              label: s.t(esim ? 'open_esim' : 'open_tours'),
              icon: FontAwesomeIcons.arrowUpRightFromSquare,
              onPressed: () => openExternal(context, Uri.parse('${Links.site}/index.html?go=$kind')),
            ),
            const SizedBox(height: 10),
            Text(s.t('final_step_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 10, height: 1.7)),
          ]),
        ),
      ]),
    );
  }
}
