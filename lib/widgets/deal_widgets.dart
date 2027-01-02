import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../data/catalog.dart';
import '../services/deals.dart';
import '../site_data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'cards.dart';

/// صور معالم خاصة بالمدن الأشهر (عناوين ويكيبيديا). غير المذكورة تستخدم صورة المدينة.
const Map<String, List<String>> kLandmarks = {
  'IST': ['Hagia_Sophia', 'Galata_Tower', 'Sultan_Ahmed_Mosque'],
  'DXB': ['Burj_Khalifa', 'Burj_Al_Arab', 'Dubai_Marina'],
  'CAI': ['Giza_pyramid_complex', 'Great_Sphinx_of_Giza', 'Cairo_Tower'],
  'LON': ['Tower_Bridge', 'Big_Ben', 'Palace_of_Westminster'],
  'PAR': ['Eiffel_Tower', 'Arc_de_Triomphe', 'Louvre'],
  'ROM': ['Colosseum', 'Trevi_Fountain', 'Pantheon,_Rome'],
  'BKK': ['Wat_Arun', 'Grand_Palace', 'Wat_Pho'],
  'BCN': ['Sagrada_Família', 'Park_Güell'],
  'TBS': ['Narikala', 'Tbilisi'],
  'BAK': ['Flame_Towers', 'Maiden_Tower_(Baku)'],
  'KUL': ['Petronas_Towers', 'Batu_Caves'],
  'AUH': ['Sheikh_Zayed_Grand_Mosque', 'Louvre_Abu_Dhabi'],
  'ATH': ['Acropolis_of_Athens', 'Parthenon'],
  'AYT': ['Antalya', 'Aspendos'],
};

String cityWiki(AppState s, String code, [int turn = 0]) {
  final l = kLandmarks[code];
  if (l != null) return l[turn % l.length];
  return s.cityByCode(code)?.wiki ?? code;
}

Country? countryOf(String code) {
  for (final c in Catalog.countries) {
    if (c.cities.any((x) => x.code == code)) return c;
  }
  return null;
}

/// يحمّل عروض مجموعة وجهات من مدينة المستخدم ويعيد البناء مع وصول كل نتيجة.
class DealsBuilder extends StatefulWidget {
  const DealsBuilder({super.key, required this.codes, required this.builder, this.roundOnly = false});
  final List<String> codes;
  final bool roundOnly; // رحلات ذهاب وعودة فقط
  final Widget Function(BuildContext context, Map<String, Deal> deals, bool done) builder;
  @override
  State<DealsBuilder> createState() => _DealsBuilderState();
}

class _DealsBuilderState extends State<DealsBuilder> {
  Map<String, Deal> deals = {};
  final Set<String> _asked = {};
  int pending = 0, seq = 0;
  String key = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  @override
  void didUpdateWidget(DealsBuilder old) {
    super.didUpdateWidget(old);
    _start();
  }

  /// يطلب الوجهات الجديدة فقط؛ تغيير المدينة أو العملة يعيد البدء.
  void _start() {
    final s = Provider.of<AppState>(context);
    final k = '${s.originCode}|${s.currency}';
    if (k != key) {
      key = k;
      seq++;
      deals = {};
      _asked.clear();
      pending = 0;
    }
    final my = seq;
    for (final code in widget.codes) {
      if (code == s.originCode || !_asked.add(code)) continue;
      pending++;
      Deals.load(s, s.originCode, code, roundOnly: widget.roundOnly).then((d) {
        if (!mounted || my != seq) return;
        setState(() {
          pending--;
          if (d != null) deals[code] = d;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, deals, pending <= 0);
}

String tripLine(AppState s, Deal d) {
  final a = s.dateLabel(DateTime.parse(d.dep));
  if (d.ret.isEmpty) return '${s.t('oneway')} • $a';
  return '$a – ${s.dateLabel(DateTime.parse(d.ret))} • ${d.nights} ${s.t('nights')}';
}

/// بطاقة وجهة: صورة، مدينة ودولة، شارة الانخفاض، التواريخ، السعر المعتاد مشطوباً والسعر الحالي.
class DealCard extends StatelessWidget {
  const DealCard({super.key, required this.title, required this.wiki, required this.onTap, this.deal, this.subtitle, this.loading = false, this.showDrop = false, this.heroTag});
  final String title, wiki;
  final String? subtitle;
  final Deal? deal;
  final bool loading, showDrop;
  final VoidCallback onTap;
  final String? heroTag; // انتقال الصورة إلى صفحة التفاصيل

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final d = deal;
    return RepaintBoundary(
      child: Container(
        foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: kEdge)),
        child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(fit: StackFit.expand, children: [
          if (heroTag == null) WikiImage(wiki) else Hero(tag: heroTag!, child: WikiImage(wiki)),
          const DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment(0, -.6), end: Alignment.bottomCenter, stops: [0, .55, 1], colors: [Colors.transparent, Color(0xB30A1128), Color(0xFA0A1128)]))),
          if (showDrop && d != null && d.drop > 0)
            PositionedDirectional(
              top: 10,
              start: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const FaIcon(FontAwesomeIcons.arrowDown, size: 10, color: kNavy),
                  const SizedBox(width: 4),
                  Text('${d.drop}%', style: const TextStyle(color: kNavy, fontSize: 11, fontWeight: FontWeight.w900)),
                ]),
              ),
            ),
          PositionedDirectional(
            start: 12,
            end: 12,
            bottom: 10,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
              if (subtitle != null) Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 11)),
              if (d != null) ...[
                Text(tripLine(s, d), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 10.5)),
                if (showDrop && d.drop > 0)
                  Text('${s.number(d.typical!)} ${s.currency}',
                      style: const TextStyle(color: kMuted, fontSize: 11, decoration: TextDecoration.lineThrough, decorationColor: kMuted)),
                Text(s.fromPrice(d.price), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kGold, fontSize: 13, fontWeight: FontWeight.w900)),
              ] else if (loading)
                const Padding(padding: EdgeInsets.only(top: 8), child: ShimmerBox(width: 88, height: 12, radius: 8))
              else
                Text(s.t('search_now'), style: const TextStyle(color: kGold, fontSize: 11, fontWeight: FontWeight.w800)),
            ]),
          ),
          Material(color: Colors.transparent, child: InkWell(onTap: onTap)),
        ]),
      ),
      ),
    );
  }
}

/// زر سهم ذهبي دائري بجانب عناوين الأقسام.
class ArrowHeader extends StatelessWidget {
  const ArrowHeader(this.title, {super.key, required this.onTap});
  final String title;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900))),
          IconButton.filled(
            onPressed: onTap,
            style: IconButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy),
            // Icons.arrow_forward ينعكس تلقائياً مع RTL
            icon: const Icon(Icons.arrow_forward, size: 20),
          ),
        ]),
      );
}
