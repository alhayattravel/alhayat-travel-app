import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../car_models.dart';
import '../esim_models.dart';
import '../links.dart';
import '../models.dart';
import '../site_data.dart';

/// Cloudflare Worker (alhayat-api): اقتراحات المطارات والأسعار المخزنة.
class ApiService {
  static const String base = 'https://alhayat-api.alhayattravel395.workers.dev';
  static const Map<String, String> _headers = {
    'Origin': 'https://alhayattravels.com',
    'Referer': 'https://alhayattravels.com/',
    'Accept': 'application/json',
  };

  final http.Client _client = http.Client();
  final Map<String, List<Airport>> _places = {};
  final Map<String, Future<PriceHit?>> _cheap = {};
  final Map<String, Future<String?>> _wiki = {};
  int _running = 0;

  Future<dynamic> _get(String path, Map<String, String> q) async {
    final uri = Uri.parse('$base$path').replace(queryParameters: q);
    final r = await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  /// المطارات أولاً ثم المدن (نفس ترتيب الموقع).
  Future<List<Airport>> places(String term, String lang) async {
    term = term.trim();
    if (term.length < 2) return [];
    final loc = RegExp(r'[\u0600-\u06FF]').hasMatch(term) ? 'ar' : (lang == 'tr' ? 'en' : lang);
    final key = '$loc|${term.toLowerCase()}';
    final hit = _places[key];
    if (hit != null) return hit;
    final j = await _get('/places', {'term': term, 'locale': loc});
    final seen = <String>{};
    final all = (j is List ? j : const [])
        .whereType<Map>()
        .map((m) => Airport.fromJson(Map<String, dynamic>.from(m)))
        .where((a) => RegExp(r'^[A-Z]{3}$').hasMatch(a.code) && seen.add('${a.type}${a.code}'))
        .toList();
    final out = [...all.where((a) => a.type == 'airport'), ...all.where((a) => a.type != 'airport')].take(12).toList();
    _places[key] = out;
    return out;
  }

  /// اسم المدينة بالإنجليزية لعنوان الفنادق والسيارات.
  Future<String> cityEnglish(Airport a) async {
    try {
      final l = await places(a.code, 'en');
      for (final x in l) {
        if (x.code == a.code && x.city.isNotEmpty) return x.city;
      }
    } catch (_) {}
    return a.title;
  }

  /// yyyy-MM-dd → أرخص سعر مخزن.
  Future<Map<String, double>> calendar(String o, String d, String ym, String currency, String lang) async {
    final j = await _get('/calendar', {
      'origin': o,
      'destination': d,
      'month': ym,
      'currency': currency.toLowerCase(),
      'locale': lang == 'tr' ? 'en' : lang,
    });
    final out = <String, double>{};
    void put(dynamic date, dynamic price) {
      final s = '$date';
      if (s.length < 10) return;
      final ds = s.substring(0, 10);
      final p = price is num ? price.toDouble() : (double.tryParse('$price') ?? 0);
      if (p <= 0 || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(ds)) return;
      final old = out[ds];
      if (old == null || p < old) out[ds] = p;
    }

    final data = j is Map && j['data'] != null ? j['data'] : j;
    if (data is List) {
      for (final x in data) {
        if (x is Map) put(x['departure_at'] ?? x['depart_date'] ?? x['date'], x['price'] ?? x['value']);
      }
    } else if (data is Map) {
      data.forEach((k, v) => put(k, v is Map ? v['price'] : v));
    }
    return out;
  }

  /// أرخص يوم قادم لوجهة (هذا الشهر ثم التالي). لا بيانات = null (لا أسعار وهمية).
  Future<PriceHit?> cheapest(String o, String d, String currency, String lang) =>
      _cheap.putIfAbsent('$o|$d|$currency', () => _cheapest(o, d, currency, lang));

  Future<PriceHit?> _cheapest(String o, String d, String currency, String lang) async {
    while (_running >= 4) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    _running++;
    var failed = false;
    try {
      final now = DateTime.now();
      final today = ymd(now);
      for (var k = 0; k < 2; k++) {
        final m = DateTime(now.year, now.month + k, 1);
        try {
          final c = await calendar(o, d, '${m.year}-${m.month.toString().padLeft(2, '0')}', currency, lang);
          PriceHit? best;
          c.forEach((date, price) {
            if (date.compareTo(today) > 0 && (best == null || price < best!.price)) best = PriceHit(date, price);
          });
          if (best != null) return best;
        } catch (_) {
          failed = true;
        }
      }
      if (failed) _cheap.remove('$o|$d|$currency');
      return null;
    } finally {
      _running--;
    }
  }

  // ===== رحلات أصلية =====
  final Map<String, ({DateTime at, List<FlightOffer> data})> _flights = {};

  /// نتائج الرحلات (تخزين مؤقت 10 دقائق). ترمي استثناء عند فشل الشبكة.
  Future<List<FlightOffer>> flights({
    required String o,
    required String d,
    required String dep,
    String ret = '',
    required String currency,
    required String lang,
    bool direct = false,
  }) async {
    final key = '$o|$d|$dep|$ret|$currency|$direct';
    final hit = _flights[key];
    if (hit != null && DateTime.now().difference(hit.at).inMinutes < 10) return hit.data;
    final j = await _get('/flights', {
      'origin': o,
      'destination': d,
      'departure_at': dep,
      if (ret.isNotEmpty) 'return_at': ret,
      'currency': currency.toLowerCase(),
      'locale': lang == 'tr' ? 'en' : lang,
      if (direct) 'direct': 'true',
    });
    final list = (j is List ? j : const [])
        .whereType<Map>()
        .map((m) => FlightOffer.fromJson(Map<String, dynamic>.from(m)))
        .where((f) => f.price > 0)
        .toList();
    _flights[key] = (at: DateTime.now(), data: list);
    return list;
  }

  /// فنادق/سيارات: تُستدعى من الـ Worker إن أضاف مساراً (/hotels أو /cars). غير موجود = null (بلا أسعار وهمية).
  Future<List<ListingOffer>?> listings(String path, Map<String, String> q) async {
    try {
      final j = await _get(path, q);
      final data = j is Map && j['data'] is List ? j['data'] : j;
      if (data is! List) return null;
      final out = data.whereType<Map>().map((m) => ListingOffer.fromJson(Map<String, dynamic>.from(m))).where((x) => x.title.isNotEmpty).toList();
      return out.isEmpty ? null : out;
    } catch (_) {
      return null;
    }
  }

  // ===== السيارات (Worker: /api/cars/*) =====
  Future<CarLocResult> carLocations(String term, String lang) async {
    final j = await _get('/api/cars/locations', {'term': term, 'locale': lang});
    final geoM = j is Map && j['geo'] is Map ? Map<String, dynamic>.from(j['geo'] as Map) : <String, dynamic>{};
    final list = j is Map && j['results'] is List ? j['results'] as List : const [];
    return CarLocResult(
      CarGeo('${geoM['country'] ?? ''}', '${geoM['city'] ?? ''}'),
      list.whereType<Map>().map((m) => CarLoc.fromApi(Map<String, dynamic>.from(m), lang)).where((e) => e.name.isNotEmpty).toList(),
    );
  }

  Future<List<CarOffer>> _carPost(Map<String, dynamic> body) async {
    final r = await _client
        .post(Uri.parse('$base/api/cars/search'), headers: {..._headers, 'Content-Type': 'application/json'}, body: jsonEncode(body))
        .timeout(const Duration(seconds: 40));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    final j = jsonDecode(utf8.decode(r.bodyBytes));
    final list = j is Map && j['offers'] is List ? j['offers'] as List : const [];
    final out = list.whereType<Map>().map((m) => CarOffer.fromJson(Map<String, dynamic>.from(m))).where((o) => o.total > 0 && o.name.isNotEmpty).toList();
    if (out.isNotEmpty) {
      final mn = out.map((o) => o.total).reduce((a, b) => a < b ? a : b);
      for (final o in out) {
        final rt = o.rating ?? 0;
        o.score = o.total / mn - (rt > 0 ? rt / (rt > 5 ? 10 : 5) * .12 : 0) - (o.freeCancel ? .08 : 0) - (o.unlimited ? .04 : 0);
      }
    }
    return out;
  }

  /// يرمي عند فشل الاتصال؛ قائمة فارغة = لا سيارات. [fallbackTerm]: بحث احتياطي باسم المدينة (قادم من الطيران).
  Future<List<CarOffer>> carSearch(CarSearch q, String currency, String lang) async {
    final first = await _carPost(q.body(currency));
    if (first.isNotEmpty || q.fallbackTerm == null) return first;
    final res = await carLocations(q.fallbackTerm!, lang);
    if (res.results.isEmpty) return first;
    final hit = res.results.firstWhere((x) => x.iata == q.pu.iata && q.pu.iata.isNotEmpty, orElse: () => res.results.first);
    return _carPost(q.body(currency, puLoc: hit.loc));
  }

  // ===== اكتشاف الوجهات =====
  /// /flights بلا وجهة: إن دعمه الخادم أعاد وجهات متعددة من مدينة الانطلاق، وإلا قائمة فارغة.
  Future<List<String>> destinationsFrom(String origin) async {
    final now = DateTime.now();
    final out = <String>{};
    for (final q in [
      {'origin': origin},
      {'origin': origin, 'departure_at': '${now.year}-${now.month.toString().padLeft(2, '0')}'},
    ]) {
      try {
        final j = await _get('/flights', {...q, 'currency': 'usd', 'locale': 'en'});
        final list = j is List ? j : (j is Map && j['data'] is List ? j['data'] as List : const []);
        for (final m in list.whereType<Map>()) {
          final d = '${m['destination'] ?? ''}'.toUpperCase();
          if (RegExp(r'^[A-Z]{3}$').hasMatch(d) && d != origin) out.add(d);
        }
      } catch (_) {}
    }
    return out.toList();
  }

  // ===== eSIM =====
  static const String esimPath = '/api/esim/plans';

  /// null = تعذّر الوصول للمسار أو رد بلا باقات (لا بيانات وهمية).
  /// _get يرسل Origin و Referer اللذين يشترطهما الـ Worker.
  Future<List<EsimCountry>?> esimCountries() async {
    try {
      final list = EsimCountry.parse(await _get(esimPath, const {}));
      return list.isEmpty ? null : list;
    } catch (e) {
      debugPrint('esim: $e');
      return null;
    }
  }

  // ===== عروض نهاية الأسبوع =====
  final Map<String, Future<List<WeekendDeal>>> _weekend = {};

  /// جمعة ← أحد: [shift] = 0 هذا الأسبوع، 1 القادم... لكل وجهة في kWeekendPool سعر مخزن فقط (لا أسعار وهمية).
  Future<List<WeekendDeal>> weekendDeals(String origin, String currency, String lang, int shift) =>
      _weekend.putIfAbsent('$origin|$currency|$shift', () => _weekendLoad(origin, currency, lang, shift));

  Future<List<WeekendDeal>> _weekendLoad(String origin, String currency, String lang, int shift) async {
    final now = DateTime.now();
    var fri = DateTime(now.year, now.month, now.day + (DateTime.friday - now.weekday + 7) % 7);
    if (fri.difference(now).inHours < 48) fri = DateTime(fri.year, fri.month, fri.day + 7);
    fri = DateTime(fri.year, fri.month, fri.day + 7 * shift);
    final sun = DateTime(fri.year, fri.month, fri.day + 2);
    final dep = ymd(fri), ret = ymd(sun);
    final pool = kWeekendPool.where((c) => c != origin).toList();
    final out = <WeekendDeal>[];
    var next = 0;
    Future<void> worker() async {
      while (next < pool.length) {
        final code = pool[next++];
        try {
          final c = await calendar(origin, code, dep.substring(0, 7), currency, lang);
          final p = c[dep];
          if (p != null) out.add(WeekendDeal(code, p, dep, ret));
        } catch (_) {}
      }
    }

    await Future.wait([for (var i = 0; i < 4; i++) worker()]);
    out.sort((a, b) => a.price.compareTo(b.price));
    if (out.isEmpty) _weekend.remove('$origin|$currency|$shift');
    return out;
  }

  /// صورة الوجهة من ويكيبيديا (كما يفعل الموقع).
  Future<String?> wikiImage(String title) => _wiki.putIfAbsent(title, () async {
        try {
          final sp = await SharedPreferences.getInstance();
          final cached = sp.getString('wi_$title');
          if (cached != null && cached.isNotEmpty) return cached;
          final r = await _client.get(
            Uri.https('en.wikipedia.org', '/api/rest_v1/page/summary/$title'),
            headers: const {'User-Agent': 'AlhayatTravelApp/2.0 (https://alhayattravels.com)'},
          ).timeout(const Duration(seconds: 15));
          if (r.statusCode != 200) return null;
          final j = jsonDecode(utf8.decode(r.bodyBytes));
          final src = (j['thumbnail'] ?? const {})['source'] as String?;
          if (src != null) await sp.setString('wi_$title', src);
          return src;
        } catch (_) {
          return null;
        }
      });
}

class PriceHit {
  final String date;
  final double price;
  const PriceHit(this.date, this.price);
}

class WeekendDeal {
  final String code, dep, ret;
  final double price;
  const WeekendDeal(this.code, this.price, this.dep, this.ret);
}
