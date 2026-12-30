import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';

/// يتحقق من الاتصال بالإنترنت؛ لو مفيش اتصال يعرض شاشة "حاول مرة أخرى"
/// فوق التطبيق (بدون فقد مكان المستخدم) ويرجع تلقائياً عند عودة الاتصال.
class OfflineGate extends StatefulWidget {
  final Widget child;
  const OfflineGate({super.key, required this.child});
  @override
  State<OfflineGate> createState() => _OfflineGateState();
}

class _OfflineGateState extends State<OfflineGate> with WidgetsBindingObserver {
  bool _offline = false;
  bool _checking = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _check(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check(silent: true);
  }

  Future<bool> _probe(String host) async {
    try {
      final r = await InternetAddress.lookup(host).timeout(const Duration(seconds: 3));
      return r.isNotEmpty && r.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _check({bool silent = false}) async {
    if (_checking) return;
    _checking = true;
    if (!silent && mounted) setState(() {});
    final results = await Future.wait([
      _probe('alhayattravels.com'),
      _probe('google.com'),
    ]);
    final online = results.any((e) => e);
    _checking = false;
    if (mounted) setState(() => _offline = !online);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      widget.child,
      if (_offline)
        Positioned.fill(
          child: _OfflineView(busy: _checking, onRetry: () => _check()),
        ),
    ]);
  }
}

class _OfflineView extends StatelessWidget {
  final bool busy;
  final VoidCallback onRetry;
  const _OfflineView({required this.busy, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Material(
      color: kNavy,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .06), shape: BoxShape.circle),
                child: const Icon(Icons.wifi_off_rounded, color: kGold, size: 46),
              ),
              const SizedBox(height: 24),
              Text(s.t('offline_title'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Text(s.t('offline_msg'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: .7), fontSize: 14.5, height: 1.5)),
              const SizedBox(height: 28),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: busy ? null : onRetry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGold,
                    foregroundColor: kNavy,
                    padding: const EdgeInsets.symmetric(horizontal: 36),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: kNavy))
                      : Text(s.t('retry'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
