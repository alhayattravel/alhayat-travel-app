import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../car_models.dart';
import '../external.dart';
import '../state/app_state.dart';
import '../theme.dart';

String carMoney(AppState s, CarOffer o) => '${o.currency.isEmpty ? s.currency.toUpperCase() : o.currency} ${s.number(o.total)}';

/// المفضلة محلياً.
class CarFavs {
  static const _k = 'car_fav';
  static Future<Set<String>> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      return (jsonDecode(p.getString(_k) ?? '{}') as Map).keys.map((e) => '$e').toSet();
    } catch (_) {
      return {};
    }
  }

  static Future<void> toggle(CarOffer o) async {
    try {
      final p = await SharedPreferences.getInstance();
      final m = Map<String, dynamic>.from(jsonDecode(p.getString(_k) ?? '{}') as Map);
      final id = favId(o);
      if (m.containsKey(id)) {
        m.remove(id);
      } else {
        m[id] = {'n': o.name, 'p': o.total, 'c': o.currency, 'u': o.url, 's': o.supplier};
      }
      await p.setString(_k, jsonEncode(m));
    } catch (_) {}
  }

  static String favId(CarOffer o) => o.id.isNotEmpty ? o.id : '${o.key}|${o.supplier}';
}

Future<void> bookCar(BuildContext context, CarOffer o) async {
  final u = Uri.tryParse(o.url);
  if (u == null || !o.url.startsWith('http')) return;
  await openBooking(context, u, partner: Partner.cars);
}

class CarImage extends StatelessWidget {
  const CarImage(this.url, {super.key, this.height = 96, this.fit = BoxFit.contain});
  final String url;
  final double height;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) {
    final ph = Center(child: FaIcon(FontAwesomeIcons.car, color: Colors.white.withValues(alpha: .25), size: 34));
    return Container(
      height: height,
      decoration: BoxDecoration(color: kNavy, borderRadius: BorderRadius.circular(16)),
      padding: const EdgeInsets.all(6),
      child: url.isEmpty ? ph : CachedNetworkImage(imageUrl: url, fit: fit, placeholder: (_, __) => ph, errorWidget: (_, __, ___) => ph),
    );
  }
}

class SupplierLogo extends StatelessWidget {
  const SupplierLogo(this.o, {super.key});
  final CarOffer o;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        if (o.logo.isNotEmpty)
          Container(
            height: 24,
            constraints: const BoxConstraints(maxWidth: 64),
            margin: const EdgeInsetsDirectional.only(end: 6),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(5)),
            child: CachedNetworkImage(imageUrl: o.logo, fit: BoxFit.contain, errorWidget: (_, __, ___) => const SizedBox.shrink()),
          ),
        Flexible(child: Text(o.supplier, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFE2E8F0)))),
        if ((o.rating ?? 0) > 0) Padding(padding: const EdgeInsetsDirectional.only(start: 6), child: Text('★ ${o.rating!.toStringAsFixed(1)}', style: const TextStyle(fontSize: 11, color: Color(0xFFFBBF24)))),
      ]);
}

class CarIcons extends StatelessWidget {
  const CarIcons(this.o, this.s, {super.key});
  final CarOffer o;
  final AppState s;
  @override
  Widget build(BuildContext context) {
    Widget it(IconData i, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
          FaIcon(i, size: 12, color: kGold),
          const SizedBox(width: 5),
          Text(t, style: const TextStyle(fontSize: 12, color: Color(0xFFCBD5E1))),
        ]);
    return Wrap(spacing: 14, runSpacing: 6, children: [
      if (o.seats != null) it(FontAwesomeIcons.user, '${o.seats}'),
      if (o.bags != null) it(FontAwesomeIcons.suitcaseRolling, '${o.bags}'),
      if (o.transmission.isNotEmpty) it(FontAwesomeIcons.gears, o.isAuto ? s.t('cx_auto') : s.t('cx_man')),
      if (o.ac == true) it(FontAwesomeIcons.snowflake, s.t('cx_ac')),
    ]);
  }
}

class CarBadges extends StatelessWidget {
  const CarBadges(this.o, this.s, {super.key});
  final CarOffer o;
  final AppState s;
  @override
  Widget build(BuildContext context) {
    final l = <String>[
      if (o.freeCancel) s.t('cx_fc'),
      if (o.unlimited) s.t('cx_unl'),
      if ((o.payLater ?? 0) > 0) s.t('cx_pl'),
      if (o.depositFree) s.t('cx_df'),
      if (o.instant) s.t('cx_ic'),
    ];
    if (l.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: l
          .map((t) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFF34D399).withValues(alpha: .1), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF34D399).withValues(alpha: .3))),
                child: Text(t, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF34D399))),
              ))
          .toList(),
    );
  }
}

/// بطاقة سيارة مصغّرة (قسم نتائج الطيران).
class MiniCarCard extends StatelessWidget {
  const MiniCarCard({super.key, required this.o, required this.s, required this.place});
  final CarOffer o;
  final AppState s;
  final String place;
  @override
  Widget build(BuildContext context) => Container(
        width: 250,
        margin: const EdgeInsetsDirectional.only(end: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: kGold.withValues(alpha: .28))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CarImage(o.image, height: 78),
          const SizedBox(height: 8),
          SupplierLogo(o),
          const SizedBox(height: 6),
          Text(o.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          Text('${o.category.isEmpty ? s.t('cx_t_${o.kind}') : o.category} · ${s.t('cx_similar')}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: kMuted)),
          const SizedBox(height: 6),
          CarIcons(o, s),
          const SizedBox(height: 4),
          Text('${s.t('cx_pk')}: ${o.pickup.isNotEmpty ? o.pickup : (o.address.isNotEmpty ? o.address : place)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: kMuted)),
          const SizedBox(height: 6),
          CarBadges(o, s),
          const Spacer(),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(s.t('cx_total'), style: const TextStyle(fontSize: 10, color: kMuted)),
                Text(carMoney(s, o), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              ]),
            ),
            FilledButton(
              onPressed: o.url.isEmpty ? null : () => bookCar(context, o),
              style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy, minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: Text(s.t('cx_bookCar'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
            ),
          ]),
        ]),
      );
}
