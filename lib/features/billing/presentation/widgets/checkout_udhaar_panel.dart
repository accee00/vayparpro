import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/billing/presentation/widgets/checkout_primitives.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';
import 'package:vayparpro/features/udhaar/presentation/widgets/add_customer_sheet.dart';
import 'package:vayparpro/features/udhaar/presentation/widgets/select_customer_sheet.dart';

class CheckoutUdhaarPanel extends StatelessWidget {
  const CheckoutUdhaarPanel({
    super.key,
    required this.amount,
    required this.selectedCustomerId,
    required this.onCustomerChanged,
  });

  final double amount;
  final String selectedCustomerId;
  final ValueChanged<Customer> onCustomerChanged;

  Future<void> _pickCustomer(BuildContext context) async {
    final picked = await showSelectCustomerSheet(
      context,
      selectedCustomerId: selectedCustomerId,
    );
    if (picked != null && context.mounted) {
      onCustomerChanged(picked);
    }
  }

  Future<void> _addNewCustomer(BuildContext context) async {
    final created = await showAddCustomerSheet(context);
    if (created != null && context.mounted) {
      onCustomerChanged(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final customers = context.select<UdhaarBloc, List<Customer>>(
      (bloc) => bloc.state.customers,
    );

    Customer? selectedCustomer;
    if (selectedCustomerId.isNotEmpty) {
      for (final cust in customers) {
        if (cust.id == selectedCustomerId) {
          selectedCustomer = cust;
          break;
        }
      }
    }

    return CheckoutPanelCard(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'UDHAAR (CREDIT)',
              style: context.textTheme.labelSmall?.copyWith(
                color: c.udhaar,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
            Text(
              Product.formatRupees(amount),
              style: TextStyle(
                color: c.udhaar,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (selectedCustomer != null)
          _SelectedCustomerCard(
            customer: selectedCustomer,
            addedAmount: amount,
            onTap: () => _pickCustomer(context),
          )
        else
          _EmptyCustomerPickerRow(
            customerCount: customers.length,
            onSelectCustomer: () => _pickCustomer(context),
            onAddCustomer: () => _addNewCustomer(context),
          ),
      ],
    );
  }
}

class _SelectedCustomerCard extends StatelessWidget {
  const _SelectedCustomerCard({
    required this.customer,
    required this.addedAmount,
    required this.onTap,
  });

  final Customer customer;
  final double addedAmount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final initial = customer.name.trim().isEmpty
        ? '?'
        : customer.name.trim().characters.first.toUpperCase();

    return Material(
      color: c.stage,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: c.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: c.udhaar.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: context.textTheme.titleSmall?.copyWith(
                        color: c.udhaar,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        if (customer.phone.isNotEmpty)
                          Text(
                            '+91 ${customer.phone}',
                            style: context.textTheme.bodySmall?.copyWith(
                              color: c.textSecondary,
                              fontSize: 12,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    'Change',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 17,
                    color: c.textTertiary,
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: c.border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Current due ${Product.formatRupees(customer.totalDue)}',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                    fontSize: 12,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: c.textTertiary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'New ${Product.formatRupees(customer.totalDue + addedAmount)}',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: c.udhaar,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCustomerPickerRow extends StatelessWidget {
  const _EmptyCustomerPickerRow({
    required this.customerCount,
    required this.onSelectCustomer,
    required this.onAddCustomer,
  });

  final int customerCount;
  final VoidCallback onSelectCustomer;
  final VoidCallback onAddCustomer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (customerCount == 0) {
      return OutlinedButton.icon(
        onPressed: onAddCustomer,
        icon: const Icon(Icons.person_add_alt_outlined, size: 17),
        label: const Text('Add customer'),
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          backgroundColor: c.stage,
          side: BorderSide(color: c.borderStrong),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onSelectCustomer,
            icon: const Icon(Icons.search_rounded, size: 17),
            label: Text('Select customer ($customerCount)'),
            style: OutlinedButton.styleFrom(
              foregroundColor: c.textPrimary,
              backgroundColor: c.stage,
              side: BorderSide(color: c.borderStrong),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              alignment: Alignment.centerLeft,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: onAddCustomer,
          icon: const Icon(Icons.add_rounded, size: 17),
          label: const Text('New'),
          style: OutlinedButton.styleFrom(
            foregroundColor: c.textPrimary,
            backgroundColor: c.surface,
            side: BorderSide(color: c.borderStrong),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}
