import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'home_screen.dart';
import 'results_screen.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  void _open(BuildContext context, Map<String, dynamic> r) {
    final dep = DateTime.tryParse('${r['dep']}');
    if (dep == null) return;
    final ret = DateTime.tryParse('${r['ret'] ?? ''}');
    final q = FlightQuery(
      type: ret != null ? 'round' : 'oneway',
      legs: [
        FlightLeg(
          from: Airport(code: r['o'], type: 'city', city: '${r['oName'] ?? r['o']}', airport: '', country: ''),
          to: Airport(code: r['d'], type: 'city', city: '${r['dName'] ?? r['d']}', airport: '', country: ''),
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

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('nav_saved')), actions: const [LangCurrencyActions()]),
      body: (s.saved.isEmpty && s.recents.isEmpty)
          ? Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.star_border, color: kGold, size: 54),
              const SizedBox(height: 12),
              Text(s.t('saved_empty'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.7)),
            ])))
          : ListView(padding: const EdgeInsets.all(16), children: [
              if (s.saved.isNotEmpty) ...[
                Text(s.t('saved_flights'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                for (final r in s.saved)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Dismissible(
                      key: ValueKey(r['id']),
                      background: Container(color: Colors.redAccent.withValues(alpha: .4)),
                      onDismissed: (_) => s.removeSaved(r['id'] as String),
                      child: Panel(
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          onTap: () => _open(context, r),
                          leading: AirlineLogo('${r['airline'] ?? ''}'),
                          title: Text('${r['oName'] ?? r['o']} → ${r['dName'] ?? r['d']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                          subtitle: Text('${r['dep']}${(r['ret'] ?? '').toString().isNotEmpty ? '  ⇄  ${r['ret']}' : ''}', style: const TextStyle(color: kMuted)),
                          trailing: Text(s.money((r['price'] ?? 0) as num, '${r['cur'] ?? s.currency}'), style: const TextStyle(color: kGold, fontWeight: FontWeight.w900)),
                        ),
                      ),
                    ),
                  ),
              ],
              if (s.recents.isNotEmpty) ...[
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: Text(s.t('recent_searches'), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900))),
                  TextButton(onPressed: s.clearRecents, child: Text(s.t('remove'), style: const TextStyle(color: kGold))),
                ]),
                for (final r in s.recents)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Panel(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        onTap: () => openRecent(context, r),
                        leading: const Icon(Icons.history, color: kGold),
                        title: Text('${r['o']} → ${r['d']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                        subtitle: Text('${r['dep']}${(r['ret'] ?? '').toString().isNotEmpty ? '  ⇄  ${r['ret']}' : ''}', style: const TextStyle(color: kMuted)),
                      ),
                    ),
                  ),
              ],
            ]),
    );
  }
}
