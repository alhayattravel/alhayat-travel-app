import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';

/// نسخة محلية من بيانات الجلسة: تُمسح فقط عند "تسجيل الخروج" أو "حذف الحساب".
class SavedSession {
  const SavedSession(this.name, this.email, this.google);
  final String name, email;
  final bool google;

  static const String _key = 'session';

  static SavedSession? load(SharedPreferences p) {
    try {
      final s = p.getString(_key);
      if (s == null) return null;
      final m = jsonDecode(s) as Map;
      return SavedSession('${m['name'] ?? ''}', '${m['email'] ?? ''}', m['google'] == true);
    } catch (_) {
      return null;
    }
  }

  static SavedSession of(User u) =>
      SavedSession(u.displayName ?? '', u.email ?? '', u.providerData.any((x) => x.providerId == 'google.com'));

  Future<void> save(SharedPreferences p) => p.setString(_key, jsonEncode({'name': name, 'email': email, 'google': google}));

  static Future<void> clear(SharedPreferences p) => p.remove(_key);

  /// يعيد ربط Firebase بصمت لحساب Google إن لم يستعد SDK جلسته بنفسه.
  static Future<void> restoreGoogle(bool Function() stillWanted) async {
    try {
      final g = GoogleSignIn(serverClientId: AuthService.webClientId, scopes: const ['email']);
      final acc = await g.signInSilently();
      if (acc == null) return;
      final a = await acc.authentication;
      if (a.idToken == null || !stillWanted()) return;
      await FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(accessToken: a.accessToken, idToken: a.idToken));
    } catch (e) {
      debugPrint('restore session: $e');
    }
  }
}
