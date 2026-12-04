import 'package:material_ui/material_ui.dart';

/// Правило цвета: один цвет — один смысл.
class C {
  static const bg = Color(0xFFF5F5F7);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF15161A);
  static const muted = Color(0xFF6E727C);
  static const line = Color(0xFFE6E7EB);
  static const blue = Color(0xFF3D5AE0); // действие
  static const blueSoft = Color(0xFFE9EDFD);
  static const green = Color(0xFF15834F); // только оплата и успех
  static const amber = Color(0xFF9A6200); // внимание
  static const amberSoft = Color(0xFFFFF1D6);
  static const red = Color(0xFFC0362C); // ошибка
}

const radiusS = 12.0;
const radiusL = 20.0;

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.blue).copyWith(
    primary: C.blue,
    surface: C.card,
    onSurface: C.ink,
    error: C.red,
    secondaryContainer: C.blueSoft,
    onSecondaryContainer: C.blue,
  );
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(radiusS),
    borderSide: BorderSide(color: color),
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: C.bg,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card,
      border: border(C.line),
      enabledBorder: border(C.line),
      focusedBorder: border(C.blue),
      hintStyle: const TextStyle(color: C.muted),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

const titleStyle = TextStyle(
  fontSize: 28,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.6,
);
const bigMoney = TextStyle(
  fontSize: 44,
  fontWeight: FontWeight.w700,
  letterSpacing: -1.4,
  fontFeatures: [FontFeature.tabularFigures()],
);
const itemStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
const hintStyle = TextStyle(fontSize: 13, color: C.muted);
