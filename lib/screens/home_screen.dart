import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../links.dart';
import '../models.dart';
import '../services/api_service.dart';
import '../site_data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'cars_screen.dart';
import 'flights_screen.dart';
import 'hotels_screen.dart';
import 'web_screen.dart';

void _push(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool allCountries = false;

  Widget _category(IconData i, Color color, String label, VoidCallback f) => SizedBox(
        width: (MediaQuery.of(context).size.width - 32 - 16) / 3,
        child: Panel(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
          onTap: f,
          child: Column(children: [
            FaIcon(i, color: color, size: 22),
            const SizedBox(height: 8),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          ]),
        ),
      );

  Future<void> _country(Country c) async {
    final s = context.read<AppState>();
    await goldSheet(
      context,
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionTitle('${c.flag} ${c.name(s.lang)}', FontAwesomeIcons.locationDot),
          for (final x in c.cities)
            if (x.code != s.originCode) _CityRow(city: x, outer: context),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final countries = kCountries.where((c) => c.cities.any((x) => x.code != s.originCode)).toList();
    final shown = allCountries ? countries : countries.take(8).toList();
    final featured = ['IST', 'DXB', 'CAI', 'LON', 'PAR', 'BKK', 'TBS', 'MLE'].map(s.cityByCode).whereType<City>().toList();
    final priceKey = '${s.originCode}|${s.currency}';

    return Scaffold(
      appBar: AppBar(title: const Brand(), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _Hero(),
        const SizedBox(height: 16),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SectionTitle(s.t('quotes_title'), FontAwesomeIcons.quoteRight),
            for (final k in const ['quote1', 'quote2'])
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(14)),
                child: Text(s.t(k), style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, height: 1.7)),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _category(FontAwesomeIcons.plane, kSky, s.t('tab_flights'), () => _push(context, const FlightsScreen())),
          _category(FontAwesomeIcons.bed, const Color(0xFFFBBF24), s.t('tab_hotels'), () => _push(context, const HotelsScreen())),
          _category(FontAwesomeIcons.car, const Color(0xFF34D399), s.t('tab_cars'), () => _push(context, const CarsScreen())),
          _category(FontAwesomeIcons.simCard, const Color(0xFFA78BFA), s.t('esim'), () => _push(context, WebScreen(title: s.t('esim'), sitePage: 'esim'))),
          _category(FontAwesomeIcons.ticket, const Color(0xFFF472B6), s.t('tours'), () => _push(context, WebScreen(title: s.t('tours'), sitePage: 'tours'))),
        ]),
        const SizedBox(height: 24),
        SectionTitle(s.t('featured'), FontAwesomeIcons.compass),
        SizedBox(
          height: 190,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: featured.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => SizedBox(
              width: 140,
              child: _ImageCard(
                wiki: featured[i].wiki,
                title: featured[i].name(s.lang),
                onTap: () => _push(context, FlightsScreen(destination: Airport(code: featured[i].code, city: featured[i].name(s.lang)))),
              ),
            ),
          ),
        ),
        if (s.recents.isNotEmpty) ...[
          const SizedBox(height: 24),
          SectionTitle(s.t('continue_title'), FontAwesomeIcons.clockRotateLeft, color: kSky),
          for (final r in s.recents.take(3))
            Padding(padding: const EdgeInsets.only(bottom: 8), child: SearchRow(search: r)),
        ],
        const SizedBox(height: 24),
        SectionTitle(s.t('popular_title'), FontAwesomeIcons.earthAmericas),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () async {
              final a = await pickAirport(context);
              if (a != null) s.setOrigin(a);
            },
            icon: const FaIcon(FontAwesomeIcons.planeDeparture, size: 13),
            label: Text('${s.t('from')}: ${s.cityName(s.originCode)}', style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: .9,
          children: [
            for (final c in shown)
              _ImageCard(
                key: ValueKey('${c.iso}|$priceKey'),
                wiki: c.cities.firstWhere((x) => x.code != s.originCode).wiki,
                title: '${c.flag} ${c.name(s.lang)}',
                price: _countryPrice(s, c),
                onTap: () => _country(c),
              ),
          ],
        ),
        if (!allCountries) TextButton(onPressed: () => setState(() => allCountries = true), child: Text(s.t('see_all'))),
        const SizedBox(height: 16),
        _Weekend(key: ValueKey('wk|$priceKey')),
        const SizedBox(height: 24),
        Panel(
          child: Column(children: [
            Text(s.t('how_title'), style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            for (final x in const [
              (FontAwesomeIcons.magnifyingGlass, 'how1', 'how1b'),
              (FontAwesomeIcons.sliders, 'how2', 'how2b'),
              (FontAwesomeIcons.shieldHalved, 'how3', 'how3b'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(children: [
                  CircleAvatar(backgroundColor: kField, child: FaIcon(x.$1, size: 16, color: kGold)),
                  const SizedBox(height: 6),
                  Text(s.t(x.$2), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  Text(s.t(x.$3), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 11, height: 1.7)),
                ]),
              ),
            Text(s.t('partners_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 10)),
          ]),
        ),
      ]),
    );
  }

  Future<PriceHit?> _countryPrice(AppState s, Country c) async {
    final cities = c.cities.where((x) => x.code != s.originCode).take(2);
    final hits = await Future.wait(cities.map((x) => s.api.cheapest(s.originCode, x.code, s.currency, s.lang)));
    PriceHit? best;
    for (final h in hits.whereType<PriceHit>()) {
      if (best == null || h.price < best.price) best = h;
    }
    return best;
  }
}

class _Hero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(children: [
        Positioned.fill(child: WikiImage('Santorini')),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 40),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kBg.withValues(alpha: .7), kBg.withValues(alpha: .93)]),
            border: Border.all(color: Colors.white10),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(children: [
            Text(s.t('hero_title'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, height: 1.5)),
            const SizedBox(height: 10),
            Text(s.t('hero_sub'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.7)),
          ]),
        ),
      ]),
    );
  }
}

class WikiImage extends StatelessWidget {
  const WikiImage(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
        future: context.read<AppState>().api.wikiImage(title),
        builder: (_, snap) => snap.data == null
            ? Container(color: kField)
            : Image.network(snap.data!,
                fit: BoxFit.cover,
                headers: const {'User-Agent': 'AlhayatTravelApp/2.0 (https://alhayattravels.com)'},
                errorBuilder: (_, __, ___) => Container(color: kField)),
      );
}

class _ImageCard extends StatelessWidget {
  const _ImageCard({super.key, required this.wiki, required this.title, required this.onTap, this.price});
  final String wiki, title;
  final VoidCallback onTap;
  final Future<PriceHit?>? price;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(fit: StackFit.expand, children: [
        WikiImage(wiki),
        const DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
        PositionedDirectional(
          start: 10,
          end: 10,
          bottom: 10,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
            if (price != null)
              FutureBuilder<PriceHit?>(
                future: price,
                builder: (_, p) => Text(
                  p.data != null ? s.fromPrice(p.data!.price) : (p.connectionState == ConnectionState.done ? s.t('no_price') : '…'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kGold, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
          ]),
        ),
        Material(color: Colors.transparent, child: InkWell(onTap: onTap)),
      ]),
    );
  }
}

class _CityRow extends StatelessWidget {
  const _CityRow({required this.city, required this.outer});
  final City city;
  final BuildContext outer;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return FutureBuilder<PriceHit?>(
      future: s.api.cheapest(s.originCode, city.code, s.currency, s.lang),
      builder: (_, p) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(city.name(s.lang), style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(p.data?.date ?? '', style: const TextStyle(color: kMuted, fontSize: 11)),
        trailing: Text(p.data != null ? s.fromPrice(p.data!.price) : (p.connectionState == ConnectionState.done ? s.t('search_now') : '…'),
            style: const TextStyle(color: kGold, fontWeight: FontWeight.w800, fontSize: 12)),
        onTap: () {
          Navigator.pop(context);
          if (p.data == null) {
            _push(outer, FlightsScreen(destination: Airport(code: city.code, city: city.name(s.lang))));
          } else {
            openFlights(outer, weekendSearch(s, city, p.data!.date, ''));
          }
        },
      ),
    );
  }
}

Map<String, dynamic> weekendSearch(AppState s, City d, String dep, String ret) => {
      'o': s.originCode,
      'd': d.code,
      'oName': s.cityName(s.originCode),
      'dName': d.name(s.lang),
      'dep': dep,
      'ret': ret,
      'a': 1,
      'c': 0,
      'i': 0,
      'cls': 'economy',
    };

/// عطلة نهاية الأسبوع (جمعة ← أحد) بأسعار مخزنة من الـ Worker.
class _Weekend extends StatefulWidget {
  const _Weekend({super.key});
  @override
  State<_Weekend> createState() => _WeekendState();
}

class _WeekendState extends State<_Weekend> {
  City? city;
  double? price;
  String dep = '', ret = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    final now = DateTime.now();
    var fri = DateTime(now.year, now.month, now.day + (DateTime.friday - now.weekday + 7) % 7);
    if (fri.difference(now).inHours < 48) fri = DateTime(fri.year, fri.month, fri.day + 7);
    final sun = DateTime(fri.year, fri.month, fri.day + 2);
    final d = ymd(fri);
    // أرخص وجهة يبدأ سعرها المخزن يوم الجمعة القادمة.
    for (final code in kWeekendPool.where((c) => c != s.originCode).take(8)) {
      try {
        final c = await s.api.calendar(s.originCode, code, d.substring(0, 7), s.currency, s.lang);
        final p = c[d];
        if (p != null && (price == null || p < price!)) {
          price = p;
          city = s.cityByCode(code);
        }
      } catch (_) {}
      if (!mounted) return;
    }
    setState(() {
      dep = d;
      ret = ymd(sun);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    if (city == null || price == null || dep.isEmpty) return const SizedBox.shrink();
    return Panel(
      gold: true,
      onTap: () => openFlights(context, weekendSearch(s, city!, dep, ret)),
      child: Row(children: [
        const FaIcon(FontAwesomeIcons.suitcaseRolling, color: kGold),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.t('weekend'), style: const TextStyle(color: kGold, fontSize: 11, fontWeight: FontWeight.w800)),
            Text(city!.name(s.lang), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            Text('$dep → $ret', textDirection: TextDirection.ltr, style: const TextStyle(color: kMuted, fontSize: 11)),
          ]),
        ),
        Text(s.fromPrice(price!), style: const TextStyle(color: kGold, fontSize: 12, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

/// صف بحث محفوظ أو سابق.
class SearchRow extends StatelessWidget {
  const SearchRow({super.key, required this.search, this.trailing});
  final Map<String, dynamic> search;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final legs = Links.legsOf(search);
    final route = legs.length > 1
        ? [legs.first['o'], ...legs.map((l) => l['d'])].join(' → ')
        : '${search['oName'] ?? search['o']} → ${search['dName'] ?? search['d']}';
    final ret = '${search['ret'] ?? ''}';
    return Panel(
      padding: const EdgeInsets.all(12),
      onTap: () {
        final dep = DateTime.tryParse('${search['dep']}');
        final now = DateTime.now();
        if (dep == null || dep.isBefore(DateTime(now.year, now.month, now.day))) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('date_passed'))));
          return;
        }
        openFlights(context, search);
      },
      child: Row(children: [
        const FaIcon(FontAwesomeIcons.plane, size: 16, color: kGold),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(route, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            Text('${search['dep']}${ret.isEmpty ? '' : '  ⇄  $ret'}', style: const TextStyle(color: kMuted, fontSize: 11)),
          ]),
        ),
        if (trailing != null) trailing!,
      ]),
    );
  }
}
