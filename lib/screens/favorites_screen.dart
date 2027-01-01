import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'auth_screens.dart';
import 'home_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    // العناصر القديمة من النسخة الأولى تحتوي o و d و dep أيضاً.
    final saved = s.saved.where((m) => m['o'] != null && m['d'] != null && m['dep'] != null).toList();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('nav_saved')), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (s.user == null)
          Panel(
            child: Column(children: [
              Text(s.t('login_to_sync'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.7)),
              const SizedBox(height: 12),
              GoldButton(label: s.t('login'), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()))),
            ]),
          ),
        if (s.user != null && s.alerts.isNotEmpty) ...[
          Text(s.t('ux_alerts'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 4),
          Text(s.t('ux_alerts_note'), style: const TextStyle(color: kMuted, fontSize: 11, height: 1.6)),
          const SizedBox(height: 10),
          for (final a in s.alerts) _AlertRow(key: ValueKey(AppState.searchId(a)), alert: a),
          const SizedBox(height: 12),
        ],
        if (saved.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Column(children: [
              const FaIcon(FontAwesomeIcons.heart, size: 44, color: kGold),
              const SizedBox(height: 14),
              Text(s.t('saved_empty'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.8)),
            ]),
          ),
        const SizedBox(height: 10),
        for (final r in saved)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SearchRow(
              search: r,
              trailing: IconButton(onPressed: () => s.toggleSaved(r), icon: const FaIcon(FontAwesomeIcons.solidHeart, size: 17, color: Color(0xFFF43F5E))),
            ),
          ),
      ]),
    );
  }
}

/// يقارن السعر المخزن الحالي بالسعر وقت تفعيل التنبيه.
class _AlertRow extends StatefulWidget {
  const _AlertRow({super.key, required this.alert});
  final Map<String, dynamic> alert;
  @override
  State<_AlertRow> createState() => _AlertRowState();
}

class _AlertRowState extends State<_AlertRow> {
  double? now;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final s = context.read<AppState>();
    final a = widget.alert;
    final dep = '${a['dep']}';
    if (dep.length < 10) return;
    try {
      final c = await s.api.calendar('${a['o']}', '${a['d']}', dep.substring(0, 7), '${a['cur']}', s.lang);
      if (mounted) setState(() => now = c[dep]);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final base = (widget.alert['base'] as num?)?.toDouble();
    final cur = '${widget.alert['cur']}';
    final n = now;
    var note = n == null ? '' : '${s.number(n)} $cur';
    if (n != null && base != null && n < base) note = '${s.t('ux_dropped')} ${s.number(base - n)} $cur';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SearchRow(
        search: widget.alert,
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(note, style: const TextStyle(color: kGold, fontSize: 11, fontWeight: FontWeight.w800)),
          IconButton(onPressed: () => s.removeAlert(widget.alert), icon: const FaIcon(FontAwesomeIcons.solidBell, size: 16, color: kGold)),
        ]),
      ),
    );
  }
}
