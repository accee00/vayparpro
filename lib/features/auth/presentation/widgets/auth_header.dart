import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';

/// Crisp title and short supporting line shared across auth & onboarding.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: context.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: context.colors.textPrimary,
            fontSize: 25,
            height: 1.12,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          description,
          style: context.textTheme.bodyMedium?.copyWith(
            color: context.colors.textSecondary,
            height: 1.4,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }
}
