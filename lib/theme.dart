import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFF1B2838);
  static const bgDeep = Color(0xFF0E141B);
  static const header = Color(0xFF171A21);
  static const card = Color(0xFF16202D);
  static const line = Color(0xFF2A475E);
  static const blue = Color(0xFF66C0F4);
  static const text = Color(0xFFC7D5E0);
  static const dim = Color(0xFF8F98A0);
  static const green = Color(0xFFBEEE11);
  static const greenBg = Color(0xFF4C6B22);
  static const red = Color(0xFFE5645A);
  static const amber = Color(0xFFF0B84D);
}

ThemeData buildTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary: C.blue,
      onPrimary: Colors.black,
      secondary: C.green,
      surface: C.card,
      onSurface: C.text,
    ),
    scaffoldBackgroundColor: C.bg,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.text, displayColor: Colors.white),
    appBarTheme: const AppBarTheme(
      backgroundColor: C.header,
      elevation: 0,
      titleTextStyle:
          TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.header,
      indicatorColor: C.line,
      height: 64,
      labelTextStyle:
          const WidgetStatePropertyAll(TextStyle(fontSize: 12, color: C.text)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.line,
      contentTextStyle: TextStyle(color: Colors.white),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? C.green : C.dim),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? C.greenBg : C.line),
    ),
  );
}
