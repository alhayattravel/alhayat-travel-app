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

  /// روابط عُرفت سابقاً: تظهر الصورة فوراً (ولازم لانتقال Hero دون وميض).
  static final Map<String, String> _known = {};

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
        initialData: _known[title],
        future: context.read<AppState>().api.wikiImage(title),
        builder: (_, snap) {
          final url = snap.data;
          if (url == null) return snap.connectionState == ConnectionState.done ? const ColoredBox(color: kField) : const ShimmerBox(radius: 0);
          _known[title] = url;
          return CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            httpHeaders: kImgHeaders,
            fadeInDuration: const Duration(milliseconds: 220),
            placeholder: (_, __) => const ShimmerBox(radius: 0),
            errorWidget: (_, __, ___) => const ColoredBox(color: kField),
          );
        },
      );
}

/// مستطيل تحميل بلمعة ذهبية تتحرك على خلفية كحلية.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({super.key, this.width, this.height, this.radius = 16});
  final double? width, height;
  final double radius;
  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        builder: (_, __) => Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-3 + 4 * _a.value, -.3),
              end: Alignment(-1 + 4 * _a.value, .3),
              colors: [kCard, Color.alphaBlend(kGold.withValues(alpha: .16), kField), kCard],
            ),
          ),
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
    return Container(
      foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: kEdge)),
      child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(fit: StackFit.expand, children: [
        WikiImage(wiki),
        const DecoratedBox(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment(0, -.5), end: Alignment.bottomCenter, stops: [0, .55, 1], colors: [Colors.transparent, Color(0xB30A1128), Color(0xFA0A1128)]))),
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
    ),
    );
  }
}

/// هيكل تحميل متدرج (بدل دوّارات التحميل) لقوائم البطاقات.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.count = 4, this.height = 84});
  final int count;
  final double height;

  @override
  // لا يفيض عند ضيق المساحة: يُقص الزائد بدل خطأ التخطيط
  Widget build(BuildContext context) => SingleChildScrollView(
        primary: false,
        physics: const NeverScrollableScrollPhysics(),
        child: Column(children: [
          for (var i = 0; i < count; i++)
            Padding(padding: const EdgeInsets.only(bottom: 16), child: ShimmerBox(width: double.infinity, height: height)),
        ]),
      );
}
