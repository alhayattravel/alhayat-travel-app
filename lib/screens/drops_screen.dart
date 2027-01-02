import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart';

import '../data/catalog.dart';
import '../services/deals.dart';
import '../site_data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/deal_widgets.dart';
import '../widgets/pax.dart';
import 'auth_screens.dart';
import 'discover_screens.dart';
import 'flight_results_screen.dart';
import 'tabs_screens.dart';

/// الحد الأدنى للانخفاض عن السعر المعتاد ليظهر العرض في DROPS.
const int kMinDrop = 20;

List<String> dropPool() => {...kWeekendPool, 'DXB', 'LON', 'PAR', 'BKK', 'IST', 'CAI', 'ROM', 'KUL', 'MLE'}.toList();

List<Deal> dropsOf(Map<String, Deal> deals) => deals.values.where((d) => d.drop >= kMinDrop).toList()..sort((a, b) => b.drop.compareTo(a.drop));

/// بطاقة انخفاض في الصفحة الرئيسية: تفتح النتائج للمسجّل، وإلا تنقل لقفل DROPS.
class DropCard extends StatelessWidget {
  const DropCard({super.key, required this.deal});
  final Deal deal;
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
      onTap: () {
        if (s.user == null) {
          s.goTab(1);
        } else {
          openFlights(context, searchFor(s, s.originCode, deal.code, deal.dep, deal.ret));
        }
      },
    );
  }
}

class DropsScreen extends StatelessWidget {
  const DropsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final signedIn = context.select<AppState, bool>((s) => s.user != null);
    return signedIn ? const _DropsFeed() : const _DropsLock();
  }
}

class _DropsLock extends StatelessWidget {
  const _DropsLock();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(actions: const [HeaderActions()]),
      body: Center(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(28), children: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
              decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(16)),
              child: const Row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.ltr, children: [
                FaIcon(FontAwesomeIcons.arrowDown, color: kNavy, size: 22),
                SizedBox(width: 10),
                Text('DROPS', style: TextStyle(color: kNavy, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 3)),
              ]),
            ),
          ),
          const SizedBox(height: 28),
          Text(s.t('ux_drops_lock'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Text(s.t('ux_drops_lock_sub'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.7)),
          const SizedBox(height: 26),
          GoldButton(label: s.t('login'), onPressed: () => push(context, const LoginScreen())),
        ]),
      ),
    );
  }
}

class _DropsFeed extends StatefulWidget {
  const _DropsFeed();
  @override
  State<_DropsFeed> createState() => _DropsFeedState();
}

class _DropsFeedState extends State<_DropsFeed> {
  static const int _page = 20;
  final Pax pax = Pax();
  int limit = _page;
  List<String> found = [];
  String _origin = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    if (s.originCode == _origin) return;
    _origin = s.originCode;
    limit = _page;
    found = [];
    final origin = _origin;
    Catalog.discover(s.api, origin).then((codes) {
      if (mounted && origin == _origin) setState(() => found = codes);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    // ما أعاده الخادم أولاً، ثم بقية دليل الوجهات على دفعات
    final all = {...found, ...dropPool(), ...Catalog.codes()}.where((c) => c != s.originCode).toList();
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
        const SizedBox(height: 18),
        Text(s.t('ux_drops_title'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, height: 1.6)),
        const SizedBox(height: 12),
        DealsBuilder(
          codes: all.take(limit).toList(),
          roundOnly: true,
          builder: (context, deals, done) {
            final list = dropsOf(deals);
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final d in list) _FeedCard(key: ValueKey(d.code), deal: d, pax: pax),
              if (!done) const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: LinearProgressIndicator(color: kGold, minHeight: 2)),
              if (done && list.isEmpty)
                Padding(padding: const EdgeInsets.all(24), child: Text(s.t('ux_no_drops'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.8))),
              if (done && limit < all.length) GoldButton(label: s.t('ux_load_more'), outlined: true, onPressed: () => setState(() => limit += _page)),
              if (list.isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 10), child: Text(s.t('ux_drop_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 10.5, height: 1.7))),
            ]);
          },
        ),
      ]),
    );
  }
}

/// شارة التوفير في الأعلى، ثم صورة الوجهة، ثم الأشهر والسعر.
class _FeedCard extends StatelessWidget {
  const _FeedCard({super.key, required this.deal, required this.pax});
  final Deal deal;
  final Pax pax;

  String _months(AppState s) {
    final f = DateFormat.MMMM(s.lang);
    final a = f.format(DateTime.parse(deal.dep));
    final b = deal.ret.isEmpty ? a : f.format(DateTime.parse(deal.ret));
    return a == b ? a : '$a – $b';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final c = countryOf(deal.code);
    final saving = deal.typical! - deal.price;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Panel(
        padding: EdgeInsets.zero,
        onTap: () => openFlights(context, {...searchFor(s, s.originCode, deal.code, deal.dep, deal.ret), ...pax.toSearch()}),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              const FaIcon(FontAwesomeIcons.arrowDown, size: 13, color: kGold),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${s.t('ux_drop_upto')} ${s.number(saving)} ${s.currency} (${deal.drop}%)',
                    style: const TextStyle(color: kGold, fontWeight: FontWeight.w900, fontSize: 13)),
              ),
            ]),
          ),
          SizedBox(height: 180, child: WikiImage(cityWiki(s, deal.code, s.imageTurn))),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(nameOf(s, deal.code), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                  if (c != null) Text(c.name(s.lang), style: const TextStyle(color: kMuted, fontSize: 12)),
                  Text(_months(s), style: const TextStyle(color: kMuted, fontSize: 12)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${s.number(deal.typical!)} ${s.currency}',
                    style: const TextStyle(color: kMuted, fontSize: 12, decoration: TextDecoration.lineThrough, decorationColor: kMuted)),
                Text('${s.number(deal.price)} ${s.currency}', style: const TextStyle(color: kGold, fontSize: 18, fontWeight: FontWeight.w900)),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
