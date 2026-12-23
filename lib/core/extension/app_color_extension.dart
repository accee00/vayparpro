import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

@immutable
class AppCustomColors extends ThemeExtension<AppCustomColors> {
  const AppCustomColors({
    required this.bg,
    required this.stage,
    required this.surface,
    required this.surfaceMuted,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.border,
    required this.borderStrong,
    required this.primary,
    required this.onPrimary,
    required this.olive,
    required this.ochre,
    required this.sky,
    required this.brick,
    required this.cash,
    required this.upi,
    required this.udhaar,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
  });

  final Color bg;
  final Color stage;
  final Color surface;
  final Color surfaceMuted;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color border;
  final Color borderStrong;
  final Color primary;
  final Color onPrimary;
  final Color olive;
  final Color ochre;
  final Color sky;
  final Color brick;
  final Color cash;
  final Color upi;
  final Color udhaar;
  final Color success;
  final Color warning;
  final Color error;
  final Color info;

  static const light = AppCustomColors(
    bg: AppColors.bgLight,
    stage: AppColors.stageLight,
    surface: AppColors.surfaceLight,
    surfaceMuted: AppColors.surfaceMutedLight,
    textPrimary: AppColors.textPrimaryLight,
    textSecondary: AppColors.textSecondaryLight,
    textTertiary: AppColors.textTertiaryLight,
    border: AppColors.borderLight,
    borderStrong: AppColors.borderStrongLight,
    primary: AppColors.primaryLight,
    onPrimary: AppColors.onPrimaryLight,
    olive: AppColors.greenLight,
    ochre: AppColors.amberLight,
    sky: AppColors.blueLight,
    brick: AppColors.redLight,
    cash: AppColors.greenLight,
    upi: AppColors.blueLight,
    udhaar: AppColors.redLight,
    success: AppColors.successLight,
    warning: AppColors.warningLight,
    error: AppColors.errorLight,
    info: AppColors.infoLight,
  );

  static const dark = AppCustomColors(
    bg: AppColors.bgDark,
    stage: AppColors.stageDark,
    surface: AppColors.surfaceDark,
    surfaceMuted: AppColors.surfaceMutedDark,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    textTertiary: AppColors.textTertiaryDark,
    border: AppColors.borderDark,
    borderStrong: AppColors.borderStrongDark,
    primary: AppColors.primaryDark,
    onPrimary: AppColors.onPrimaryDark,
    olive: AppColors.greenDark,
    ochre: AppColors.amberDark,
    sky: AppColors.blueDark,
    brick: AppColors.redDark,
    cash: AppColors.greenDark,
    upi: AppColors.blueDark,
    udhaar: AppColors.redDark,
    success: AppColors.successDark,
    warning: AppColors.warningDark,
    error: AppColors.errorDark,
    info: AppColors.infoDark,
  );

  @override
  AppCustomColors copyWith({
    Color? bg,
    Color? stage,
    Color? surface,
    Color? surfaceMuted,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? border,
    Color? borderStrong,
    Color? primary,
    Color? onPrimary,
    Color? olive,
    Color? ochre,
    Color? sky,
    Color? brick,
    Color? cash,
    Color? upi,
    Color? udhaar,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
  }) {
    return AppCustomColors(
      bg: bg ?? this.bg,
      stage: stage ?? this.stage,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      olive: olive ?? this.olive,
      ochre: ochre ?? this.ochre,
      sky: sky ?? this.sky,
      brick: brick ?? this.brick,
      cash: cash ?? this.cash,
      upi: upi ?? this.upi,
      udhaar: udhaar ?? this.udhaar,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      info: info ?? this.info,
    );
  }

  @override
  AppCustomColors lerp(
    covariant ThemeExtension<AppCustomColors>? other,
    double t,
  ) {
    if (other is! AppCustomColors) {
      return this;
    }
    return AppCustomColors(
      bg: Color.lerp(bg, other.bg, t) ?? bg,
      stage: Color.lerp(stage, other.stage, t) ?? stage,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceMuted:
          Color.lerp(surfaceMuted, other.surfaceMuted, t) ?? surfaceMuted,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textTertiary:
          Color.lerp(textTertiary, other.textTertiary, t) ?? textTertiary,
      border: Color.lerp(border, other.border, t) ?? border,
      borderStrong:
          Color.lerp(borderStrong, other.borderStrong, t) ?? borderStrong,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t) ?? onPrimary,
      olive: Color.lerp(olive, other.olive, t) ?? olive,
      ochre: Color.lerp(ochre, other.ochre, t) ?? ochre,
      sky: Color.lerp(sky, other.sky, t) ?? sky,
      brick: Color.lerp(brick, other.brick, t) ?? brick,
      cash: Color.lerp(cash, other.cash, t) ?? cash,
      upi: Color.lerp(upi, other.upi, t) ?? upi,
      udhaar: Color.lerp(udhaar, other.udhaar, t) ?? udhaar,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      error: Color.lerp(error, other.error, t) ?? error,
      info: Color.lerp(info, other.info, t) ?? info,
    );
  }
}
