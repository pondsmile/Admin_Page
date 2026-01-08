// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'discount_code.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DiscountCode _$DiscountCodeFromJson(Map<String, dynamic> json) => DiscountCode(
  id: json['id'] as String,
  code: json['code'] as String,
  name: json['name'] as String,
  description: json['description'] as String?,
  discountType: json['discountType'] as String,
  discountValue: (json['discountValue'] as num).toDouble(),
  minimumOrderAmount: (json['minimumOrderAmount'] as num).toDouble(),
  maximumDiscountAmount: (json['maximumDiscountAmount'] as num?)?.toDouble(),
  usageLimit: (json['usageLimit'] as num?)?.toInt(),
  usedCount: (json['usedCount'] as num).toInt(),
  isActive: json['isActive'] as bool,
  validFrom: DateTime.parse(json['validFrom'] as String),
  validUntil: DateTime.parse(json['validUntil'] as String),
  applicableStores: (json['applicableStores'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  applicableProducts: (json['applicableProducts'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  createdBy: json['createdBy'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$DiscountCodeToJson(DiscountCode instance) =>
    <String, dynamic>{
      'id': instance.id,
      'code': instance.code,
      'name': instance.name,
      'description': instance.description,
      'discountType': instance.discountType,
      'discountValue': instance.discountValue,
      'minimumOrderAmount': instance.minimumOrderAmount,
      'maximumDiscountAmount': instance.maximumDiscountAmount,
      'usageLimit': instance.usageLimit,
      'usedCount': instance.usedCount,
      'isActive': instance.isActive,
      'validFrom': instance.validFrom.toIso8601String(),
      'validUntil': instance.validUntil.toIso8601String(),
      'applicableStores': instance.applicableStores,
      'applicableProducts': instance.applicableProducts,
      'createdBy': instance.createdBy,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

DiscountCodeUsage _$DiscountCodeUsageFromJson(Map<String, dynamic> json) =>
    DiscountCodeUsage(
      id: json['id'] as String,
      discountCodeId: json['discountCodeId'] as String,
      userId: json['userId'] as String,
      orderId: json['orderId'] as String,
      usedAt: DateTime.parse(json['usedAt'] as String),
    );

Map<String, dynamic> _$DiscountCodeUsageToJson(DiscountCodeUsage instance) =>
    <String, dynamic>{
      'id': instance.id,
      'discountCodeId': instance.discountCodeId,
      'userId': instance.userId,
      'orderId': instance.orderId,
      'usedAt': instance.usedAt.toIso8601String(),
    };

OrderDiscount _$OrderDiscountFromJson(Map<String, dynamic> json) =>
    OrderDiscount(
      id: json['id'] as String,
      orderId: json['orderId'] as String,
      discountCodeId: json['discountCodeId'] as String,
      discountAmount: (json['discountAmount'] as num).toDouble(),
      appliedAt: DateTime.parse(json['appliedAt'] as String),
      appliedBy: json['appliedBy'] as String?,
    );

Map<String, dynamic> _$OrderDiscountToJson(OrderDiscount instance) =>
    <String, dynamic>{
      'id': instance.id,
      'orderId': instance.orderId,
      'discountCodeId': instance.discountCodeId,
      'discountAmount': instance.discountAmount,
      'appliedAt': instance.appliedAt.toIso8601String(),
      'appliedBy': instance.appliedBy,
    };
