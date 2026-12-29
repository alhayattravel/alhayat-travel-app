import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data.dart';
import '../models.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'results_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const Icon(Icons.flight_takeoff, color: kGold),
          const SizedBox(width: 8),
          Text(s.t('app_name'), style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5)),
        ]),
        actions: const [LangCurrencyActions()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(s.t('tagline'), style: const TextStyle(color: kMuted, fontWeight: FontWeight.w600, height: 1.6)),
          const SizedBox(height: 14),
          Panel(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              _SearchTabs(),
              const SizedBox(height: 14),
              if (s.searchTab == 0) const FlightForm(),
              if (s.searchTab == 1) const HotelForm(),
              if (s.searchTab == 2) const CarForm(),
            ]),
          ),
          if (s.recents.isNotEmpty && s.searchTab == 0) ...[
            const SizedBox(height: 22),
            _SectionTitle(s.t('recent_searches')),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: s.recents.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final r = s.recents[i];
                  return ActionChip(
                    backgroundColor: kCard,
                    side: const BorderSide(color: kLine),
                    avatar: const Icon(Icons.history, size: 18, color: kGold),
                    label: Text('${r['o']} → ${r['d']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    onPressed: () => openRecent(context, r),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 22),
          const DealsSection(),
        ],
      ),
    );
  }
}

/// إعادة تنفيذ بحث سابق (إن كانت تواريخه ما تزال مستقبلية).
void openRecent(BuildContext context, Map<String, dynamic> r) {
  final dep = DateTime.tryParse('${r['dep']}');
  if (dep == null || dep.isBefore(DateTime.now().subtract(const Duration(days: 1)))) return;
  final ret = DateTime.tryParse('${r['ret'] ?? ''}');
  final q = FlightQuery(
    type: ret != null ? 'round' : 'oneway',
    legs: [
      FlightLeg(
        from: Airport.fromMap(Map<String, dynamic>.from(r['oa'] ?? {'code': r['o']})),
        to: Airport.fromMap(Map<String, dynamic>.from(r['da'] ?? {'code': r['d']})),
        date: dep,
      )
    ],
    returnDate: ret,
    adults: (r['adults'] ?? 1) as int,
    children: (r['children'] ?? 0) as int,
    infants: (r['infants'] ?? 0) as int,
    cabin: (r['cabin'] ?? 'economy') as String,
  );
  Navigator.push(context, MaterialPageRoute(builder: (_) => ResultsScreen(query: q)));
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900));
}

class _SearchTabs extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = [
      (Icons.flight, s.t('tab_flights')),
      (Icons.hotel, s.t('tab_hotels')),
      (Icons.directions_car, s.t('tab_cars')),
    ];
    return Row(children: [
      for (var i = 0; i < items.length; i++)
        Expanded(
          child: GestureDetector(
            onTap: () => s.setSearchTab(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: s.searchTab == i ? kGold : kNavy,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: s.searchTab == i ? kGold : kLine),
              ),
              child: Column(children: [
                Icon(items[i].$1, color: s.searchTab == i ? kNavy : kGold, size: 22),
                const SizedBox(height: 3),
                Text(items[i].$2,
                    style: TextStyle(color: s.searchTab == i ? kNavy : Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5)),
              ]),
            ),
          ),
        ),
    ]);
  }
}

// ============================ الطيران ============================
class FlightForm extends StatefulWidget {
  const FlightForm({super.key});
  @override
  State<FlightForm> createState() => _FlightFormState();
}

class _FlightFormState extends State<FlightForm> {
  String type = 'round';
  final List<FlightLeg> legs = [FlightLeg()];
  DateTime? returnDate;
  int adults = 1, children = 0, infants = 0;
  String cabin = 'economy';
  String? error;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    if (s.recents.isNotEmpty && s.recents.first['oa'] is Map) {
      legs[0].from = Airport.fromMap(Map<String, dynamic>.from(s.recents.first['oa']));
    } else {
      legs[0].from = defaultOrigin(s.lang);
    }
    _applyPrefill();
  }

  void _applyPrefill() {
    final s = context.read<AppState>();
    if (s.prefillDest != null) {
      legs[0].to = s.prefillDest;
      s.clearPrefill();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    if (s.prefillDest != null) {
      legs[0].to = s.prefillDest;
      s.clearPrefill();
    }
  }

  Future<void> _pickPlace(FlightLeg leg, bool from) async {
    final a = await pickAirport(context);
    if (a == null) return;
    setState(() {
      if (from) {
        leg.from = a;
      } else {
        leg.to = a;
      }
    });
  }

  Future<void> _pickDate(FlightLeg leg, {bool isReturn = false}) async {
    final first = isReturn ? (legs[0].date ?? DateTime.now()) : (legs.indexOf(leg) > 0 ? (legs[legs.indexOf(leg) - 1].date ?? DateTime.now()) : DateTime.now());
    final d = await pickDate(context, initial: isReturn ? returnDate : leg.date, first: first);
    if (d == null) return;
    setState(() {
      if (isReturn) {
        returnDate = d;
      } else {
        leg.date = d;
        if (returnDate != null && returnDate!.isBefore(d)) returnDate = null;
      }
    });
  }

  void _swap() => setState(() {
        final a = legs[0].from;
        legs[0].from = legs[0].to;
        legs[0].to = a;
      });

  String _paxLabel(AppState s) {
    final n = adults + children + infants;
    return '$n ${s.t('pax_unit')} • ${s.t('class_$cabin')}';
  }

  Future<void> _paxSheet() async {
    final s = context.read<AppState>();
    await showModalBottomSheet(
      context: context,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Directionality(
        textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: StatefulBuilder(builder: (ctx, set) {
          void both(VoidCallback f) {
            set(f);
            setState(() {});
          }

          return Padding(
            padding: const EdgeInsets.all(18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stepper2(label: s.t('adults'), value: adults, min: 1, onChanged: (v) => both(() => adults = v)),
              Stepper2(label: s.t('children'), value: children, onChanged: (v) => both(() => children = v)),
              Stepper2(label: s.t('infants'), value: infants, max: adults, onChanged: (v) => both(() => infants = v)),
              const Divider(color: kLine),
              Wrap(spacing: 8, children: [
                for (final c in ['economy', 'premium', 'business', 'first'])
                  ChoiceChip(
                    label: Text(s.t('class_$c')),
                    selected: cabin == c,
                    selectedColor: kGold,
                    backgroundColor: kNavy,
                    labelStyle: TextStyle(color: cabin == c ? kNavy : Colors.white, fontWeight: FontWeight.w700),
                    onSelected: (_) => both(() => cabin = c),
                  ),
              ]),
              const SizedBox(height: 14),
              GoldButton(label: s.t('done'), onPressed: () => Navigator.pop(ctx)),
            ]),
          );
        }),
      ),
    );
  }

  void _search() {
    final s = context.read<AppState>();
    String? err;
    if (type == 'multi') {
      for (final l in legs) {
        if (l.from == null || l.to == null || l.date == null) err = s.t('fill_all');
        else if (l.from!.code == l.to!.code) err = s.t('same_airport');
      }
    } else {
      final l = legs[0];
      if (l.from == null || l.to == null || l.date == null || (type == 'round' && returnDate == null)) {
        err = s.t('fill_all');
      } else if (l.from!.code == l.to!.code) {
        err = s.t('same_airport');
      }
    }
    setState(() => error = err);
    if (err != null) return;

    final q = FlightQuery(
      type: type,
      legs: type == 'multi' ? legs : [legs[0]],
      returnDate: type == 'round' ? returnDate : null,
      adults: adults,
      children: children,
      infants: infants,
      cabin: cabin,
    );
    final l0 = q.legs.first;
    s.addRecent({
      'o': l0.from!.code,
      'd': q.legs.last.to!.code,
      'oa': l0.from!.toJson(),
      'da': q.legs.last.to!.toJson(),
      'dep': ymd(l0.date!),
      'ret': q.returnDate == null ? '' : ymd(q.returnDate!),
      'adults': adults,
      'children': children,
      'infants': infants,
      'cabin': cabin,
    });
    if (type == 'multi') {
      // الوجهات المتعددة تُحجز كتذكرة واحدة عبر رابط الشريك مباشرة
      openUrl(context, Links.flight(q, s.currency, s.lang));
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => ResultsScreen(query: q)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    String? dl(DateTime? d) => d == null ? null : s.dateLabel(d);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: 8, children: [
        for (final t in [('oneway', 'oneway'), ('round', 'roundtrip'), ('multi', 'multicity')])
          ChoiceChip(
            label: Text(s.t(t.$2)),
            selected: type == t.$1,
            selectedColor: kGold,
            backgroundColor: kNavy,
            side: const BorderSide(color: kLine),
            labelStyle: TextStyle(color: type == t.$1 ? kNavy : Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5),
            onSelected: (_) => setState(() {
              type = t.$1;
              if (type == 'multi' && legs.length < 2) legs.add(FlightLeg(from: legs[0].to));
              if (type != 'multi' && legs.length > 1) legs.removeRange(1, legs.length);
            }),
          ),
      ]),
      const SizedBox(height: 12),
      if (type != 'multi') ...[
        Stack(alignment: Alignment.center, children: [
          Column(children: [
            PickField(label: s.t('from'), value: legs[0].from?.title, placeholder: s.t('select_airport'), icon: Icons.flight_takeoff, onTap: () => _pickPlace(legs[0], true)),
            const SizedBox(height: 8),
            PickField(label: s.t('to'), value: legs[0].to?.title, placeholder: s.t('select_airport'), icon: Icons.flight_land, onTap: () => _pickPlace(legs[0], false)),
          ]),
          Positioned.directional(
            textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
            end: 14,
            child: Material(
              color: kGold,
              shape: const CircleBorder(),
              child: InkWell(customBorder: const CircleBorder(), onTap: _swap, child: const Padding(padding: EdgeInsets.all(7), child: Icon(Icons.swap_vert, color: kNavy, size: 22))),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: PickField(label: s.t('depart'), value: dl(legs[0].date), placeholder: s.t('select_date'), icon: Icons.event, onTap: () => _pickDate(legs[0]))),
          if (type == 'round') ...[
            const SizedBox(width: 8),
            Expanded(child: PickField(label: s.t('return'), value: dl(returnDate), placeholder: s.t('select_date'), icon: Icons.event_repeat, onTap: () => _pickDate(legs[0], isReturn: true))),
          ],
        ]),
      ] else ...[
        for (var i = 0; i < legs.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(border: Border.all(color: kLine), borderRadius: BorderRadius.circular(14)),
              child: Column(children: [
                Row(children: [
                  Text('${s.t('flight_n')} ${i + 1}', style: const TextStyle(color: kGold, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  if (legs.length > 2)
                    TextButton(onPressed: () => setState(() => legs.removeAt(i)), child: Text(s.t('remove'), style: const TextStyle(color: Colors.redAccent))),
                ]),
                PickField(label: s.t('from'), value: legs[i].from?.title, placeholder: s.t('select_airport'), icon: Icons.flight_takeoff, onTap: () => _pickPlace(legs[i], true)),
                const SizedBox(height: 8),
                PickField(label: s.t('to'), value: legs[i].to?.title, placeholder: s.t('select_airport'), icon: Icons.flight_land, onTap: () => _pickPlace(legs[i], false)),
                const SizedBox(height: 8),
                PickField(label: s.t('depart'), value: dl(legs[i].date), placeholder: s.t('select_date'), icon: Icons.event, onTap: () => _pickDate(legs[i])),
              ]),
            ),
          ),
        if (legs.length < 5)
          OutlinedButton.icon(
            onPressed: () => setState(() => legs.add(FlightLeg(from: legs.last.to))),
            icon: const Icon(Icons.add, color: kGold),
            label: Text(s.t('add_leg'), style: const TextStyle(color: kGold, fontWeight: FontWeight.w800)),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: kGold), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          ),
      ],
      const SizedBox(height: 8),
      PickField(label: s.t('passengers'), value: _paxLabel(s), icon: Icons.people_alt_outlined, onTap: _paxSheet),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600))),
      const SizedBox(height: 14),
      GoldButton(label: s.t('search_flights'), icon: Icons.search, onPressed: _search),
    ]);
  }
}

// ============================ الفنادق ============================
class HotelForm extends StatefulWidget {
  const HotelForm({super.key});
  @override
  State<HotelForm> createState() => _HotelFormState();
}

class _HotelFormState extends State<HotelForm> {
  Airport? city;
  DateTime? cin, cout;
  int adults = 2, children = 0, rooms = 1;
  String? error;
  bool busy = false;

  Future<void> _guests() async {
    final s = context.read<AppState>();
    await showModalBottomSheet(
      context: context,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Directionality(
        textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: StatefulBuilder(builder: (ctx, set) {
          void both(VoidCallback f) {
            set(f);
            setState(() {});
          }

          return Padding(
            padding: const EdgeInsets.all(18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stepper2(label: s.t('rooms'), value: rooms, min: 1, max: 6, onChanged: (v) => both(() => rooms = v)),
              Stepper2(label: s.t('adults'), value: adults, min: 1, max: 12, onChanged: (v) => both(() => adults = v)),
              Stepper2(label: s.t('children'), value: children, max: 8, onChanged: (v) => both(() => children = v)),
              const SizedBox(height: 12),
              GoldButton(label: s.t('done'), onPressed: () => Navigator.pop(ctx)),
            ]),
          );
        }),
      ),
    );
  }

  Future<void> _search() async {
    final s = context.read<AppState>();
    if (city == null || cin == null || cout == null) {
      setState(() => error = s.t('fill_all'));
      return;
    }
    setState(() {
      error = null;
      busy = true;
    });
    final address = await s.api.cityEnglish(city!);
    if (!mounted) return;
    setState(() => busy = false);
    openUrl(context, Links.hotels(address: address, checkin: cin!, checkout: cout!, adults: adults, children: children, rooms: rooms, currency: s.currency, lang: s.lang));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PickField(
        label: s.t('city'),
        value: city?.title,
        placeholder: s.t('select_airport'),
        icon: Icons.location_city,
        onTap: () async {
          final a = await pickAirport(context, citiesOnly: true);
          if (a != null) setState(() => city = a);
        },
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: PickField(
            label: s.t('checkin'),
            value: cin == null ? null : s.dateLabel(cin!),
            placeholder: s.t('select_date'),
            icon: Icons.login,
            onTap: () async {
              final d = await pickDate(context, initial: cin);
              if (d != null) {
                setState(() {
                  cin = d;
                  if (cout != null && !cout!.isAfter(d)) cout = null;
                });
              }
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: PickField(
            label: s.t('checkout'),
            value: cout == null ? null : s.dateLabel(cout!),
            placeholder: s.t('select_date'),
            icon: Icons.logout,
            onTap: () async {
              final base = cin ?? DateTime.now();
              final d = await pickDate(context, initial: cout, first: base.add(const Duration(days: 1)));
              if (d != null) setState(() => cout = d);
            },
          ),
        ),
      ]),
      const SizedBox(height: 8),
      PickField(label: s.t('guests'), value: '$rooms ${s.t('rooms')} • ${adults + children} ${s.t('guests')}', icon: Icons.bed_outlined, onTap: _guests),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600))),
      const SizedBox(height: 14),
      GoldButton(label: s.t('search_hotels'), icon: Icons.search, loading: busy, onPressed: _search),
    ]);
  }
}

// ============================ السيارات ============================
class CarForm extends StatefulWidget {
  const CarForm({super.key});
  @override
  State<CarForm> createState() => _CarFormState();
}

class _CarFormState extends State<CarForm> {
  Airport? pickup, drop;
  bool same = true;
  DateTime? from, to;
  int age = 30;
  String? error;

  void _search() {
    final s = context.read<AppState>();
    if (pickup == null || from == null || to == null || (!same && drop == null)) {
      setState(() => error = s.t('fill_all'));
      return;
    }
    setState(() => error = null);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CarResultsScreen(pickup: pickup!, dropoff: same ? pickup! : drop!, from: from!, to: to!, age: age)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PickField(
        label: s.t('pickup'),
        value: pickup?.title,
        placeholder: s.t('select_airport'),
        icon: Icons.place,
        onTap: () async {
          final a = await pickAirport(context);
          if (a != null) setState(() => pickup = a);
        },
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        activeColor: kGold,
        title: Text(s.t('same_dropoff'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
        value: same,
        onChanged: (v) => setState(() => same = v),
      ),
      if (!same) ...[
        PickField(
          label: s.t('dropoff'),
          value: drop?.title,
          placeholder: s.t('select_airport'),
          icon: Icons.flag_outlined,
          onTap: () async {
            final a = await pickAirport(context);
            if (a != null) setState(() => drop = a);
          },
        ),
        const SizedBox(height: 8),
      ],
      Row(children: [
        Expanded(
          child: PickField(
            label: s.t('pickup_date'),
            value: from == null ? null : s.dateLabel(from!),
            placeholder: s.t('select_date'),
            icon: Icons.event,
            onTap: () async {
              final d = await pickDate(context, initial: from);
              if (d != null) {
                setState(() {
                  from = d;
                  if (to != null && to!.isBefore(d)) to = null;
                });
              }
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: PickField(
            label: s.t('dropoff_date'),
            value: to == null ? null : s.dateLabel(to!),
            placeholder: s.t('select_date'),
            icon: Icons.event_available,
            onTap: () async {
              final d = await pickDate(context, initial: to, first: from);
              if (d != null) setState(() => to = d);
            },
          ),
        ),
      ]),
      const SizedBox(height: 8),
      Panel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Stepper2(label: s.t('driver_age'), value: age, min: 18, max: 80, onChanged: (v) => setState(() => age = v)),
      ),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600))),
      const SizedBox(height: 14),
      GoldButton(label: s.t('search_cars'), icon: Icons.search, onPressed: _search),
    ]);
  }
}

// ============================ العروض المميزة ============================
class DealsSection extends StatefulWidget {
  const DealsSection({super.key});
  @override
  State<DealsSection> createState() => _DealsSectionState();
}

class _DealsSectionState extends State<DealsSection> {
  final Map<String, double?> _prices = {};
  String _key = '';
  String _origin = 'DXB';
  bool _loading = false;

  Future<void> _load(AppState s) async {
    final origin = (s.recents.isNotEmpty ? s.recents.first['o'] : 'DXB') as String;
    final key = '$origin|${s.currency}|${s.lang}';
    if (key == _key) return;
    _key = key;
    _origin = origin;
    setState(() {
      _prices.clear();
      _loading = true;
    });
    final list = kDestinations.where((d) => d.code != origin).take(8).toList();
    await Future.wait(list.map((d) async {
      final p = await s.api.cheapest(origin, d.code, s.currency, s.lang);
      if (mounted && _key == key) setState(() => _prices[d.code] = p);
    }));
    if (mounted && _key == key) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load(s);
    });
    // لا نعرض إلا الوجهات التي وصل لها سعر حيّ حقيقي
    final shown = kDestinations.where((d) => _prices[d.code] != null).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _SectionTitle(s.t('featured_deals')),
      const SizedBox(height: 4),
      Text('${s.t('deals_from')} $_origin', style: const TextStyle(color: kMuted, fontSize: 12.5)),
      const SizedBox(height: 10),
      if (_loading && shown.isEmpty)
        const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: kGold)))
      else
        SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: shown.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final d = shown[i];
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => s.searchFor(d.airportFor(s.lang)),
                child: Container(
                  width: 150,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kLine),
                    gradient: const LinearGradient(colors: [kCard, Color(0xFF16254F)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(d.flag, style: const TextStyle(fontSize: 28)),
                    Text(d.name(s.lang), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                    Text('${s.t('from_price')} ${s.money(_prices[d.code]!)}', style: const TextStyle(color: kGold, fontWeight: FontWeight.w800, fontSize: 13)),
                  ]),
                ),
              );
            },
          ),
        ),
    ]);
  }
}
