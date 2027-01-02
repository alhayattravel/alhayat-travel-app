import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// أسعار صرف الدولار (تُحدَّث يومياً) لعرض أسعار eSIM بعملة التطبيق.
/// المصدر: fawazahmed0/exchange-api (ملفات عامة).
class FxService {
  static const List<String> _urls = [
    'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/usd.json',
    'https://latest.currency-api.pages.dev/v1/currencies/usd.json',
  ];
  static Map<String, double>? _rates;
  static DateTime? _at;

  static Map<String, double>? _decode(String? body) {
    if (body == null) return null;
    try {
      final j = jsonDecode(body);
      if (j is! Map || j['usd'] is! Map) return null;
      return {
        for (final e in (j['usd'] as Map).entries)
          if (e.value is num) '${e.key}'.toUpperCase(): (e.value as num).toDouble(),
      };
    } catch (_) {
      return null;
    }
  }

  /// null عند تعذر الجلب وعدم وجود نسخة مخزنة (تُعرض الأسعار بالدولار).
  static Future<Map<String, double>?> usdRates() async {
    if (_rates != null && DateTime.now().difference(_at!).inHours < 12) return _rates;
    final p = await SharedPreferences.getInstance();
    for (final url in _urls) {
      try {
        final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
        final rates = r.statusCode == 200 ? _decode(r.body) : null;
        if (rates != null) {
          p.setString('fx_usd2', r.body);
          _at = DateTime.now();
          return _rates = rates;
        }
      } catch (_) {}
    }
    return _rates ?? _decode(p.getString('fx_usd2'));
  }
}
