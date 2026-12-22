import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';

enum SnackBarType { success, warning, failure }

void showAppSnackBar(
  BuildContext context,
  String message, {
  SnackBarType type = SnackBarType.success,
}) {
  final c = context.colors;
  final backgroundColor = switch (type) {
    SnackBarType.success => c.success,
    SnackBarType.warning => c.warning,
    SnackBarType.failure => c.error,
  };

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: context.textTheme.bodyMedium?.copyWith(
            color: c.surface,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
}
