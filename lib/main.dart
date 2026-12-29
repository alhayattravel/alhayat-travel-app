import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'screens/explore_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/saved_screen.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'state/app_state.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = false;
  try {
    await Firebase.initializeApp(); // يقرأ google-services.json
    firebaseReady = true;
  } catch (e) {
    debugPrint('Firebase init failed: $e');
  }
  await initializeDateFormatting();
  final state = AppState(AuthService(firebaseReady), ApiService());
  await state.init();
  runApp(ChangeNotifierProvider.value(value: state, child: const AlhayatApp()));
}

ThemeData _theme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: kNavy,
    colorScheme: const ColorScheme.dark(primary: kGold, onPrimary: kNavy, secondary: kGold, surface: kCard),
    textTheme: GoogleFonts.cairoTextTheme(base.textTheme).apply(bodyColor: Colors.white, displayColor: Colors.white),
    appBarTheme: const AppBarTheme(backgroundColor: kNavy, foregroundColor: Colors.white, elevation: 0, centerTitle: false),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kNavy,
      hintStyle: const TextStyle(color: kMuted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kLine)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kLine)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kGold)),
    ),
    snackBarTheme: const SnackBarThemeData(backgroundColor: kCard, contentTextStyle: TextStyle(color: Colors.white)),
  );
}

class AlhayatApp extends StatelessWidget {
  const AlhayatApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return MaterialApp(
      title: 'ALHAYAT TRAVEL',
      debugShowCheckedModeBanner: false,
      theme: _theme(),
      locale: s.locale,
      supportedLocales: const [Locale('ar'), Locale('en'), Locale('tr')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const MainShell(),
    );
  }
}

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    const pages = [HomeScreen(), SavedScreen(), ExploreScreen(), ProfileScreen()];
    return Scaffold(
      body: IndexedStack(index: s.tabIndex, children: pages),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: kCard,
          indicatorColor: kGold,
          iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(color: st.contains(WidgetState.selected) ? kNavy : kMuted)),
          labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: st.contains(WidgetState.selected) ? kGold : kMuted)),
        ),
        child: NavigationBar(
          selectedIndex: s.tabIndex,
          onDestinationSelected: s.goTab,
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: s.t('nav_home')),
            NavigationDestination(icon: const Icon(Icons.star_border), selectedIcon: const Icon(Icons.star), label: s.t('nav_saved')),
            NavigationDestination(icon: const Icon(Icons.explore_outlined), selectedIcon: const Icon(Icons.explore), label: s.t('nav_explore')),
            NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: s.t('nav_profile')),
          ],
        ),
      ),
    );
  }
}
