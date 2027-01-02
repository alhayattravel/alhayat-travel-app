import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../esim_models.dart';
import '../external.dart';
import '../links.dart';
import '../services/fx_service.dart';
import '../data/esim_geo.dart';
import '../data/geo_names.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

const String _code = 'ALHAYAT5';
const List<String> _popular = ['TR', 'AE', 'SA', 'EG', 'TH', 'GB', 'FR', 'IT', 'ES', 'MY', 'GE', 'US'];
const String _anyImage = 'https://images.unsplash.com/photo-1775176159036-9652b5b91a22?fm=jpg&q=70&w=600&auto=format&fit=crop';

String _norm(String x) => x
    .toLowerCase()
    .replaceAll('ü', 'u')
    .replaceAll('ô', 'o')
    .replaceAll('é', 'e')
    .replaceAll('ç', 'c')
    .replaceAll('å', 'a')
    .replaceAll('ã', 'a')
    .replaceAll('í', 'i')
    .replaceAll('&', ' and ')
    .replaceAll(RegExp(r'\(.*?\)'), ' ')
    .replaceAll(RegExp(r'\b(countries|areas|regions|destinations|plus|esim|data|only)\b'), ' ')
    .replaceAll(RegExp(r'\bst\b\.?'), 'saint')
    .replaceAll(RegExp(r'[0-9+.,’\x27_-]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// أسماء يستخدمها المزوّدون وتختلف عن الاسم المعياري.
const Map<String, String> _aliases = {
  'usa': 'US', 'united states of america': 'US', 'america': 'US', 'uk': 'GB', 'great britain': 'GB', 'england': 'GB', 'uae': 'AE', 'turkey': 'TR',
  'czech republic': 'CZ', 'hong kong': 'HK', 'macau': 'MO', 'macao': 'MO', 'korea': 'KR', 'republic of korea': 'KR', 'ivory coast': 'CI', 'cape verde': 'CV',
  'burma': 'MM', 'swaziland': 'SZ', 'macedonia': 'MK', 'bosnia': 'BA', 'vatican': 'VA', 'russian federation': 'RU', 'viet nam': 'VN', 'holland': 'NL',
  'palestine': 'PS', 'democratic republic of the congo': 'CD', 'dr congo': 'CD', 'congo': 'CG', 'republic of the congo': 'CG', 'east timor': 'TL',
  'brunei darussalam': 'BN', 'reunion': 'RE', 'saint martin': 'MF', 'saint maarten': 'SX', 'bonaire': 'BQ', 'moldova republic of': 'MD',
};

final Map<String, String> _isoByName = {
  for (final e in kGeoNames.entries) _norm(e.value[1]): e.key,
  ..._aliases,
};

/// ما يُعرف عن مدخل الخادم: رمز الدولة أو المنطقة.
({String iso, List<String>? region}) _place(EsimCountry c) {
  if (kGeoNames.containsKey(c.iso)) return (iso: c.iso, region: null);
  for (final raw in c.allNames) {
    final n = _norm(raw);
    final region = kRegions[n];
    if (region != null) return (iso: '', region: region);
    final iso = _isoByName[n] ?? (kGeoNames.containsKey(raw.toUpperCase()) ? raw.toUpperCase() : null);
    if (iso != null) return (iso: iso, region: null);
  }
  // مثل "Europe Lite": أطول منطقة يبدأ بها الاسم
  for (final raw in c.allNames) {
    final n = _norm(raw);
    final keys = kRegions.keys.where((k) => n.startsWith('$k ')).toList()..sort((a, b) => b.length - a.length);
    if (keys.isNotEmpty) return (iso: '', region: kRegions[keys.first]);
  }
  return (iso: '', region: null);
}

class EsimScreen extends StatefulWidget {
  const EsimScreen({super.key});
  @override
  State<EsimScreen> createState() => _EsimScreenState();
}

class _EsimScreenState extends State<EsimScreen> {
  late Future<(List<EsimCountry>?, Map<String, double>?)> _f;
  String q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final api = context.read<AppState>().api;
    _f = () async {
      final countries = api.esimCountries();
      final rates = FxService.usdRates();
      return (await countries, await rates);
    }();
  }

  String _name(AppState s, EsimCountry c) {
    final given = c.names[s.lang];
    if (given != null && (s.lang == 'en' || given != c.names[''])) return given;
    final i = s.lang == 'ar' ? 0 : (s.lang == 'tr' ? 2 : 1);
    final p = _place(c);
    if (p.region != null) return p.region![i];
    return kGeoNames[p.iso]?[i] ?? c.name(s.lang);
  }

  Widget _image(EsimCountry c) {
    final p = _place(c);
    final wiki = p.region?[3] ?? kIsoLandmarks[p.iso];
    if (wiki != null) return WikiImage(wiki);
    return CachedNetworkImage(imageUrl: _anyImage, fit: BoxFit.cover, errorWidget: (_, __, ___) => const ColoredBox(color: kField));
  }

  /// السعر بعملة التطبيق؛ وبالدولار إن لم يتوفر سعر الصرف.
  String _money(AppState s, Map<String, double>? rates, double usd) {
    final r = s.currency == 'USD' ? 1.0 : rates?[s.currency];
    if (r == null) return '${usd.toStringAsFixed(2)} USD';
    final v = usd * r;
    return '${v < 100 ? v.toStringAsFixed(2) : s.number(v)} ${s.currency}';
  }

  Widget _banner(AppState s) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('ux_esim_discount'), style: const TextStyle(color: kNavy, fontWeight: FontWeight.w800, fontSize: 12.5)),
              const Text(_code, textDirection: TextDirection.ltr, style: TextStyle(color: kNavy, fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: 2)),
            ]),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: kNavy, foregroundColor: kGold),
            onPressed: () async {
              HapticFeedback.lightImpact();
              await Clipboard.setData(const ClipboardData(text: _code));
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('ux_code_copied'))));
            },
            icon: const Icon(Icons.copy, size: 16),
            label: Text(s.t('ux_copy')),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Travel eSIM'), actions: const [HeaderActions()]),
      body: FutureBuilder<(List<EsimCountry>?, Map<String, double>?)>(
        future: _f,
        builder: (_, snap) {
          final done = snap.connectionState == ConnectionState.done;
          final countries = snap.data?.$1;
          return CustomScrollView(slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              sliver: SliverList.list(children: [
                _banner(s),
                const SizedBox(height: 14),
                if (!done) const ListSkeleton(),
                if (done && countries == null) ...[
                  Padding(padding: const EdgeInsets.all(20), child: Text(s.t('ux_esim_unavailable'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.8))),
                  GoldButton(label: s.t('retry'), onPressed: () => setState(_load)),
                  const SizedBox(height: 10),
                  GoldButton(label: s.t('open_esim'), outlined: true, onPressed: () => openExternal(context, Uri.parse('${Links.site}/index.html?go=esim'))),
                ],
                if (done && countries != null)
                  TextField(
                    onChanged: (v) => setState(() => q = v.trim()),
                    decoration: InputDecoration(hintText: s.t('ux_search_country'), prefixIcon: const Icon(Icons.search, color: kGold)),
                  ),
              ]),
            ),
            if (done && countries != null) _grid(s, countries, snap.data?.$2),
          ]);
        },
      ),
    );
  }

  /// كل الدول والمناطق بعمودين، الأكثر طلباً أولاً.
  Widget _grid(AppState s, List<EsimCountry> all, Map<String, double>? rates) {
    var list = all;
    if (q.isNotEmpty) {
      final needle = q.toLowerCase();
      list = all.where((c) => [...c.allNames, _name(s, c), c.iso].join(' ').toLowerCase().contains(needle)).toList();
    } else {
      int rank(EsimCountry c) {
        final i = _popular.indexOf(_place(c).iso);
        return i < 0 ? _popular.length : i;
      }

      list = [...all]..sort((a, b) {
          final r = rank(a).compareTo(rank(b));
          return r != 0 ? r : _name(s, a).compareTo(_name(s, b));
        });
    }
    if (list.isEmpty) {
      return SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(24), child: Text(s.t('no_match'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted))));
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .82),
        itemCount: list.length,
        itemBuilder: (_, i) {
          final c = list[i];
          return Material(
            key: ValueKey(c.names['']),
            color: kCard,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kEdge)),
            child: InkWell(
              onTap: () => _plans(s, c, rates),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: Hero(tag: c, child: _image(c))),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_name(s, c), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, height: 1.35, fontWeight: FontWeight.w900)),
                    Text('${s.t('from_lc')} ${_money(s, rates, c.minPriceUsd)}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kGold, fontSize: 12, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  /// باقات الدولة المختارة في نافذة من الأسفل.
  /// تُعرض كنافذة سفلية، عبر مسار صفحة كي تنتقل صورة الدولة إليها (Hero).
  Future<void> _plans(AppState s, EsimCountry sel, Map<String, double>? rates) => Navigator.push<void>(
        context,
        PageRouteBuilder<void>(
          opaque: false,
          barrierDismissible: true,
          barrierColor: Colors.black54,
          transitionDuration: const Duration(milliseconds: 320),
          transitionsBuilder: (_, a, __, child) => SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, .12), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
            child: FadeTransition(opacity: a, child: child),
          ),
          pageBuilder: (ctx, _, __) => Align(
            alignment: Alignment.bottomCenter,
            child: Material(
              color: kNavy,
              clipBehavior: Clip.antiAlias,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)), side: BorderSide(color: kEdge)),
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * .86,
                width: double.infinity,
                child: Column(children: [
                  // السحب للأسفل على الصورة أو زر × يغلق النافذة
                  GestureDetector(
                    onVerticalDragEnd: (d) {
                      if ((d.primaryVelocity ?? 0) > 200) Navigator.pop(ctx);
                    },
                    child: SizedBox(
                      height: 160,
                      child: Stack(fit: StackFit.expand, children: [
                        Hero(tag: sel, child: _image(sel)),
                        const DecoratedBox(
                            decoration: BoxDecoration(
                                gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xF20A1128)]))),
                        PositionedDirectional(
                          top: 8,
                          end: 8,
                          child: IconButton.filled(
                            style: IconButton.styleFrom(backgroundColor: const Color(0xB30A1128), foregroundColor: Colors.white),
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close, size: 20),
                          ),
                        ),
                        PositionedDirectional(
                          start: 16,
                          end: 16,
                          bottom: 8,
                          child: Text(_name(s, sel), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                        ),
                      ]),
                    ),
                  ),
                  Expanded(
                    child: SafeArea(
                      top: false,
                      child: ListView(padding: const EdgeInsets.all(16), children: [
          for (final p in sel.plans)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Panel(
                child: Row(children: [
                  const FaIcon(FontAwesomeIcons.simCard, color: kGold),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.data.isNotEmpty ? p.data : p.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                      if (p.data.isNotEmpty && p.title.isNotEmpty) Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 11)),
                      if (p.validity.isNotEmpty)
                        Text(int.tryParse(p.validity) != null ? '${p.validity} ${s.t('days_n')}' : p.validity, style: const TextStyle(color: kMuted, fontSize: 12)),
                      Text(_money(s, rates, p.priceUsd), textDirection: TextDirection.ltr, style: const TextStyle(color: kGold, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      openExternal(context, Uri.parse(p.buyUrl));
                    },
                    child: Text(s.t('ux_buy'), style: const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ]),
              ),
            ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}
