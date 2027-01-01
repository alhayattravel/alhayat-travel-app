import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../esim_models.dart';
import '../external.dart';
import '../links.dart';
import '../services/fx_service.dart';
import '../site_data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

const String _code = 'ALHAYAT5';
const List<String> _popular = ['TR', 'AE', 'SA', 'EG', 'TH', 'GB', 'FR', 'IT', 'ES', 'MY', 'GE', 'US'];

String _flag(String iso) => iso.length != 2 ? '🌍' : String.fromCharCodes(iso.codeUnits.map((c) => 0x1F1E6 + c - 65));

/// يطابق دولة الخادم مع دول التطبيق (للعلم والاسم المترجم).
Country? _known(EsimCountry c) {
  final names = c.allNames.map((n) => n.toLowerCase()).toSet();
  for (final k in kCountries) {
    if (k.iso == c.iso || names.contains(k.en.toLowerCase()) || names.contains(k.ar)) return k;
  }
  return null;
}

class EsimScreen extends StatefulWidget {
  const EsimScreen({super.key});
  @override
  State<EsimScreen> createState() => _EsimScreenState();
}

class _EsimScreenState extends State<EsimScreen> {
  late Future<(List<EsimCountry>?, Map<String, double>?)> _f;
  String q = '';
  EsimCountry? selected;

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

  String _name(AppState s, EsimCountry c) => c.names[s.lang] ?? _known(c)?.name(s.lang) ?? c.name(s.lang);
  String _isoOf(EsimCountry c) => c.iso.isNotEmpty ? c.iso : (_known(c)?.iso ?? '');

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
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _banner(s),
        const SizedBox(height: 14),
        FutureBuilder<(List<EsimCountry>?, Map<String, double>?)>(
          future: _f,
          builder: (_, snap) {
            if (snap.connectionState != ConnectionState.done) return const ListSkeleton();
            final countries = snap.data?.$1;
            if (countries == null) {
              return Column(children: [
                Padding(padding: const EdgeInsets.all(20), child: Text(s.t('ux_esim_unavailable'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.8))),
                GoldButton(label: s.t('retry'), onPressed: () => setState(_load)),
                const SizedBox(height: 10),
                GoldButton(label: s.t('open_esim'), outlined: true, onPressed: () => openExternal(context, Uri.parse('${Links.site}/index.html?go=esim'))),
              ]);
            }
            return _content(s, countries, snap.data?.$2);
          },
        ),
        const SizedBox(height: 16),
        Text(s.t('partners_note'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 10)),
        TextButton(
          onPressed: () => openExternal(context, Uri.parse(FxService.source)),
          child: const Text('Rates By Exchange Rate API', textDirection: TextDirection.ltr, style: TextStyle(fontSize: 10, color: kMuted)),
        ),
      ]),
    );
  }

  Widget _content(AppState s, List<EsimCountry> all, Map<String, double>? rates) {
    var list = all;
    if (q.isNotEmpty) {
      final needle = q.toLowerCase();
      list = all.where((c) => [...c.allNames, _name(s, c), c.iso].join(' ').toLowerCase().contains(needle)).toList();
    } else {
      int rank(EsimCountry c) {
        final i = _popular.indexOf(_isoOf(c));
        return i < 0 ? _popular.length : i;
      }

      list = [...all]..sort((a, b) => rank(a).compareTo(rank(b)));
      list = list.take(12).toList();
    }
    final sel = selected;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        onChanged: (v) => setState(() {
          q = v.trim();
          selected = null;
        }),
        decoration: InputDecoration(hintText: s.t('ux_search_country'), prefixIcon: const Icon(Icons.search, color: kGold)),
      ),
      const SizedBox(height: 14),
      if (list.isEmpty) Text(s.t('no_match'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted)),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in list)
          SizedBox(
            width: (MediaQuery.sizeOf(context).width - 32 - 16) / 3,
            child: Material(
              color: kCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: identical(sel, c) ? kGold : kLine)),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => selected = c),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(children: [
                    Text(_flag(_isoOf(c)), style: const TextStyle(fontSize: 26)),
                    Text(_name(s, c), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                    Text('${s.t('from_lc')} ${_money(s, rates, c.minPriceUsd)}',
                        textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(color: kGold, fontSize: 10, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ),
            ),
          ),
      ]),
      if (sel != null) ...[
        const SizedBox(height: 18),
        Text(_name(s, sel), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        for (final p in sel.plans)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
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
                  onPressed: () => openExternal(context, Uri.parse(p.buyUrl)),
                  child: Text(s.t('ux_buy'), style: const TextStyle(fontWeight: FontWeight.w900)),
                ),
              ]),
            ),
          ),
      ],
    ]);
  }
}
