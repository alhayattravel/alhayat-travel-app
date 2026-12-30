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

class HotelsScreen extends StatefulWidget {
  const HotelsScreen({super.key});
  @override
  State<HotelsScreen> createState() => _HotelsScreenState();
}

class _HotelsScreenState extends State<HotelsScreen> {
  Airport? city;
  DateTime? cin, cout;
  int adults = 2, children = 0, rooms = 1, stars = 0;
  String? error;
  bool busy = false;

  Future<void> _guests() => goldSheet(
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
              Counter(label: s.t('rooms'), value: rooms, min: 1, max: 8, onChanged: (v) => both(() => rooms = v)),
              Counter(label: s.t('adults'), value: adults, min: 1, max: 16, onChanged: (v) => both(() => adults = v)),
              Counter(label: s.t('children'), value: children, max: 8, onChanged: (v) => both(() => children = v)),
              const SizedBox(height: 12),
              GoldButton(label: s.t('done'), onPressed: () => Navigator.pop(ctx)),
            ]),
          );
        }),
      );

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
    final nights = cout!.difference(cin!).inDays;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ListingResultsScreen(
          title: '${s.t('hotel_results')} • ${city!.title}',
          icon: FontAwesomeIcons.bed,
          summary: [
            (FontAwesomeIcons.locationDot, city!.title),
            (FontAwesomeIcons.calendarDays, '${ymd(cin!)} → ${ymd(cout!)} ($nights ${s.t('nights')})'),
            (FontAwesomeIcons.bed, '$rooms ${s.t('rooms')} • ${adults + children} ${s.t('guests')}${stars > 0 ? ' • $stars ★' : ''}'),
          ],
          apiPath: '/hotels',
          apiQuery: {
            'city': address,
            'checkin': ymd(cin!),
            'checkout': ymd(cout!),
            'adults': '$adults',
            'children': '$children',
            'rooms': '$rooms',
            if (stars > 0) 'stars': '$stars',
          },
          partnerUrl: Links.hotels(
              address: address, checkin: cin!, checkout: cout!, adults: adults, children: children, rooms: rooms, stars: stars, currency: s.currency, lang: s.lang),
          ctaLabel: s.t('view_hotels'),
          noteKey: 'hotels_live_soon',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('tab_hotels'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Panel(
          gold: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            PickField(
              label: s.t('hotel_dest'),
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
                  label: s.t('checkin'),
                  value: cin == null ? null : s.dateLabel(cin!),
                  placeholder: s.t('select_date'),
                  icon: FontAwesomeIcons.calendarDay,
                  onTap: () async {
                    final d = await pickDate(context, selected: cin);
                    if (d == null || !mounted) return;
                    setState(() {
                      cin = d;
                      if (cout != null && !cout!.isAfter(d)) cout = null;
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PickField(
                  label: s.t('checkout'),
                  value: cout == null ? null : s.dateLabel(cout!),
                  placeholder: s.t('select_date'),
                  icon: FontAwesomeIcons.calendarCheck,
                  onTap: () async {
                    final base = cin ?? DateTime.now();
                    final d = await pickDate(context, selected: cout, first: DateTime(base.year, base.month, base.day + 1));
                    if (d != null && mounted) setState(() => cout = d);
                  },
                ),
              ),
            ]),
            const SizedBox(height: 12),
            PickField(
                label: s.t('guests'),
                value: '$rooms ${s.t('rooms')} • ${adults + children} ${s.t('guests')}',
                icon: FontAwesomeIcons.bed,
                onTap: _guests),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final n in const [0, 3, 4, 5])
                ChoiceChip(
                  label: Text(n == 0 ? s.t('all_stars') : '$n ★'),
                  selected: stars == n,
                  selectedColor: kGold,
                  backgroundColor: kField,
                  labelStyle: TextStyle(color: stars == n ? kNavy : Colors.white, fontWeight: FontWeight.w700),
                  onSelected: (_) => setState(() => stars = n),
                ),
            ]),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Color(0xFFFBBF24)))),
            const SizedBox(height: 16),
            GoldButton(label: s.t('search_hotels'), icon: FontAwesomeIcons.magnifyingGlass, loading: busy, onPressed: _search),
          ]),
        ),
      ]),
    );
  }
}
