import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../links.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

void openWeb(BuildContext context, Uri url, String title) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => WebScreen(url: url, title: title)));
}

/// المتصفح الداخلي بشريط التطبيق الكحلي والذهبي. كل الحجز يتم داخله.
class WebScreen extends StatefulWidget {
  const WebScreen({super.key, required this.title, this.url, this.search, this.sitePage, this.embedded = false});
  final String title;
  final Uri? url;
  final Map<String, dynamic>? search;
  final String? sitePage; // صفحة داخل index.html مثل drops أو articles
  final bool embedded; // داخل تبويب سفلي
  @override
  State<WebScreen> createState() => _WebScreenState();
}

class _WebScreenState extends State<WebScreen> {
  late final WebViewController _c;
  int _progress = 0;
  bool _failed = false;
  bool _synced = false;
  String _key = '';

  Uri _target(AppState s) {
    if (widget.search != null) return Links.flightResults(widget.search!, s.currency, s.lang);
    return widget.url ?? Links.siteSection();
  }

  @override
  void initState() {
    super.initState();
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(kBg)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: _navigate,
        onPageStarted: (_) {
          if (mounted) setState(() => _failed = false);
        },
        onProgress: (p) {
          if (p > 40) _restyle();
          if (mounted) setState(() => _progress = p);
        },
        onPageFinished: _finished,
        onWebResourceError: (e) {
          if (e.isForMainFrame == true && mounted) setState(() => _failed = true);
        },
      ));
    final platform = _c.platform;
    final cookies = WebViewCookieManager().platform;
    // ضروري لإطارات الشركاء (تتبّع العمولة وجلسات الحجز).
    if (platform is AndroidWebViewController && cookies is AndroidWebViewCookieManager) {
      cookies.setAcceptThirdPartyCookies(platform, true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = Provider.of<AppState>(context);
    final key = '${s.lang}|${s.currency}';
    if (key != _key) {
      _key = key;
      _synced = false;
      _c.loadRequest(_target(s));
    }
  }

  Future<NavigationDecision> _navigate(NavigationRequest r) async {
    final u = Uri.tryParse(r.url);
    if (u == null) return NavigationDecision.prevent;
    final external = u.host == 'wa.me' || u.host == 'api.whatsapp.com';
    if (!external && (u.scheme == 'http' || u.scheme == 'https' || u.scheme == 'about' || u.scheme == 'data' || u.scheme == 'blob')) {
      return NavigationDecision.navigate;
    }
    if (const ['https', 'tel', 'mailto', 'whatsapp', 'market'].contains(u.scheme)) {
      try {
        await launchUrl(u, mode: LaunchMode.externalApplication);
      } catch (_) {}
    } else if (u.scheme == 'intent') {
      final m = RegExp(r'S\.browser_fallback_url=([^;]+)').firstMatch(r.url);
      if (m != null) {
        final f = Uri.tryParse(Uri.decodeComponent(m.group(1)!));
        if (f != null && f.scheme == 'https') _c.loadRequest(f);
      }
    }
    return NavigationDecision.prevent;
  }

  bool _ours(String url) {
    final h = Uri.tryParse(url)?.host ?? '';
    return h == 'alhayattravels.com' || h == 'www.alhayattravels.com';
  }

  /// إخفاء هيدر وفوتر الموقع لأن شريط التطبيق يحلّ محلهما.
  Future<void> _restyle() async {
    final url = await _c.currentUrl() ?? '';
    if (!_ours(url)) return;
    final path = Uri.parse(url).path;
    String css = '';
    if (path.endsWith('results.html')) css = '.rs-head,.rs-foot,#rsEdit,#rsFav{display:none!important}';
    if (widget.sitePage != null) css = 'header,footer,body nav.fixed{display:none!important}';
    if (css.isEmpty) return;
    try {
      await _c.runJavaScript(
          "(function(){if(document.getElementById('alhApp')||!document.head)return;var s=document.createElement('style');s.id='alhApp';s.textContent=${jsonEncode(css)};document.head.appendChild(s)})()");
    } catch (_) {}
  }

  Future<void> _finished(String url) async {
    if (mounted) setState(() => _progress = 100);
    if (!_ours(url)) return;
    await _restyle();
    if (!mounted) return;
    final s = context.read<AppState>();
    final page = widget.sitePage;
    if (page == null) return;
    try {
      // مزامنة لغة وعملة التطبيق مع صفحات الموقع (localStorage) ثم إعادة تحميل مرة واحدة.
      final lang = jsonEncode(s.lang), cur = jsonEncode(s.currency.toLowerCase());
      if (!_synced) {
        _synced = true;
        await _c.runJavaScript("localStorage.setItem('alh_lang',$lang);localStorage.setItem('alh_cur',$cur);location.reload()");
        return;
      }
      await _c.runJavaScript("if(typeof navigateTo==='function')navigateTo(${jsonEncode(page)})");
    } catch (_) {}
  }

  Future<void> _back() async {
    if (await _c.canGoBack()) {
      await _c.goBack();
    } else if (mounted && !widget.embedded) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final search = widget.search;
    final body = Stack(children: [
      WebViewWidget(controller: _c),
      if (_progress < 100) LinearProgressIndicator(value: _progress / 100, color: kGold, backgroundColor: Colors.transparent, minHeight: 3),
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
            GoldButton(label: s.t('retry'), onPressed: () => _c.loadRequest(_target(s))),
          ]),
        ),
    ]);
    final scaffold = Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: widget.embedded ? null : IconButton(icon: const Icon(Icons.close, color: kGold), onPressed: () => Navigator.pop(context)),
        titleSpacing: widget.embedded ? 16 : 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Brand(size: 22, fontSize: 13),
          Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: kMuted)),
        ]),
        actions: [
          IconButton(tooltip: s.t('back'), icon: const BackButtonIcon(), onPressed: _back),
          if (search != null)
            IconButton(
              tooltip: s.t('save'),
              icon: FaIcon(s.isSaved(search) ? FontAwesomeIcons.solidHeart : FontAwesomeIcons.heart, size: 18, color: const Color(0xFFF43F5E)),
              onPressed: () => s.toggleSaved(search),
            ),
          PopupMenuButton<String>(
            color: kNavy,
            onSelected: (v) async {
              if (v == 'reload') _c.reload();
              if (v == 'chrome') {
                final u = Uri.tryParse(await _c.currentUrl() ?? '');
                if (u != null) await launchUrl(u, mode: LaunchMode.externalApplication);
              }
              if (v == 'currency' && context.mounted) {
                final c = await pickCurrency(context);
                if (c != null) s.setCurrency(c);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'reload', child: Text(s.t('retry'))),
              if (search != null) PopupMenuItem(value: 'currency', child: Text('${s.t('currency')}: ${s.currency}')),
              PopupMenuItem(value: 'chrome', child: Text(s.t('open_chrome'))),
            ],
          ),
        ],
      ),
      body: SafeArea(top: false, child: body),
    );
    if (widget.embedded) return scaffold;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: scaffold,
    );
  }
}

/// لوحة ويب مدمجة (بلا شريط تطبيق) لعرض النتائج الحيّة داخل شاشة أصلية.
class WebPane extends StatefulWidget {
  const WebPane({super.key, required this.url});
  final Uri url;
  @override
  State<WebPane> createState() => _WebPaneState();
}

class _WebPaneState extends State<WebPane> {
  late final WebViewController _c;
  int _progress = 0;
  bool _failed = false;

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
          if (mounted) setState(() => _progress = p);
        },
        onPageFinished: (_) {
          _restyle();
          if (mounted) setState(() => _progress = 100);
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
  }

  @override
  void didUpdateWidget(WebPane old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _c.loadRequest(widget.url);
  }

  Future<void> _restyle() async {
    final url = await _c.currentUrl() ?? '';
    final h = Uri.tryParse(url)?.host ?? '';
    if (h != 'alhayattravels.com' && h != 'www.alhayattravels.com') return;
    if (!url.contains('results.html')) return;
    try {
      await _c.runJavaScript(
          "(function(){if(document.getElementById('alhApp')||!document.head)return;var s=document.createElement('style');s.id='alhApp';s.textContent='.rs-head,.rs-foot,#rsEdit,#rsFav{display:none!important}';document.head.appendChild(s)})()");
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Stack(children: [
      WebViewWidget(controller: _c),
      if (_progress < 100) LinearProgressIndicator(value: _progress / 100, color: kGold, backgroundColor: Colors.transparent, minHeight: 3),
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
