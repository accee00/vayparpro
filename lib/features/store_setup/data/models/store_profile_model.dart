import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';

class StoreProfileModel extends StoreProfile {
  const StoreProfileModel({
    super.ownerId,
    super.storeName,
    super.businessType,
    super.phone,
    super.address,
    super.gstin,
    super.upiId,
    super.upiDisplayName,
    super.showLogoOnReceipt,
    super.includeUpiOnReceipt,
    super.receiptFooter,
  });

  factory StoreProfileModel.fromEntity(StoreProfile entity) {
    return StoreProfileModel(
      ownerId: entity.ownerId,
      storeName: entity.storeName,
      businessType: entity.businessType,
      phone: entity.phone,
      address: entity.address,
      gstin: entity.gstin,
      upiId: entity.upiId,
      upiDisplayName: entity.upiDisplayName,
      showLogoOnReceipt: entity.showLogoOnReceipt,
      includeUpiOnReceipt: entity.includeUpiOnReceipt,
      receiptFooter: entity.receiptFooter,
    );
  }

  factory StoreProfileModel.fromJson(Map<String, dynamic> json) {
    return StoreProfileModel(
      ownerId: json['ownerId']?.toString() ?? '',
      storeName: json['storeName']?.toString() ?? '',
      businessType: BusinessType.fromName(json['businessType']?.toString()),
      phone: json['phone']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      gstin: json['gstin']?.toString() ?? '',
      upiId: json['upiId']?.toString() ?? '',
      upiDisplayName: json['upiDisplayName']?.toString() ?? '',
      showLogoOnReceipt: json['showLogoOnReceipt'] is bool
          ? json['showLogoOnReceipt'] as bool
          : true,
      includeUpiOnReceipt: json['includeUpiOnReceipt'] is bool
          ? json['includeUpiOnReceipt'] as bool
          : true,
      receiptFooter:
          json['receiptFooter']?.toString() ??
          'Thank you for shopping with us!',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ownerId': ownerId,
      'storeName': storeName,
      'businessType': businessType.name,
      'phone': phone,
      'address': address,
      'gstin': gstin,
      'upiId': upiId,
      'upiDisplayName': upiDisplayName,
      'showLogoOnReceipt': showLogoOnReceipt,
      'includeUpiOnReceipt': includeUpiOnReceipt,
      'receiptFooter': receiptFooter,
    };
  }

  @override
  StoreProfileModel copyWith({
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
    return StoreProfileModel(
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
}
