/// رد مسار eSIM في الـ Worker: قائمة دول، لكل دولة اسم وأقل سعر بالدولار وقائمة باقات.
/// القراءة متسامحة مع شكل الغلاف وأسماء حقل الاسم.
class EsimPlan {
  const EsimPlan({required this.id, required this.title, required this.priceUsd, required this.data, required this.validity, required this.buyUrl});
  final String id, title, data, validity, buyUrl;
  final double priceUsd;
}

class EsimCountry {
  const EsimCountry({required this.names, required this.iso, required this.minPriceUsd, required this.plans});
  final Map<String, String> names; // ar | en | tr | ''
  final String iso;
  final double minPriceUsd;
  final List<EsimPlan> plans;

  String name(String lang) => names[lang] ?? names['en'] ?? names['']!;
  Iterable<String> get allNames => names.values;

  static String _text(dynamic v) => v == null ? '' : '$v'.trim();
  static double _num(dynamic v) => v is num ? v.toDouble() : (double.tryParse(_text(v)) ?? 0);

  static Map<String, String> _names(Map m, String fallback) {
    final out = <String, String>{};
    void put(String lang, dynamic v) {
      final t = _text(v);
      if (t.isNotEmpty) out.putIfAbsent(lang, () => t);
    }

    for (final k in const ['name', 'names', 'translations', 'translatedName']) {
      final v = m[k];
      if (v is Map) {
        for (final l in const ['ar', 'en', 'tr']) {
          put(l, v[l]);
        }
      }
    }
    for (final l in const ['ar', 'en', 'tr']) {
      final cap = '${l[0].toUpperCase()}${l.substring(1)}';
      put(l, m['name_$l'] ?? m['name$cap']);
    }
    for (final k in const ['translatedName', 'name', 'custom_label_0', 'country', 'region']) {
      if (m[k] is! Map) put('', m[k]);
    }
    put('', fallback);
    if (out[''] == null && out.isNotEmpty) out[''] = out.values.first;
    return out;
  }

  static List<EsimCountry> parse(dynamic j) {
    dynamic list = j;
    if (j is Map) {
      for (final k in const ['countries', 'data', 'results', 'items']) {
        if (j[k] is List || j[k] is Map) {
          list = j[k];
          break;
        }
      }
    }
    // يقبل قائمة، أو كائناً مفاتيحه أسماء الدول
    final entries = <(String, dynamic)>[
      if (list is List)
        for (final v in list) ('', v),
      if (list is Map)
        for (final e in list.entries) ('${e.key}', e.value),
    ];
    final out = <EsimCountry>[];
    for (final (key, m) in entries) {
      if (m is! Map || m['plans'] is! List) continue;
      final plans = <EsimPlan>[];
      for (final p in (m['plans'] as List).whereType<Map>()) {
        final price = _num(p['priceUsd']);
        final url = _text(p['buyUrl']);
        if (price <= 0 || !url.startsWith('https://')) continue;
        plans.add(EsimPlan(
            id: _text(p['id']), title: _text(p['title']), priceUsd: price, data: _text(p['data']), validity: _text(p['validity']), buyUrl: url));
      }
      final names = _names(m, key);
      if (plans.isEmpty || names.isEmpty) continue;
      plans.sort((a, b) => a.priceUsd.compareTo(b.priceUsd));
      final min = _num(m['minPriceUsd']);
      final iso = _text(m['iso'] ?? m['countryCode'] ?? m['code']).toUpperCase();
      out.add(EsimCountry(
          names: names, iso: RegExp(r'^[A-Z]{2}$').hasMatch(iso) ? iso : '', minPriceUsd: min > 0 ? min : plans.first.priceUsd, plans: plans));
    }
    return out;
  }
}
