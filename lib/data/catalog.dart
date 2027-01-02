import '../services/api_service.dart';
import '../site_data.dart';
import 'extra_destinations.dart';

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
    return out;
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
            final i = countries.indexWhere((c) => c.en.toLowerCase() == country.toLowerCase());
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
