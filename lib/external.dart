import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

/// الخطوة الأخيرة فقط (احجز الآن / فتح المزوّد): تبويب Chrome مخصص، وإلا المتصفح الخارجي.
Future<void> openExternal(BuildContext? context, Uri url) async {
  try {
    if (await launchUrl(url, mode: LaunchMode.inAppBrowserView)) return;
  } catch (_) {}
  try {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {}
}
