import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../links.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/calendar.dart';
import '../widgets/common.dart';
import 'web_screen.dart';

class CarsScreen extends StatefulWidget {
  const CarsScreen({super.key});
  @override
  State<CarsScreen> createState() => _CarsScreenState();
}

class _CarsScreenState extends State<CarsScreen> {
  Airport? city;
  DateTime? from, to;
  String? error;

  Future<void> _getRentacar() async {
    final s = context.read<AppState>();
    if (city == null || from == null || to == null) {
      setState(() => error = s.t('fill_all'));
      return;
    }
    setState(() => error = null);
    final name = await s.api.cityEnglish(city!);
    if (!mounted) return;
    openWeb(context, Links.getRentacar(city: name, from: from!, to: to!, currency: s.currency, lang: s.lang), '${s.t('tab_cars')} • ${city!.title}');
  }

  Widget _partner(AppState s, String name, String body, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Panel(
          gold: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const FaIcon(FontAwesomeIcons.carSide, color: kGold),
              const SizedBox(width: 12),
              Expanded(child: Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900))),
            ]),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(color: kMuted, fontSize: 12, height: 1.7)),
            const SizedBox(height: 12),
            GoldButton(label: s.t('view_cars'), onPressed: onTap),
          ]),
        ),
      );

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
          ]),
        ),
        _partner(s, 'GetRentacar', s.t('grc_body'), _getRentacar),
        _partner(s, 'DiscoverCars', s.t('dc_body'), () => openWeb(context, Links.discoverCars(), 'DiscoverCars')),
      ]),
    );
  }
}
