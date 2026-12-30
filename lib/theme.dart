import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

const Color kBg = Color(0xFF070D1E);
const Color kNavy = Color(0xFF0A1128);
const Color kCard = Color(0xFF0D1527);
const Color kField = Color(0xFF111A36);
const Color kLine = Color(0xFF24304D);
const Color kGold = Color(0xFFD4AF37);
const Color kSky = Color(0xFF38BDF8);
const Color kMuted = Color(0xFF94A3B8);

class _FadeTransitions extends PageTransitionsBuilder {
  const _FadeTransitions();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) =>
      FadeTransition(opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut), child: child);
}

ThemeData appTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  OutlineInputBorder border(Color c) => OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c));
  return base.copyWith(
    scaffoldBackgroundColor: kBg,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: _FadeTransitions(),
      TargetPlatform.iOS: _FadeTransitions(),
    }),
    colorScheme: const ColorScheme.dark(primary: kGold, onPrimary: kNavy, secondary: kGold, onSecondary: kNavy, surface: kNavy, onSurface: Colors.white),
    textTheme: GoogleFonts.cairoTextTheme(base.textTheme).apply(bodyColor: Colors.white, displayColor: Colors.white),
    appBarTheme: const AppBarTheme(
      backgroundColor: kNavy,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.light, systemNavigationBarColor: kNavy, systemNavigationBarIconBrightness: Brightness.light),
    ),
    splashFactory: InkSparkle.splashFactory,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kField,
      hintStyle: const TextStyle(color: kMuted),
      border: border(kLine),
      enabledBorder: border(kLine),
      focusedBorder: border(kGold),
    ),
    snackBarTheme: const SnackBarThemeData(backgroundColor: kField, contentTextStyle: TextStyle(color: Colors.white)),
  );
}
