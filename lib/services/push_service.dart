import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// رسالة خلفية: يعرضها النظام تلقائياً إن كانت تحتوي notification.
@pragma('vm:entry-point')
Future<void> _background(RemoteMessage message) async {}

class PushService {
  /// [open] يستقبل رابط https المرفق في data.url عند الضغط على الإشعار.
  static Future<void> init({
    required GlobalKey<ScaffoldMessengerState> messenger,
    required String lang,
    required void Function(Uri url, String title) open,
    required String openLabel,
  }) async {
    try {
      final fm = FirebaseMessaging.instance;
      FirebaseMessaging.onBackgroundMessage(_background);

      void handle(RemoteMessage m) {
        final u = Uri.tryParse('${m.data['url'] ?? ''}');
        if (u != null && u.scheme == 'https') open(u, m.notification?.title ?? 'ALHAYAT TRAVEL');
      }

      FirebaseMessaging.onMessage.listen((m) {
        final n = m.notification;
        if (n == null) return;
        final hasUrl = '${m.data['url'] ?? ''}'.startsWith('https://');
        messenger.currentState?.showSnackBar(SnackBar(
          duration: const Duration(seconds: 6),
          content: Text([n.title, n.body].whereType<String>().join('\n')),
          action: hasUrl ? SnackBarAction(label: openLabel, onPressed: () => handle(m)) : null,
        ));
      });
      FirebaseMessaging.onMessageOpenedApp.listen(handle);
      final first = await fm.getInitialMessage();
      if (first != null) handle(first);

      await fm.requestPermission();
      if (await enabled()) {
        await fm.subscribeToTopic('all');
        await setLanguage(lang);
      }
    } catch (e) {
      debugPrint('push: $e');
    }
  }

  static Future<bool> enabled() async => !((await SharedPreferences.getInstance()).getBool('push_off') ?? false);

  /// خيار "إشعارات العروض" في الإعدادات.
  static Future<void> setEnabled(bool on, String lang) async {
    (await SharedPreferences.getInstance()).setBool('push_off', !on);
    try {
      final fm = FirebaseMessaging.instance;
      if (on) {
        await fm.subscribeToTopic('all');
        await setLanguage(lang);
      } else {
        for (final t in const ['all', 'lang_ar', 'lang_en', 'lang_tr']) {
          await fm.unsubscribeFromTopic(t);
        }
      }
    } catch (e) {
      debugPrint('push toggle: $e');
    }
  }

  static Future<void> setLanguage(String lang) async {
    if (!await enabled()) return;
    try {
      for (final l in const ['ar', 'en', 'tr']) {
        if (l == lang) {
          await FirebaseMessaging.instance.subscribeToTopic('lang_$l');
        } else {
          await FirebaseMessaging.instance.unsubscribeFromTopic('lang_$l');
        }
      }
    } catch (e) {
      debugPrint('push topic: $e');
    }
  }
}
