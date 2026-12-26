import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/usecases/get_bill_by_id_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/get_customers_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/get_udhaar_entries_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/record_udhaar_entry_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/save_customer_usecase.dart';

part 'udhaar_event.dart';
part 'udhaar_state.dart';

class UdhaarBloc extends Bloc<UdhaarEvent, UdhaarState> {
  UdhaarBloc({
    required this._getCustomersUseCase,
    required this._saveCustomerUseCase,
    required this._getUdhaarEntriesUseCase,
    required this._recordUdhaarEntryUseCase,
    required this._getBillByIdUseCase,
  }) : super(const UdhaarState()) {
    on<LoadCustomers>(_onLoadCustomers);
    on<UdhaarSearchChanged>(_onSearchChanged);
    on<UdhaarFilterChanged>(_onFilterChanged);
    on<SaveCustomerRequested>(_onSaveCustomer);
    on<LoadCustomerLedger>(_onLoadLedger);
    on<RecordUdhaarEntryRequested>(_onRecordEntry);
    on<LoadUdhaarBillRequested>(_onLoadBill);
    on<CustomerSynced>(_onCustomerSynced);
    on<ResetUdhaar>((_, emit) => emit(const UdhaarState()));
  }

  final GetCustomersUseCase _getCustomersUseCase;
  final SaveCustomerUseCase _saveCustomerUseCase;
  final GetUdhaarEntriesUseCase _getUdhaarEntriesUseCase;
  final RecordUdhaarEntryUseCase _recordUdhaarEntryUseCase;
  final GetBillByIdUseCase _getBillByIdUseCase;

  List<Customer> _sorted(List<Customer> list) {
    final copy = List<Customer>.from(list);
    copy.sort((a, b) {
      final dueCmp = b.totalDue.compareTo(a.totalDue);
      if (dueCmp != 0) return dueCmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return copy;
  }

  Future<void> _onLoadCustomers(
    LoadCustomers event,
    Emitter<UdhaarState> emit,
  ) async {
    emit(state.copyWith(status: UdhaarStatus.loading, clearError: true));
    final result = await _getCustomersUseCase();
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: UdhaarStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (customers) => emit(
        state.copyWith(
          status: UdhaarStatus.loaded,
          customers: _sorted(customers),
          clearError: true,
        ),
      ),
    );
  }

  void _onSearchChanged(UdhaarSearchChanged event, Emitter<UdhaarState> emit) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onFilterChanged(UdhaarFilterChanged event, Emitter<UdhaarState> emit) {
    emit(state.copyWith(filter: event.filter));
  }

  Future<void> _onSaveCustomer(
    SaveCustomerRequested event,
    Emitter<UdhaarState> emit,
  ) async {
    emit(
      state.copyWith(
        status: UdhaarStatus.saving,
        clearError: true,
        clearMessage: true,
      ),
    );
    final result = await _saveCustomerUseCase(
      customer: event.customer,
      openingDue: event.openingDue,
      openingNote: event.openingNote,
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: UdhaarStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (saved) {
        final next = _upsertCustomer(state.customers, saved);
        emit(
          state.copyWith(
            status: UdhaarStatus.saved,
            customers: next,
            lastSavedCustomer: saved,
            lastMessage: event.customer.id.isEmpty
                ? 'Added ${saved.name}'
                : 'Updated ${saved.name}',
            clearError: true,
          ),
        );
      },
    );
  }

  Future<void> _onLoadLedger(
    LoadCustomerLedger event,
    Emitter<UdhaarState> emit,
  ) async {
    emit(state.copyWith(loadingEntries: true, clearError: true));
    final result = await _getUdhaarEntriesUseCase(customerId: event.customerId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          loadingEntries: false,
          status: UdhaarStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (entries) => emit(
        state.copyWith(
          loadingEntries: false,
          entries: entries,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onRecordEntry(
    RecordUdhaarEntryRequested event,
    Emitter<UdhaarState> emit,
  ) async {
    emit(
      state.copyWith(
        status: UdhaarStatus.saving,
        clearError: true,
        clearMessage: true,
      ),
    );
    final result = await _recordUdhaarEntryUseCase(
      customer: event.customer,
      type: event.type,
      amount: event.amount,
      paymentMode: event.paymentMode,
      note: event.note,
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: UdhaarStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (res) {
        final nextCustomers = _upsertCustomer(state.customers, res.customer);
        final nextEntries = [res.entry, ...state.entries];
        emit(
          state.copyWith(
            status: UdhaarStatus.saved,
            customers: nextCustomers,
            entries: nextEntries,
            lastSavedCustomer: res.customer,
            lastMessage: event.type == UdhaarEntryType.payment
                ? 'Payment recorded'
                : 'Udhaar added',
            clearError: true,
          ),
        );
      },
    );
  }

  Future<void> _onLoadBill(
    LoadUdhaarBillRequested event,
    Emitter<UdhaarState> emit,
  ) async {
    if (event.billId.trim().isEmpty || state.openingBill) return;
    emit(
      state.copyWith(
        openingBill: true,
        clearSelectedBill: true,
        clearError: true,
      ),
    );
    final result = await _getBillByIdUseCase(event.billId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          openingBill: false,
          status: UdhaarStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (bill) {
        if (bill == null) {
          emit(
            state.copyWith(
              openingBill: false,
              status: UdhaarStatus.failure,
              errorMessage: 'Bill not found.',
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            openingBill: false,
            status: UdhaarStatus.billLoaded,
            selectedBill: bill,
            clearError: true,
          ),
        );
      },
    );
  }

  void _onCustomerSynced(CustomerSynced event, Emitter<UdhaarState> emit) {
    final next = _upsertCustomer(state.customers, event.customer);
    emit(state.copyWith(customers: next));
  }

  List<Customer> _upsertCustomer(List<Customer> current, Customer item) {
    final idx = current.indexWhere((c) => c.id == item.id);
    final copy = List<Customer>.from(current);
    if (idx >= 0) {
      copy[idx] = item;
    } else {
      copy.add(item);
    }
    return _sorted(copy);
  }
}
