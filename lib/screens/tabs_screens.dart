import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../data/content.dart';
import '../external.dart';
import '../site_data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import 'discover_screens.dart';
import 'flight_results_screen.dart';

/// تبويب العروض: عروض لوحة التحكم (Firestore) + عطلات الأسبوع + أرخص الوجهات.
class DealsScreen extends StatelessWidget {
  const DealsScreen({super.key});

  Stream<List<Map<String, dynamic>>>? _offers(AppState s) {
    if (!s.auth.firebaseReady) return null;
    try {
      return FirebaseFirestore.instance
          .collection('alh_real_offers')
          .where('active', isEqualTo: true)
          .snapshots()
          .map((q) => q.docs.map((d) => d.data()).toList());
    } catch (_) {
      return null;
    }
  }

  String _bi(Map<String, dynamic> o, String base, String lang, String fb) {
    final l = lang == 'ar' ? 'ar' : 'en';
    return '${o['${base}_$l'] ?? o[base] ?? fb}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final stream = _offers(s);
    final countries = kCountries.where((c) => c.cities.any((x) => x.code != s.originCode)).take(10).toList();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('deals')), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (stream != null)
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: stream,
            builder: (_, snap) {
              final list = snap.data ?? const [];
              if (list.isEmpty) return const SizedBox.shrink();
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SectionTitle(s.t('live_offers'), FontAwesomeIcons.fire, color: const Color(0xFFFB923C)),
                for (final o in list) _offerCard(context, s, o),
                const SizedBox(height: 10),
              ]);
            },
          ),
        const WeekendRow(),
        const SizedBox(height: 20),
        SectionTitle(s.t('cheapest_now'), FontAwesomeIcons.tags, color: const Color(0xFF34D399)),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1,
          children: [
            for (final c in countries)
              () {
                final city = c.cities.firstWhere((x) => x.code != s.originCode);
                return ImageCard(
                  key: ValueKey('dl|${city.code}|${s.originCode}|${s.currency}'),
                  wiki: city.wiki,
                  title: '${c.flag} ${city.name(s.lang)}',
                  price: s.api.cheapest(s.originCode, city.code, s.currency, s.lang),
                  onTap: () => openRoute(context, s.originCode, city.code),
                );
              }(),
          ],
        ),
      ]),
    );
  }

  Widget _offerCard(BuildContext context, AppState s, Map<String, dynamic> o) {
    final img = '${o['image'] ?? ''}';
    final book = '${o['bookingLink'] ?? ''}';
    final from = _bi(o, 'from', s.lang, '${o['fromCode'] ?? ''}');
    final to = _bi(o, 'to', s.lang, '${o['toCode'] ?? ''}');
    final price = '${o['price'] ?? ''}';
    final cur = _bi(o, 'currency', s.lang, 'AED');
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 240,
          child: Stack(fit: StackFit.expand, children: [
            if (img.startsWith('http')) CachedNetworkImage(imageUrl: img, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(color: kField)) else Container(color: kField),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
            PositionedDirectional(
              start: 14,
              end: 14,
              bottom: 14,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text('$from → $to', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                Text(_bi(o, 'dateText', s.lang, ''), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: Text('$price $cur', textDirection: TextDirection.ltr, style: const TextStyle(color: kGold, fontSize: 20, fontWeight: FontWeight.w900))),
                  SizedBox(
                    width: 120,
                    height: 40,
                    child: FilledButton(
                      onPressed: book.startsWith('http') ? () => openBooking(context, Uri.parse(book), partner: Partner.flights) : null,
                      style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy),
                      child: Text(s.t('book_now'), style: const TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// تبويب المقالات والأدلة: أدلة السفر / نصائح / تقييمات / قصص + دليل الوجهات.
class ArticlesScreen extends StatefulWidget {
  const ArticlesScreen({super.key});
  @override
  State<ArticlesScreen> createState() => _ArticlesState();
}

class _ArticlesState extends State<ArticlesScreen> {
  int tab = 0;
  late Future<List<Map<String, dynamic>>> _f;
  @override
  void initState() {
    super.initState();
    _f = Content.articles();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final ar = s.lang == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(s.t('articles')), actions: const [HeaderActions()]),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _f,
        builder: (_, snap) {
          final tabs = snap.data;
          if (tabs == null) return const Padding(padding: EdgeInsets.all(16), child: ListSkeleton());
          final items = (tabs[tab]['items'] as List).cast<Map>();
          return ListView(padding: const EdgeInsets.all(16), children: [
            Panel(
              gold: true,
              onTap: () => push(context, const GuidesScreen()),
              child: Row(children: [
                const FaIcon(FontAwesomeIcons.compass, color: kGold),
                const SizedBox(width: 12),
                Expanded(child: Text(s.t('guides_title'), style: const TextStyle(fontWeight: FontWeight.w900))),
                const Icon(Icons.chevron_right, color: kGold),
              ]),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 40,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (var i = 0; i < tabs.length; i++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(ar ? '${tabs[i]['ar']}' : '${tabs[i]['en']}'),
                      selected: tab == i,
                      selectedColor: kGold,
                      backgroundColor: kField,
                      labelStyle: TextStyle(color: tab == i ? kNavy : Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                      onSelected: (_) => setState(() => tab = i),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 14),
            for (final a in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(ar ? '${a['tAr']}' : '${a['tEn']}', style: const TextStyle(color: kSky, fontWeight: FontWeight.w900, fontSize: 14, height: 1.6)),
                    const SizedBox(height: 8),
                    Text(ar ? '${a['pAr']}' : '${a['pEn']}', style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12.5, height: 1.95)),
                  ]),
                ),
              ),
          ]);
        },
      ),
    );
  }
}
