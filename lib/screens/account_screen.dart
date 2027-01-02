import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../external.dart';
import '../links.dart';
import '../services/push_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'auth_screens.dart';
import 'discover_screens.dart';
import 'tabs_screens.dart';

const String kAppVersion = '3.0.1';

Widget _row(IconData icon, String title, VoidCallback onTap, {String? value, Color color = kGold}) => ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      trailing: value != null ? Text(value, style: const TextStyle(color: kMuted)) : const Icon(Icons.chevron_right, color: kMuted),
      onTap: onTap,
    );

Widget _group(List<Widget> children) => Panel(padding: const EdgeInsets.symmetric(vertical: 4), child: Column(children: children));

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.user;
    final name = u?.displayName ?? s.session?.name ?? '';
    final label = name.isNotEmpty ? name : (u?.email ?? s.session?.email ?? '');
    return Scaffold(
      appBar: AppBar(title: Text(s.t('nav_profile')), actions: const [HeaderActions()]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (!s.signedIn)
          GoldButton(label: s.t('ux_sign_cta'), onPressed: () => push(context, const LoginScreen()))
        else
          Column(children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: kGold,
              foregroundImage: u?.photoURL == null ? null : NetworkImage(u!.photoURL!),
              child: Text(label.isEmpty ? '?' : label.characters.first.toUpperCase(), style: const TextStyle(color: kNavy, fontSize: 28, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 10),
            Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          ]),
        const SizedBox(height: 18),
        _group([
          _row(Icons.person_outline, s.t('ux_your_data'), () => push(context, u == null ? const LoginScreen() : const DataScreen())),
          _row(Icons.settings_outlined, s.t('ux_settings'), () => push(context, const SettingsScreen())),
          _row(Icons.help_outline, s.t('ux_support'), () => push(context, const SupportScreen())),
          // جلسة محفوظة دون اتصال بالحساب بعد: يبقى الخروج متاحاً
          if (u == null && s.signedIn)
            _row(Icons.logout, s.t('logout'), () async {
              await s.auth.signOut();
              await s.endSession();
            }),
        ]),
        if (u != null) ...[
          const SizedBox(height: 20),
          Text(s.t('ux_read'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Row(children: [
            for (final p in const [('how-it-works', 'how_title', Icons.route), ('why-us', 'why_us', Icons.verified_outlined)])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Panel(
                    onTap: () => push(context, PageScreen(slug: p.$1, title: s.t(p.$2))),
                    child: SizedBox(
                      height: 70,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Icon(p.$3, color: kGold),
                        Text(s.t(p.$2), maxLines: 2, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ],
      ]),
    );
  }
}

/// بياناتك: معلومات الدخول وإدارة الحساب.
class DataScreen extends StatefulWidget {
  const DataScreen({super.key});
  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  bool busy = false;

  Future<void> _delete() async {
    final s = context.read<AppState>();
    final pw = TextEditingController();
    final needPw = s.auth.usesPassword;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kCard,
        title: Text(s.t('delete_account')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(s.t('delete_warn'), style: const TextStyle(color: kMuted, height: 1.6)),
          if (needPw) ...[
            const SizedBox(height: 12),
            TextField(controller: pw, obscureText: true, decoration: InputDecoration(hintText: s.t('password'))),
          ],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('delete_confirm'), style: const TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => busy = true);
    try {
      await s.auth.deleteAccount(password: pw.text);
      await s.endSession();
      s.clearLocal();
      messenger.showSnackBar(SnackBar(content: Text(s.t('deleted_ok'))));
      nav.pop();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authMessage(s, e))));
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.user;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('ux_your_data'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (u != null) ...[
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('ux_login_info'), style: const TextStyle(color: kGold, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(u.email ?? '', textDirection: TextDirection.ltr),
              Text(s.auth.usesPassword ? s.t('email') : 'Google', style: const TextStyle(color: kMuted, fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 14),
          _group([
            _row(Icons.logout, s.t('logout'), () async {
              final nav = Navigator.of(context);
              await s.auth.signOut();
              await s.endSession();
              nav.pop();
            }),
            _row(Icons.delete_outline, s.t('delete_account'), () {
              if (!busy) _delete();
            }, color: Colors.redAccent),
          ]),
          if (busy) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(color: kGold))),
        ],
      ]),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool pushOn = true;

  @override
  void initState() {
    super.initState();
    PushService.enabled().then((v) {
      if (mounted) setState(() => pushOn = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('ux_settings'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _group([
          _row(Icons.payments_outlined, s.t('currency'), () async {
            final c = await pickCurrency(context);
            if (c != null) s.setCurrency(c);
          }, value: s.currency),
          _row(Icons.public, s.t('ux_region'), () async {
            final a = await pickAirport(context);
            if (a != null) s.setOrigin(a);
          }, value: s.cityName(s.originCode)),
          ListTile(
            leading: const Icon(Icons.language, color: kGold),
            title: Text(s.t('language'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            trailing: DropdownButton<String>(
              value: s.lang,
              dropdownColor: kCard,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: 'ar', child: Text('العربية')),
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'tr', child: Text('Türkçe')),
              ],
              onChanged: (v) => s.setLang(v ?? s.lang),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        _group([
          SwitchListTile(
            activeTrackColor: kGold,
            title: Text(s.t('ux_marketing'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            value: pushOn,
            onChanged: (v) {
              setState(() => pushOn = v);
              PushService.setEnabled(v, s.lang);
            },
          ),
          _row(Icons.cleaning_services_outlined, s.t('ux_clear_history'), () {
            s.clearRecents();
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('ux_cleared'))));
          }),
        ]),
      ]),
    );
  }
}

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    void page(String slug, String key) => push(context, PageScreen(slug: slug, title: s.t(key)));
    return Scaffold(
      appBar: AppBar(title: Text(s.t('ux_support'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _group([
          _row(Icons.help_outline, s.t('ux_help'), () => page('contact', 'contact')),
          _row(Icons.chat_outlined, s.t('contact_whatsapp'), () => openExternal(context, Links.wa())),
          _row(Icons.article_outlined, s.t('articles'), () => push(context, const ArticlesScreen())),
          _row(Icons.star_outline, s.t('ux_rate'), () => openExternal(context, Uri.parse('https://play.google.com/store/apps/details?id=com.alhayattravels.app'))),
          _row(Icons.privacy_tip_outlined, s.t('privacy'), () => page('privacy', 'privacy')),
          _row(Icons.description_outlined, s.t('terms'), () => page('terms', 'terms')),
          _row(Icons.cookie_outlined, s.t('cookies'), () => page('cookies', 'cookies')),
          _row(Icons.replay, s.t('refunds'), () => page('refunds', 'refunds')),
          _row(Icons.info_outline, s.t('about'), () => page('about', 'about')),
          _row(Icons.code, s.t('ux_licenses'), () => showLicensePage(context: context, applicationName: 'ALHAYAT TRAVEL', applicationVersion: kAppVersion)),
          _row(Icons.accessibility_new, s.t('ux_access'), () {
            showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: kCard,
                title: Text(s.t('ux_access')),
                content: Text(s.t('ux_access_body'), style: const TextStyle(height: 1.8)),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.t('done')))],
              ),
            );
          }),
        ]),
        const SizedBox(height: 24),
        const Center(child: Brand()),
        const SizedBox(height: 6),
        const Center(child: Text('v$kAppVersion', textDirection: TextDirection.ltr, style: TextStyle(color: kMuted, fontSize: 12))),
      ]),
    );
  }
}
