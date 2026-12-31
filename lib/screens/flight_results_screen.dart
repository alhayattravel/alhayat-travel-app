import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../external.dart';
import '../links.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/calendar.dart';
import '../widgets/car_strip.dart';
import '../widgets/common.dart';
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

String _time(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return '';
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class FlightResultsScreen extends StatefulWidget {
  const FlightResultsScreen({super.key, required this.search});
  final Map<String, dynamic> search;
  @override
  State<FlightResultsScreen> createState() => _FlightResultsScreenState();
}

class _FlightResultsScreenState extends State<FlightResultsScreen> {
  late Map<String, dynamic> search;
  int leg = 0; // للرحلات المتعددة
  String sort = 'price';
  bool directOnly = false;
  bool live = true; // النتائج الحيّة (نفس محرك الموقع) أو الأسعار المخزنة
  bool editing = false;
  bool loading = true;
  String? error;
  List<FlightOffer> offers = [];
  String _loadedKey = '';

  @override
  void initState() {
    super.initState();
    search = Map<String, dynamic>.from(widget.search);
    directOnly = search['direct'] == true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    final key = '${s.currency}|${s.lang}';
    if (key != _loadedKey) {
      _loadedKey = key;
      _load();
    }
  }

  List<Map<String, dynamic>> get _legs {
    final l = Links.legsOf(search);
    return l.length > 1 ? l : [];
  }

  Future<void> _load() async {
    final s = context.read<AppState>();
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final legs = _legs;
      final List<FlightOffer> r;
      if (legs.isNotEmpty) {
        final l = legs[leg.clamp(0, legs.length - 1)];
        r = await s.api.flights(o: '${l['o']}', d: '${l['d']}', dep: '${l['dep']}', currency: s.currency, lang: s.lang, direct: directOnly);
      } else {
        r = await s.api.flights(
            o: '${search['o']}',
            d: '${search['d']}',
            dep: '${search['dep']}',
            ret: '${search['ret'] ?? ''}',
            currency: s.currency,
            lang: s.lang,
            direct: directOnly);
      }
      if (!mounted) return;
      setState(() {
        offers = r;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = s.t('load_error');
      });
    }
  }

  List<FlightOffer> get _sorted {
    final l = [...offers];
    switch (sort) {
      case 'fast':
        l.sort((a, b) => a.durationTo.compareTo(b.durationTo));
      case 'stops':
        l.sort((a, b) {
          final c = a.totalStops.compareTo(b.totalStops);
          return c != 0 ? c : a.price.compareTo(b.price);
        });
      default:
        l.sort((a, b) => a.price.compareTo(b.price));
    }
    return l;
  }

  Uri _liveUrl(AppState s) {
    return Links.flightResults(search, s.currency, s.lang);
  }

  /// نفس ترابط الموقع: فنادق وسيارات مدينة الوصول بتواريخ الرحلة دون إعادة إدخال.
  Widget _linked(AppState s) {
    final legs = _legs;
    final last = legs.isNotEmpty ? legs.last : search;
    final dest = Airport(code: '${last['d']}', city: '${search['dName'] ?? last['d']}');
    final stay = tripStayDates({'dep': legs.isNotEmpty ? legs.last['dep'] : search['dep'], 'ret': legs.isNotEmpty ? '' : search['ret']});
    if (stay == null) return const SizedBox.shrink();
    return Column(mainAxisSize: MainAxisSize.min, children: [
     CarsStrip(dest: dest, from: stay.$1, to: stay.$2, startCollapsed: live),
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

  String _paxLine(AppState s) {
    final n = (search['a'] ?? 1) + (search['c'] ?? 0) + (search['i'] ?? 0);
    return '$n ${s.t('pax_unit')} • ${s.t('class_${search['cls'] ?? 'economy'}')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final legs = _legs;
    final shown = _sorted;
    final ret = '${search['ret'] ?? ''}';
    return Scaffold(
      appBar: AppBar(
        title: Text(_route(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: s.t('save'),
            icon: FaIcon(s.isSaved(search) ? FontAwesomeIcons.solidHeart : FontAwesomeIcons.heart, size: 18, color: const Color(0xFFF43F5E)),
            onPressed: () => s.toggleSaved(search),
          ),
          TextButton(
            onPressed: () async {
              final c = await pickCurrency(context);
              if (c != null) s.setCurrency(c);
            },
            child: Text(s.currency, style: const TextStyle(color: kGold, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
      body: Column(children: [
        // شريط تعديل البحث
        Material(
          color: kNavy,
          child: InkWell(
            onTap: () => setState(() => editing = !editing),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(children: [
                const FaIcon(FontAwesomeIcons.penToSquare, size: 15, color: kGold),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.t('modify_search'), style: const TextStyle(color: kGold, fontSize: 12, fontWeight: FontWeight.w900)),
                    Text(
                      legs.isNotEmpty ? '${legs.length} ${s.t('multicity')} • ${_paxLine(s)}' : '${search['dep']}${ret.isEmpty ? '' : '  ⇄  $ret'} • ${_paxLine(s)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: kMuted, fontSize: 11),
                    ),
                  ]),
                ),
                Icon(editing ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: kGold),
              ]),
            ),
          ),
        ),
        if (editing)
          _ModifyPanel(
            search: search,
            onApply: (m) {
              setState(() {
                search = m;
                editing = false;
                leg = 0;
                directOnly = m['direct'] == true;
              });
              s.addRecent(m);
              _load();
            },
          ),
        if (legs.isNotEmpty)
          SizedBox(
            height: 48,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), children: [
              for (var i = 0; i < legs.length; i++)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text('${i + 1}. ${legs[i]['o']} → ${legs[i]['d']}'),
                    selected: leg == i,
                    selectedColor: kGold,
                    backgroundColor: kField,
                    labelStyle: TextStyle(color: leg == i ? kNavy : Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                    onSelected: (_) {
                      setState(() => leg = i);
                      _load();
                    },
                  ),
                ),
            ]),
          ),
        // فرز وتصفية
        SizedBox(
          height: 50,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), children: [
            for (final v in [(true, s.t('live_results')), (false, s.t('cached_fares'))])
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(v.$2),
                  selected: live == v.$1,
                  selectedColor: kSky,
                  backgroundColor: kField,
                  labelStyle: TextStyle(color: live == v.$1 ? kNavy : Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                  onSelected: (_) => setState(() => live = v.$1),
                ),
              ),
            if (!live)
            for (final x in const [('price', 'sort_cheapest'), ('fast', 'sort_fastest'), ('stops', 'sort_stops')])
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(s.t(x.$2)),
                  selected: sort == x.$1,
                  selectedColor: kGold,
                  backgroundColor: kField,
                  labelStyle: TextStyle(color: sort == x.$1 ? kNavy : Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                  onSelected: (_) => setState(() => sort = x.$1),
                ),
              ),
            if (!live) FilterChip(
              label: Text(s.t('direct_only')),
              selected: directOnly,
              selectedColor: kSky,
              backgroundColor: kField,
              checkmarkColor: kNavy,
              labelStyle: TextStyle(color: directOnly ? kNavy : Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
              onSelected: (v) {
                setState(() => directOnly = v);
                _load();
              },
            ),
          ]),
        ),
        Expanded(child: live ? WebPane(url: _liveUrl(s)) : _body(s, shown, legs)),
        _linked(s),
      ]),
    );
  }

  Widget _body(AppState s, List<FlightOffer> shown, List<Map<String, dynamic>> legs) {
    if (loading) {
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        itemBuilder: (_, __) => Container(
          height: 130,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white10)),
        ),
      );
    }
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const FaIcon(FontAwesomeIcons.triangleExclamation, color: kGold, size: 38),
            const SizedBox(height: 14),
            Text(error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            GoldButton(label: s.t('retry'), onPressed: _load),
          ]),
        ),
      );
    }
    if (shown.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const FaIcon(FontAwesomeIcons.planeSlash, color: kMuted, size: 38),
            const SizedBox(height: 14),
            Text(s.t('no_flights'), textAlign: TextAlign.center, style: const TextStyle(height: 1.7)),
            const SizedBox(height: 16),
            GoldButton(label: s.t('modify_search'), outlined: true, onPressed: () => setState(() => editing = true)),
            const SizedBox(height: 10),
            if (legs.isEmpty)
              GoldButton(label: s.t('search_partner'), onPressed: () => openBooking(context, Links.flightResults(search, s.currency, s.lang), partner: Partner.flights)),
          ]),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: shown.length + 2,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('${shown.length} ${s.t('offers_found')}', style: const TextStyle(color: kMuted, fontSize: 12)),
          );
        }
        if (i == shown.length + 1) {
          return Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(children: [
              if (legs.length > 1)
                GoldButton(label: s.t('book_multicity'), icon: FontAwesomeIcons.arrowUpRightFromSquare, onPressed: () => openBooking(context, Links.flightResults(search, s.currency, s.lang), partner: Partner.flights)),
              const SizedBox(height: 10),
              Text(s.t('price_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 10, height: 1.7)),
            ]),
          );
        }
        return _FlightCard(offer: shown[i - 1], currency: s.currency);
      },
    );
  }
}

class _FlightCard extends StatelessWidget {
  const _FlightCard({required this.offer, required this.currency});
  final FlightOffer offer;
  final String currency;

  Widget _leg(String depIso, int durationMin, int stops, String from, String to, AppState s) {
    final dep = DateTime.tryParse(depIso);
    final arr = dep?.add(Duration(minutes: durationMin));
    final stopsLabel = stops == 0 ? s.t('direct') : '$stops ${s.t('stops')}';
    return Row(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_time(depIso), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        Text(from, style: const TextStyle(color: kMuted, fontSize: 11, fontWeight: FontWeight.w700)),
      ]),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(children: [
            Text(fmtDuration(durationMin), style: const TextStyle(color: kMuted, fontSize: 10)),
            Row(children: [
              const Expanded(child: Divider(color: kLine, height: 8)),
              const FaIcon(FontAwesomeIcons.plane, size: 11, color: kGold),
              const Expanded(child: Divider(color: kLine, height: 8)),
            ]),
            Text(stopsLabel, style: TextStyle(color: stops == 0 ? const Color(0xFF34D399) : const Color(0xFFFBBF24), fontSize: 10, fontWeight: FontWeight.w800)),
          ]),
        ),
      ),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(arr == null || durationMin <= 0 ? '—' : '${arr.hour.toString().padLeft(2, '0')}:${arr.minute.toString().padLeft(2, '0')}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        Text(to, style: const TextStyle(color: kMuted, fontSize: 11, fontWeight: FontWeight.w700)),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final o = offer;
    final depDate = DateTime.tryParse(o.departureAt);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            SizedBox(
              width: 34,
              height: 34,
              child: CachedNetworkImage(
                imageUrl: 'https://pics.avs.io/80/80/${o.airline}.png',
                errorWidget: (_, __, ___) => const FaIcon(FontAwesomeIcons.plane, size: 16, color: kGold),
                placeholder: (_, __) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text('${o.airline} ${o.flightNumber}'.trim(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            ),
            if (depDate != null) Text(s.dateLabel(depDate), style: const TextStyle(color: kMuted, fontSize: 11)),
          ]),
          const SizedBox(height: 12),
          _leg(o.departureAt, o.durationTo, o.transfers, o.originAirport.isEmpty ? o.origin : o.originAirport, o.destinationAirport.isEmpty ? o.destination : o.destinationAirport, s),
          if (o.roundTrip) ...[
            const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(color: kLine, height: 1)),
            _leg(o.returnAt, o.durationBack, o.returnTransfers, o.destinationAirport.isEmpty ? o.destination : o.destinationAirport, o.originAirport.isEmpty ? o.origin : o.originAirport, s),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Text('${s.number(o.price)} $currency', textDirection: TextDirection.ltr, style: const TextStyle(color: kGold, fontSize: 20, fontWeight: FontWeight.w900)),
            ),
            SizedBox(
              width: 140,
              height: 44,
              child: FilledButton(
                onPressed: () => openBooking(context, Uri.parse(o.book), partner: Partner.flights),
                style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: Text(s.t('book_now'), style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// تعديل البحث من نفس الصفحة: الوجهتان والتواريخ والمسافرون والدرجة.
class _ModifyPanel extends StatefulWidget {
  const _ModifyPanel({required this.search, required this.onApply});
  final Map<String, dynamic> search;
  final ValueChanged<Map<String, dynamic>> onApply;
  @override
  State<_ModifyPanel> createState() => _ModifyPanelState();
}

class _ModifyPanelState extends State<_ModifyPanel> {
  late Airport from, to;
  late DateTime dep;
  DateTime? ret;
  late int a, c, i;
  late String cls;
  late bool direct;
  String? error;

  @override
  void initState() {
    super.initState();
    final m = widget.search;
    final legs = Links.legsOf(m);
    final f = legs.length > 1 ? legs.first : m;
    final l = legs.length > 1 ? legs.last : m;
    from = Airport(code: '${f['o']}', city: '${m['oName'] ?? f['o']}');
    to = Airport(code: '${l['d']}', city: '${m['dName'] ?? l['d']}');
    dep = DateTime.tryParse('${m['dep']}') ?? DateTime.now();
    final r = '${m['ret'] ?? ''}';
    ret = r.isEmpty ? null : DateTime.tryParse(r);
    a = (m['a'] ?? 1) as int;
    c = (m['c'] ?? 0) as int;
    i = (m['i'] ?? 0) as int;
    cls = '${m['cls'] ?? 'economy'}';
    direct = m['direct'] == true;
  }

  Future<void> _pick(bool isReturn) async {
    final t = await pickTripDates(context, dep: dep, ret: ret, round: ret != null || isReturn, startOnReturn: isReturn, origin: from.code, destination: to.code);
    if (t != null && mounted) {
      setState(() {
        dep = t.dep;
        ret = t.ret;
      });
    }
  }

  void _apply() {
    final s = context.read<AppState>();
    if (from.code == to.code) {
      setState(() => error = s.t('same_airport'));
      return;
    }
    if (ret != null && ret!.isBefore(dep)) {
      setState(() => error = s.t('date_order'));
      return;
    }
    widget.onApply({
      'o': from.code,
      'd': to.code,
      'oName': from.title,
      'dName': to.title,
      'dep': ymd(dep),
      'ret': ret == null ? '' : ymd(ret!),
      'a': a,
      'c': c,
      'i': i,
      'cls': cls,
      'direct': direct,
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Container(
      color: kNavy,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: PickField(
              label: s.t('from'),
              value: from.title,
              icon: FontAwesomeIcons.planeDeparture,
              onTap: () async {
                final x = await pickAirport(context);
                if (x != null && mounted) setState(() => from = x);
              },
            ),
          ),
          IconButton(
            onPressed: () => setState(() {
              final t = from;
              from = to;
              to = t;
            }),
            icon: const Icon(Icons.swap_horiz, color: kGold),
          ),
          Expanded(
            child: PickField(
              label: s.t('to'),
              value: to.title,
              icon: FontAwesomeIcons.planeArrival,
              onTap: () async {
                final x = await pickAirport(context);
                if (x != null && mounted) setState(() => to = x);
              },
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: PickField(
              label: s.t('depart'),
              value: s.dateLabel(dep),
              icon: FontAwesomeIcons.calendarDay,
              onTap: () => _pick(false),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PickField(
              label: s.t('return'),
              value: ret == null ? null : s.dateLabel(ret!),
              placeholder: s.t('oneway'),
              icon: FontAwesomeIcons.calendarCheck,
              onTap: () => _pick(true),
            ),
          ),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: Counter(label: s.t('adults'), value: a, min: 1, max: 9 - c, onChanged: (v) => setState(() { a = v; if (i > a) i = a; }))),
        ]),
        Counter(label: s.t('children'), value: c, max: 9 - a, onChanged: (v) => setState(() => c = v)),
        Counter(label: s.t('infants'), value: i, max: a, onChanged: (v) => setState(() => i = v)),
        Wrap(spacing: 8, children: [
          for (final k in const ['economy', 'premium', 'business', 'first'])
            ChoiceChip(
              label: Text(s.t('class_$k')),
              selected: cls == k,
              selectedColor: kGold,
              backgroundColor: kField,
              labelStyle: TextStyle(color: cls == k ? kNavy : Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
              onSelected: (_) => setState(() => cls = k),
            ),
        ]),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Color(0xFFFBBF24)))),
        const SizedBox(height: 12),
        GoldButton(label: s.t('update_search'), icon: FontAwesomeIcons.magnifyingGlass, onPressed: _apply),
      ]),
    );
  }
}
