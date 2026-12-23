import 'package:equatable/equatable.dart';

/// Supported retail business categories for a store profile.
enum BusinessType {
  kirana('Kirana'),
  medical('Medical'),
  apparel('Apparel'),
  electronics('Electronics'),
  bakery('Bakery'),
  other('Other');

  const BusinessType(this.label);

  final String label;

  static BusinessType fromName(String? value) {
    return BusinessType.values.firstWhere(
      (type) => type.name == value || type.label == value,
      orElse: () => BusinessType.other,
    );
  }
}

/// Store details and receipt preferences configured during store setup.
class StoreProfile extends Equatable {
  const StoreProfile({
    this.ownerId = '',
    this.storeName = '',
    this.businessType = BusinessType.kirana,
    this.phone = '',
    this.address = '',
    this.gstin = '',
    this.upiId = '',
    this.upiDisplayName = '',
    this.showLogoOnReceipt = true,
    this.includeUpiOnReceipt = true,
    this.receiptFooter = 'Thank you for shopping with us!',
  });

  static const String currencySymbol = '₹';

  final String ownerId;
  final String storeName;
  final BusinessType businessType;
  final String phone;
  final String address;
  final String gstin;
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

  StoreProfile copyWith({
    String? ownerId,
    String? storeName,
    BusinessType? businessType,
    String? phone,
    String? address,
    String? gstin,
    String? upiId,
    String? upiDisplayName,
    bool? showLogoOnReceipt,
    bool? includeUpiOnReceipt,
    String? receiptFooter,
  }) {
    return StoreProfile(
      ownerId: ownerId ?? this.ownerId,
      storeName: storeName ?? this.storeName,
      businessType: businessType ?? this.businessType,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      gstin: gstin ?? this.gstin,
      upiId: upiId ?? this.upiId,
      upiDisplayName: upiDisplayName ?? this.upiDisplayName,
      showLogoOnReceipt: showLogoOnReceipt ?? this.showLogoOnReceipt,
      includeUpiOnReceipt: includeUpiOnReceipt ?? this.includeUpiOnReceipt,
      receiptFooter: receiptFooter ?? this.receiptFooter,
    );
  }

  @override
  List<Object?> get props => [
    ownerId,
    storeName,
    businessType,
    phone,
    address,
    gstin,
    upiId,
    upiDisplayName,
    showLogoOnReceipt,
    includeUpiOnReceipt,
    receiptFooter,
  ];
}
