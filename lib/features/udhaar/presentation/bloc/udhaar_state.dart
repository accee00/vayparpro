part of 'udhaar_bloc.dart';

enum UdhaarFilter {
  all('All'),
  hasDue('Has due'),
  settled('Settled');

  const UdhaarFilter(this.label);

  final String label;
}

enum UdhaarStatus {
  initial,
  loading,
  loaded,
  saving,
  saved,
  billLoaded,
  failure,
}

class UdhaarState extends Equatable {
  const UdhaarState({
    this.status = UdhaarStatus.initial,
    this.customers = const [],
    this.entries = const [],
    this.loadingEntries = false,
    this.openingBill = false,
    this.selectedBill,
    this.searchQuery = '',
    this.filter = UdhaarFilter.all,
    this.lastSavedCustomer,
    this.lastMessage,
    this.errorMessage,
  });

  final UdhaarStatus status;
  final List<Customer> customers;
  final List<UdhaarEntry> entries;
  final bool loadingEntries;
  final bool openingBill;
  final Bill? selectedBill;
  final String searchQuery;
  final UdhaarFilter filter;
  final Customer? lastSavedCustomer;
  final String? lastMessage;
  final String? errorMessage;

  bool get isSaving => status == UdhaarStatus.saving;

  double get totalDue =>
      customers.fold<double>(0, (sum, c) => sum + c.totalDue);

  int get pendingCustomerCount => customers.where((c) => c.hasDue).length;

  List<Customer> get filteredCustomers {
    return customers.where((c) {
      if (!c.matchesQuery(searchQuery)) return false;
      return switch (filter) {
        UdhaarFilter.all => true,
        UdhaarFilter.hasDue => c.hasDue,
        UdhaarFilter.settled => !c.hasDue,
      };
    }).toList();
  }

  Customer? customerById(String id) {
    for (final c in customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  UdhaarState copyWith({
    UdhaarStatus? status,
    List<Customer>? customers,
    List<UdhaarEntry>? entries,
    bool? loadingEntries,
    bool? openingBill,
    Bill? selectedBill,
    bool clearSelectedBill = false,
    String? searchQuery,
    UdhaarFilter? filter,
    Customer? lastSavedCustomer,
    String? lastMessage,
    bool clearMessage = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return UdhaarState(
      status: status ?? this.status,
      customers: customers ?? this.customers,
      entries: entries ?? this.entries,
      loadingEntries: loadingEntries ?? this.loadingEntries,
      openingBill: openingBill ?? this.openingBill,
      selectedBill: clearSelectedBill
          ? null
          : (selectedBill ?? this.selectedBill),
      searchQuery: searchQuery ?? this.searchQuery,
      filter: filter ?? this.filter,
      lastSavedCustomer: lastSavedCustomer ?? this.lastSavedCustomer,
      lastMessage: clearMessage ? null : (lastMessage ?? this.lastMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    customers,
    entries,
    loadingEntries,
    openingBill,
    selectedBill,
    searchQuery,
    filter,
    lastSavedCustomer,
    lastMessage,
    errorMessage,
  ];
}
