import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// أسعار صرف الدولار (تُحدَّث يومياً) لعرض أسعار eSIM بعملة التطبيق.
/// المصدر: https://www.exchangerate-api.com (يتطلب ذكر المصدر).
class FxService {
  static const String source = 'https://www.exchangerate-api.com';
  static Map<String, double>? _rates;
  static DateTime? _at;

  static Map<String, double>? _decode(String? body) {
    if (body == null) return null;
    try {
      final j = jsonDecode(body);
      if (j is! Map || j['result'] != 'success' || j['rates'] is! Map) return null;
      return {
        for (final e in (j['rates'] as Map).entries)
          if (e.value is num) '${e.key}': (e.value as num).toDouble(),
      };
    } catch (_) {
      return null;
    }
  }

  /// null عند تعذر الجلب وعدم وجود نسخة مخزنة (تُعرض الأسعار بالدولار).
  static Future<Map<String, double>?> usdRates() async {
    if (_rates != null && DateTime.now().difference(_at!).inHours < 12) return _rates;
    final p = await SharedPreferences.getInstance();
    try {
      final r = await http.get(Uri.parse('https://open.er-api.com/v6/latest/USD')).timeout(const Duration(seconds: 10));
      final rates = r.statusCode == 200 ? _decode(r.body) : null;
      if (rates != null) {
        p.setString('fx_usd', r.body);
        _at = DateTime.now();
        return _rates = rates;
      }
    } catch (_) {}
    return _rates ?? _decode(p.getString('fx_usd'));
  }
}
