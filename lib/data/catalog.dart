import 'dart:convert';

import 'package:flutter/foundation.dart' show compute, debugPrint;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../site_data.dart';
import 'extra_destinations.dart';
import 'geo_names.dart';
import 'world_cities.dart';

/// دليل الوجهات: دول التطبيق + وجهات إضافية + ما يكتشفه الخادم من مدينة المستخدم.
class Catalog {
  static List<Country> countries = _base();
  static final Map<String, Future<List<String>>> _found = {};

  static List<Country> _base() {
    final out = <Country>[for (final c in kCountries) Country(c.iso, c.flag, c.ar, c.en, c.tr, [...c.cities])];
    for (final e in kExtraCountries) {
      final i = out.indexWhere((c) => c.iso == e.iso);
      if (i < 0) {
        out.add(Country(e.iso, e.flag, e.ar, e.en, e.tr, [...e.cities]));
      } else {
        for (final x in e.cities) {
          if (!out[i].cities.any((y) => y.code == x.code)) out[i].cities.add(x);
        }
      }
    }
    // كل دول العالم: متاحة فوراً دون انتظار أي تحميل
    for (final e in kMainCity.entries) {
      final n = kGeoNames[e.key];
      if (n == null || out.any((c) => c.iso == e.key)) continue;
      final en = e.value[1].replaceAll('_', ' ').split(',').first;
      out.add(Country(e.key, _flag(e.key), n[0], n[1], n[2], [City(e.value[0], e.value[1], en, en, en)]));
    }
    return out;
  }

  static String _flag(String iso) => String.fromCharCodes(iso.codeUnits.map((u) => 0x1F1E6 + u - 65));

  static final Map<String, Future<void>> _world = {};

  /// يضيف مدن العالم ذات المطارات وأسماءها بلغة التطبيق من دليل Aviasales العام.
  static Future<void> loadWorld(String lang) => _world.putIfAbsent(lang, () async {
        try {
          final sp = await SharedPreferences.getInstance();
          final key = 'world_v1_$lang';
          var compact = sp.getString(key);
          if (compact == null) {
            Future<String> get(String l) async {
              final r = await http.get(Uri.parse('https://api.travelpayouts.com/data/$l/cities.json')).timeout(const Duration(seconds: 40));
              if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
              return utf8.decode(r.bodyBytes);
            }

            final en = await get('en');
            final local = lang == 'en' ? en : await get(lang);
            compact = await compute<(String, String), String>(_compactCities, (en, local));
            await sp.setString(key, compact);
          }
          _merge(jsonDecode(compact) as Map<String, dynamic>, lang);
        } catch (e) {
          debugPrint('world cities: $e');
          _world.remove(lang);
        }
      });

  static void _merge(Map<String, dynamic> byIso, String lang) {
    final curated = {for (final c in kCountries) for (final x in c.cities) x.code, for (final c in kExtraCountries) for (final x in c.cities) x.code};
    for (final c in countries) {
      final list = byIso[c.iso];
      if (list is! List) continue;
      for (final e in list) {
        final code = '${e[0]}', en = '${e[1]}', local = '${e[2]}';
        final i = c.cities.indexWhere((x) => x.code == code);
        if (i >= 0) {
          if (curated.contains(code)) continue;
          final o = c.cities[i];
          c.cities[i] = City(code, o.wiki, lang == 'ar' ? local : o.ar, o.en, lang == 'tr' ? local : o.tr);
        } else if (c.cities.length < 12 && city(code) == null) {
          c.cities.add(City(code, en.replaceAll(' ', '_'), lang == 'ar' ? local : en, en, lang == 'tr' ? local : en));
        }
      }
    }
  }

  static City? city(String code) {
    for (final c in countries) {
      for (final x in c.cities) {
        if (x.code == code) return x;
      }
    }
    return null;
  }

  static List<String> codes() => [for (final c in countries) for (final x in c.cities) x.code];

  /// يسأل الخادم عن كل الوجهات المتاحة من [origin] ويضيف غير المعروف منها إلى الدليل.
  /// يعيد رموز الوجهات التي أعادها الخادم (فارغة إن لم يدعم ذلك).
  static Future<List<String>> discover(ApiService api, String origin) => _found.putIfAbsent(origin, () async {
        final codes = await api.destinationsFrom(origin);
        if (codes.isEmpty) _found.remove(origin);
        for (final code in codes.where((c) => city(c) == null).take(80)) {
          try {
            final en = (await api.places(code, 'en')).where((a) => a.code == code).toList();
            if (en.isEmpty || en.first.country.isEmpty) continue;
            final ar = (await api.places(code, 'ar')).where((a) => a.code == code).toList();
            final name = en.first.title;
            final country = en.first.country;
            final added = City(code, name.replaceAll(' ', '_'), ar.isEmpty ? name : ar.first.title, name, name);
            String norm(String x) => x.toLowerCase().replaceAll('&', 'and');
            final i = countries.indexWhere((c) => norm(c.en) == norm(country));
            if (i >= 0) {
              countries[i].cities.add(added);
            } else {
              final arCountry = ar.isEmpty || ar.first.country.isEmpty ? country : ar.first.country;
              countries.add(Country(country, '', arCountry, country, country, [added]));
            }
          } catch (_) {}
        }
        return codes;
      });
}

/// يختصر دليل المدن (عدة ميغابايت) إلى: دولة ← [رمز، الاسم بالإنجليزية، الاسم المحلي]. يعمل خارج خيط الواجهة.
String _compactCities((String, String) bodies) {
  String nameOf(Map m) {
    final t = m['name_translations'];
    return '${m['name'] ?? (t is Map ? t['en'] : null) ?? ''}'.trim();
  }

  final local = <String, String>{
    for (final m in (jsonDecode(bodies.$2) as List).whereType<Map>()) '${m['code']}': nameOf(m),
  };
  final main = {for (final e in kMainCity.values) e[0]};
  final out = <String, List<List<String>>>{};
  for (final m in (jsonDecode(bodies.$1) as List).whereType<Map>()) {
    final code = '${m['code'] ?? ''}', iso = '${m['country_code'] ?? ''}', en = nameOf(m);
    if (code.length != 3 || iso.length != 2 || en.isEmpty) continue;
    if (m['has_flightable_airport'] == false) continue;
    final l = local[code] ?? '';
    final row = [code, en, l.isEmpty ? en : l];
    final list = out.putIfAbsent(iso, () => []);
    main.contains(code) ? list.insert(0, row) : list.add(row);
  }
  return jsonEncode({for (final e in out.entries) e.key: e.value.take(20).toList()});
}
