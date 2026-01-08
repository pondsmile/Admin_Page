import 'package:json_annotation/json_annotation.dart';

part 'discount_code.g.dart';

@JsonSerializable()
class DiscountCode {
  final String id;
  final String code;
  final String name;
  final String? description;
  final String discountType; // 'percentage' or 'fixed_amount'
  final double discountValue;
  final double minimumOrderAmount;
  final double? maximumDiscountAmount;
  final int? usageLimit;
  final int usedCount;
  final bool isActive;
  final DateTime validFrom;
  final DateTime validUntil;
  final List<String>? applicableStores;
  final List<String>? applicableProducts;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  DiscountCode({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.discountType,
    required this.discountValue,
    required this.minimumOrderAmount,
    this.maximumDiscountAmount,
    this.usageLimit,
    required this.usedCount,
    required this.isActive,
    required this.validFrom,
    required this.validUntil,
    this.applicableStores,
    this.applicableProducts,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DiscountCode.fromJson(Map<String, dynamic> json) =>
      _$DiscountCodeFromJson(json);
  Map<String, dynamic> toJson() => _$DiscountCodeToJson(this);

  String get discountTypeText {
    switch (discountType) {
      case 'percentage':
        return 'เปอร์เซ็นต์';
      case 'fixed_amount':
        return 'จำนวนเงินคงที่';
      default:
        return discountType;
    }
  }

  String get discountDisplayText {
    if (discountType == 'percentage') {
      return '${discountValue.toInt()}%';
    } else {
      return '${discountValue.toInt()} บาท';
    }
  }

  String get statusText {
    if (!isActive) return 'ไม่ใช้งาน';
    if (DateTime.now().isBefore(validFrom)) return 'ยังไม่เริ่มใช้';
    if (DateTime.now().isAfter(validUntil)) return 'หมดอายุ';
    if (usageLimit != null && usedCount >= usageLimit!) return 'ใช้ครบแล้ว';
    return 'ใช้งานได้';
  }

  bool get isUsable {
    return isActive &&
        DateTime.now().isAfter(validFrom) &&
        DateTime.now().isBefore(validUntil) &&
        (usageLimit == null || usedCount < usageLimit!);
  }

  String get storeScopeText {
    if (applicableStores == null || applicableStores!.isEmpty) {
      return 'ทุกร้าน';
    }
    return 'ร้านเฉพาะ (${applicableStores!.length} ร้าน)';
  }

  String get productScopeText {
    if (applicableProducts == null || applicableProducts!.isEmpty) {
      return 'ทุกสินค้า';
    }
    return 'สินค้าเฉพาะ (${applicableProducts!.length} รายการ)';
  }
}

@JsonSerializable()
class DiscountCodeUsage {
  final String id;
  final String discountCodeId;
  final String userId;
  final String orderId;
  final DateTime usedAt;

  DiscountCodeUsage({
    required this.id,
    required this.discountCodeId,
    required this.userId,
    required this.orderId,
    required this.usedAt,
  });

  factory DiscountCodeUsage.fromJson(Map<String, dynamic> json) =>
      _$DiscountCodeUsageFromJson(json);
  Map<String, dynamic> toJson() => _$DiscountCodeUsageToJson(this);
}

@JsonSerializable()
class OrderDiscount {
  final String id;
  final String orderId;
  final String discountCodeId;
  final double discountAmount;
  final DateTime appliedAt;
  final String? appliedBy;

  OrderDiscount({
    required this.id,
    required this.orderId,
    required this.discountCodeId,
    required this.discountAmount,
    required this.appliedAt,
    this.appliedBy,
  });

  factory OrderDiscount.fromJson(Map<String, dynamic> json) =>
      _$OrderDiscountFromJson(json);
  Map<String, dynamic> toJson() => _$OrderDiscountToJson(this);
}
