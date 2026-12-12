import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AvantikaAppearance {
  AvantikaAppearance._();
  static int themeIndex = 0;
  static int accentIndex = 0;
  static int textIndex = 0;
  static int textSizeIndex = 1;

  static const themeNames = ['Dark', 'Midnight', 'Pure Black', 'Light'];
  static const accentNames = ['Cyan', 'Purple', 'Pink', 'Ocean', 'Green', 'Amber', 'Red'];
  static const textNames = ['Automatic', 'White', 'Soft', 'Accent'];
  static const accents = [
    Color(0xFF62EAF5), Color(0xFFB18CFF), Color(0xFFFF648D),
    Color(0xFF70D8FF), Color(0xFF65D6A2), Color(0xFFFFC46B), Color(0xFFFF647C),
  ];
  static const textSizes = ['Small', 'Medium', 'Large'];

  static Color get accent => accents[accentIndex.clamp(0, accents.length - 1)];
  static bool get light => themeIndex == 3;
  static Color get background => light ? const Color(0xFFF2F5FA) :
      themeIndex == 2 ? const Color(0xFF000000) :
      themeIndex == 1 ? const Color(0xFF090B18) : const Color(0xFF080D1B);
  static Color get surface => light ? const Color(0xFFE5EBF4) :
      themeIndex == 2 ? const Color(0xFF101014) : const Color(0xFF17243B);
  static Color get text => textIndex == 1 ? const Color(0xFFFFFFFF) :
      textIndex == 2 ? const Color(0xFFB8C2D2) :
      textIndex == 3 ? accent :
      light ? const Color(0xFF172033) : const Color(0xFFF4F7FF);
  static Color get mutedText => light ? const Color(0xFF596579) : const Color(0xFF9AA8BC);
  static double get textScale => const [0.9, 1.0, 1.15][textSizeIndex.clamp(0, 2)];

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    themeIndex = (p.getInt('avantika_theme') ?? 0).clamp(0, 3);
    accentIndex = (p.getInt('avantika_accent') ?? 0).clamp(0, accents.length - 1);
    textIndex = (p.getInt('avantika_text_color') ?? 0).clamp(0, 3);
    textSizeIndex = (p.getInt('avantika_text_size') ?? 1).clamp(0, 2);
  }

  static Future<void> setValue(String key, int value) async {
    final p = await SharedPreferences.getInstance();
    switch (key) {
      case 'theme': themeIndex = value.clamp(0, 3); await p.setInt('avantika_theme', themeIndex); break;
      case 'accent': accentIndex = value.clamp(0, accents.length - 1); await p.setInt('avantika_accent', accentIndex); break;
      case 'text': textIndex = value.clamp(0, 3); await p.setInt('avantika_text_color', textIndex); break;
      case 'size': textSizeIndex = value.clamp(0, 2); await p.setInt('avantika_text_size', textSizeIndex); break;
    }
  }

  static ThemeData theme() {
    final brightness = light ? Brightness.light : Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness,
      surface: surface, primary: accent);
    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: 'Roboto',
      textTheme: Typography.material2021().black.apply(
        bodyColor: text, displayColor: text, fontSizeFactor: textScale,
      ),
      appBarTheme: AppBarTheme(backgroundColor: background, foregroundColor: text),
      dialogTheme: DialogThemeData(backgroundColor: surface),
      cardTheme: CardThemeData(color: surface, surfaceTintColor: Colors.transparent),
      iconTheme: IconThemeData(color: accent),
      primaryIconTheme: IconThemeData(color: text),
      listTileTheme: ListTileThemeData(
        iconColor: accent, textColor: text,
        tileColor: surface.withOpacity(.45),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(color: mutedText.withOpacity(.22), thickness: 1),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent, thumbColor: accent,
        inactiveTrackColor: mutedText.withOpacity(.25),
        overlayColor: accent.withOpacity(.12),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface, selectedColor: accent.withOpacity(.18),
        secondarySelectedColor: accent.withOpacity(.22),
        labelStyle: TextStyle(color: text), side: BorderSide(color: mutedText.withOpacity(.25)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surface, contentTextStyle: TextStyle(color: text),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: light ? Colors.white : const Color(0xFF07111D)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: TextStyle(color: mutedText),
        hintStyle: TextStyle(color: mutedText),
        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: mutedText.withOpacity(.35))),
        focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: accent)),
      ),
    );
  }
}
