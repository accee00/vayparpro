import 'package:material_ui/material_ui.dart';

import '../extension/app_color_extension.dart';
import 'app_colors.dart';
import 'app_radius.dart';

export '../extension/app_color_extension.dart';
export '../extension/context_extension.dart';
export 'app_colors.dart';
export 'app_radius.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primaryLight,
        onPrimary: AppColors.onPrimaryLight,
        surface: AppColors.surfaceLight,
        onSurface: AppColors.textPrimaryLight,
        error: AppColors.errorLight,
        onError: AppColors.surfaceLight,
        outline: AppColors.borderStrongLight,
        outlineVariant: AppColors.borderLight,
        inversePrimary: AppColors.primaryDark,
      ),
      scaffoldBackgroundColor: AppColors.bgLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bgLight,
        foregroundColor: AppColors.textPrimaryLight,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surfaceLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: AppColors.borderLight),
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderLight,
        thickness: 1,
      ),
      dialogTheme: _dialogTheme(AppCustomColors.light),
      bottomSheetTheme: _bottomSheetTheme(AppCustomColors.light),
      switchTheme: _switchTheme(AppCustomColors.light),
      inputDecorationTheme: _inputTheme(AppCustomColors.light),
      textSelectionTheme: _selectionTheme(AppCustomColors.light),
      extensions: const <ThemeExtension<dynamic>>[AppCustomColors.light],
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryDark,
        onPrimary: AppColors.onPrimaryDark,
        surface: AppColors.surfaceDark,
        onSurface: AppColors.textPrimaryDark,
        error: AppColors.errorDark,
        onError: AppColors.textPrimaryLight,
        outline: AppColors.borderStrongDark,
        outlineVariant: AppColors.borderDark,
        inversePrimary: AppColors.primaryLight,
      ),
      scaffoldBackgroundColor: AppColors.bgDark,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bgDark,
        foregroundColor: AppColors.textPrimaryDark,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surfaceDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: AppColors.borderDark),
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderDark,
        thickness: 1,
      ),
      dialogTheme: _dialogTheme(AppCustomColors.dark),
      bottomSheetTheme: _bottomSheetTheme(AppCustomColors.dark),
      switchTheme: _switchTheme(AppCustomColors.dark),
      inputDecorationTheme: _inputTheme(AppCustomColors.dark),
      textSelectionTheme: _selectionTheme(AppCustomColors.dark),
      extensions: const <ThemeExtension<dynamic>>[AppCustomColors.dark],
    );
  }

  static BottomSheetThemeData _bottomSheetTheme(AppCustomColors c) {
    return BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalBackgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: c.borderStrong, width: 1),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.lg),
        ),
      ),
    );
  }

  static SwitchThemeData _switchTheme(AppCustomColors c) {
    return SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return c.cash;
        return c.surfaceMuted;
      }),
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return Colors.white;
        return c.textSecondary;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return Colors.transparent;
        return c.borderStrong;
      }),
    );
  }

  static DialogThemeData _dialogTheme(AppCustomColors c) {
    return DialogThemeData(
      backgroundColor: c.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: c.borderStrong, width: 1),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
      ),
      titleTextStyle: TextStyle(
        color: c.textPrimary,
        fontWeight: FontWeight.w800,
        fontSize: 17,
        letterSpacing: -0.3,
      ),
      contentTextStyle: TextStyle(
        color: c.textSecondary,
        fontSize: 13,
        height: 1.45,
      ),
    );
  }

  static OutlineInputBorder _border(Color color, [double width = 1.0]) {
    return OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.md)),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static InputDecorationTheme _inputTheme(AppCustomColors c) {
    return InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      hintStyle: TextStyle(color: c.textTertiary, fontWeight: FontWeight.w500),
      errorStyle: TextStyle(color: c.error, fontWeight: FontWeight.w600),
      prefixIconColor: c.textSecondary,
      suffixIconColor: c.textSecondary,
      border: _border(c.border),
      enabledBorder: _border(c.border),
      focusedBorder: _border(c.primary, 1.5),
      errorBorder: _border(c.error),
      focusedErrorBorder: _border(c.error, 1.5),
    );
  }

  static TextSelectionThemeData _selectionTheme(AppCustomColors c) {
    return TextSelectionThemeData(
      cursorColor: c.primary,
      selectionColor: c.primary.withValues(alpha: 0.18),
      selectionHandleColor: c.primary,
    );
  }
}
