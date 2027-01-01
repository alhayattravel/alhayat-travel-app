import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../services/deals.dart';
import '../site_data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/deal_widgets.dart';
import 'flight_results_screen.dart';
import 'discover_screens.dart';
import 'tabs_screens.dart';
import '../widgets/pax.dart';

/// الحد الأدنى للانخفاض عن السعر المعتاد ليظهر العرض في DROPS.
const int kMinDrop = 20;

List<String> dropPool() => {...kWeekendPool, 'DXB', 'LON', 'PAR', 'BKK', 'IST', 'CAI', 'ROM', 'KUL', 'MLE'}.toList();

List<Deal> dropsOf(Map<String, Deal> deals) => deals.values.where((d) => d.drop >= kMinDrop).toList()..sort((a, b) => b.drop.compareTo(a.drop));

/// بطاقة انخفاض: الضغط يفتح نتائج الرحلات مباشرة.
class DropCard extends StatelessWidget {
  const DropCard({super.key, required this.deal, this.pax});
  final Deal deal;
  final Pax? pax;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = countryOf(deal.code);
    return DealCard(
      title: nameOf(s, deal.code),
      subtitle: c?.name(s.lang),
      wiki: cityWiki(s, deal.code, s.imageTurn),
      deal: deal,
      showDrop: true,
      onTap: () => openFlights(context, {...searchFor(s, s.originCode, deal.code, deal.dep, deal.ret), ...?pax?.toSearch()}),
    );
  }
}

class DropsScreen extends StatefulWidget {
  const DropsScreen({super.key});
  @override
  State<DropsScreen> createState() => _DropsScreenState();
}

class _DropsScreenState extends State<DropsScreen> {
  final Pax pax = Pax();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('DROPS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Expanded(
            child: PickField(
              label: s.t('from'),
              value: s.cityName(s.originCode),
              icon: FontAwesomeIcons.planeDeparture,
              onTap: () async {
                final a = await pickAirport(context);
                if (a != null) s.setOrigin(a);
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PickField(
              label: s.t('passengers'),
              value: '${pax.total} ${s.t('pax_unit')}',
              icon: FontAwesomeIcons.userGroup,
              onTap: () async {
                await editPax(context, pax);
                if (mounted) setState(() {});
              },
            ),
          ),
        ]),
        const AdminOffers(),
        DealsBuilder(
          codes: dropPool(),
          builder: (context, deals, done) {
            final list = dropsOf(deals);
            final top = list.take(5).toList();
            final rest = list.skip(5).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (!done) const Padding(padding: EdgeInsets.only(top: 14), child: LinearProgressIndicator(color: kGold, minHeight: 2)),
              if (done && list.isEmpty)
                Padding(padding: const EdgeInsets.all(32), child: Text(s.t('ux_no_drops'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.8))),
              if (top.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(s.t('ux_top_picks'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 230,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: top.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => SizedBox(width: 220, child: DropCard(deal: top[i], pax: pax)),
                  ),
                ),
              ],
              if (rest.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(s.t('ux_today'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                for (final d in rest) Padding(padding: const EdgeInsets.only(bottom: 12), child: SizedBox(height: 190, child: DropCard(deal: d, pax: pax))),
              ],
              if (list.isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 10), child: Text(s.t('ux_drop_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 10.5, height: 1.7))),
            ]);
          },
        ),
      ]),
    );
  }
}
