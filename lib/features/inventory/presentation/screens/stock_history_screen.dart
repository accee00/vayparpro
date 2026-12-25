import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Displays the append-only stock movement audit log across all products or
/// scoped to a single [product].
class StockHistoryScreen extends StatefulWidget {
  const StockHistoryScreen({super.key, this.product});

  final Product? product;

  @override
  State<StockHistoryScreen> createState() => _StockHistoryScreenState();
}

class _StockHistoryScreenState extends State<StockHistoryScreen> {
  @override
  void initState() {
    super.initState();
    context.read<InventoryBloc>().add(
      LoadStockMovements(productId: widget.product?.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                _buildTopBar(context),
                BlocBuilder<InventoryBloc, InventoryState>(
                  builder: (context, state) {
                    return Expanded(
                      child: RefreshIndicator(
                        color: c.primary,
                        onRefresh: () {
                          final bloc = context.read<InventoryBloc>();
                          bloc.add(
                            LoadStockMovements(productId: widget.product?.id),
                          );
                          return bloc.stream.firstWhere(
                            (s) =>
                                s.status == InventoryStatus.loaded ||
                                s.status == InventoryStatus.failure,
                          );
                        },
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          slivers: [
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                              sliver: SliverToBoxAdapter(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      for (final f
                                          in MovementHistoryFilter.values) ...[
                                        _HistoryFilterChip(
                                          label: f.label,
                                          selected: state.filter == f,
                                          onTap: () => context
                                              .read<InventoryBloc>()
                                              .add(MovementFilterChanged(f)),
                                        ),
                                        if (f !=
                                            MovementHistoryFilter.values.last)
                                          const SizedBox(width: 6),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (state.isLoading && state.movements.isEmpty)
                              const SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (state.status == InventoryStatus.failure &&
                                state.movements.isEmpty)
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: _HistoryEmpty(
                                  icon: Icons.cloud_off_outlined,
                                  title: 'Could not load stock history',
                                  subtitle:
                                      state.errorMessage ??
                                      'Check your connection and pull to retry.',
                                ),
                              )
                            else if (state.filteredMovements.isEmpty)
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: _HistoryEmpty(
                                  icon: Icons.history_rounded,
                                  title: 'No stock movements yet',
                                  subtitle: widget.product != null
                                      ? 'Adjustments, restocks, and losses for ${widget.product!.name} will appear here.'
                                      : 'Restocks, manual adjustments, and damaged/lost logs will appear here.',
                                ),
                              )
                            else
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  24,
                                ),
                                sliver: SliverList.separated(
                                  itemCount: state.filteredMovements.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) =>
                                      _MovementTile(
                                        movement:
                                            state.filteredMovements[index],
                                        showProductName: widget.product == null,
                                      ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 34,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: c.textPrimary,
                backgroundColor: c.surface,
                side: BorderSide(color: c.borderStrong, width: 1),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: const Icon(Icons.arrow_back_rounded, size: 17),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.product != null ? widget.product!.name : 'Stock log',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleLarge?.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  widget.product != null
                      ? 'Current: ${widget.product!.formattedStock}'
                      : 'Restocks, adjustments & losses',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({
    required this.movement,
    required this.showProductName,
  });

  final StockMovement movement;
  final bool showProductName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isUp = movement.isIncrease;
    final accent = isUp
        ? c.cash
        : (movement.type == StockMovementType.damaged ||
                  movement.type == StockMovementType.expired ||
                  movement.type == StockMovementType.missing
              ? c.error
              : c.textPrimary);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(
              _iconFor(movement.type, isUp),
              size: 17,
              color: accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  showProductName ? movement.productName : movement.type.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${showProductName ? '${movement.type.label} · ' : ''}${movement.formattedTransition}',
                  style: context.textTheme.labelSmall?.copyWith(
                    color: c.textSecondary,
                    fontSize: 11.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (movement.note.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    movement.note.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.textTertiary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                movement.formattedDelta,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _formatTime(movement.createdAt),
                style: context.textTheme.labelSmall?.copyWith(
                  color: c.textTertiary,
                  fontSize: 10.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static IconData _iconFor(StockMovementType type, bool isUp) {
    return switch (type) {
      StockMovementType.restock ||
      StockMovementType.opening => Icons.add_box_outlined,
      StockMovementType.damaged => Icons.broken_image_outlined,
      StockMovementType.expired => Icons.event_busy_outlined,
      StockMovementType.missing => Icons.help_outline_rounded,
      StockMovementType.sale => Icons.shopping_bag_outlined,
      StockMovementType.returnSale => Icons.keyboard_return_rounded,
      StockMovementType.adjustment =>
        isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded,
    };
  }

  static String _formatTime(DateTime dt) {
    final months = const [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour < 12 ? 'AM' : 'PM';
    return '${dt.day} ${months[dt.month - 1]} · $h:$m $ampm';
  }
}

class _HistoryFilterChip extends StatelessWidget {
  const _HistoryFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: selected ? c.primary : c.surface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? c.primary : c.borderStrong,
            ),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: selected ? c.onPrimary : c.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: c.textTertiary),
            const SizedBox(height: 12),
            Text(
              title,
              style: context.textTheme.titleMedium?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: context.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
