/// Supported store currencies for billing and receipts.
class StoreCurrency {
  const StoreCurrency({
    required this.code,
    required this.symbol,
    required this.name,
  });

  final String code;
  final String symbol;
  final String name;

  static const StoreCurrency inr = StoreCurrency(
    code: 'INR',
    symbol: '₹',
    name: 'Indian Rupee',
  );

  static const List<StoreCurrency> supported = [
    inr,
    StoreCurrency(code: 'USD', symbol: '\$', name: 'US Dollar'),
    StoreCurrency(code: 'EUR', symbol: '€', name: 'Euro'),
    StoreCurrency(code: 'GBP', symbol: '£', name: 'British Pound'),
    StoreCurrency(code: 'AED', symbol: 'AED', name: 'UAE Dirham'),
  ];
}

/// Store details and receipt preferences configured during store setup.
class StoreProfile {
  const StoreProfile({
    this.storeName = '',
    this.businessType = 'Kirana',
    this.phone = '',
    this.address = '',
    this.gstin = '',
    this.hasLogo = false,
    this.currency = StoreCurrency.inr,
    this.upiId = '',
    this.upiDisplayName = '',
    this.showLogoOnReceipt = true,
    this.includeUpiOnReceipt = true,
    this.receiptFooter = 'Thank you for shopping with us!',
  });

  final String storeName;
  final String businessType;
  final String phone;
  final String address;
  final String gstin;
  final bool hasLogo;
  final StoreCurrency currency;
  final String upiId;
  final String upiDisplayName;
  final bool showLogoOnReceipt;
  final bool includeUpiOnReceipt;
  final String receiptFooter;

  /// Up to 2 uppercase initials derived from the store name.
  String get initials {
    final words = storeName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'VP';
    if (words.length == 1) {
      return words.first
          .substring(0, words.first.length.clamp(1, 2))
          .toUpperCase();
    }
    return '${words[0][0]}${words[1][0]}'.toUpperCase();
  }

  /// Display name shown above the UPI QR on receipts and checkout.
  String get effectiveUpiName => upiDisplayName.trim().isNotEmpty
      ? upiDisplayName.trim()
      : storeName.trim();

  static const List<String> businessTypes = [
    'Kirana',
    'Medical',
    'Apparel',
    'Electronics',
    'Bakery',
    'Other',
  ];

  StoreProfile copyWith({
    String? storeName,
    String? businessType,
    String? phone,
    String? address,
    String? gstin,
    bool? hasLogo,
    StoreCurrency? currency,
    String? upiId,
    String? upiDisplayName,
    bool? showLogoOnReceipt,
    bool? includeUpiOnReceipt,
    String? receiptFooter,
  }) {
    return StoreProfile(
      storeName: storeName ?? this.storeName,
      businessType: businessType ?? this.businessType,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      gstin: gstin ?? this.gstin,
      hasLogo: hasLogo ?? this.hasLogo,
      currency: currency ?? this.currency,
      upiId: upiId ?? this.upiId,
      upiDisplayName: upiDisplayName ?? this.upiDisplayName,
      showLogoOnReceipt: showLogoOnReceipt ?? this.showLogoOnReceipt,
      includeUpiOnReceipt: includeUpiOnReceipt ?? this.includeUpiOnReceipt,
      receiptFooter: receiptFooter ?? this.receiptFooter,
    );
  }
}
