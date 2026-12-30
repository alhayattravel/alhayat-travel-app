import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../data/content.dart';
import '../links.dart';
import '../models.dart';
import '../services/api_service.dart';
import '../site_data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import 'cars_screen.dart';
import 'flights_screen.dart';
import 'hotels_screen.dart';
import 'discover_screens.dart';
import 'flight_results_screen.dart';

void _push(BuildContext c, Widget w) => push(c, w);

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
          _category(FontAwesomeIcons.simCard, const Color(0xFFA78BFA), s.t('esim'), () => _push(context, const PartnerScreen(kind: 'esim'))),
          _category(FontAwesomeIcons.ticket, const Color(0xFFF472B6), s.t('tours'), () => _push(context, const PartnerScreen(kind: 'tours'))),
        ]),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(child: SectionTitle(s.t('featured'), FontAwesomeIcons.compass)),
          TextButton(onPressed: () => _push(context, const FeaturedDestinationsScreen()), child: Text(s.t('see_all'))),
        ]),
        const _FeaturedStrip(),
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
              ImageCard(
                key: ValueKey('${c.iso}|$priceKey'),
                wiki: c.cities.firstWhere((x) => x.code != s.originCode).wiki,
                title: '${c.flag} ${c.name(s.lang)}',
                price: _countryPrice(s, c),
                onTap: () => _country(c),
              ),
          ],
        ),
        if (!allCountries) TextButton(onPressed: () => setState(() => allCountries = true), child: Text(s.t('see_all'))),
        TextButton(onPressed: () => _push(context, const PriceMapScreen()), child: Text(s.t('all_cities'))),
        const SizedBox(height: 16),
        const WeekendRow(),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(child: SectionTitle(s.t('popular_routes'), FontAwesomeIcons.route, color: kSky)),
          TextButton(onPressed: () => _push(context, const PopularRoutesScreen()), child: Text(s.t('all_routes'))),
        ]),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final r in kRoutes.take(12))
            ActionChip(
              backgroundColor: kField,
              side: const BorderSide(color: kLine),
              label: Text('${nameOf(s, r.$1)} → ${nameOf(s, r.$2)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              onPressed: () => openRoute(context, r.$1, r.$2),
            ),
        ]),
        const SizedBox(height: 20),
        Panel(
          gold: true,
          onTap: () => _push(context, const PriceMapScreen()),
          child: Row(children: [
            const FaIcon(FontAwesomeIcons.mapLocationDot, color: kGold),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.t('price_map'), style: const TextStyle(fontWeight: FontWeight.w900)),
                Text(s.t('price_map_sub'), style: const TextStyle(color: kMuted, fontSize: 11)),
              ]),
            ),
            Text(s.t('open_map'), style: const TextStyle(color: kGold, fontWeight: FontWeight.w800, fontSize: 12)),
          ]),
        ),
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
            Wrap(spacing: 8, children: [
              for (final p in const [('about', 'about'), ('contact', 'contact'), ('terms', 'terms'), ('privacy', 'privacy')])
                ActionChip(
                  backgroundColor: kField,
                  side: const BorderSide(color: kLine),
                  label: Text(s.t(p.$2), style: const TextStyle(fontSize: 11)),
                  onPressed: () => _push(context, PageScreen(slug: p.$1, title: s.t(p.$2))),
                ),
              ActionChip(
                backgroundColor: kField,
                side: const BorderSide(color: kLine),
                label: Text(s.t('why_us'), style: const TextStyle(fontSize: 11)),
                onPressed: () => _push(context, const WhyUsScreen()),
              ),
            ]),
            const SizedBox(height: 10),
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

class _FeaturedStrip extends StatelessWidget {
  const _FeaturedStrip();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: Content.destinations(),
      builder: (_, snap) {
        final all = snap.data;
        if (all == null) return const SizedBox(height: 190);
        final list = all.where((d) => d['region'] != 'tips').take(10).toList();
        return SizedBox(
          height: 190,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => SizedBox(
              width: 140,
              child: ImageCard(
                wiki: '${list[i]['wiki']}',
                title: pick(s.lang, '${list[i]['ar']}', '${list[i]['en']}'),
                onTap: () => push(context, DestinationDetailScreen(d: list[i], all: all)),
              ),
            ),
          ),
        );
      },
    );
  }
}
