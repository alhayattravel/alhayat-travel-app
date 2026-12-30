import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_service.dart';
import '../state/app_state.dart';
import '../theme.dart';

const Map<String, String> kImgHeaders = {'User-Agent': 'AlhayatTravelApp/3.0 (https://alhayattravels.com)'};

/// صورة وجهة من ويكيبيديا مع تخزين مؤقت على القرص.
class WikiImage extends StatelessWidget {
  const WikiImage(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
        future: context.read<AppState>().api.wikiImage(title),
        builder: (_, snap) => snap.data == null
            ? Container(color: kField)
            : CachedNetworkImage(
                imageUrl: snap.data!,
                fit: BoxFit.cover,
                httpHeaders: kImgHeaders,
                fadeInDuration: const Duration(milliseconds: 150),
                placeholder: (_, __) => Container(color: kField),
                errorWidget: (_, __, ___) => Container(color: kField),
              ),
      );
}

/// بطاقة صورة بعنوان وسعر اختياري (سعر حي فقط، وإلا لا يظهر شيء).
class ImageCard extends StatelessWidget {
  const ImageCard({super.key, required this.wiki, required this.title, required this.onTap, this.price, this.subtitle, this.badge});
  final String wiki, title;
  final String? subtitle, badge;
  final VoidCallback onTap;
  final Future<PriceHit?>? price;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(fit: StackFit.expand, children: [
        WikiImage(wiki),
        const DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))),
        if (badge != null)
          PositionedDirectional(
            top: 8,
            start: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(20)),
              child: Text(badge!, style: const TextStyle(color: kNavy, fontSize: 10, fontWeight: FontWeight.w900)),
            ),
          ),
        PositionedDirectional(
          start: 10,
          end: 10,
          bottom: 10,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
            if (subtitle != null) Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 10)),
            if (price != null)
              FutureBuilder<PriceHit?>(
                future: price,
                builder: (_, p) => Text(
                  p.data != null ? s.fromPrice(p.data!.price) : (p.connectionState == ConnectionState.done ? s.t('search_now') : '…'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kGold, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
          ]),
        ),
        Material(color: Colors.transparent, child: InkWell(onTap: onTap)),
      ]),
    );
  }
}

/// هيكل تحميل نابض (بدل دوّارات التحميل) لقوائم البطاقات.
class ListSkeleton extends StatefulWidget {
  const ListSkeleton({super.key, this.count = 4, this.height = 84});
  final int count;
  final double height;
  @override
  State<ListSkeleton> createState() => _ListSkeletonState();
}

class _ListSkeletonState extends State<ListSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        builder: (_, __) => Column(children: [
          for (var i = 0; i < widget.count; i++)
            Container(
              height: widget.height,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Color.lerp(kCard, kField, _a.value),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
        ]),
      );
}
