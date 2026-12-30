import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../external.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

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
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // شريط تعديل البحث: الرجوع لنفس النموذج بكل بياناته
        Panel(
          gold: true,
          onTap: () => Navigator.pop(context),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const FaIcon(FontAwesomeIcons.penToSquare, size: 15, color: kGold),
              const SizedBox(width: 10),
              Expanded(child: Text(s.t('modify_search'), style: const TextStyle(color: kGold, fontWeight: FontWeight.w900, fontSize: 13))),
              const Icon(Icons.chevron_right, color: kGold),
            ]),
            const SizedBox(height: 10),
            for (final r in widget.summary)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(children: [
                  FaIcon(r.$1, size: 13, color: kMuted),
                  const SizedBox(width: 10),
                  Expanded(child: Text(r.$2, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<ListingOffer>?>(
          future: _f,
          builder: (_, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: kGold)));
            }
            final list = snap.data;
            if (list == null) {
              return Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Center(child: FaIcon(widget.icon, size: 34, color: kGold)),
                  const SizedBox(height: 12),
                  Text(s.t(widget.noteKey), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 12, height: 1.8)),
                  const SizedBox(height: 16),
                  GoldButton(label: widget.ctaLabel, icon: FontAwesomeIcons.arrowUpRightFromSquare, onPressed: () => openExternal(context, widget.partnerUrl)),
                  const SizedBox(height: 10),
                  Text(s.t('final_step_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 10, height: 1.7)),
                ]),
              );
            }
            return Column(children: [for (final o in list) _Card(offer: o, currency: s.currency)]);
          },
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
