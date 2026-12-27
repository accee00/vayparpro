import 'package:material_ui/material_ui.dart';

/// Mono Vivid palette: black & white base with bright accents.
/// Accents have separate light/dark values so they stay readable on both.
class AppColors {
  AppColors._();

  // Light
  static const bgLight = Color(0xFFFAFAFA);
  static const stageLight = Color(0xFFF3F3F2);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceMutedLight = Color(0xFFF0F0F0);
  static const textPrimaryLight = Color(0xFF0A0A0A);
  static const textSecondaryLight = Color(0xFF525252);
  static const textTertiaryLight = Color(0xFF8A8A8A);
  static const borderLight = Color(0xFFE6E6E6);
  static const borderStrongLight = Color(0xFFCFCFCF);
  static const primaryLight = Color(0xFF0A0A0A);
  static const onPrimaryLight = Color(0xFFFAFAFA);

  // Dark
  static const bgDark = Color(0xFF0A0A0A);
  static const stageDark = Color(0xFF111111);
  static const surfaceDark = Color(0xFF171717);
  static const surfaceMutedDark = Color(0xFF222222);
  static const textPrimaryDark = Color(0xFFFAFAFA);
  static const textSecondaryDark = Color(0xFFB5B5B5);
  static const textTertiaryDark = Color(0xFF7E7E7E);
  static const borderDark = Color(0xFF262626);
  static const borderStrongDark = Color(0xFF404040);
  static const primaryDark = Color(0xFFFAFAFA);
  static const onPrimaryDark = Color(0xFF0A0A0A);

  // Elevation shadow base (applied with opacity).
  static const shadow = Color(0xFF000000);

  // Accents (light)
  static const greenLight = Color(0xFF3D8B5E); // toned-down green
  static const blueLight = Color(0xFF2563EB);
  static const amberLight = Color(0xFFE8960C);
  static const redLight = Color(0xFFDC2626);

  // Accents (dark)
  static const greenDark = Color(0xFF74C69D);
  static const blueDark = Color(0xFF60A5FA);
  static const amberDark = Color(0xFFFBBF24);
  static const redDark = Color(0xFFF87171);

  // Semantic (light)
  static const successLight = Color(0xFF2F7A50);
  static const warningLight = Color(0xFFB45309);
  static const errorLight = Color(0xFFDC2626);
  static const infoLight = Color(0xFF2563EB);

  // Semantic (dark)
  static const successDark = Color(0xFF74C69D);
  static const warningDark = Color(0xFFFBBF24);
  static const errorDark = Color(0xFFF87171);
  static const infoDark = Color(0xFF60A5FA);

  /// Returns a high-contrast foreground color (white or near-black) for text
  /// or icons placed on top of [background].
  static Color onAccent(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : primaryLight;
  }
}
