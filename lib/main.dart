import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'screens/account_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/home_screen.dart';
import 'external.dart';
import 'screens/drops_screen.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/push_service.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'widgets/offline_gate.dart';

final navigatorKey = GlobalKey<NavigatorState>();
final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

/// شاشة البداية بالشعار أثناء التهيئة.
class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  AppState? state;
  bool firebaseReady = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final minimum = Future<void>.delayed(const Duration(milliseconds: 1200));
    try {
      await Firebase.initializeApp();
      firebaseReady = true;
    } catch (e) {
      debugPrint('Firebase init failed: $e');
    }
    await initializeDateFormatting();
    final s = AppState(AuthService(firebaseReady), ApiService());
    await s.init();
    await minimum;
    if (!mounted) return;
    setState(() => state = s);
    if (firebaseReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        PushService.init(
          messenger: messengerKey,
          lang: s.lang,
          openLabel: s.t('open'),
          open: (url, title) => openExternal(null, url),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = state;
    if (s == null) {
      return MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(), home: const _Splash());
    }
    return ChangeNotifierProvider.value(value: s, child: const AlhayatApp());
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kNavy,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset('assets/logo.png', width: 140, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
            const SizedBox(height: 18),
            const Text('ALHAYAT TRAVEL', style: TextStyle(color: kGold, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 1)),
            const SizedBox(height: 28),
            const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5, color: kGold)),
          ]),
        ),
      );
}

class AlhayatApp extends StatelessWidget {
  const AlhayatApp({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.select<AppState, String>((s) => s.lang);
    return MaterialApp(
      title: 'ALHAYAT TRAVEL',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: messengerKey,
      theme: appTheme(),
      locale: Locale(lang),
      supportedLocales: const [Locale('ar'), Locale('en'), Locale('tr')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      scrollBehavior: const _AppScroll(),
      builder: (context, child) => OfflineGate(child: child ?? const SizedBox.shrink()),
      home: const MainShell(),
    );
  }
}

/// سلوك تمرير نظامي: بلا وهج Android، ارتداد خفيف.
class _AppScroll extends MaterialScrollBehavior {
  const _AppScroll();
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final Set<int> visited = {0};

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final i = s.tabIndex;
    visited.add(i);
    Widget page(int k) {
      if (!visited.contains(k)) return const SizedBox.shrink(); // تحميل كسول
      return switch (k) {
        0 => const HomeScreen(),
        1 => const DropsScreen(),
        2 => const FavoritesScreen(),
        _ => const AccountScreen(),
      };
    }

    NavigationDestination item(IconData icon, String key) =>
        NavigationDestination(icon: FaIcon(icon, size: 19, color: kMuted), selectedIcon: FaIcon(icon, size: 19, color: kNavy), label: s.t(key));

    return Scaffold(
      body: IndexedStack(index: i, children: [for (var k = 0; k < 4; k++) page(k)]),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: kBg,
          indicatorColor: kGold,
          height: 68,
          labelTextStyle: WidgetStateProperty.resolveWith(
              (st) => TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: st.contains(WidgetState.selected) ? kGold : kMuted)),
        ),
        child: NavigationBar(
          selectedIndex: i,
          onDestinationSelected: (k) {
            HapticFeedback.lightImpact();
            s.goTab(k);
          },
          destinations: [
            item(FontAwesomeIcons.house, 'nav_home'),
            item(FontAwesomeIcons.tags, 'ux_drops'),
            item(FontAwesomeIcons.heart, 'nav_saved'),
            item(FontAwesomeIcons.user, 'nav_profile'),
          ],
        ),
      ),
    );
  }
}
