import '../links.dart';
import '../models.dart';
import '../state/app_state.dart';

/// أرخص عرض حقيقي لمسار من /flights مع "السعر المعتاد" (وسيط العروض من النوع نفسه).
class Deal {
  const Deal({required this.code, required this.offer, this.typical});
  final String code;
  final FlightOffer offer;
  final double? typical;

  double get price => offer.price;
  String get dep => offer.departureAt.substring(0, 10);
  String get ret => offer.roundTrip && offer.returnAt.length >= 10 ? offer.returnAt.substring(0, 10) : '';
  int? get nights {
    if (ret.isEmpty) return null;
    return DateTime.parse(ret).difference(DateTime.parse(dep)).inDays;
  }

  /// نسبة الانخفاض عن السعر المعتاد (0 إن لم تكف البيانات).
  int get drop {
    final t = typical;
    if (t == null || t <= price) return 0;
    return ((t - price) / t * 100).floor();
  }
}

class Deals {
  static final Map<String, Future<Deal?>> _memo = {};
  static int _running = 0;

  static String month(DateTime m) => '${m.year}-${m.month.toString().padLeft(2, '0')}';

  static DateTime _since = DateTime.now();

  /// عروض شهر واحد (القادمة فقط): ذهاب وعودة + ذهاب فقط.
  /// [lean] يطلب الذهاب فقط عند غياب رحلات العودة، لتقليل الطلبات في قوائم البطاقات.
  static Future<List<FlightOffer>> monthOffers(AppState s, String o, String d, String ym, {bool lean = false}) async {
    var failed = 0;
    Future<List<FlightOffer>> get(String ret) =>
        s.api.flights(o: o, d: d, dep: ym, ret: ret, currency: s.currency, lang: s.lang).catchError((_) {
          failed++;
          return <FlightOffer>[];
        });
    final List<List<FlightOffer>> r;
    if (lean) {
      final round = await get(ym);
      r = [round, if (round.isEmpty) await get('')];
    } else {
      r = await Future.wait([get(ym), get('')]);
    }
    if (failed > 0 && r.every((l) => l.isEmpty)) throw Exception('network');
    final today = ymd(DateTime.now());
    return r.expand((l) => l).where((f) => f.departureAt.length >= 10 && f.departureAt.substring(0, 10).compareTo(today) > 0).toList();
  }

  static Future<Deal?> load(AppState s, String o, String d, {bool roundOnly = false}) {
    if (DateTime.now().difference(_since).inMinutes >= 10) {
      _memo.clear();
      _since = DateTime.now();
    }
    return _memo.putIfAbsent('$o|$d|${s.currency}|$roundOnly', () => _load(s, o, d, roundOnly));
  }

  static Future<List<FlightOffer>> _roundOffers(AppState s, String o, String d, String ym) async {
    final today = ymd(DateTime.now());
    final r = await s.api.flights(o: o, d: d, dep: ym, ret: ym, currency: s.currency, lang: s.lang);
    return r.where((f) => f.roundTrip && f.departureAt.length >= 10 && f.returnAt.length >= 10 && f.departureAt.substring(0, 10).compareTo(today) > 0).toList();
  }

  static Future<Deal?> _load(AppState s, String o, String d, bool roundOnly) async {
    final key = '$o|$d|${s.currency}|$roundOnly';
    while (_running >= 3) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    _running++;
    try {
      final now = DateTime.now();
      final all = <FlightOffer>[];
      for (var k = 0; k < 2; k++) {
        final ym = month(DateTime(now.year, now.month + k, 1));
        all.addAll(roundOnly ? await _roundOffers(s, o, d, ym) : await monthOffers(s, o, d, ym, lean: true));
      }
      if (all.isEmpty) return null;
      all.sort((a, b) => a.price.compareTo(b.price));
      final best = all.first;
      final same = all.where((f) => f.roundTrip == best.roundTrip).map((f) => f.price).toList();
      // لا يُحسب "انخفاض" إلا مع عينة كافية
      return Deal(code: d, offer: best, typical: same.length >= 5 ? same[same.length ~/ 2] : null);
    } catch (_) {
      _memo.remove(key);
      return null;
    } finally {
      _running--;
    }
  }
}
