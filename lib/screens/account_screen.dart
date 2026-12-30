import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../links.dart';
import '../services/auth_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../external.dart';
import 'discover_screens.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f) async {
    final s = context.read<AppState>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.detail == null ? s.t(e.key) : '${s.t(e.key)}\n[${e.detail}]');
    } catch (e) {
      if (mounted) setState(() => _error = '${s.t('err_generic')}\n[$e]');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteDialog(AppState s) async {
    final pw = TextEditingController();
    final needPw = s.auth.usesPassword;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: kCard,
          title: Text(s.t('delete_account'), style: const TextStyle(color: Colors.white)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(s.t('delete_warn'), style: const TextStyle(color: kMuted, height: 1.6)),
            if (needPw) ...[
              const SizedBox(height: 12),
              TextField(controller: pw, obscureText: true, style: const TextStyle(color: Colors.white), decoration: InputDecoration(hintText: s.t('password'))),
            ],
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('delete_confirm'), style: const TextStyle(color: Colors.redAccent))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _run(() async {
      await s.auth.deleteAccount(password: pw.text);
      s.clearLocal();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('deleted_ok'))));
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.user;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('nav_profile')), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (u == null) _authCard(s) else _userCard(s),
        const SizedBox(height: 16),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(children: [
            for (final p in const [
              ('about', 'about'),
              ('how-it-works', 'how_title'),
              ('why-us', 'why_us'),
              ('contact', 'contact'),
              ('privacy', 'privacy'),
              ('terms', 'terms'),
              ('cookies', 'cookies'),
              ('refunds', 'refunds'),
            ])
              _link(Icons.chevron_right, s.t(p.$2), () => push(context, PageScreen(slug: p.$1, title: s.t(p.$2)))),
            _link(Icons.chat_outlined, s.t('contact_whatsapp'), () => openExternal(context, Links.wa())),
          ]),
        ),
        if (u != null) ...[
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: _busy ? null : () => _deleteDialog(s),
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            label: Text(s.t('delete_account'), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w800)),
          ),
        ],
        const SizedBox(height: 12),
        const Center(child: Text('ALHAYAT TRAVEL • v2.0.0', style: TextStyle(color: kMuted, fontSize: 12))),
      ]),
    );
  }

  Widget _link(IconData i, String t, VoidCallback f) => ListTile(
        leading: Icon(i, color: kGold),
        title: Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        dense: true,
        onTap: f,
      );

  Widget _userCard(AppState s) {
    final u = s.user!;
    return Panel(
      child: Column(children: [
        const CircleAvatar(radius: 32, backgroundColor: kField, child: Icon(Icons.person, color: kGold, size: 34)),
        const SizedBox(height: 10),
        Text('${s.t('welcome')}${(u.displayName ?? '').isNotEmpty ? ', ${u.displayName}' : ''}', style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(u.email ?? '', style: const TextStyle(color: kMuted)),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.redAccent))),
        const SizedBox(height: 14),
        GoldButton(label: s.t('logout'), outlined: true, icon: Icons.logout, onPressed: () => _run(() => s.auth.signOut())),
      ]),
    );
  }

  Widget _authCard(AppState s) {
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(_register ? s.t('register') : s.t('login'), style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(s.t('login_to_sync'), style: const TextStyle(color: kMuted, height: 1.6, fontSize: 13)),
        const SizedBox(height: 14),
        if (_register) ...[
          TextField(controller: _name, style: const TextStyle(color: Colors.white), decoration: InputDecoration(hintText: s.t('full_name'), prefixIcon: const Icon(Icons.person_outline, color: kGold))),
          const SizedBox(height: 10),
        ],
        TextField(controller: _email, keyboardType: TextInputType.emailAddress, textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white), decoration: InputDecoration(hintText: s.t('email'), prefixIcon: const Icon(Icons.mail_outline, color: kGold))),
        const SizedBox(height: 10),
        TextField(controller: _pass, obscureText: true, textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white), decoration: InputDecoration(hintText: s.t('password'), prefixIcon: const Icon(Icons.lock_outline, color: kGold))),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: SelectableText(_error!, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600))),
        const SizedBox(height: 14),
        GoldButton(
          label: _register ? s.t('register') : s.t('login'),
          loading: _busy,
          onPressed: () => _run(() => _register ? s.auth.registerEmail(_name.text, _email.text, _pass.text) : s.auth.signInEmail(_email.text, _pass.text)),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Expanded(child: Divider(color: kLine)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text(s.t('or'), style: const TextStyle(color: kMuted))),
          const Expanded(child: Divider(color: kLine)),
        ]),
        const SizedBox(height: 12),
        GoldButton(label: s.t('google_continue'), outlined: true, icon: FontAwesomeIcons.google, onPressed: _busy ? null : () => _run(() async {
              await s.auth.signInGoogle();
            })),
        TextButton(
          onPressed: () => setState(() {
            _register = !_register;
            _error = null;
          }),
          child: Text(_register ? s.t('have_account') : s.t('no_account'), style: const TextStyle(color: kGold, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}
