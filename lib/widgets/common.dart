import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models.dart';
import '../state/app_state.dart';

const Color kNavy = Color(0xFF0A1128);
const Color kGold = Color(0xFFD4AF37);
const Color kCard = Color(0xFF111C3D);
const Color kLine = Color(0xFF223062);
const Color kMuted = Color(0xFF9AA6C7);

/// فتح الروابط الخارجية في Custom Tabs (تبقى داخل التطبيق قدر الإمكان).
Future<void> openUrl(BuildContext context, Uri uri) async {
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
  } catch (_) {}
  if (!ok) {
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.read<AppState>().t('err_generic'))));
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
    final child = loading
        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: kNavy))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
            Flexible(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15), overflow: TextOverflow.ellipsis)),
          ]);
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: outlined
          ? OutlinedButton(
              onPressed: loading ? null : onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: kGold,
                side: const BorderSide(color: kGold),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: child,
            )
          : ElevatedButton(
              onPressed: loading ? null : onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: kGold,
                foregroundColor: kNavy,
                disabledBackgroundColor: kGold.withValues(alpha: .6),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: child,
            ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
        child: child,
      );
}

/// حقل بشكل زر (اختيار مطار/تاريخ/ركاب) بعنوان صغير وقيمة.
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
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: kNavy, borderRadius: BorderRadius.circular(14), border: Border.all(color: kLine)),
        child: Row(children: [
          Icon(icon, color: kGold, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: kMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(has ? value! : placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: has ? Colors.white : kMuted, fontSize: 15, fontWeight: FontWeight.w700)),
            ]),
          ),
        ]),
      ),
    );
  }
}

Future<DateTime?> pickDate(BuildContext context, {DateTime? initial, DateTime? first}) {
  final s = context.read<AppState>();
  final now = DateTime.now();
  final f = first ?? DateTime(now.year, now.month, now.day);
  var init = initial ?? f;
  if (init.isBefore(f)) init = f;
  return showDatePicker(
    context: context,
    initialDate: init,
    firstDate: f,
    lastDate: DateTime(now.year + 1, now.month, now.day),
    locale: s.locale,
    builder: (ctx, child) => Theme(
      data: Theme.of(ctx).copyWith(
        colorScheme: const ColorScheme.dark(primary: kGold, onPrimary: kNavy, surface: kCard, onSurface: Colors.white),
        dialogTheme: const DialogThemeData(backgroundColor: kCard),
      ),
      child: child!,
    ),
  );
}

/// نافذة اختيار مطار/مدينة مع بحث مباشر عبر الـ Worker.
Future<Airport?> pickAirport(BuildContext context, {bool citiesOnly = false}) {
  return showModalBottomSheet<Airport>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (_) => _AirportSheet(citiesOnly: citiesOnly),
  );
}

class _AirportSheet extends StatefulWidget {
  const _AirportSheet({required this.citiesOnly});
  final bool citiesOnly;
  @override
  State<_AirportSheet> createState() => _AirportSheetState();
}

class _AirportSheetState extends State<_AirportSheet> {
  final _c = TextEditingController();
  Timer? _deb;
  List<Airport> _items = [];
  bool _loading = false;
  bool _error = false;
  int _seq = 0;

  @override
  void dispose() {
    _deb?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _deb?.cancel();
    if (v.trim().length < 2) {
      setState(() {
        _items = [];
        _loading = false;
        _error = false;
      });
      return;
    }
    _deb = Timer(const Duration(milliseconds: 280), () => _search(v));
  }

  Future<void> _search(String v) async {
    final my = ++_seq;
    setState(() {
      _loading = true;
      _error = false;
    });
    final s = context.read<AppState>();
    try {
      var r = await s.api.places(v, s.lang);
      if (widget.citiesOnly) {
        final c = r.where((a) => a.type == 'city').toList();
        r = c.isNotEmpty ? c : r;
      }
      if (my == _seq && mounted) setState(() => _items = r);
    } catch (_) {
      if (my == _seq && mounted) setState(() => _error = true);
    } finally {
      if (my == _seq && mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final h = MediaQuery.of(context).size.height * .85;
    return Directionality(
      textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: h,
          child: Column(children: [
            const SizedBox(height: 10),
            Container(width: 44, height: 4, decoration: BoxDecoration(color: kLine, borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _c,
                autofocus: true,
                onChanged: _onChanged,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: s.t('search_airport_hint'),
                  prefixIcon: const Icon(Icons.search, color: kGold),
                  suffixIcon: _loading ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: kGold))) : null,
                ),
              ),
            ),
            Expanded(
              child: _error
                  ? Center(child: Text(s.t('load_error'), style: const TextStyle(color: kMuted)))
                  : ListView.separated(
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, color: kLine),
                      itemBuilder: (_, i) {
                        final a = _items[i];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: kNavy,
                            child: Icon(a.type == 'airport' ? Icons.flight : Icons.location_city, color: kGold, size: 20),
                          ),
                          title: Text(a.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          subtitle: a.subtitle.isEmpty ? null : Text(a.subtitle, style: const TextStyle(color: kMuted, fontSize: 12)),
                          trailing: Text(a.code, style: const TextStyle(color: kGold, fontWeight: FontWeight.w800)),
                          onTap: () => Navigator.pop(context, a),
                        );
                      },
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// عدّاد (+/-) للركاب والغرف.
class Stepper2 extends StatelessWidget {
  const Stepper2({super.key, required this.label, required this.value, required this.onChanged, this.min = 0, this.max = 9});
  final String label;
  final int value, min, max;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15))),
          IconButton(onPressed: value > min ? () => onChanged(value - 1) : null, icon: const Icon(Icons.remove_circle_outline), color: kGold),
          SizedBox(width: 28, child: Center(child: Text('$value', style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)))),
          IconButton(onPressed: value < max ? () => onChanged(value + 1) : null, icon: const Icon(Icons.add_circle_outline), color: kGold),
        ]),
      );
}

class AirlineLogo extends StatelessWidget {
  const AirlineLogo(this.code, {super.key, this.size = 40});
  final String code;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = code.replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: kNavy, borderRadius: BorderRadius.circular(10)),
      child: const Icon(Icons.flight, color: kGold, size: 20),
    );
    if (c.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: size,
        height: size,
        color: Colors.white,
        padding: const EdgeInsets.all(3),
        child: Image.network('https://pics.avs.io/80/80/${c.substring(0, c.length > 3 ? 3 : c.length)}.png',
            errorBuilder: (_, __, ___) => const Icon(Icons.flight, color: kNavy, size: 20)),
      ),
    );
  }
}

/// أزرار تبديل اللغة والعملة (تُستخدم في الشريط العلوي).
class LangCurrencyActions extends StatelessWidget {
  const LangCurrencyActions({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Row(mainAxisSize: MainAxisSize.min, children: [
      PopupMenuButton<String>(
        tooltip: s.t('language'),
        color: kCard,
        icon: const Icon(Icons.language, color: kGold),
        onSelected: s.setLang,
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'ar', child: Text('العربية')),
          PopupMenuItem(value: 'en', child: Text('English')),
          PopupMenuItem(value: 'tr', child: Text('Türkçe')),
        ],
      ),
      PopupMenuButton<String>(
        tooltip: s.t('currency'),
        color: kCard,
        onSelected: s.setCurrency,
        child: Container(
          margin: const EdgeInsetsDirectional.only(end: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(border: Border.all(color: kGold), borderRadius: BorderRadius.circular(10)),
          child: Text(s.currency, style: const TextStyle(color: kGold, fontWeight: FontWeight.w800, fontSize: 13)),
        ),
        itemBuilder: (_) => [for (final c in currencies) PopupMenuItem(value: c, child: Text(c))],
      ),
    ]);
  }
}
