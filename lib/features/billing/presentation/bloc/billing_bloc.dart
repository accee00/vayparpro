import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/entities/cart_item.dart';
import 'package:vayparpro/features/billing/domain/usecases/cancel_bill_usecase.dart';
import 'package:vayparpro/features/billing/domain/usecases/complete_bill_usecase.dart';
import 'package:vayparpro/features/billing/domain/usecases/get_bills_usecase.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';

part 'billing_event.dart';
part 'billing_state.dart';

class BillingBloc extends Bloc<BillingEvent, BillingState> {
  BillingBloc({
    required this._getBillsUseCase,
    required this._completeBillUseCase,
    required this._cancelBillUseCase,
  }) : super(const BillingState()) {
    on<LoadBills>(_onLoadBills);
    on<AddProductToCart>(_onAddToCart);
    on<UpdateCartItemQuantity>(_onUpdateQty);
    on<UpdateCartItemDiscount>(_onUpdateItemDiscount);
    on<RemoveCartItem>(_onRemoveItem);
    on<UpdateBillDiscount>(_onUpdateBillDiscount);
    on<UpdateCartCustomer>(_onUpdateCustomer);
    on<ClearCart>(_onClearCart);
    on<CompleteBillRequested>(_onCompleteBill);
    on<CancelBillRequested>(_onCancelBill);
    on<BillSearchChanged>(_onSearchChanged);
    on<BillFilterChanged>(_onFilterChanged);
    on<ResetBilling>((_, emit) => emit(const BillingState()));
  }

  final GetBillsUseCase _getBillsUseCase;
  final CompleteBillUseCase _completeBillUseCase;
  final CancelBillUseCase _cancelBillUseCase;

  double _defaultStepFor(ProductUnit unit) => switch (unit) {
    ProductUnit.pcs || ProductUnit.pack => 1,
    ProductUnit.kg || ProductUnit.l => 0.5,
    ProductUnit.g || ProductUnit.ml => 250,
  };

  String _generateBillNumber(DateTime now) {
    final yy = (now.year % 100).toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    final suffix = ((now.millisecondsSinceEpoch ~/ 100) % 9000) + 1000;
    return 'VP-$yy$mm$dd-$suffix';
  }

  Future<void> _onLoadBills(LoadBills event, Emitter<BillingState> emit) async {
    if (!event.force &&
        state.status != BillingStatus.initial &&
        state.status != BillingStatus.failure) {
      return;
    }

    emit(state.copyWith(status: BillingStatus.loading));
    final result = await _getBillsUseCase(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: BillingStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (bills) =>
          emit(state.copyWith(status: BillingStatus.loaded, bills: bills)),
    );
  }

  void _onAddToCart(AddProductToCart event, Emitter<BillingState> emit) {
    final product = event.product;
    final step = event.quantity ?? _defaultStepFor(product.unit);
    final idx = state.cartItems.indexWhere((i) => i.product.id == product.id);
    final updated = List<CartItem>.from(state.cartItems);

    if (idx != -1) {
      final existing = updated[idx];
      updated[idx] = existing.copyWith(
        product: product,
        quantity: double.parse((existing.quantity + step).toStringAsFixed(3)),
      );
    } else if (updated.length < 100) {
      updated.add(CartItem(product: product, quantity: step));
    } else {
      emit(
        state.copyWith(
          status: BillingStatus.failure,
          errorMessage: 'Maximum 100 items per bill.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: BillingStatus.loaded,
        cartItems: updated,
        successMessage: 'Added ${product.name}',
      ),
    );
  }

  void _onUpdateQty(UpdateCartItemQuantity event, Emitter<BillingState> emit) {
    if (event.quantity <= 0) {
      final remaining = state.cartItems
          .where((i) => i.product.id != event.productId)
          .toList(growable: false);
      emit(state.copyWith(cartItems: remaining));
      return;
    }

    final updated = [
      for (final item in state.cartItems)
        if (item.product.id == event.productId)
          item.copyWith(
            quantity: double.parse(event.quantity.toStringAsFixed(3)),
          )
        else
          item,
    ];
    emit(state.copyWith(cartItems: updated));
  }

  void _onUpdateItemDiscount(
    UpdateCartItemDiscount event,
    Emitter<BillingState> emit,
  ) {
    final updated = [
      for (final item in state.cartItems)
        if (item.product.id == event.productId)
          item.copyWith(
            extraDiscountType: event.discountType,
            extraDiscountValue: event.discountType == DiscountType.none
                ? 0
                : event.discountValue,
          )
        else
          item,
    ];
    emit(state.copyWith(cartItems: updated));
  }

  void _onRemoveItem(RemoveCartItem event, Emitter<BillingState> emit) {
    final remaining = state.cartItems
        .where((i) => i.product.id != event.productId)
        .toList(growable: false);
    emit(state.copyWith(cartItems: remaining));
  }

  void _onUpdateBillDiscount(
    UpdateBillDiscount event,
    Emitter<BillingState> emit,
  ) {
    emit(
      state.copyWith(
        billDiscountType: event.discountType,
        billDiscountValue: event.discountType == DiscountType.none
            ? 0
            : event.discountValue,
      ),
    );
  }

  void _onUpdateCustomer(UpdateCartCustomer event, Emitter<BillingState> emit) {
    emit(
      state.copyWith(
        customerName: event.name.trim(),
        customerPhone: event.phone.trim(),
      ),
    );
  }

  void _onClearCart(ClearCart event, Emitter<BillingState> emit) {
    emit(
      state.copyWith(
        cartItems: const [],
        billDiscountType: DiscountType.none,
        billDiscountValue: 0,
        customerName: '',
        customerPhone: '',
      ),
    );
  }

  Future<void> _onCompleteBill(
    CompleteBillRequested event,
    Emitter<BillingState> emit,
  ) async {
    if (state.cartItems.isEmpty) {
      emit(
        state.copyWith(
          status: BillingStatus.failure,
          errorMessage: 'Add at least one item to generate a bill.',
        ),
      );
      return;
    }

    final total = state.grandTotal;
    final allocated = event.cashAmount + event.upiAmount + event.udhaarAmount;
    if ((allocated - total).abs() > 0.05) {
      emit(
        state.copyWith(
          status: BillingStatus.failure,
          errorMessage:
              'Payment split (${Product.formatRupees(allocated)}) must equal bill total (${Product.formatRupees(total)}).',
        ),
      );
      return;
    }

    if (event.upiAmount > 0 && !event.upiConfirmed) {
      emit(
        state.copyWith(
          status: BillingStatus.failure,
          errorMessage: 'Please confirm that UPI payment has been received.',
        ),
      );
      return;
    }

    emit(state.copyWith(status: BillingStatus.saving));
    final now = DateTime.now();
    final profile = event.storeProfile;
    final bill = Bill(
      billNumber: _generateBillNumber(now),
      customerId: event.customerId,
      customerName: event.customerName ?? state.customerName,
      customerPhone: event.customerPhone ?? state.customerPhone,
      storeName: profile.storeName.trim().isEmpty
          ? 'My Store'
          : profile.storeName.trim(),
      storePhone: profile.phone,
      storeAddress: profile.address,
      storeGstin: profile.gstin,
      storeUpiId: profile.upiId,
      storeUpiName: profile.effectiveUpiName,
      receiptFooter: profile.receiptFooter,
      items: [
        for (final item in state.cartItems)
          BillLineItem(
            productId: item.product.id,
            name: item.product.name,
            unit: item.product.unit,
            productType: item.product.productType,
            unitPrice: item.product.sellingPrice,
            quantity: item.quantity,
            itemDiscountAmount: item.totalDiscountAmount,
            lineTotal: item.lineTotal,
          ),
      ],
      subtotal: state.subtotal,
      itemDiscountTotal: state.itemDiscountTotal,
      billDiscountType: state.billDiscountType,
      billDiscountValue: state.billDiscountValue,
      billDiscountAmount: state.billDiscountAmount,
      total: total,
      paymentMode: event.paymentMode,
      cashAmount: event.cashAmount,
      upiAmount: event.upiAmount,
      udhaarAmount: event.udhaarAmount,
      upiConfirmed: event.upiConfirmed,
      createdAt: now,
      updatedAt: now,
    );

    final result = await _completeBillUseCase(
      CompleteBillParams(bill: bill, productsById: event.productsById),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: BillingStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (saved) => emit(
        state.copyWith(
          status: BillingStatus.completed,
          bills: [saved.bill, ...state.bills],
          cartItems: const [],
          billDiscountType: DiscountType.none,
          billDiscountValue: 0,
          customerName: '',
          customerPhone: '',
          lastCompletedBill: saved.bill,
          lastUpdatedProducts: saved.updatedProducts,
          lastUpdatedCustomer: saved.updatedCustomer,
          clearUpdatedCustomer: saved.updatedCustomer == null,
          successMessage: 'Bill ${saved.bill.billNumber} saved',
        ),
      ),
    );
  }

  Future<void> _onCancelBill(
    CancelBillRequested event,
    Emitter<BillingState> emit,
  ) async {
    emit(state.copyWith(status: BillingStatus.saving));
    final result = await _cancelBillUseCase(
      CancelBillParams(
        bill: event.bill,
        reason: event.reason,
        productsById: event.productsById,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: BillingStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (cancelled) {
        final updated = [
          for (final b in state.bills)
            if (b.id == cancelled.bill.id) cancelled.bill else b,
        ];
        emit(
          state.copyWith(
            status: BillingStatus.cancelled,
            bills: updated,
            lastCancelledBill: cancelled.bill,
            lastUpdatedProducts: cancelled.updatedProducts,
            lastUpdatedCustomer: cancelled.updatedCustomer,
            clearUpdatedCustomer: cancelled.updatedCustomer == null,
            successMessage: 'Bill cancelled & stock restored',
          ),
        );
      },
    );
  }

  void _onSearchChanged(BillSearchChanged event, Emitter<BillingState> emit) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onFilterChanged(BillFilterChanged event, Emitter<BillingState> emit) {
    emit(state.copyWith(activeFilter: event.filter));
  }
}
