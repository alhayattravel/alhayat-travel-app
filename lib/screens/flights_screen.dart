import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../links.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/calendar.dart';
import '../widgets/common.dart';
import '../widgets/pax.dart';
import 'explore_screens.dart';
import 'flight_results_screen.dart';

class _Leg {
  Airport? from, to;
  DateTime? date;
  _Leg({this.from, this.to, this.date});
}

class FlightsScreen extends StatelessWidget {
  const FlightsScreen({super.key, this.destination, this.origin});
  final Airport? destination;
  final Airport? origin;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(s.t('flights_engine'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        actions: const [HeaderActions()],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(child: FlightForm(origin: origin, destination: destination, onSubmit: (m) => openFlights(context, m))),
      ]),
    );
  }
}

/// نموذج البحث: يُستخدم في شاشة البحث وفي نافذة "تعديل البحث" فوق النتائج.
class FlightForm extends StatefulWidget {
  const FlightForm({super.key, this.initial, this.origin, this.destination, required this.onSubmit});
  final Map<String, dynamic>? initial;
  final Airport? origin, destination;
  final ValueChanged<Map<String, dynamic>> onSubmit;
  @override
  State<FlightForm> createState() => _FlightFormState();
}

class _FlightFormState extends State<FlightForm> {
  String type = 'round';
  final List<_Leg> legs = [];
  DateTime? ret;
  Pax pax = Pax();
  bool direct = false, anytime = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    final m = widget.initial;
    if (m == null) {
      legs.add(_Leg(from: widget.origin ?? s.origin, to: widget.destination));
      return;
    }
    pax = Pax.fromSearch(m);
    direct = m['direct'] == true;
    final ml = Links.legsOf(m);
    if (ml.length > 1) {
      type = 'multi';
      for (final l in ml) {
        legs.add(_Leg(from: Airport(code: '${l['o']}', city: s.cityName('${l['o']}')), to: Airport(code: '${l['d']}', city: s.cityName('${l['d']}')), date: DateTime.tryParse('${l['dep']}')));
      }
    } else {
      legs.add(_Leg(
          from: Airport(code: '${m['o']}', city: '${m['oName'] ?? m['o']}'),
          to: Airport(code: '${m['d']}', city: '${m['dName'] ?? m['d']}'),
          date: DateTime.tryParse('${m['dep']}')));
      final r = '${m['ret'] ?? ''}';
      ret = r.isEmpty ? null : DateTime.tryParse(r);
      type = ret == null ? 'oneway' : 'round';
    }
  }

  Future<void> _place(_Leg l, bool from) async {
    final a = await pickAirport(context, everywhere: !from && type != 'multi');
    if (a == null || !mounted) return;
    setState(() {
      if (from) {
        l.from = a;
      } else {
        l.to = a;
      }
    });
    if (from && widget.initial == null && identical(l, legs.first)) context.read<AppState>().setOrigin(a);
  }

  Future<void> _date(int i, {bool isReturn = false}) async {
    final l = legs[i];
    if (type == 'multi') {
      final d = await pickDate(context, selected: l.date, first: i > 0 ? legs[i - 1].date : null, origin: l.from?.code, destination: l.to?.code);
      if (d == null || !mounted) return;
      setState(() => l.date = d);
      return;
    }
    final r = await pickTripDates(context,
        dep: l.date, ret: ret, round: type == 'round', startOnReturn: isReturn && l.date != null, origin: l.from?.code, destination: l.to?.code);
    if (r == null || !mounted) return;
    setState(() {
      l.date = r.dep;
      type = r.round ? 'round' : 'oneway';
      ret = r.ret;
      anytime = false;
    });
  }

  void _setType(String t) => setState(() {
        type = t;
        error = null;
        if (t == 'multi') {
          anytime = false;
          if (legs.first.to?.code == 'ANY') legs.first.to = null;
          if (legs.length < 2) legs.add(_Leg(from: legs[0].to));
        }
        if (t != 'multi' && legs.length > 1) legs.removeRange(1, legs.length);
      });

  void _search() {
    final s = context.read<AppState>();
    final first = legs.first;
    // "جميع الوجهات" ← شاشة الاستكشاف
    if (type != 'multi' && first.to?.code == 'ANY') {
      if (first.from != null) s.setOrigin(first.from!);
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ExploreScreen()));
      return;
    }
    // "أي وقت" ← العروض الشهرية المرنة
    if (type != 'multi' && anytime) {
      if (first.from == null || first.to == null) {
        setState(() => error = s.t('fill_all'));
        return;
      }
      Navigator.push(context, MaterialPageRoute(builder: (_) => CityDealsScreen(o: first.from!.code, d: first.to!.code, cityName: first.to!.title)));
      return;
    }
    String? err;
    for (var i = 0; i < legs.length; i++) {
      final l = legs[i];
      if (l.from == null || l.to == null || l.date == null) {
        err = s.t('fill_all');
      } else if (l.from!.code == l.to!.code) {
        err = s.t('same_airport');
      } else if (i > 0 && legs[i - 1].date != null && l.date!.isBefore(legs[i - 1].date!)) {
        err = s.t('date_order');
      }
    }
    if (type == 'round' && ret == null) err = s.t('fill_all');
    if (pax.babies > pax.adults + pax.teens) err = s.t('ux_infants');
    setState(() => error = err);
    if (err != null) return;

    final last = legs.last;
    widget.onSubmit({
      'o': first.from!.code,
      'd': last.to!.code,
      'oName': first.from!.title,
      'dName': last.to!.title,
      'dep': ymd(first.date!),
      'ret': type == 'round' ? ymd(ret!) : '',
      ...pax.toSearch(),
      'direct': direct,
      if (type == 'multi') 'legs': [for (final l in legs) {'o': l.from!.code, 'd': l.to!.code, 'dep': ymd(l.date!)}],
    });
  }

  Widget _tab(AppState s, String t, String label) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Material(
            color: type == t ? kGold : kField,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => _setType(t),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                child: Text(s.t(label),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: type == t ? kNavy : Colors.white)),
              ),
            ),
          ),
        ),
      );

  Widget _from(AppState s, _Leg l) => PickField(
      label: s.t('from'), value: _label(l.from), placeholder: s.t('select_airport'), icon: FontAwesomeIcons.planeDeparture, onTap: () => _place(l, true));
  Widget _to(AppState s, _Leg l) => PickField(
      label: s.t('to'), value: _label(l.to), placeholder: s.t('select_airport'), icon: FontAwesomeIcons.planeArrival, onTap: () => _place(l, false));
  String? _label(Airport? a) => a == null ? null : (a.code == 'ANY' ? a.title : '${a.title} (${a.code})');

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    String? dl(DateTime? d) => d == null ? null : s.dateLabel(d);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [_tab(s, 'round', 'roundtrip'), _tab(s, 'oneway', 'oneway'), _tab(s, 'multi', 'multicity')]),
      const SizedBox(height: 16),
      if (type != 'multi') ...[
        _from(s, legs[0]),
        Center(
          child: IconButton(
            style: IconButton.styleFrom(foregroundColor: kGold),
            onPressed: legs[0].to?.code == 'ANY'
                ? null
                : () => setState(() {
                      final a = legs[0].from;
                      legs[0].from = legs[0].to;
                      legs[0].to = a;
                    }),
            icon: const FaIcon(FontAwesomeIcons.arrowsUpDown, size: 16),
          ),
        ),
        _to(s, legs[0]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: PickField(
                  label: s.t('depart'),
                  value: anytime ? s.t('ux_anytime') : dl(legs[0].date),
                  placeholder: s.t('select_date'),
                  icon: FontAwesomeIcons.calendarDay,
                  onTap: () => _date(0))),
          if (type == 'round') ...[
            const SizedBox(width: 10),
            Expanded(
                child: PickField(
                    label: s.t('return'),
                    value: anytime ? s.t('ux_anytime') : dl(ret),
                    placeholder: s.t('select_date'),
                    icon: FontAwesomeIcons.calendarCheck,
                    onTap: () => _date(0, isReturn: true))),
          ],
        ]),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilterChip(
            label: Text(s.t('ux_anytime')),
            selected: anytime,
            selectedColor: kGold,
            backgroundColor: kField,
            checkmarkColor: kNavy,
            labelStyle: TextStyle(color: anytime ? kNavy : Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
            onSelected: (v) => setState(() => anytime = v),
          ),
        ),
      ] else ...[
        for (var i = 0; i < legs.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(border: Border.all(color: kLine), borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text('${s.t('flight_n')} ${i + 1}', style: const TextStyle(color: kGold, fontWeight: FontWeight.w900))),
                if (legs.length > 2)
                  IconButton(onPressed: () => setState(() => legs.removeAt(i)), icon: const FaIcon(FontAwesomeIcons.trash, size: 14, color: Colors.redAccent)),
              ]),
              _from(s, legs[i]),
              const SizedBox(height: 8),
              _to(s, legs[i]),
              const SizedBox(height: 8),
              PickField(label: s.t('depart'), value: dl(legs[i].date), placeholder: s.t('select_date'), icon: FontAwesomeIcons.calendarDay, onTap: () => _date(i)),
            ]),
          ),
        if (legs.length < 5)
          GoldButton(label: s.t('add_leg'), icon: FontAwesomeIcons.plus, outlined: true, onPressed: () => setState(() => legs.add(_Leg(from: legs.last.to)))),
      ],
      const SizedBox(height: 12),
      PickField(
          label: s.t('passengers'),
          value: pax.summary(s),
          icon: FontAwesomeIcons.userGroup,
          onTap: () async {
            await editPax(context, pax);
            if (mounted) setState(() {});
          }),
      if (type != 'multi')
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeTrackColor: kGold,
          title: Text(s.t('direct_only'), style: const TextStyle(fontSize: 13)),
          value: direct,
          onChanged: (v) => setState(() => direct = v),
        )
      else
        const SizedBox(height: 14),
      if (error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(error!, style: const TextStyle(color: Color(0xFFFBBF24)))),
      GoldButton(label: s.t('search_flights'), icon: FontAwesomeIcons.magnifyingGlass, onPressed: _search),
    ]);
  }
}
