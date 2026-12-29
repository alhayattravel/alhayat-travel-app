import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final Map<String, double?> _prices = {};
  String _key = '';

  Future<void> _load(AppState s) async {
    final origin = (s.recents.isNotEmpty ? s.recents.first['o'] : 'DXB') as String;
    final key = '$origin|${s.currency}|${s.lang}';
    if (key == _key) return;
    _key = key;
    setState(() => _prices.clear());
    await Future.wait(kDestinations.where((d) => d.code != origin).map((d) async {
      final p = await s.api.cheapest(origin, d.code, s.currency, s.lang);
      if (mounted && _key == key) setState(() => _prices[d.code] = p);
    }));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load(s);
    });
    final origin = (s.recents.isNotEmpty ? s.recents.first['o'] : 'DXB') as String;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('nav_explore')), actions: const [LangCurrencyActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(s.t('explore_title'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text('${s.t('explore_from')} $origin', style: const TextStyle(color: kMuted, fontSize: 12.5)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.05,
          children: [
            for (final d in kDestinations.where((d) => d.code != origin))
              InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => s.searchFor(d.airportFor(s.lang)),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: kLine),
                    gradient: const LinearGradient(colors: [kCard, Color(0xFF16254F)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(d.flag, style: const TextStyle(fontSize: 34)),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(d.name(s.lang), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                      const SizedBox(height: 3),
                      Text(
                        _prices[d.code] != null ? '${s.t('from_price')} ${s.money(_prices[d.code]!)}' : s.t('tap_to_search'),
                        style: TextStyle(color: _prices[d.code] != null ? kGold : kMuted, fontWeight: FontWeight.w800, fontSize: 12.5),
                      ),
                    ]),
                  ]),
                ),
              ),
          ],
        ),
      ]),
    );
  }
}
