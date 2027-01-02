import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../screens/auth_screens.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';

/// true إن كان المستخدم مسجلاً؛ وإلا تظهر نافذة تطلب تسجيل الدخول.
Future<bool> requireLogin(BuildContext context) async {
  final s = context.read<AppState>();
  if (s.signedIn) return true;
  final go = await goldSheet<bool>(
    context,
    Builder(
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const FaIcon(FontAwesomeIcons.solidBell, color: kGold, size: 34),
          const SizedBox(height: 14),
          Text(s.t('ux_login_needed'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, height: 1.7)),
          const SizedBox(height: 18),
          GoldButton(label: s.t('login'), onPressed: () => Navigator.pop(ctx, true)),
        ]),
      ),
    ),
  );
  if (go == true && context.mounted) {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }
  return s.auth.currentUser != null || s.signedIn;
}
