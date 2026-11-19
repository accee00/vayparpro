import 'package:material_ui/material_ui.dart';

import 'app_color_extension.dart';

extension ContextThemeExtension on BuildContext {
  /// Access the current [ThemeData].
  ThemeData get theme => Theme.of(this);

  /// Access the current [ColorScheme].
  ColorScheme get colorScheme => theme.colorScheme;

  /// Check whether the app is currently in dark mode.
  bool get isDarkMode => theme.brightness == Brightness.dark;

  /// Access custom design tokens and payment colors (light/dark adaptive).
  AppCustomColors get colors =>
      theme.extension<AppCustomColors>() ?? AppCustomColors.light;

  /// Alias for [colors].
  AppCustomColors get appColors => colors;
}

extension ContextTextThemeExtension on BuildContext {
  /// Access the current [TextTheme].
  TextTheme get textTheme => Theme.of(this).textTheme;

  // Direct shortcuts for TextTheme styles
  TextStyle? get displayLarge => textTheme.displayLarge;
  TextStyle? get displayMedium => textTheme.displayMedium;
  TextStyle? get displaySmall => textTheme.displaySmall;

  TextStyle? get headlineLarge => textTheme.headlineLarge;
  TextStyle? get headlineMedium => textTheme.headlineMedium;
  TextStyle? get headlineSmall => textTheme.headlineSmall;

  TextStyle? get titleLarge => textTheme.titleLarge;
  TextStyle? get titleMedium => textTheme.titleMedium;
  TextStyle? get titleSmall => textTheme.titleSmall;

  TextStyle? get bodyLarge => textTheme.bodyLarge;
  TextStyle? get bodyMedium => textTheme.bodyMedium;
  TextStyle? get bodySmall => textTheme.bodySmall;

  TextStyle? get labelLarge => textTheme.labelLarge;
  TextStyle? get labelMedium => textTheme.labelMedium;
  TextStyle? get labelSmall => textTheme.labelSmall;
}

extension ContextMediaQueryExtension on BuildContext {
  /// Access the current [MediaQueryData].
  MediaQueryData get mediaQuery => MediaQuery.of(this);

  /// Screen size.
  Size get screenSize => mediaQuery.size;

  /// Screen width.
  double get screenWidth => screenSize.width;

  /// Screen height.
  double get screenHeight => screenSize.height;

  /// Device padding (status bar, notch, navigation bar).
  EdgeInsets get padding => mediaQuery.padding;

  /// System view insets (e.g. software keyboard).
  EdgeInsets get viewInsets => mediaQuery.viewInsets;

  /// Device orientation.
  Orientation get orientation => mediaQuery.orientation;

  /// Whether device is in landscape mode.
  bool get isLandscape => orientation == Orientation.landscape;

  /// Whether device is in portrait mode.
  bool get isPortrait => orientation == Orientation.portrait;
}

