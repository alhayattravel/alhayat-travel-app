import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// أخطاء مفهومة تُترجَم في الواجهة عبر المفتاح.
class AuthFailure implements Exception {
  final String key;
  final String? detail; // الكود الدقيق للخطأ
  AuthFailure(this.key, [this.detail]);
}

class AuthService {
  AuthService(this.firebaseReady);
  final bool firebaseReady;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  static const String webClientId = '990194431037-ntdai6l3ggvcat1hd0c19bqdi0snc47q.apps.googleusercontent.com';
  final GoogleSignIn _google = GoogleSignIn(serverClientId: webClientId, scopes: const ['email']);

  Stream<User?> get authChanges => firebaseReady ? _auth.authStateChanges() : const Stream.empty();
  User? get currentUser => firebaseReady ? _auth.currentUser : null;

  AuthFailure _map(Object e) {
    if (e is AuthFailure) return e;
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
        case 'user-not-found':
        case 'invalid-login-credentials':
          return AuthFailure('err_wrong_password');
        case 'email-already-in-use':
          return AuthFailure('err_email_in_use');
        case 'weak-password':
          return AuthFailure('err_weak_password');
        case 'invalid-email':
          return AuthFailure('err_invalid_email');
        case 'requires-recent-login':
          return AuthFailure('err_recent_login');
      }
    }
    debugPrint('auth error: $e');
    if (e is PlatformException) {
      final raw = '${e.code} ${e.message ?? ''}';
      final m = RegExp(r'ApiException: (\d+)').firstMatch(raw);
      final code = m?.group(1);
      final key = switch (code) {
        '10' => 'err_google_sha',
        '7' => 'err_network',
        '12500' => 'err_google_config',
        _ => 'err_google',
      };
      return AuthFailure(key, code == null ? raw : 'ApiException $code • ${e.code}');
    }
    if (e is FirebaseException) return AuthFailure('err_generic', '${e.plugin}/${e.code}: ${e.message ?? ''}');
    return AuthFailure('err_generic', '$e');
  }

  void _need() {
    if (!firebaseReady) throw AuthFailure('auth_unavailable');
  }

  Future<void> _ensureUserDoc(User u, {String? name}) async {
    final ref = _db.collection('users').doc(u.uid);
    try {
      final snap = await ref.get();
      if (!snap.exists) {
        await ref.set({
          'email': u.email ?? '',
          'name': name ?? u.displayName ?? (u.email ?? '').split('@').first,
          'dob': '',
          'phone': u.phoneNumber ?? '',
        });
      } else {
        await ref.set({'email': u.email ?? ''}, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('user doc: $e');
    }
  }

  Future<void> signInEmail(String email, String password) async {
    _need();
    try {
      final c = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      if (c.user != null) await _ensureUserDoc(c.user!);
    } catch (e) {
      throw _map(e);
    }
  }

  Future<void> registerEmail(String name, String email, String password) async {
    _need();
    try {
      final c = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      await c.user?.updateDisplayName(name.trim());
      if (c.user != null) await _ensureUserDoc(c.user!, name: name.trim());
    } catch (e) {
      throw _map(e);
    }
  }

  /// تسجيل الدخول الأصلي بحساب Google (SDK) — بدون WebView.
  Future<bool> signInGoogle() async {
    _need();
    try {
      final acc = await _google.signIn();
      if (acc == null) return false; // أُلغي
      final auth = await acc.authentication;
      if (auth.idToken == null) throw AuthFailure('err_google_config', 'idToken = null (serverClientId)');
      final cred = GoogleAuthProvider.credential(accessToken: auth.accessToken, idToken: auth.idToken);
      final c = await _auth.signInWithCredential(cred);
      if (c.user != null) await _ensureUserDoc(c.user!);
      return true;
    } catch (e) {
      throw _map(e);
    }
  }

  Future<void> signOut() async {
    if (!firebaseReady) return;
    try {
      await _google.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  bool get usesPassword => currentUser?.providerData.any((p) => p.providerId == 'password') ?? false;

  /// حذف الحساب: إعادة التحقق ← حذف مستند Firestore ← حذف المستخدم من Auth.
  Future<void> deleteAccount({String? password}) async {
    _need();
    final u = _auth.currentUser;
    if (u == null) throw AuthFailure('err_generic');
    try {
      if (usesPassword) {
        if (password == null || password.isEmpty) throw AuthFailure('err_wrong_password');
        await u.reauthenticateWithCredential(EmailAuthProvider.credential(email: u.email!, password: password));
      } else {
        final acc = await _google.signIn();
        if (acc == null) throw AuthFailure('err_generic');
        final a = await acc.authentication;
        await u.reauthenticateWithCredential(GoogleAuthProvider.credential(accessToken: a.accessToken, idToken: a.idToken));
      }
      try {
        await _db.collection('users').doc(u.uid).delete();
      } catch (e) {
        debugPrint('delete user doc: $e');
      }
      await u.delete();
      try {
        await _google.signOut();
      } catch (_) {}
    } catch (e) {
      throw _map(e);
    }
  }

  // ===== مزامنة المفضلة والبحث الأخير داخل مستند المستخدم (متوافق مع قواعد Firestore) =====
  Future<Map<String, dynamic>?> loadUserData(String uid) async {
    if (!firebaseReady) return null;
    try {
      final s = await _db.collection('users').doc(uid).get();
      return s.data();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUserData(String uid, {required List<Map<String, dynamic>> favorites, required List<Map<String, dynamic>> recent}) async {
    if (!firebaseReady) return;
    try {
      await _db.collection('users').doc(uid).set({'app_favorites': favorites, 'app_recent': recent}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('sync: $e');
    }
  }
}
