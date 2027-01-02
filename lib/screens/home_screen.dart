import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../links.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/deal_widgets.dart';
import 'cars_screen.dart';
import 'discover_screens.dart';
import 'drops_screen.dart';
import 'esim_screen.dart';
import 'explore_screens.dart';
import 'flight_results_screen.dart';
import 'flights_screen.dart';
import 'hotels_screen.dart';

const List<String> _featured = ['IST', 'DXB', 'CAI', 'LON', 'PAR', 'BKK', 'TBS', 'MLE', 'KUL', 'ROM'];
String _unsplash(String id) => 'https://images.unsplash.com/photo-$id?fm=jpg&q=75&w=1080&auto=format&fit=crop';

// صور مجانية برخصة Unsplash
const List<String> _hotelArt = ['1790846069171-2ec595795141', '1792694350412-d65a35c60d3f', '1775176159036-9652b5b91a22'];
const List<String> _carArt = ['1782067233578-5b8a3822c005', '1633604912043-85dafa12aa01', '1776142519474-9edba6839e5c', '1792708167296-31f954974022'];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool allRecents = false;
  bool _away = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _away = true;
    if (state == AppLifecycleState.resumed && _away) {
      _away = false;
      context.read<AppState>().rotateImages();
    }
  }

  /// فتح شاشة ثم تبديل الصور عند العودة للرئيسية.
  Future<void> _go(Widget w) async {
    final s = context.read<AppState>();
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    s.rotateImages();
  }

  /// الوجهة المقترحة للفنادق والسيارات: آخر بحث، وإلا وجهة مميزة (تُعبأ عبر trip).
  Airport _suggest(AppState s) {
    final t = s.trip ?? (s.recents.isEmpty ? null : s.recents.first);
    if (t != null) return Airport(code: '${t['d']}', city: '${t['dName'] ?? t['d']}');
    final code = _featured.where((c) => c != s.originCode).elementAt(s.imageTurn % (_featured.length - 1));
    return Airport(code: code, city: s.cityName(code));
  }

  void _openEngine(Widget screen, Airport dest) {
    final s = context.read<AppState>();
    final today = DateTime.now();
    final dep = DateTime.tryParse('${s.trip?['dep']}');
    if (s.trip?['d'] != dest.code || dep == null || !dep.isAfter(today)) {
      s.trip = {
        'd': dest.code,
        'dName': dest.title,
        'dep': ymd(today.add(const Duration(days: 14))),
        'ret': ymd(today.add(const Duration(days: 17))),
        'a': 2,
        'c': 0,
      };
    }
    _go(screen);
  }

  Widget _circle(IconData icon, String label, VoidCallback onTap) => Expanded(
        child: Column(children: [
          Material(
            color: kCard,
            shape: CircleBorder(side: BorderSide(color: kGold.withValues(alpha: .7), width: 1.3)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(width: 62, height: 62, child: Center(child: FaIcon(icon, color: kGold, size: 22))),
            ),
          ),
          const SizedBox(height: 7),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
        ]),
      );

  Widget _quick(IconData icon, String title, VoidCallback onTap) => Expanded(
        child: Panel(
          padding: const EdgeInsets.all(14),
          onTap: onTap,
          child: SizedBox(
            height: 76,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              FaIcon(icon, color: kGold, size: 20),
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, height: 1.4)),
            ]),
          ),
        ),
      );

  Widget _recent(AppState s, Map<String, dynamic> r) {
    final code = '${r['d']}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Panel(
        padding: const EdgeInsets.all(10),
        onTap: () => openSaved(context, r),
        child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(width: 58, height: 58, child: WikiImage(cityWiki(s, code)))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${r['oName'] ?? r['o']} → ${r['dName'] ?? r['d']}',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
              Text('${r['dep']}${'${r['ret'] ?? ''}'.isEmpty ? '' : '  –  ${r['ret']}'}', style: const TextStyle(color: kMuted, fontSize: 11)),
            ]),
          ),
          const FaIcon(FontAwesomeIcons.plane, size: 14, color: kGold),
        ]),
      ),
    );
  }

  /// بطاقة طولية بنص علوي.
  Widget _promo(String image, String title, String subtitle, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: kEdge)),
            height: 440,
            child: Stack(fit: StackFit.expand, children: [
              CachedNetworkImage(
                imageUrl: _unsplash(image),
                fit: BoxFit.cover,
                placeholder: (_, __) => const ColoredBox(color: kField),
                errorWidget: (_, __, ___) => const ColoredBox(color: kField),
              ),
              const DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter, end: Alignment(0, .35), stops: [0, .55, 1], colors: [Color(0xF50A1128), Color(0xB30A1128), Colors.transparent]))),
              PositionedDirectional(
                start: 18,
                end: 18,
                top: 18,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, height: 1.4)),
                  const SizedBox(height: 8),
                  Text(subtitle, style: const TextStyle(fontSize: 14, height: 1.6)),
                ]),
              ),
              Material(color: Colors.transparent, child: InkWell(onTap: onTap)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final dest = _suggest(s);
    final recents = s.recents.where((r) => r['o'] != null && r['d'] != null && r['dep'] != null).toList();
    final featured = _featured.where((c) => c != s.originCode).toList();

    return Scaffold(
      appBar: AppBar(title: const Brand(), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _circle(FontAwesomeIcons.plane, s.t('tab_flights'), () => _go(const FlightsScreen())),
          _circle(FontAwesomeIcons.bed, s.t('tab_hotels'), () => _go(const HotelsScreen())),
          _circle(FontAwesomeIcons.car, s.t('tab_cars'), () => _go(const CarsScreen())),
          _circle(FontAwesomeIcons.simCard, s.t('esim'), () => _go(const EsimScreen())),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          _quick(FontAwesomeIcons.earthAmericas, s.t('ux_explore_all'), () => _go(const ExploreScreen())),
          const SizedBox(width: 10),
          _quick(FontAwesomeIcons.bookOpen, s.t('ux_guide'), () => _go(const GuidesScreen())),
        ]),
        if (recents.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text(s.t('continue_title'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          for (final r in recents.take(allRecents ? 10 : 2)) _recent(s, r),
          if (recents.length > 2)
            TextButton(onPressed: () => setState(() => allRecents = !allRecents), child: Text(s.t(allRecents ? 'ux_show_less' : 'ux_show_more'))),
        ],
        const SizedBox(height: 16),
        Panel(
          onTap: () async {
            final a = await pickAirport(context);
            if (a != null) s.setOrigin(a);
          },
          child: Row(children: [
            const FaIcon(FontAwesomeIcons.planeDeparture, color: kGold),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.t('ux_fly_from'), style: const TextStyle(color: kMuted, fontSize: 11.5)),
                Text('${s.origin.title} (${s.originCode})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                if (s.origin.airport.isNotEmpty) Text(s.origin.airport, style: const TextStyle(color: kMuted, fontSize: 11)),
              ]),
            ),
            const Icon(Icons.expand_more, color: kGold),
          ]),
        ),
        ArrowHeader(s.t('ux_like'), onTap: () => _go(const ExploreScreen())),
        SizedBox(
          height: 220,
          child: DealsBuilder(
            codes: featured,
            builder: (context, deals, done) {
              final list = done ? featured.where(deals.containsKey).toList() : featured;
              if (list.isEmpty) return Center(child: Text(s.t('no_prices_city'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted)));
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final code = list[i];
                  return SizedBox(
                    width: 180,
                    child: DealCard(
                      title: nameOf(s, code),
                      subtitle: countryOf(code)?.name(s.lang),
                      wiki: cityWiki(s, code, s.imageTurn),
                      deal: deals[code],
                      loading: !done,
                      onTap: () => _go(CityDealsScreen(o: s.originCode, d: code, cityName: nameOf(s, code))),
                    ),
                  );
                },
              );
            },
          ),
        ),
        ArrowHeader('DROPS', onTap: () => s.goTab(1)),
        DealsBuilder(
          codes: dropPool().take(12).toList(),
          builder: (context, deals, done) {
            final list = dropsOf(deals).take(6).toList();
            if (list.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(done ? s.t('ux_no_drops') : '…', style: const TextStyle(color: kMuted, fontSize: 12)),
              );
            }
            return SizedBox(
              height: 220,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => SizedBox(width: 200, child: DropCard(deal: list[i])),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        _promo(_hotelArt[s.promoSeed % _hotelArt.length], s.t('ux_hotels_promo'), s.t('ux_hotels_promo_sub'), () => _openEngine(const HotelsScreen(), dest)),
        _promo(_carArt[s.promoSeed % _carArt.length], s.t('ux_cars_promo'), s.t('ux_cars_promo_sub'), () => _openEngine(const CarsScreen(), dest)),
        const SizedBox(height: 20),
        Text(s.t('partners_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 10)),
      ]),
    );
  }
}

/// يفتح بحثاً محفوظاً أو سابقاً إن لم ينتهِ تاريخه.
void openSaved(BuildContext context, Map<String, dynamic> search) {
  final dep = DateTime.tryParse('${search['dep']}');
  final now = DateTime.now();
  if (dep == null || dep.isBefore(DateTime(now.year, now.month, now.day))) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.read<AppState>().t('date_passed'))));
    return;
  }
  openFlights(context, search);
}

/// صف بحث محفوظ أو سابق.
class SearchRow extends StatelessWidget {
  const SearchRow({super.key, required this.search, this.trailing});
  final Map<String, dynamic> search;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final legs = Links.legsOf(search);
    final route = legs.length > 1
        ? [legs.first['o'], ...legs.map((l) => l['d'])].join(' → ')
        : '${search['oName'] ?? search['o']} → ${search['dName'] ?? search['d']}';
    final ret = '${search['ret'] ?? ''}';
    return Panel(
      padding: const EdgeInsets.all(12),
      onTap: () => openSaved(context, search),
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
