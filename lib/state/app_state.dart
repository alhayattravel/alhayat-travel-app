import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/catalog.dart';
import '../l10n/app_translations.dart';
import '../models.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/geo_service.dart';
import '../services/push_service.dart';
import '../services/session_service.dart';
import '../site_data.dart';

const Map<String, String> _tzCurrency = {
  'Asia/Dubai': 'AED', 'Asia/Riyadh': 'SAR', 'Africa/Cairo': 'EGP', 'Europe/Istanbul': 'TRY', 'Asia/Kuwait': 'KWD',
  'Asia/Qatar': 'QAR', 'Asia/Muscat': 'OMR', 'Asia/Bahrain': 'BHD', 'Asia/Amman': 'JOD', 'Europe/London': 'GBP',
  'Asia/Baghdad': 'IQD', 'Asia/Beirut': 'USD', 'Africa/Casablanca': 'MAD', 'Asia/Kolkata': 'INR', 'Asia/Calcutta': 'INR',
  'Europe/Paris': 'EUR', 'Europe/Berlin': 'EUR', 'Europe/Madrid': 'EUR', 'Europe/Rome': 'EUR', 'Asia/Karachi': 'PKR',
  'Asia/Tashkent': 'UZS', 'Asia/Baku': 'AZN', 'Asia/Tbilisi': 'GEL', 'Asia/Bangkok': 'THB', 'Asia/Kuala_Lumpur': 'MYR',
  'Africa/Tunis': 'TND', 'Africa/Algiers': 'DZD',
};

class AppState extends ChangeNotifier {
  AppState(this.auth, this.api);
  final AuthService auth;
  final ApiService api;

  String lang = 'en';
  String currency = 'USD';
  String originCode = 'DXB';
  Airport? _originPicked;
  User? user;
  SavedSession? session;
  /// مسجّل الدخول ما لم يضغط المستخدم "تسجيل الخروج" أو "حذف الحساب".
  bool get signedIn => user != null || session != null;
  int tabIndex = 0;
  int imageTurn = 0; // يتغير مع كل فتح/عودة للرئيسية لتبديل صور البطاقات
  List<Map<String, dynamic>> alerts = [];
  int promoSeed = 0; // صور بطاقتي الفنادق والسيارات: عشوائية عند كل تشغيل
  List<Map<String, dynamic>> saved = [];
  List<Map<String, dynamic>> recents = [];
  List<Airport> recentAirports = [];
  /// آخر رحلة بحث عنها المستخدم: تُمرَّر وجهتها وتواريخها تلقائياً للفنادق والسيارات.
  Map<String, dynamic>? trip;

  SharedPreferences? _p;
  StreamSubscription<User?>? _sub;

  bool get rtl => lang == 'ar';
  String t(String k) => Tr.get(lang, k);

  Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    _p = p;
    final device = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    lang = p.getString('lang') ?? (Tr.supported.contains(device) ? device : 'en');

    // الاكتشاف التلقائي: المنطقة الزمنية → مدينة الانطلاق والعملة (ما لم يختر المستخدم).
    var tz = '';
    try {
      tz = await FlutterTimezone.getLocalTimezone();
    } catch (_) {}
    _manualCur = p.getString('cur') != null;
    currency = p.getString('cur') ?? _tzCurrency[tz] ?? 'USD';
    final o = p.getString('origin');
    if (o != null) {
      try {
        _originPicked = Airport.fromMap(Map<String, dynamic>.from(jsonDecode(o) as Map));
      } catch (_) {}
    }
    _manualOrigin = _originPicked != null;
    originCode = _originPicked?.code ?? kTzAirport[tz] ?? 'DXB';

    // آخر موقع مكتشف (للبدء فوراً)، ثم تحديثه بصمت في الخلفية.
    if (!_manualCur || !_manualOrigin) {
      try {
        final cached = p.getString('geo');
        if (cached != null) {
          final g = GeoInfo.fromJson(Map<String, dynamic>.from(jsonDecode(cached) as Map));
          if (g != null) {
            _applyCurrency(g);
            final c = p.getString('geo_code');
            if (c != null && !_manualOrigin) {
              _originPicked = Airport(code: c, city: p.getString('geo_city') ?? c);
              originCode = c;
            }
          }
        }
      } catch (_) {}
      unawaited(_geoDetect());
    }

    imageTurn = (p.getInt('img_turn') ?? 0) + 1;
    p.setInt('img_turn', imageTurn);
    final lastSeed = p.getInt('promo_seed') ?? 0;
    // إزاحة من 1 إلى 11 على 12 ← صورة مختلفة دائماً عن التشغيل السابق (3 و4 صور)
    // فروق لا تقبل القسمة على 3 أو 4 كي تتغير صورتا البطاقتين معاً
    promoSeed = (lastSeed + const [1, 2, 5, 7, 10, 11][Random().nextInt(6)]) % 12;
    p.setInt('promo_seed', promoSeed);
    alerts = _decode(p.getString('alerts'));
    saved = _decode(p.getString('saved'));
    recents = _decode(p.getString('recents'));
    recentAirports = _decode(p.getString('airports')).map(Airport.fromMap).toList();
    session = SavedSession.load(p);
    user = auth.currentUser;
    if (user != null) _remember(user!);
    _sub = auth.authChanges.listen((u) async {
      user = u;
      if (u != null) _remember(u);
      notifyListeners();
      if (u != null) await _pull(u.uid);
    });
    if (user == null && (session?.google ?? false) && auth.firebaseReady) {
      // مهلة قصيرة ليستعيد Firebase جلسته أولاً
      unawaited(Future<void>.delayed(const Duration(seconds: 2), () async {
        if (user == null && session != null) await SavedSession.restoreGoogle(() => user == null && session != null);
      }));
    }
  }

  void _remember(User u) {
    session = SavedSession.of(u);
    final p = _p;
    if (p != null) session!.save(p);
  }

  /// تُستدعى فقط بعد تسجيل الخروج أو حذف الحساب.
  Future<void> endSession() async {
    session = null;
    user = auth.currentUser;
    final p = _p;
    if (p != null) await SavedSession.clear(p);
    notifyListeners();
  }

  bool _manualCur = false;
  bool _manualOrigin = false;

  void _applyCurrency(GeoInfo g) {
    if (_manualCur) return;
    final c = kCountryCurrency[g.country] ?? g.currency;
    if (c.isNotEmpty && kCurrencies.contains(c) && c != currency) currency = c;
  }

  /// كشف صامت عبر الـ IP: عملة + مدينة الانطلاق (ما لم يختر المستخدم يدوياً).
  Future<void> _geoDetect() async {
    try {
      final g = await GeoService.detect();
      if (g == null) return;
      _p?.setString('geo', jsonEncode(g.toJson()));
      final before = '$currency|$originCode';
      _applyCurrency(g);
      if (!_manualOrigin) {
        final a = await _airportFor(g);
        if (a != null && !_manualOrigin) {
          _originPicked = a;
          originCode = a.code;
          _p?.setString('geo_code', a.code);
          _p?.setString('geo_city', a.city);
        }
      }
      if (before != '$currency|$originCode') notifyListeners();
    } catch (_) {}
  }

  static String _norm(String x) => x
      .toLowerCase()
      .replaceAll('İ', 'i')
      .replaceAll('ı', 'i')
      .replaceAll('ş', 's')
      .replaceAll('ğ', 'g')
      .replaceAll('ü', 'u')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c')
      .trim();

  Future<Airport?> _airportFor(GeoInfo g) async {
    final name = _norm(g.city);
    // 1) مدينة معروفة (اسم بديل أو من قائمة مدن التطبيق)
    String? code = kCityAlias[name];
    if (code == null && name.isNotEmpty) {
      for (final c in kCountries) {
        for (final x in c.cities) {
          if (_norm(x.en) == name || _norm(x.tr) == name) code = x.code;
        }
      }
    }
    // 2) بحث في قاعدة المطارات بنفس اسم المدينة
    if (code == null && name.isNotEmpty) {
      try {
        final r = await api.places(g.city, 'en');
        final city = r.where((a) => a.type != 'airport').toList();
        if (city.isNotEmpty) code = city.first.code;
      } catch (_) {}
    }
    // 3) أول مدينة رئيسية في الدولة
    if (code == null) {
      for (final c in kCountries) {
        if (c.iso == g.country && c.cities.isNotEmpty) code = c.cities.first.code;
      }
    }
    if (code == null) return null;
    final known = cityByCode(code);
    return Airport(code: code, city: known?.name(lang) ?? (g.city.isNotEmpty ? g.city : code));
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  List<Map<String, dynamic>> _decode(String? s) {
    if (s == null) return [];
    try {
      return (jsonDecode(s) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  // ===== المدن =====
  City? cityByCode(String code) => Catalog.city(code);

  String cityName(String code) => cityByCode(code)?.name(lang) ?? (_originPicked?.code == code ? _originPicked!.title : code);

  Airport get origin {
    if (_originPicked?.code == originCode) return _originPicked!;
    return Airport(code: originCode, city: cityName(originCode));
  }

  void setOrigin(Airport a) {
    _originPicked = a;
    originCode = a.code;
    _manualOrigin = true;
    _p?.setString('origin', jsonEncode(a.toJson()));
    notifyListeners();
  }

  void rememberAirport(Airport a) {
    recentAirports.removeWhere((x) => x.code == a.code && x.type == a.type);
    recentAirports.insert(0, a);
    if (recentAirports.length > 6) recentAirports = recentAirports.sublist(0, 6);
    _p?.setString('airports', jsonEncode(recentAirports.map((e) => e.toJson()).toList()));
  }

  void setLang(String l) {
    if (!Tr.supported.contains(l) || l == lang) return;
    lang = l;
    _p?.setString('lang', l);
    PushService.setLanguage(l);
    notifyListeners();
  }

  void setCurrency(String c) {
    currency = c;
    _manualCur = true;
    _p?.setString('cur', c);
    notifyListeners();
  }

  void rotateImages() {
    imageTurn++;
    _p?.setInt('img_turn', imageTurn);
    notifyListeners();
  }

  /// "موقعي الحالي": تحديد تقريبي عبر الـ IP (بلا صلاحيات).
  Future<Airport?> locate() async {
    try {
      final g = await GeoService.detect();
      return g == null ? null : await _airportFor(g);
    } catch (_) {
      return null;
    }
  }

  // ===== تتبع الأسعار (محلي على هذا الجهاز) =====
  bool hasAlert(Map<String, dynamic> m) => alerts.any((e) => searchId(e) == searchId(m));

  void addAlert(Map<String, dynamic> m, double? price) {
    if (hasAlert(m)) return;
    alerts.insert(0, {...m, 'base': price, 'cur': currency});
    _p?.setString('alerts', jsonEncode(alerts));
    notifyListeners();
  }

  void removeAlert(Map<String, dynamic> m) {
    final id = searchId(m);
    alerts.removeWhere((e) => searchId(e) == id);
    _p?.setString('alerts', jsonEncode(alerts));
    notifyListeners();
  }

  void goTab(int i) {
    if (i == 0 && tabIndex != 0) imageTurn++;
    tabIndex = i;
    notifyListeners();
  }

  // ===== المفضلة والبحث الأخير =====
  static String searchId(Map<String, dynamic> m) =>
      '${m['o']}-${m['d']}-${m['dep']}-${m['ret'] ?? ''}-${m['cls'] ?? ''}-${(m['legs'] as List?)?.length ?? 1}';

  bool isSaved(Map<String, dynamic> m) => saved.any((e) => searchId(e) == searchId(m));

  void toggleSaved(Map<String, dynamic> m) {
    final id = searchId(m);
    if (isSaved(m)) {
      saved.removeWhere((e) => searchId(e) == id);
    } else {
      saved.insert(0, {...m, 'id': id});
    }
    _persist();
    notifyListeners();
  }

  void addRecent(Map<String, dynamic> m) {
    final id = searchId(m);
    recents.removeWhere((e) => searchId(e) == id);
    recents.insert(0, {...m, 'ts': DateTime.now().millisecondsSinceEpoch});
    if (recents.length > 10) recents = recents.sublist(0, 10);
    _persist();
    notifyListeners();
  }

  void clearRecents() {
    recents.clear();
    _persist();
    notifyListeners();
  }

  void clearLocal() {
    saved.clear();
    recents.clear();
    alerts.clear();
    _p?.remove('alerts');
    _p?.remove('saved');
    _p?.remove('recents');
    notifyListeners();
  }

  void _persist() {
    _p?.setString('saved', jsonEncode(saved));
    _p?.setString('recents', jsonEncode(recents));
    final u = user;
    if (u != null) auth.saveUserData(u.uid, favorites: saved, recent: recents);
  }

  Future<void> _pull(String uid) async {
    final d = await auth.loadUserData(uid);
    if (d == null) return;
    void merge(List<Map<String, dynamic>> into, dynamic v) {
      if (v is! List) return;
      final ids = into.map(searchId).toSet();
      for (final e in v.whereType<Map>()) {
        final m = Map<String, dynamic>.from(e);
        if (ids.add(searchId(m))) into.add(m);
      }
    }

    merge(saved, d['app_favorites']);
    merge(recents, d['app_recent']);
    if (recents.length > 10) recents = recents.sublist(0, 10);
    _persist();
    notifyListeners();
  }

  // ===== تنسيق =====
  String number(num v) => NumberFormat.decimalPattern('en').format(v.round());

  String fromPrice(num price) {
    final n = number(price);
    if (lang == 'ar') return 'ابتداءً من $n $currency';
    if (lang == 'tr') return "$n $currency'den başlayan";
    return 'from $currency $n';
  }

  String dateLabel(DateTime d) => DateFormat('EEE d MMM', lang).format(d);
}
