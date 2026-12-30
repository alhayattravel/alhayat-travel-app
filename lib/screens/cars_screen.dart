import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../links.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/calendar.dart';
import '../widgets/common.dart';
import 'listing_results_screen.dart';

class CarsScreen extends StatefulWidget {
  const CarsScreen({super.key});
  @override
  State<CarsScreen> createState() => _CarsScreenState();
}

class _CarsScreenState extends State<CarsScreen> {
  Airport? city;
  DateTime? from, to;
  String? error;

  @override
  void initState() {
    super.initState();
    final t = context.read<AppState>().trip;
    if (t != null) {
      city = Airport(code: '${t['d']}', city: '${t['dName'] ?? t['d']}');
      final st = tripStayDates(t);
      if (st != null) {
        from = st.$1;
        to = st.$2;
      }
    }
  }

  Future<void> _search() async {
    final s = context.read<AppState>();
    if (city == null || from == null || to == null) {
      setState(() => error = s.t('fill_all'));
      return;
    }
    setState(() => error = null);
    await openCarResults(context, city: city!, from: from!, to: to!);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('cars_title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(
          gold: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PickField(
              label: s.t('pickup'),
              value: city?.title,
              placeholder: s.t('select_airport'),
              icon: FontAwesomeIcons.locationDot,
              onTap: () async {
                final a = await pickAirport(context);
                if (a != null && mounted) setState(() => city = a);
              },
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: PickField(
                  label: s.t('pickup_date'),
                  value: from == null ? null : s.dateLabel(from!),
                  placeholder: s.t('select_date'),
                  icon: FontAwesomeIcons.calendarDay,
                  onTap: () async {
                    final d = await pickDate(context, selected: from);
                    if (d == null || !mounted) return;
                    setState(() {
                      from = d;
                      if (to != null && to!.isBefore(d)) to = null;
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PickField(
                  label: s.t('dropoff_date'),
                  value: to == null ? null : s.dateLabel(to!),
                  placeholder: s.t('select_date'),
                  icon: FontAwesomeIcons.calendarCheck,
                  onTap: () async {
                    final d = await pickDate(context, selected: to, first: from);
                    if (d != null && mounted) setState(() => to = d);
                  },
                ),
              ),
            ]),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Color(0xFFFBBF24)))),
            const SizedBox(height: 16),
            GoldButton(label: s.t('search_cars'), icon: FontAwesomeIcons.magnifyingGlass, onPressed: _search),
          ]),
        ),
      ]),
    );
  }
}
