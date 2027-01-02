import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../external.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';

/// لوحة ويب مدمجة (بلا شريط تطبيق) لعرض النتائج الحيّة داخل شاشة أصلية.
class WebPane extends StatefulWidget {
  const WebPane({super.key, required this.url, this.quiet = false});
  final Uri url;
  /// بلا مؤشر تحميل للتطبيق: يكتفى بمؤشر محرك البحث نفسه.
  final bool quiet;
  @override
  State<WebPane> createState() => _WebPaneState();
}

class _WebPaneState extends State<WebPane> {
  late final WebViewController _c;
  int _progress = 0;
  bool _failed = false;
  bool _shown = false;
  bool _loaded = false; // بعد أول تحميل للصفحة الحالية
  bool _sameSite(Uri u) {
    final h = u.host;
    return h == widget.url.host || h.endsWith('alhayattravels.com');
  }

  @override
  void initState() {
    super.initState();
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(kBg)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (r) async {
          final u = Uri.tryParse(r.url);
          if (u == null) return NavigationDecision.prevent;
          if (u.host == 'wa.me' || u.host == 'api.whatsapp.com') {
            try {
              await launchUrl(u, mode: LaunchMode.externalApplication);
            } catch (_) {}
            return NavigationDecision.prevent;
          }
          if (const ['http', 'https'].contains(u.scheme) && r.isMainFrame && _loaded && !_sameSite(u)) {
            // الحجز النهائي: خروج من التطبيق إلى الشريك (تطبيقه إن وُجد أو المتصفح)
            final h = u.host;
            final p = h.contains('aviasales') ? Partner.flights : (h.contains('stay22') ? Partner.hotels : (h.contains('getrentacar') ? Partner.cars : Partner.other));
            if (mounted) openBooking(context, u, partner: p);
            return NavigationDecision.prevent;
          }
          if (const ['http', 'https', 'about', 'data', 'blob'].contains(u.scheme)) return NavigationDecision.navigate;
          if (u.scheme == 'intent') {
            final m = RegExp(r'S\.browser_fallback_url=([^;]+)').firstMatch(r.url);
            final f = m == null ? null : Uri.tryParse(Uri.decodeComponent(m.group(1)!));
            if (f != null && f.scheme == 'https') _c.loadRequest(f);
          } else {
            try {
              await launchUrl(u, mode: LaunchMode.externalApplication);
            } catch (_) {}
          }
          return NavigationDecision.prevent;
        },
        onPageStarted: (_) {
          if (mounted) setState(() => _failed = false);
        },
        onProgress: (p) {
          if (p > 40) _restyle();
          if (widget.quiet && p >= 70 && !_shown) {
            _restyle().then((_) {
              if (mounted) setState(() => _shown = true);
            });
          }
          if (mounted) setState(() => _progress = p);
        },
        onPageFinished: (_) async {
          _loaded = true;
          await _restyle();
          await Future<void>.delayed(const Duration(milliseconds: 350));
          if (mounted) setState(() {
            _progress = 100;
            _shown = true;
          });
        },
        onWebResourceError: (e) {
          if (e.isForMainFrame == true && mounted) setState(() => _failed = true);
        },
      ));
    final platform = _c.platform;
    final cookies = WebViewCookieManager().platform;
    if (platform is AndroidWebViewController && cookies is AndroidWebViewCookieManager) {
      cookies.setAcceptThirdPartyCookies(platform, true);
    }
    _c.loadRequest(widget.url);
    Future<void>.delayed(const Duration(seconds: 9), () {
      if (mounted && !_shown) setState(() => _shown = true);
    });
  }

  @override
  void didUpdateWidget(WebPane old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _loaded = false;
      _c.loadRequest(widget.url);
    }
  }

  Future<void> _restyle() async {
    final url = await _c.currentUrl() ?? '';
    final h = Uri.tryParse(url)?.host ?? '';
    if (h != 'alhayattravels.com' && h != 'www.alhayattravels.com') return;
    if (!url.contains('results.html')) return;
    try {
      await _c.runJavaScript(
          "(function(){if(document.getElementById('alhApp')||!document.head)return;var s=document.createElement('style');s.id='alhApp';s.textContent='.rs-head,.rs-foot,#rsEdit,#rsFav,#rsSum,#rsStatus{display:none!important}';document.head.appendChild(s);"
          // حذف نص "ما زالت النتائج قيد التحميل" مع إبقاء أي تنبيه أو رابط آخر في المربع نفسه
          "function c(){var h=document.getElementById('rsHint');if(!h)return;var x=false;for(var i=h.childNodes.length-1;i>=0;i--){var n=h.childNodes[i];if(n.nodeType===3&&/ما زالت النتائج|Results are still|Sonuçlar hâlâ/.test(n.nodeValue)){h.removeChild(n);x=true}}if(x&&!h.textContent.trim())h.style.display='none'}"
          "new MutationObserver(c).observe(document.documentElement,{childList:true,subtree:true,characterData:true});c()})()");
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Stack(children: [
      WebViewWidget(controller: _c),
      // شاشة تحميل بهوية التطبيق بدل شريط المتصفح
      IgnorePointer(
        ignoring: _shown,
        child: AnimatedOpacity(
          opacity: _shown ? 0 : 1,
          duration: const Duration(milliseconds: 250),
          child: widget.quiet
              ? TickerMode(
                  enabled: !_shown,
                  child: const ColoredBox(
                    color: kBg,
                    child: SizedBox.expand(
                      child: SingleChildScrollView(
                        physics: NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.all(16),
                        child: ListSkeleton(count: 5, height: 112),
                      ),
                    ),
                  ),
                )
              : const BrandLoader(),
        ),
      ),
      if (_failed)
        Container(
          color: kBg,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const FaIcon(FontAwesomeIcons.triangleExclamation, color: kGold, size: 40),
            const SizedBox(height: 16),
            Text(s.t('load_error'), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            GoldButton(label: s.t('retry'), onPressed: () => _c.loadRequest(widget.url)),
          ]),
        ),
    ]);
  }
}

/// شاشة تحميل موحّدة بهوية التطبيق (تظهر بدل أي شريط تقدّم).
class BrandLoader extends StatelessWidget {
  const BrandLoader({super.key});
  @override
  Widget build(BuildContext context) => Container(
        color: kBg,
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Brand(size: 44, fontSize: 18),
          const SizedBox(height: 22),
          SizedBox(width: 120, child: LinearProgressIndicator(minHeight: 2, color: kGold, backgroundColor: kGold.withValues(alpha: .15), borderRadius: BorderRadius.circular(2))),
        ]),
      );
}

