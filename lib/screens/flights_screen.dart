import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../links.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/calendar.dart';
import '../widgets/common.dart';
import 'flight_results_screen.dart';

class _Leg {
  Airport? from, to;
  DateTime? date;
  _Leg({this.from, this.to});
}

class FlightsScreen extends StatefulWidget {
  const FlightsScreen({super.key, this.destination, this.origin});
  final Airport? destination;
  final Airport? origin;
  @override
  State<FlightsScreen> createState() => _FlightsScreenState();
}

class _FlightsScreenState extends State<FlightsScreen> {
  String type = 'round';
  late final List<_Leg> legs;
  DateTime? ret;
  int adults = 1, children = 0, infants = 0;
  String cabin = 'economy';
  bool direct = false;
  String? error;

  @override
  void initState() {
    super.initState();
    legs = [_Leg(from: widget.origin ?? context.read<AppState>().origin, to: widget.destination)];
  }

  Future<void> _place(_Leg l, bool from) async {
    final a = await pickAirport(context);
    if (a == null || !mounted) return;
    setState(() {
      if (from) {
        l.from = a;
      } else {
        l.to = a;
      }
    });
    if (from && identical(l, legs.first)) context.read<AppState>().setOrigin(a);
  }

  Future<void> _date(int i, {bool isReturn = false}) async {
    final l = legs[i];
    if (type == 'multi') {
      final d = await pickDate(
        context,
        selected: l.date,
        first: i > 0 ? legs[i - 1].date : null,
        origin: l.from?.code,
        destination: l.to?.code,
      );
      if (d == null || !mounted) return;
      setState(() => l.date = d);
      return;
    }
    // تقويم الموقع الموحد: الذهاب والعودة ونوع الرحلة في شاشة واحدة
    final r = await pickTripDates(
      context,
      dep: l.date,
      ret: ret,
      round: type == 'round',
      startOnReturn: isReturn && l.date != null,
      origin: l.from?.code,
      destination: l.to?.code,
    );
    if (r == null || !mounted) return;
    setState(() {
      l.date = r.dep;
      type = r.round ? 'round' : 'oneway';
      ret = r.ret;
    });
  }

  void _setType(String t) => setState(() {
        type = t;
        error = null;
        if (t == 'multi' && legs.length < 2) legs.add(_Leg(from: legs[0].to));
        if (t != 'multi' && legs.length > 1) legs.removeRange(1, legs.length);
      });

  void _search() {
    final s = context.read<AppState>();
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
    setState(() => error = err);
    if (err != null) return;

    final first = legs.first, last = legs.last;
    openFlights(context, {
      'o': first.from!.code,
      'd': last.to!.code,
      'oName': first.from!.title,
      'dName': last.to!.title,
      'dep': ymd(first.date!),
      'ret': type == 'round' ? ymd(ret!) : '',
      'a': adults,
      'c': children,
      'i': infants,
      'cls': cabin,
      'direct': direct,
      if (type == 'multi') 'legs': [for (final l in legs) {'o': l.from!.code, 'd': l.to!.code, 'dep': ymd(l.date!)}],
    });
  }

  Future<void> _passengers() => goldSheet(
        context,
        StatefulBuilder(builder: (ctx, set) {
          final s = ctx.read<AppState>();
          void both(VoidCallback f) {
            set(f);
            setState(() {});
          }

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Counter(
                  label: s.t('adults'),
                  hint: s.t('ages_adult'),
                  value: adults,
                  min: 1,
                  max: 9 - children,
                  onChanged: (v) => both(() {
                        adults = v;
                        if (infants > adults) infants = adults;
                      })),
              Counter(label: s.t('children'), hint: s.t('ages_child'), value: children, max: 9 - adults, onChanged: (v) => both(() => children = v)),
              Counter(label: s.t('infants'), hint: s.t('ages_infant'), value: infants, max: adults, onChanged: (v) => both(() => infants = v)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final c in const ['economy', 'premium', 'business', 'first'])
                  ChoiceChip(
                    label: Text(s.t('class_$c')),
                    selected: cabin == c,
                    selectedColor: kGold,
                    backgroundColor: kField,
                    labelStyle: TextStyle(color: cabin == c ? kNavy : Colors.white, fontWeight: FontWeight.w700),
                    onSelected: (_) => both(() => cabin = c),
                  ),
              ]),
              const SizedBox(height: 16),
              GoldButton(label: s.t('done'), onPressed: () => Navigator.pop(ctx)),
            ]),
          );
        }),
      );

  Widget _tab(AppState s, String t, String label) => Expanded(
        child: InkWell(
          onTap: () => _setType(t),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: type == t ? kGold : kLine, width: type == t ? 3 : 1))),
            child: Text(s.t(label),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: type == t ? Colors.white : kMuted)),
          ),
        ),
      );

  Widget _from(AppState s, _Leg l) => PickField(
      label: s.t('from'), value: _label(l.from), placeholder: s.t('select_airport'), icon: FontAwesomeIcons.planeDeparture, onTap: () => _place(l, true));
  Widget _to(AppState s, _Leg l) => PickField(
      label: s.t('to'), value: _label(l.to), placeholder: s.t('select_airport'), icon: FontAwesomeIcons.planeArrival, onTap: () => _place(l, false));
  String? _label(Airport? a) => a == null ? null : '${a.title} (${a.code})';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    String? dl(DateTime? d) => d == null ? null : s.dateLabel(d);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('flights_engine'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(
          gold: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [_tab(s, 'round', 'roundtrip'), _tab(s, 'oneway', 'oneway'), _tab(s, 'multi', 'multicity')]),
            const SizedBox(height: 16),
            if (type != 'multi') ...[
              _from(s, legs[0]),
              Center(
                child: IconButton(
                  style: IconButton.styleFrom(side: const BorderSide(color: kGold), foregroundColor: kGold),
                  onPressed: () => setState(() {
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
                        label: s.t('depart'), value: dl(legs[0].date), placeholder: s.t('select_date'), icon: FontAwesomeIcons.calendarDay, onTap: () => _date(0))),
                if (type == 'round') ...[
                  const SizedBox(width: 10),
                  Expanded(
                      child: PickField(
                          label: s.t('return'), value: dl(ret), placeholder: s.t('select_date'), icon: FontAwesomeIcons.calendarCheck, onTap: () => _date(0, isReturn: true))),
                ],
              ]),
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
                    PickField(
                        label: s.t('depart'), value: dl(legs[i].date), placeholder: s.t('select_date'), icon: FontAwesomeIcons.calendarDay, onTap: () => _date(i)),
                  ]),
                ),
              if (legs.length < 5)
                GoldButton(label: s.t('add_leg'), icon: FontAwesomeIcons.plus, outlined: true, onPressed: () => setState(() => legs.add(_Leg(from: legs.last.to)))),
            ],
            const SizedBox(height: 12),
            PickField(
                label: s.t('passengers'),
                value: '${adults + children + infants} ${s.t('pax_unit')} • ${s.t('class_$cabin')}',
                icon: FontAwesomeIcons.userGroup,
                onTap: _passengers),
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
          ]),
        ),
      ]),
    );
  }
}
