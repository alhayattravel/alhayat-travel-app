import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../site_data.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// بطاقة بنفس تنسيق .c / .al-card في الموقع.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.gold = false, this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final bool gold;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Material(
      color: gold ? kNavy : kCard,
      shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: gold ? kGold.withValues(alpha: .22) : Colors.white.withValues(alpha: .07))),
      child: InkWell(borderRadius: radius, onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

class GoldButton extends StatelessWidget {
  const GoldButton({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.outlined = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    final VoidCallback? press = loading || onPressed == null
        ? null
        : () {
            HapticFeedback.lightImpact();
            onPressed!();
          };
    final child = loading
        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: outlined ? kGold : kNavy))
        : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[FaIcon(icon, size: 16), const SizedBox(width: 10)],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
          ]);
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: outlined
          ? OutlinedButton(
              onPressed: press,
              style: OutlinedButton.styleFrom(foregroundColor: kGold, side: const BorderSide(color: kGold), shape: shape),
              child: child)
          : FilledButton(
              onPressed: press,
              style: FilledButton.styleFrom(backgroundColor: kGold, foregroundColor: kNavy, shape: shape),
              child: child),
    );
  }
}

/// حقل بعنوان صغير وأيقونة ذهبية.
class PickField extends StatelessWidget {
  const PickField({super.key, required this.label, required this.value, required this.icon, required this.onTap, this.placeholder = ''});
  final String label;
  final String? value;
  final String placeholder;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final has = value != null && value!.isNotEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: kMuted, fontSize: 11.5)),
      const SizedBox(height: 4),
      Material(
        color: kField,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kLine)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            height: 50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                FaIcon(icon, size: 16, color: kGold),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(has ? value! : placeholder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: has ? FontWeight.w700 : FontWeight.w400, color: has ? Colors.white : kMuted)),
                ),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, this.icon, {super.key, this.color = kGold});
  final String text;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          FaIcon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
        ]),
      );
}

/// الشعار + الاسم الذهبي المتدرج (كما في هيدر الموقع).
class Brand extends StatelessWidget {
  const Brand({super.key, this.size = 36, this.fontSize = 17});
  final double size, fontSize;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.ltr, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset('assets/logo.png', height: size, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: ShaderMask(
            shaderCallback: (r) => const LinearGradient(colors: [Color(0xFFFDE68A), Color(0xFFFBBF24), Color(0xFFF59E0B)]).createShader(r),
            child: Text('ALHAYAT TRAVEL',
                maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w900, color: Colors.white)),
          ),
        ),
      ]);
}

/// أزرار اللغة والعملة في الهيدر.
class HeaderActions extends StatelessWidget {
  const HeaderActions({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Row(mainAxisSize: MainAxisSize.min, children: [
      PopupMenuButton<String>(
        tooltip: s.t('language'),
        color: kNavy,
        icon: const FaIcon(FontAwesomeIcons.globe, size: 18, color: kSky),
        onSelected: s.setLang,
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'ar', child: Text('العربية')),
          PopupMenuItem(value: 'en', child: Text('English')),
          PopupMenuItem(value: 'tr', child: Text('Türkçe')),
        ],
      ),
      Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
              foregroundColor: kGold, side: const BorderSide(color: kLine), padding: const EdgeInsets.symmetric(horizontal: 10), minimumSize: const Size(0, 36)),
          onPressed: () async {
            final c = await pickCurrency(context);
            if (c != null) s.setCurrency(c);
          },
          icon: const FaIcon(FontAwesomeIcons.coins, size: 14),
          label: Text(s.currency, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ),
    ]);
  }
}

Future<T?> goldSheet<T>(BuildContext context, Widget child, {bool tall = false}) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kNavy,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)), side: BorderSide(color: kGold)),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SafeArea(child: tall ? SizedBox(height: MediaQuery.of(ctx).size.height * .82, child: child) : SingleChildScrollView(child: child)),
      ),
    );

Future<String?> pickCurrency(BuildContext context) => goldSheet<String>(context, const _CurrencySheet(), tall: true);

class _CurrencySheet extends StatefulWidget {
  const _CurrencySheet();
  @override
  State<_CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends State<_CurrencySheet> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final i = s.lang == 'ar' ? 0 : 1;
    final list = kCurrencies.where((c) {
      final n = kCurrencyNames[c] ?? const ['', ''];
      return q.isEmpty || '$c ${n[0]} ${n[1]}'.toLowerCase().contains(q.toLowerCase());
    }).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
            onChanged: (v) => setState(() => q = v.trim()),
            decoration: InputDecoration(hintText: s.t('search_currency'), prefixIcon: const Icon(Icons.search, color: kGold))),
      ),
      Expanded(
        child: ListView.builder(
          itemCount: list.length,
          itemBuilder: (_, k) => ListTile(
            leading: Text(list[k], style: const TextStyle(color: kGold, fontWeight: FontWeight.w900)),
            title: Text(kCurrencyNames[list[k]]?[i] ?? list[k]),
            trailing: list[k] == s.currency ? const Icon(Icons.check, color: kGold) : null,
            onTap: () => Navigator.pop(context, list[k]),
          ),
        ),
      ),
    ]);
  }
}

/// [everywhere] يضيف خيار "جميع الوجهات" (رمزه ANY).
Future<Airport?> pickAirport(BuildContext context, {bool everywhere = false}) =>
    goldSheet<Airport>(context, _AirportSheet(everywhere: everywhere), tall: true);

class _AirportSheet extends StatefulWidget {
  const _AirportSheet({required this.everywhere});
  final bool everywhere;
  @override
  State<_AirportSheet> createState() => _AirportSheetState();
}

class _AirportSheetState extends State<_AirportSheet> {
  Timer? _deb;
  List<Airport>? _items;
  bool _loading = false, _error = false, _locating = false;
  int _seq = 0;

  Future<void> _locate() async {
    setState(() => _locating = true);
    final s = context.read<AppState>();
    final a = await s.locate();
    if (!mounted) return;
    setState(() => _locating = false);
    if (a == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('load_error'))));
    } else {
      Navigator.pop(context, a);
    }
  }

  @override
  void dispose() {
    _deb?.cancel();
    super.dispose();
  }

  void _changed(String v) {
    _deb?.cancel();
    final my = ++_seq;
    if (v.trim().length < 2) {
      setState(() {
        _items = null;
        _loading = false;
        _error = false;
      });
      return;
    }
    _deb = Timer(const Duration(milliseconds: 250), () async {
      final s = context.read<AppState>();
      setState(() {
        _loading = true;
        _error = false;
      });
      try {
        final r = await s.api.places(v, s.lang);
        if (mounted && my == _seq) setState(() => _items = r);
      } catch (_) {
        if (mounted && my == _seq) setState(() => _error = true);
      }
      if (mounted && my == _seq) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    Widget tile(Airport a, IconData i) => ListTile(
          leading: FaIcon(i, size: 17, color: kGold),
          title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: a.subtitle.isEmpty ? null : Text(a.subtitle, style: const TextStyle(color: kMuted, fontSize: 12)),
          trailing: Text(a.code, style: const TextStyle(color: kGold, fontWeight: FontWeight.w900)),
          onTap: () {
            s.rememberAirport(a);
            Navigator.pop(context, a);
          },
        );
    Widget head(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text(t, style: const TextStyle(color: kGold, fontSize: 12, fontWeight: FontWeight.w800)));
    final popular = [
      for (final code in ['DXB', 'RUH', 'JED', 'CAI', 'IST', 'DOH', 'KWI', 'AMM', 'LON', 'BKK', 'TBS', 'MLE']) Airport(code: code, city: s.cityName(code))
    ];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          autofocus: true,
          onChanged: _changed,
          decoration: InputDecoration(hintText: s.t('search_airport_hint'), prefixIcon: const Icon(Icons.search, color: kGold)),
        ),
      ),
      if (_loading) const LinearProgressIndicator(color: kGold, minHeight: 2),
      Expanded(
        child: _error
            ? Center(child: Text(s.t('load_error'), textAlign: TextAlign.center))
            : ListView(children: [
                if (_items != null) ...[
                  if (_items!.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(s.t('no_match'), textAlign: TextAlign.center)),
                  for (final a in _items!) tile(a, a.type == 'airport' ? FontAwesomeIcons.plane : FontAwesomeIcons.city),
                ] else ...[
                  if (widget.everywhere)
                    ListTile(
                      leading: const FaIcon(FontAwesomeIcons.earthAmericas, size: 17, color: kGold),
                      title: Text(s.t('ux_everywhere'), style: const TextStyle(fontWeight: FontWeight.w800)),
                      onTap: () => Navigator.pop(context, Airport(code: 'ANY', city: s.t('ux_everywhere'))),
                    )
                  else
                    ListTile(
                      leading: _locating
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: kGold))
                          : const FaIcon(FontAwesomeIcons.locationCrosshairs, size: 17, color: kGold),
                      title: Text(s.t('ux_my_location'), style: const TextStyle(fontWeight: FontWeight.w800)),
                      onTap: _locating ? null : _locate,
                    ),
                  if (s.recentAirports.isNotEmpty) head(s.t('recent')),
                  for (final a in s.recentAirports) tile(a, FontAwesomeIcons.clockRotateLeft),
                  head(s.t('popular')),
                  for (final a in popular) tile(a, FontAwesomeIcons.locationDot),
                ],
              ]),
      ),
    ]);
  }
}

/// عدّاد الركاب والغرف.
class Counter extends StatelessWidget {
  const Counter({super.key, required this.label, required this.value, required this.onChanged, this.min = 0, this.max = 9, this.hint});
  final String label;
  final String? hint;
  final int value, min, max;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
              if (hint != null) Text(hint!, style: const TextStyle(color: kMuted, fontSize: 11)),
            ]),
          ),
          IconButton(onPressed: value > min ? () => onChanged(value - 1) : null, icon: const Icon(Icons.remove_circle_outline), color: kGold),
          SizedBox(width: 28, child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          IconButton(onPressed: value < max ? () => onChanged(value + 1) : null, icon: const Icon(Icons.add_circle), color: kGold),
        ]),
      );
}
