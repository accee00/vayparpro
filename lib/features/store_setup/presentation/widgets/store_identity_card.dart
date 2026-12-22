import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';

import '../../domain/models/store_profile.dart';

/// Bold high-contrast Mono-Vivid business identity card at top of Store Setup.
/// Embeds the logo/monogram tile directly — no separate awkward upload row.
class StoreIdentityCard extends StatelessWidget {
  const StoreIdentityCard({
    super.key,
    required this.profile,
    required this.completedCount,
    required this.totalRequired,
    required this.onLogoTap,
    required this.onEditNameTap,
  });

  final StoreProfile profile;
  final int completedCount;
  final int totalRequired;
  final VoidCallback onLogoTap;
  final VoidCallback onEditNameTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final name = profile.storeName.trim().isEmpty
        ? 'Your store name'
        : profile.storeName.trim();
    final isPlaceholder = profile.storeName.trim().isEmpty;
    final progress = (completedCount / totalRequired).clamp(0.0, 1.0);
    final isReady = completedCount >= totalRequired;

    // Inverted stark contrast in light mode; crisp elevated dark slab in dark mode.
    final cardBg = isDark ? c.surface : c.primary;
    final fgPrimary = isDark ? c.textPrimary : c.onPrimary;
    final fgMuted = fgPrimary.withValues(alpha: 0.65);
    final dividerColor = fgPrimary.withValues(alpha: 0.14);
    final tileBg = fgPrimary.withValues(alpha: isDark ? 0.1 : 0.14);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        border: Border.all(
          color: isDark ? c.borderStrong : c.primary,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Embedded tappable logo / live initials monogram.
              GestureDetector(
                onTap: onLogoTap,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: tileBg,
                        border: Border.all(
                          color: fgPrimary.withValues(alpha: 0.24),
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      alignment: Alignment.center,
                      child: profile.hasLogo
                          ? Icon(
                              Icons.storefront_rounded,
                              size: 24,
                              color: fgPrimary,
                            )
                          : Text(
                              profile.initials,
                              style: context.textTheme.titleMedium?.copyWith(
                                color: fgPrimary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                    ),
                    Positioned(
                      right: -4,
                      bottom: -4,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: fgPrimary,
                          border: Border.all(color: cardBg, width: 1.5),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Icon(
                          profile.hasLogo
                              ? Icons.edit_rounded
                              : Icons.photo_camera_outlined,
                          size: 10.5,
                          color: cardBg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: InkWell(
                  onTap: onEditNameTap,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.titleMedium?.copyWith(
                                  color: isPlaceholder ? fgMuted : fgPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(Icons.edit_outlined, size: 14, color: fgMuted),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${profile.businessType} · ${profile.currency.code} (${profile.currency.symbol})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.labelSmall?.copyWith(
                            color: fgMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: dividerColor),
          const SizedBox(height: 11),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isReady ? c.cash : fgMuted,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  isReady
                      ? 'Ready to bill'
                      : '$completedCount of $totalRequired essential details added',
                  style: context.textTheme.labelSmall?.copyWith(
                    color: fgMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(
                width: 58,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 3,
                    backgroundColor: dividerColor,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isReady ? c.cash : fgPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
