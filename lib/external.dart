import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import 'screens/web_screen.dart';

/// فتح صفحة حجز/شريك: داخل التطبيق (دون شريط متصفح). واتساب والاتصال يفتحان في تطبيقهما.
Future<void> openExternal(BuildContext? context, Uri url) async {
  final native = url.host == 'wa.me' || url.host == 'api.whatsapp.com' || const ['tel', 'mailto', 'whatsapp'].contains(url.scheme);
  if (!native && context != null && context.mounted) {
    Navigator.push(context, PageRouteBuilder<void>(
      pageBuilder: (_, __, ___) => InAppPage(url: url),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 180),
    ));
    return;
  }
  try {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {}
}
