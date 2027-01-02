import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../data/catalog.dart';
import '../data/esim_geo.dart';
import '../models.dart';
import '../services/deals.dart';
import '../site_data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/deal_widgets.dart';
import 'discover_screens.dart';
import 'flight_results_screen.dart';
import 'flights_screen.dart';

/// تصنيف تحريري للمدن (وسوم للفلترة فقط، وليست أسعاراً).
const Map<String, Set<String>> _themes = {
  'ux_f_may': {'IST', 'TBS', 'BAK', 'CAI', 'BKK', 'AMM', 'SJJ', 'KUL', 'MLE'},
  'ux_f_under': {'SJJ', 'TBS', 'BUS', 'SKD', 'GNJ', 'SLL', 'TNG', 'CNX', 'PEN', 'HER'},
  'ux_f_beach': {'DXB', 'HKT', 'USM', 'AYT', 'MLE', 'AGP', 'BCN', 'NCE', 'JTR', 'HER', 'SSH', 'AQJ', 'BUS', 'LGK', 'PEN', 'JED', 'SLL'},
  'ux_f_art': {'IST', 'CAI', 'PAR', 'ROM', 'MAD', 'LON', 'ATH', 'VCE', 'BER', 'SKD', 'RAK', 'AUH', 'MIL', 'EDI'},
  'ux_f_food': {'IST', 'BKK', 'PAR', 'ROM', 'NAP', 'MAD', 'BCN', 'DEL', 'BOM', 'KUL', 'PEN', 'BEY', 'LYS', 'CAI'},
  'ux_f_adventure': {'TBS', 'BUS', 'MCT', 'SLL', 'AMM', 'AQJ', 'RAK', 'CNX', 'SKD', 'GNJ', 'SJJ', 'LGK'},
  'ux_f_night': {'DXB', 'BKK', 'HKT', 'BCN', 'BER', 'LON', 'BEY', 'IST', 'AYT', 'MIL'},
};

const List<String> _filters = ['ux_f_cheap', 'ux_f_direct', 'ux_f_may', 'ux_f_under', 'ux_f_beach', 'ux_f_art', 'ux_f_food', 'ux_f_adventure', 'ux_f_night'];

class FilterStrip extends StatelessWidget {
  const FilterStrip({super.key, required this.keys, required this.selected, required this.onTap});
  final List<String> keys;
  final Set<String> selected;
  final ValueChanged<String> onTap;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return SizedBox(
      height: 48,
      child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), children: [
        for (final k in keys)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: FilterChip(
              label: Text(s.t(k)),
              selected: selected.contains(k),
              showCheckmark: false,
              selectedColor: kGold,
              backgroundColor: kCard,
              side: const BorderSide(color: kLine),
              labelStyle: TextStyle(color: selected.contains(k) ? kNavy : Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
              onSelected: (_) {
                HapticFeedback.lightImpact();
                onTap(k);
              },
            ),
          ),
      ]),
    );
  }
}

/// المستوى 1 (الدول) عند country == null، والمستوى 2 (مدن الدولة) غير ذلك.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, this.country, this.heroTag, this.heroWiki});
  final Country? country;
  final String? heroTag, heroWiki;
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  static const int _page = 12;
  final Set<String> filters = {};
  int limit = _page;
  String _origin = '';
  String _lang = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    if (s.lang != _lang) {
      _lang = s.lang;
      Catalog.loadWorld(s.lang).then((_) {
        if (mounted) setState(() {});
      });
    }
    if (s.originCode == _origin) return;
    _origin = s.originCode;
    limit = _page;
    Catalog.discover(s.api, _origin).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _toggle(String k) => setState(() => filters.contains(k) ? filters.remove(k) : filters.add(k));

  bool _themeOk(Iterable<String> codes) => filters.where(_themes.containsKey).every((f) => codes.any(_themes[f]!.contains));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    // الدولة نفسها من الدليل (قد تكون اكتُشفت فيها مدن جديدة)
    final country = widget.country == null ? null : Catalog.countries.firstWhere((c) => c.iso == widget.country!.iso, orElse: () => widget.country!);
    // لكل عنصر: قائمة رموز المدن التي يُحسب منها أقل سعر
    final entries = <(Country, List<City>)>[];
    if (country == null) {
      for (final c in Catalog.countries) {
        final cities = c.cities.where((x) => x.code != s.originCode).toList();
        if (cities.isNotEmpty && _themeOk(cities.map((x) => x.code))) entries.add((c, cities.take(2).toList()));
      }
    } else {
      for (final x in country.cities) {
        if (x.code != s.originCode && _themeOk([x.code])) entries.add((country, [x]));
      }
    }
    // دول الدليل الأساسي بترتيبها، ثم بقية العالم أبجدياً
    if (country == null) {
      final first = {for (final c in kCountries) c.iso};
      final rest = entries.where((e) => !first.contains(e.$1.iso)).toList()..sort((a, b) => a.$1.name(s.lang).compareTo(b.$1.name(s.lang)));
      entries.removeWhere((e) => !first.contains(e.$1.iso));
      entries.addAll(rest);
    }
    // الفرز حسب السعر/المباشر يحتاج أسعار الدفعة كاملة؛ غير ذلك تُعرض كل القائمة ويُحمَّل سعر كل بطاقة عند ظهورها
    final priceFilter = filters.contains('ux_f_cheap') || filters.contains('ux_f_direct');
    final more = limit < entries.length;
    final codes = [for (final e in entries.take(limit)) for (final x in e.$2) x.code];

    return Scaffold(
      appBar: AppBar(
        title: Text(country == null ? s.t('ux_explore_all') : '${s.t('ux_explore')} ${country.name(s.lang)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        actions: const [HeaderActions()],
      ),
      body: Column(children: [
        if (widget.heroTag != null && widget.heroWiki != null) _HeroHeader(widget.heroTag!, widget.heroWiki!),
        originButton(context, s),
        FilterStrip(keys: _filters, selected: filters, onTap: _toggle),
        Expanded(
          child: !priceFilter
              ? ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: entries.length,
                  itemBuilder: (_, i) {
                    final (c, cities) = entries[i];
                    return Padding(
                      key: ValueKey('lz|${s.originCode}|${s.currency}|${c.iso}|${cities.first.code}'),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SizedBox(height: 180, child: _LazyCard(country: c, cities: cities, isCountry: country == null)),
                    );
                  },
                )
              : DealsBuilder(
            codes: codes,
            builder: (context, deals, done) {
              Deal? best(List<City> cs) {
                Deal? b;
                for (final x in cs) {
                  final d = deals[x.code];
                  if (d != null && (b == null || d.price < b.price)) b = d;
                }
                return b;
              }

              var list = [for (final e in entries.take(limit)) (e.$1, e.$2, best(e.$2))];
              if (filters.contains('ux_f_direct')) list = list.where((e) => e.$3 != null && e.$3!.offer.totalStops == 0).toList();
              // لا نعرض وجهة بلا رحلات بعد اكتمال التحميل
              if (done) list = list.where((e) => e.$3 != null).toList();
              if (done && filters.contains('ux_f_cheap')) list.sort((a, b) => a.$3!.price.compareTo(b.$3!.price));
              if (list.isEmpty && !(done && more)) {
                return Center(
                  child: done
                      ? Padding(padding: const EdgeInsets.all(32), child: Text(s.t('ux_no_match'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted)))
                      : const Padding(padding: EdgeInsets.all(16), child: SingleChildScrollView(child: ListSkeleton(height: 180))),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                itemCount: list.length + (done && more ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i == list.length) {
                    return GoldButton(label: s.t('ux_load_more'), outlined: true, onPressed: () => setState(() => limit += _page));
                  }
                  final (c, cities, d) = list[i];
                  final city = cities.first;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      height: 180,
                      child: DealCard(
                        key: ValueKey('ex|${c.iso}|${city.code}'),
                        heroTag: country == null ? 'country|${c.iso}' : 'city|${city.code}',
                        title: country == null ? '${c.flag} ${c.name(s.lang)}' : city.name(s.lang),
                        subtitle: country == null ? null : c.name(s.lang),
                        wiki: cityWiki(s, city.code, s.imageTurn),
                        deal: d,
                        loading: !done,
                        onTap: () => push(
                          context,
                          country == null
                              ? ExploreScreen(country: c, heroTag: 'country|${c.iso}', heroWiki: cityWiki(s, city.code, s.imageTurn))
                              : CityDealsScreen(
                                  o: s.originCode, d: city.code, cityName: city.name(s.lang), heroTag: 'city|${city.code}', heroWiki: cityWiki(s, city.code, s.imageTurn)),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

/// بطاقة دولة أو مدينة تطلب سعرها فقط حين تبقى ظاهرة (تمرير سلس لأكثر من 200 دولة).
class _LazyCard extends StatefulWidget {
  const _LazyCard({required this.country, required this.cities, required this.isCountry});
  final Country country;
  final List<City> cities;
  final bool isCountry;
  @override
  State<_LazyCard> createState() => _LazyCardState();
}

class _LazyCardState extends State<_LazyCard> {
  Deal? deal;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    for (final x in widget.cities) {
      if (!mounted) return;
      final s = context.read<AppState>();
      final d = await Deals.load(s, s.originCode, x.code);
      if (!mounted) return;
      if (d != null && (deal == null || d.price < deal!.price)) setState(() => deal = d);
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = widget.country;
    final city = widget.cities.first;
    final landmark = widget.isCountry && !kCountries.any((k) => k.iso == c.iso) ? kIsoLandmarks[c.iso] : null;
    final tag = widget.isCountry ? 'country|${c.iso}' : 'city|${city.code}';
    final wiki = landmark ?? cityWiki(s, city.code, s.imageTurn);
    return DealCard(
      heroTag: tag,
      title: widget.isCountry ? '${c.flag} ${c.name(s.lang)}' : city.name(s.lang),
      subtitle: widget.isCountry ? null : c.name(s.lang),
      wiki: wiki,
      deal: deal,
      loading: loading,
      onTap: () => push(
        context,
        widget.isCountry
            ? ExploreScreen(country: c, heroTag: tag, heroWiki: wiki)
            : CityDealsScreen(o: s.originCode, d: city.code, cityName: city.name(s.lang), heroTag: tag, heroWiki: wiki),
      ),
    );
  }
}

/// صورة الوجهة أعلى صفحة التفاصيل (نهاية انتقال Hero).
class _HeroHeader extends StatelessWidget {
  const _HeroHeader(this.tag, this.wiki);
  final String tag, wiki;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: SizedBox(
          height: 128,
          width: double.infinity,
          child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Hero(tag: tag, child: WikiImage(wiki))),
        ),
      );
}

const List<String> _tripFilters = ['ux_f_cheap', 'ux_f_direct', 'ux_t_weekend', 'ux_t_long', 'ux_t_34', 'ux_t_week', 'ux_t_more'];

/// المستوى 3: عروض رحلات الطيران إلى مدينة حسب الشهر ومدة الرحلة.
class CityDealsScreen extends StatefulWidget {
  const CityDealsScreen({super.key, required this.o, required this.d, required this.cityName, this.heroTag, this.heroWiki});
  final String o, d, cityName;
  final String? heroTag, heroWiki;
  @override
  State<CityDealsScreen> createState() => _CityDealsState();
}

class _CityDealsState extends State<CityDealsScreen> {
  int month = 0;
  final Set<String> filters = {'ux_f_cheap'};
  Future<List<FlightOffer>>? _f;
  String _key = '';

  DateTime get _month {
    final n = DateTime.now();
    return DateTime(n.year, n.month + month, 1);
  }

  void _load({bool force = false}) {
    final s = Provider.of<AppState>(context, listen: false);
    final k = '$month|${s.currency}|${s.lang}';
    if (!force && k == _key) return;
    _key = k;
    _f = Deals.monthOffers(s, widget.o, widget.d, Deals.month(_month));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Provider.of<AppState>(context);
    _load();
  }

  bool _match(FlightOffer f) {
    if (filters.contains('ux_f_direct') && f.totalStops != 0) return false;
    final lengths = filters.where((x) => x.startsWith('ux_t_'));
    if (lengths.isEmpty) return true;
    if (!f.roundTrip || f.returnAt.length < 10) return false;
    final dep = DateTime.parse(f.departureAt.substring(0, 10));
    final n = DateTime.parse(f.returnAt.substring(0, 10)).difference(dep).inDays;
    final startsWeekend = dep.weekday == DateTime.thursday || dep.weekday == DateTime.friday || dep.weekday == DateTime.saturday;
    return lengths.any((x) => switch (x) {
          'ux_t_weekend' => startsWeekend && n >= 1 && n <= 2,
          'ux_t_long' => startsWeekend && n >= 3 && n <= 4,
          'ux_t_34' => n >= 3 && n <= 4,
          'ux_t_week' => n >= 5 && n <= 8,
          _ => n > 8,
        });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final country = countryOf(widget.d);
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: Text('${s.t('ux_offers_to')} ${widget.cityName}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800))),
      body: Column(children: [
        if (widget.heroTag != null && widget.heroWiki != null) _HeroHeader(widget.heroTag!, widget.heroWiki!),
        SizedBox(
          height: 50,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), children: [
            for (var i = 0; i < 8; i++)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(DateFormat.yMMM(s.lang).format(DateTime(now.year, now.month + i, 1))),
                  selected: month == i,
                  showCheckmark: false,
                  selectedColor: kGold,
                  backgroundColor: kCard,
                  labelStyle: TextStyle(color: month == i ? kNavy : Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                  onSelected: (_) {
                    HapticFeedback.lightImpact();
                    setState(() {
                      month = i;
                      _load();
                    });
                  },
                ),
              ),
          ]),
        ),
        FilterStrip(
          keys: _tripFilters,
          selected: filters,
          onTap: (k) => setState(() => filters.contains(k) ? filters.remove(k) : filters.add(k)),
        ),
        Expanded(
          child: FutureBuilder<List<FlightOffer>>(
            future: _f,
            builder: (_, snap) {
              if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(16), child: ListSkeleton());
              if (snap.hasError) {
                return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(s.t('load_error')),
                  TextButton(onPressed: () => setState(() => _load(force: true)), child: Text(s.t('retry'))),
                ]));
              }
              final list = (snap.data ?? const <FlightOffer>[]).where(_match).toList();
              list.sort((a, b) => filters.contains('ux_f_cheap') ? a.price.compareTo(b.price) : a.departureAt.compareTo(b.departureAt));
              return ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
                if (list.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(s.t('ux_no_match'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted))),
                for (final f in list.take(20)) _offer(s, f),
                const SizedBox(height: 8),
                if (country != null)
                  GoldButton(label: '${s.t('ux_more_cities')} ${country.name(s.lang)}', outlined: true, onPressed: () => push(context, ExploreScreen(country: country))),
                const SizedBox(height: 10),
                GoldButton(
                  label: s.t('search_flights'),
                  onPressed: () => push(context, FlightsScreen(origin: Airport(code: widget.o, city: s.cityName(widget.o)), destination: Airport(code: widget.d, city: widget.cityName))),
                ),
                const SizedBox(height: 10),
                Text(s.t('price_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 10, height: 1.7)),
              ]);
            },
          ),
        ),
      ]),
    );
  }

  Widget _offer(AppState s, FlightOffer f) {
    final d = Deal(code: widget.d, offer: f);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Panel(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tripLine(s, d), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 4),
          Text(f.totalStops == 0 ? s.t('direct') : '${f.totalStops} ${s.t('stops')}', style: const TextStyle(color: kMuted, fontSize: 11)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text(s.fromPrice(f.price), style: const TextStyle(color: kGold, fontWeight: FontWeight.w900, fontSize: 15))),
            FilledButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                openFlights(context, {...searchFor(s, widget.o, widget.d, d.dep, d.ret), 'dName': widget.cityName});
              },
              style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy),
              child: Text(s.t('ux_view_dates'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
            ),
          ]),
        ]),
      ),
    );
  }
}
