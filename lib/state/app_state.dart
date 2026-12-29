import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_translations.dart';
import '../models.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

const currencies = ['AED', 'SAR', 'USD', 'EUR', 'TRY'];

class AppState extends ChangeNotifier {
  AppState(this.auth, this.api);
  final AuthService auth;
  final ApiService api;

  String lang = 'ar';
  String currency = 'AED';
  User? user;
  int tabIndex = 0; // التنقل السفلي
  int searchTab = 0; // 0 طيران، 1 فنادق، 2 سيارات
  Airport? prefillDest; // وجهة مقترحة من "استكشف" أو العروض
  List<Map<String, dynamic>> saved = [];
  List<Map<String, dynamic>> recents = [];

  SharedPreferences? _p;
  StreamSubscription<User?>? _sub;

  Locale get locale => Locale(lang);
  bool get rtl => lang == 'ar';
  String t(String k) => Tr.get(lang, k);

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    lang = _p!.getString('lang') ?? 'ar';
    currency = _p!.getString('cur') ?? 'AED';
    saved = _decode(_p!.getString('saved'));
    recents = _decode(_p!.getString('recents'));
    user = auth.currentUser;
    _sub = auth.authChanges.listen((u) async {
      user = u;
      if (u != null) await _pull(u.uid);
      notifyListeners();
    });
    if (user != null) await _pull(user!.uid);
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

  void _persist() {
    _p?.setString('saved', jsonEncode(saved));
    _p?.setString('recents', jsonEncode(recents));
    final u = user;
    if (u != null) auth.saveUserData(u.uid, favorites: saved, recent: recents);
  }

  /// دمج بيانات السحابة مع المحلية عند تسجيل الدخول.
  Future<void> _pull(String uid) async {
    final d = await auth.loadUserData(uid);
    if (d == null) return;
    List<Map<String, dynamic>> conv(dynamic v) =>
        v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];
    final cf = conv(d['app_favorites']);
    final cr = conv(d['app_recent']);
    final ids = saved.map((e) => e['id']).toSet();
    for (final f in cf) {
      if (!ids.contains(f['id'])) saved.add(f);
    }
    final seen = recents.map((e) => '${e['o']}${e['d']}${e['dep']}').toSet();
    for (final r in cr) {
      if (seen.add('${r['o']}${r['d']}${r['dep']}')) recents.add(r);
    }
    recents.sort((a, b) => ((b['ts'] ?? 0) as num).compareTo((a['ts'] ?? 0) as num));
    if (recents.length > 10) recents = recents.sublist(0, 10);
    _persist();
    notifyListeners();
  }

  void setLang(String l) {
    if (!Tr.supported.contains(l)) return;
    lang = l;
    _p?.setString('lang', l);
    notifyListeners();
  }

  void setCurrency(String c) {
    currency = c;
    _p?.setString('cur', c);
    notifyListeners();
  }

  void goTab(int i) {
    tabIndex = i;
    notifyListeners();
  }

  void searchFor(Airport dest) {
    prefillDest = dest;
    searchTab = 0;
    tabIndex = 0;
    notifyListeners();
  }

  void setSearchTab(int i) {
    searchTab = i;
    notifyListeners();
  }

  void clearPrefill() => prefillDest = null;

  // ===== المفضلة =====
  String offerId(String o, String d, String dep, String ret, String airline, double price) => '$o-$d-$dep-$ret-$airline-${price.round()}';

  bool isSaved(String id) => saved.any((e) => e['id'] == id);

  bool toggleSaved(Map<String, dynamic> item) {
    final i = saved.indexWhere((e) => e['id'] == item['id']);
    final added = i < 0;
    if (added) {
      saved.insert(0, item);
    } else {
      saved.removeAt(i);
    }
    _persist();
    notifyListeners();
    return added;
  }

  void removeSaved(String id) {
    saved.removeWhere((e) => e['id'] == id);
    _persist();
    notifyListeners();
  }

  void addRecent(Map<String, dynamic> r) {
    r['ts'] = DateTime.now().millisecondsSinceEpoch;
    recents.removeWhere((e) => e['o'] == r['o'] && e['d'] == r['d'] && e['dep'] == r['dep'] && e['ret'] == r['ret']);
    recents.insert(0, r);
    if (recents.length > 10) recents = recents.sublist(0, 10);
    _persist();
    notifyListeners();
  }

  /// مسح البيانات المحلية بعد حذف الحساب.
  void clearLocal() {
    saved.clear();
    recents.clear();
    _p?.remove('saved');
    _p?.remove('recents');
    notifyListeners();
  }

  void clearRecents() {
    recents.clear();
    _persist();
    notifyListeners();
  }

  // ===== تنسيق =====
  String money(num price, [String? cur]) =>
      '${NumberFormat.decimalPattern('en').format(price.round())} ${cur ?? currency}';

  String duration(int? m) {
    if (m == null || m <= 0) return '';
    final h = m ~/ 60, n = m % 60;
    final hs = {'ar': 'س', 'en': 'h', 'tr': 'sa'}[lang]!;
    final ms = {'ar': 'د', 'en': 'm', 'tr': 'dk'}[lang]!;
    return h > 0 ? '$h$hs${n > 0 ? ' $n$ms' : ''}' : '$n$ms';
  }

  String stops(int? n) {
    if (n == null) return '';
    if (n == 0) return t('direct');
    return '$n ${n == 1 ? t('stop') : t('stops')}';
  }

  String dateLabel(DateTime d) => DateFormat('d MMM yyyy', lang == 'ar' ? 'ar' : lang).format(d);
}
