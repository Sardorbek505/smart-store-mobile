import 'package:material_ui/material_ui.dart';

/// Правило цвета: один цвет — один смысл.
class C {
  static const bg = Color(0xFFF1F3F8); // серый с синевой значка
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF131722);
  static const muted = Color(0xFF5C6270);
  static const line = Color(0xFFE1E4EC);
  static const blue = Color(0xFF4057D9); // действие и главная сумма экрана
  static const blueSoft = Color(0xFFE8EBFB); // только то, что можно нажать
  static const bar = Color(0xFFCBD1E1); // невыбранные столбики графика
  static const green = Color(0xFF15834F); // только оплата и успех
  static const amber = Color(0xFF8F5B00); // внимание
  static const red = Color(0xFFC0362C); // ошибка
  static const onBlueMuted = Color(0xFFE3E7FA); // пояснения на синем
  static const onBlueTrack = Color(0x40FFFFFF); // дорожка дуги на синем
  static const scrim = Color(0x99131722); // затемнение под чеком
  static const glass = Color(0xB3131722); // плашка поверх камеры
  static const shadow = Color(0x33131722); // тень того, что приподнято
}

const radiusS = 12.0;
const radiusL = 18.0; // карточки и диалоги
const radiusSheet = 28.0; // верх нижней шторки
const radiusPill = 30.0; // переключатель-таблетка
const radiusSlot = 5.0; // щель, из которой выходит чек

// Размеры шрифта вне шкалы: по одному на особое место.
const keyFont = 24.0; // цифры клавиатуры
const flyFont = 20.0; // буква в летящем кружке
const logoFont = 30.0; // название на заставке
const fontName = 'Golos';

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.blue).copyWith(
    primary: C.blue,
    surface: C.card,
    onSurface: C.ink,
    error: C.red,
    secondaryContainer: C.blueSoft,
    onSecondaryContainer: C.blue,
    onSurfaceVariant: C.muted,
    outline: const Color(0xFFB7BDCB),
    outlineVariant: C.line,
    // Иначе Material подмешивает сиреневый в диалоги, меню и переключатели.
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: C.card,
    surfaceContainerLow: C.card,
    surfaceContainer: C.card,
    surfaceContainerHigh: C.card,
    surfaceContainerHighest: C.line,
    inverseSurface: C.ink,
    onInverseSurface: Colors.white,
  );
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(radiusS),
    borderSide: BorderSide(color: color),
  );
  const buttonText = TextStyle(
    fontFamily: fontName,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: fontName,
    scaffoldBackgroundColor: C.bg,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: const StadiumBorder(),
        textStyle: buttonText,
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(radiusSheet)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.ink,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusS),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: C.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusL),
      ),
      titleTextStyle: headStyle.copyWith(fontFamily: fontName, color: C.ink),
    ),
    sliderTheme: const SliderThemeData(inactiveTrackColor: C.line),
  );
}

/// Знак тенге тише цифр: глаз сразу берёт число.
TextStyle currencyStyle(TextStyle style) => style.copyWith(
  fontWeight: FontWeight.w500,
  color: style.color == Colors.white ? C.onBlueMuted : C.muted,
);

// Шкала шрифта Golos. Других размеров в приложении нет, кроме клавиш
// цифровой клавиатуры и буквы в летящем кружке.
const _digits = [FontFeature.tabularFigures()]; // цифры одной ширины

/// Главная сумма экрана.
const bigMoney = TextStyle(
  fontSize: 44,
  fontWeight: FontWeight.w800,
  letterSpacing: -1.5,
  fontFeatures: _digits,
);
const midMoney = 32.0; // сумма внутри карточки

/// Название экрана.
const titleStyle = TextStyle(
  fontSize: 28,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.5,
);

/// Заголовок шторки и диалога, цена товара.
const headStyle = TextStyle(
  fontSize: 18,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.2,
  fontFeatures: _digits,
);
const priceStyle = headStyle;

const itemFont = 15.0;

/// Название строки, кнопки, заголовок раздела.
const itemStyle = TextStyle(
  fontSize: itemFont,
  fontWeight: FontWeight.w600,
  height: 1.35,
);

/// Пояснения.
const hintStyle = TextStyle(fontSize: 14, color: C.muted, height: 1.35);

/// Подписи под значками и столбиками.
const captionStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);
