import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

enum Partner { flights, hotels, cars, esim, tours, other }

/// فتح في Chrome/المتصفح الافتراضي (خارج التطبيق).
Future<void> openExternal(BuildContext? context, Uri url) async {
  try {
    if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  try {
    await launchUrl(url, mode: LaunchMode.platformDefault);
  } catch (_) {}
}

/// روابط التتبّع/الإحالة: تُفتح دائماً في Chrome ولا تُسلَّم لتطبيق أي شريك.
bool _isTracker(Uri u) {
  final h = u.host.toLowerCase();
  return h.contains('aviasales') || h.contains('travelpayouts') || h.contains('tp.media') || h.contains('tpwl') || h.contains('alhayattravels.com') || h.contains('stay22') || h.contains('getrentacar');
}

/// الحجز لدى وكيل/شريك: إن كان للوكيل تطبيق مثبّت يلتقط هذا الرابط يُفتح فيه (بالرابط كاملاً)،
/// وإلا يُفتح الرابط في Chrome خارج التطبيق. لا يوجد إطار داخلي.
Future<void> openBooking(BuildContext context, Uri url, {Partner partner = Partner.other}) async {
  if (!_isTracker(url)) {
    try {
      if (await launchUrl(url, mode: LaunchMode.externalNonBrowserApplication)) return;
    } catch (_) {}
  }
  await openExternal(null, url);
}
