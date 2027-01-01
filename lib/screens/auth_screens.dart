import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// رسالة مترجمة بلا أكواد تقنية.
String authMessage(AppState s, Object e) {
  if (e is AuthFailure) {
    return s.t(e.key == 'err_google_sha' || e.key == 'err_google_config' ? 'err_google' : e.key);
  }
  return s.t('err_generic');
}

/// "احصل على التجربة الكاملة": Google أو البريد الإلكتروني.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool busy = false;
  String? error;

  Future<void> _google() async {
    final s = context.read<AppState>();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final ok = await s.auth.signInGoogle();
      if (ok && mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = authMessage(s, e));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(leading: const CloseButton()),
      body: Center(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
          const Center(child: Brand(size: 56, fontSize: 20)),
          const SizedBox(height: 26),
          Text(s.t('ux_full_experience'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(s.t('login_to_sync'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.7)),
          const SizedBox(height: 30),
          GoldButton(label: s.t('google_continue'), icon: FontAwesomeIcons.google, loading: busy, onPressed: _google),
          const SizedBox(height: 12),
          GoldButton(
            label: s.t('ux_email_continue'),
            icon: FontAwesomeIcons.envelope,
            outlined: true,
            onPressed: busy
                ? null
                : () async {
                    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const EmailAuthScreen()));
                    if (ok == true && mounted) Navigator.pop(context);
                  },
          ),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 16), child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent))),
        ]),
      ),
    );
  }
}

class EmailAuthScreen extends StatefulWidget {
  const EmailAuthScreen({super.key});
  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool register = false, busy = false;
  String? error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = context.read<AppState>();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (register) {
        await s.auth.registerEmail(_name.text, _email.text, _pass.text);
      } else {
        await s.auth.signInEmail(_email.text, _pass.text);
      }
      if (mounted) Navigator.pop(context, true);
      return;
    } catch (e) {
      if (mounted) setState(() => error = authMessage(s, e));
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _reset() async {
    final s = context.read<AppState>();
    final email = _email.text.trim();
    if (!email.contains('@') || !s.auth.firebaseReady) {
      setState(() => error = s.t(s.auth.firebaseReady ? 'err_invalid_email' : 'auth_unavailable'));
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      await FirebaseAuth.instance.setLanguageCode(s.lang);
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      messenger.showSnackBar(SnackBar(content: Text(s.t('ux_reset_sent'))));
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = s.t(e.code == 'invalid-email' ? 'err_invalid_email' : 'err_generic'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t(register ? 'register' : 'login'))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        if (register) ...[
          TextField(controller: _name, decoration: InputDecoration(hintText: s.t('full_name'), prefixIcon: const Icon(Icons.person_outline, color: kGold))),
          const SizedBox(height: 10),
        ],
        TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(hintText: s.t('email'), prefixIcon: const Icon(Icons.mail_outline, color: kGold))),
        const SizedBox(height: 10),
        TextField(
            controller: _pass,
            obscureText: true,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(hintText: s.t('password'), prefixIcon: const Icon(Icons.lock_outline, color: kGold))),
        if (!register) Align(alignment: AlignmentDirectional.centerEnd, child: TextButton(onPressed: _reset, child: Text(s.t('ux_forgot')))),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600))),
        const SizedBox(height: 16),
        GoldButton(label: s.t(register ? 'register' : 'login'), loading: busy, onPressed: _submit),
        TextButton(
          onPressed: () => setState(() {
            register = !register;
            error = null;
          }),
          child: Text(s.t(register ? 'have_account' : 'no_account')),
        ),
      ]),
    );
  }
}
