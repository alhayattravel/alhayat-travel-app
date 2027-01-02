import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

const Color kBg = Color(0xFF0A1128);
const Color kNavy = Color(0xFF0A1128);
const Color kCard = Color(0xFF131C38);
const Color kField = Color(0xFF1A2546);
const Color kLine = Color(0xFF2A3760);
const Color kGold = Color(0xFFD4AF37);
const Color kSky = Color(0xFFD4AF37);
const Color kMuted = Color(0xFFA9B2C6);
const Color kEdge = Color(0x17FFFFFF); // حد رفيع شبه شفاف حول البطاقات

/// تلاشٍ مع انزلاق خفيف للأعلى.
class _FadeTransitions extends PageTransitionsBuilder {
  const _FadeTransitions();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) =>
      FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, .035), end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
          child: child,
        ),
      );
}

ThemeData appTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  OutlineInputBorder border(Color c) => OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c));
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
