import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';

String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// الاتصال بـ Cloudflare Worker الخاص بالمشروع.
/// ملاحظة: التطبيق الأصلي لا يرسل Origin تلقائياً، لذلك نرسل نفس Origin الموقع
/// حتى يقبله الـ Worker دون أي تعديل على ALLOWED_ORIGINS.
class ApiService {
  static const String base = 'https://alhayat-api.alhayattravel395.workers.dev';
  static const Map<String, String> _headers = {
    'Origin': 'https://alhayattravels.com',
    'Referer': 'https://alhayattravels.com/',
    'Accept': 'application/json',
  };

  final http.Client _client = http.Client();
  final Map<String, List<Airport>> _placesCache = {};

  Future<dynamic> _get(String path, Map<String, String> q) async {
    final uri = Uri.parse('$base$path').replace(queryParameters: q);
    final r = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  String _placesLocale(String term, String lang) {
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(term)) return 'ar';
    return lang == 'tr' ? 'en' : lang;
  }

  /// البحث عن المطارات والمدن (الأولوية للمطارات ثم رموز المدن).
  Future<List<Airport>> places(String term, String lang) async {
    term = term.trim();
    if (term.length < 2) return [];
    final loc = _placesLocale(term, lang);
    final key = '$loc|${term.toLowerCase()}';
    if (_placesCache.containsKey(key)) return _placesCache[key]!;
    final j = await _get('/places', {'term': term, 'locale': loc});
    final all = (j is List ? j : <dynamic>[])
        .whereType<Map>()
        .map((m) => Airport.fromJson(Map<String, dynamic>.from(m)))
        .where((a) => RegExp(r'^[A-Z]{3}$').hasMatch(a.code))
        .toList();
    final seen = <String>{};
    final uniq = all.where((a) => seen.add('${a.type}${a.code}')).toList();
    final out = [
      ...uniq.where((a) => a.type == 'airport'),
      ...uniq.where((a) => a.type != 'airport'),
    ].take(12).toList();
    _placesCache[key] = out;
    return out;
  }

  /// اسم المدينة بالإنجليزية (لعنوان الفنادق).
  Future<String> cityEnglish(Airport a) async {
    try {
      final l = await places(a.code, 'en');
      final c = l.firstWhere((x) => x.code == a.code, orElse: () => l.first);
      if (c.city.isNotEmpty) return c.city;
    } catch (_) {}
    return a.title;
  }

  /// أسعار أرخص الأيام في شهر معيّن: yyyy-MM-dd → السعر.
  Future<Map<String, double>> calendar(String o, String d, String ym, String currency, String lang) async {
    final j = await _get('/calendar', {
      'origin': o,
      'destination': d,
      'month': ym,
      'currency': currency.toLowerCase(),
      'locale': lang,
    });
    final out = <String, double>{};
    void put(dynamic date, dynamic price) {
      final ds = '$date'.length >= 10 ? '$date'.substring(0, 10) : '';
      final p = price is num ? price.toDouble() : double.tryParse('$price') ?? 0;
      if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(ds) && p > 0) {
        out[ds] = out.containsKey(ds) ? (out[ds]! < p ? out[ds]! : p) : p;
      }
    }

    List? arr;
    if (j is List) arr = j;
    if (j is Map && j['data'] is List) arr = j['data'] as List;
    if (arr != null) {
      for (final x in arr) {
        if (x is Map) put(x['departure_at'] ?? x['depart_date'] ?? x['date'], x['price'] ?? x['value']);
      }
    } else {
      final o2 = (j is Map ? (j['data'] is Map ? j['data'] : j) : {}) as Map;
      o2.forEach((k, v) => put(k, v is Map ? v['price'] : v));
    }
    return out;
  }

  /// أرخص سعر في الشهر القادم/الحالي لوجهة (للعروض المميزة).
  Future<double?> cheapest(String o, String d, String currency, String lang) async {
    final now = DateTime.now();
    final today = ymd(now);
    double? best;
    for (var k = 0; k < 2; k++) {
      final m = DateTime(now.year, now.month + k, 1);
      final ym = '${m.year}-${m.month.toString().padLeft(2, '0')}';
      try {
        final c = await calendar(o, d, ym, currency, lang);
        c.forEach((date, p) {
          if (date.compareTo(today) > 0 && (best == null || p < best!)) best = p;
        });
      } catch (_) {}
      if (best != null) break;
    }
    return best;
  }

  /// نتائج الطيران لتواريخ محددة.
  Future<List<FlightOffer>> flights({
    required String origin,
    required String destination,
    required String departure,
    String? returnDate,
    required String currency,
    required String lang,
  }) async {
    final q = {
      'origin': origin,
      'destination': destination,
      'departure_at': departure,
      if (returnDate != null && returnDate.isNotEmpty) 'return_at': returnDate,
      'currency': currency.toLowerCase(),
      'locale': lang,
    };
    final j = await _get('/flights', q);
    final arr = j is List ? j : (j is Map && j['data'] is List ? j['data'] as List : <dynamic>[]);
    return arr
        .whereType<Map>()
        .map((m) => FlightOffer.fromJson(Map<String, dynamic>.from(m)))
        .where((o) => o.price > 0)
        .toList();
  }

  /// السيارات: مسار /cars في الـ Worker (DiscoverCars API) — غير متوفر حتى الآن.
  /// يرجع null عند عدم التوفر كي تعرض الواجهة حالة "قريباً" بدل أي أسعار وهمية.
  Future<List<CarOffer>?> cars({
    required String pickup,
    required String dropoff,
    required String pickupDate,
    required String dropoffDate,
    required int driverAge,
    required String currency,
    required String lang,
  }) async {
    try {
      final j = await _get('/cars', {
        'pickup': pickup,
        'dropoff': dropoff,
        'pickup_date': pickupDate,
        'dropoff_date': dropoffDate,
        'driver_age': '$driverAge',
        'currency': currency.toLowerCase(),
        'locale': lang,
      });
      final arr = j is List ? j : (j is Map && j['data'] is List ? j['data'] as List : null);
      if (arr == null) return null;
      return arr.whereType<Map>().map((m) => CarOffer.fromJson(Map<String, dynamic>.from(m))).where((c) => c.price > 0).toList();
    } catch (_) {
      return null;
    }
  }
}

/// بناء روابط الحجز بنفس صيغ الموقع (روابط الشركاء).
class Links {
  static const String marker = '758619';
  static const String trs = '564484';
  static const String whatsapp = '971565710532';
  static const String site = 'https://alhayattravels.com';

  static const Map<String, String> _cls = {'economy': '', 'premium': 'w', 'business': 'c', 'first': 'f'};

  static String _dm(DateTime d) => '${d.day.toString().padLeft(2, '0')}${d.month.toString().padLeft(2, '0')}';

  static String _pax(FlightQuery q) {
    var n = '${q.adults}';
    if (q.children > 0 || q.infants > 0) n += '${q.children}';
    if (q.infants > 0) n += '${q.infants}';
    return n;
  }

  /// رابط البحث/الحجز للطيران (ذهاب، عودة، أو وجهات متعددة).
  static Uri flight(FlightQuery q, String currency, String lang, {DateTime? depOverride, DateTime? retOverride}) {
    String code;
    if (q.type == 'multi') {
      final l = q.legs;
      code = '${l[0].from!.code}${_dm(l[0].date!)}${l[0].to!.code}';
      for (var k = 1; k < l.length; k++) {
        code += '${l[k].from!.code == l[k - 1].to!.code ? '' : l[k].from!.code}${_dm(l[k].date!)}${l[k].to!.code}';
      }
    } else {
      final dep = depOverride ?? q.departure;
      final ret = retOverride ?? q.returnDate;
      code = '${q.origin}${_dm(dep)}${q.destination}${q.type == 'round' && ret != null ? _dm(ret) : ''}';
    }
    code += '${_cls[q.cabin] ?? ''}${_pax(q)}';
    return Uri.parse('https://www.aviasales.com/search/$code').replace(queryParameters: {
      'marker': marker,
      'trs': trs,
      'currency': currency.toUpperCase(),
      'locale': lang,
    });
  }

  static Uri hotels({
    required String address,
    required DateTime checkin,
    required DateTime checkout,
    required int adults,
    required int children,
    required int rooms,
    required String currency,
    required String lang,
  }) {
    return Uri.parse('https://www.stay22.com/embed/gm').replace(queryParameters: {
      'aid': 'alhayattravel',
      'address': address,
      'checkin': ymd(checkin),
      'checkout': ymd(checkout),
      'adults': '$adults',
      'children': '$children',
      'rooms': '$rooms',
      'currency': currency.toUpperCase(),
      'maincolor': 'd4af37',
      'listview': 'true',
      'viewmode': 'all',
      'listviewexpand': 'true',
      if (lang == 'en' || lang == 'tr') 'ljs': lang,
    });
  }

  static Uri wa([String? text]) =>
      Uri.parse('https://wa.me/$whatsapp').replace(queryParameters: text == null ? null : {'text': text});

  static Uri page(String lang, String slug) => Uri.parse('$site/$lang/$slug/');
}
