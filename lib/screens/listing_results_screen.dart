import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../external.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'web_screen.dart';

/// نتائج الفنادق/السيارات بشاشة أصلية. تُعرض القائمة من الـ Worker إن توفّر مسار /hotels أو /cars،
/// وإلا تظهر بطاقة بحث جاهزة وزر واحد يفتح صفحة المزوّد عند الضغط فقط (الخطوة الأخيرة).
class ListingResultsScreen extends StatefulWidget {
  const ListingResultsScreen({
    super.key,
    required this.title,
    required this.icon,
    required this.summary,
    required this.apiPath,
    required this.apiQuery,
    required this.partnerUrl,
    required this.ctaLabel,
    required this.noteKey,
    this.extraChips = const [],
  });
  final String title;
  final IconData icon;
  final List<(IconData, String)> summary;
  final String apiPath;
  final Map<String, String> apiQuery;
  final Uri partnerUrl;
  final String ctaLabel;
  final String noteKey;
  final List<String> extraChips;
  @override
  State<ListingResultsScreen> createState() => _ListingResultsScreenState();
}

class _ListingResultsScreenState extends State<ListingResultsScreen> {
  late Future<List<ListingOffer>?> _f;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    _f = s.api.listings(widget.apiPath, {...widget.apiQuery, 'currency': s.currency.toLowerCase(), 'locale': s.lang == 'tr' ? 'en' : s.lang});
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)), actions: const [HeaderActions()]),
      body: Column(children: [
        // شريط تعديل البحث: الرجوع لنفس النموذج بكل بياناته
        Material(
          color: kNavy,
          child: InkWell(
            onTap: () => Navigator.pop(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                const FaIcon(FontAwesomeIcons.penToSquare, size: 15, color: kGold),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.t('modify_search'), style: const TextStyle(color: kGold, fontSize: 12, fontWeight: FontWeight.w900)),
                    Text(widget.summary.map((e) => e.$2).join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 11)),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: kGold),
              ]),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<ListingOffer>?>(
            future: _f,
            builder: (_, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: kGold));
              }
              final list = snap.data;
              if (list == null) return WebPane(url: widget.partnerUrl); // محرك البحث الحيّ كما في الموقع
              return ListView(padding: const EdgeInsets.all(16), children: [for (final o in list) _Card(offer: o, currency: s.currency)]);
            },
          ),
        ),
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.offer, required this.currency});
  final ListingOffer offer;
  final String currency;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (offer.image.startsWith('http'))
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: SizedBox(height: 150, child: CachedNetworkImage(imageUrl: offer.image, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(color: kField))),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(offer.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              if (offer.subtitle.isNotEmpty) Text(offer.subtitle, style: const TextStyle(color: kMuted, fontSize: 11)),
              if (offer.stars > 0) Text('★' * offer.stars.round(), style: const TextStyle(color: kGold, fontSize: 13)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: offer.price > 0
                      ? Text('${s.number(offer.price)} $currency', textDirection: TextDirection.ltr, style: const TextStyle(color: kGold, fontSize: 18, fontWeight: FontWeight.w900))
                      : const SizedBox.shrink(),
                ),
                if (offer.link.startsWith('http'))
                  SizedBox(
                    width: 130,
                    height: 42,
                    child: FilledButton(
                      onPressed: () => openExternal(context, Uri.parse(offer.link)),
                      style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: Text(s.t('book_now'), style: const TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
