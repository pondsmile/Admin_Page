// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delivery_fee_config_v2.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeliveryFeeConfigV2 _$DeliveryFeeConfigV2FromJson(Map<String, dynamic> json) =>
    DeliveryFeeConfigV2(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      isActive: json['is_active'] as bool,
      isDefault: json['is_default'] as bool,
      minimumOrderAmount: _doubleFromJson(json['minimum_order_amount']),
      freeDeliveryThreshold: _doubleFromJson(json['free_delivery_threshold']),
      peakHourMultiplier: _doubleFromJson(json['peak_hour_multiplier']),
      peakHourStart: json['peak_hour_start'] as String?,
      peakHourEnd: json['peak_hour_end'] as String?,
      maxDeliveryDistance: _doubleFromJson(json['max_delivery_distance']),
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$DeliveryFeeConfigV2ToJson(
  DeliveryFeeConfigV2 instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'description': instance.description,
  'is_active': instance.isActive,
  'is_default': instance.isDefault,
  'minimum_order_amount': instance.minimumOrderAmount,
  'free_delivery_threshold': instance.freeDeliveryThreshold,
  'peak_hour_multiplier': instance.peakHourMultiplier,
  'peak_hour_start': instance.peakHourStart,
  'peak_hour_end': instance.peakHourEnd,
  'max_delivery_distance': instance.maxDeliveryDistance,
  'created_by': instance.createdBy,
  'created_at': instance.createdAt?.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
};

DeliveryFeeTier _$DeliveryFeeTierFromJson(Map<String, dynamic> json) =>
    DeliveryFeeTier(
      id: json['id'] as String,
      configId: json['config_id'] as String,
      minDistance: _doubleFromJsonRequired(json['min_distance']),
      maxDistance: _doubleFromJson(json['max_distance']),
      fee: _doubleFromJsonRequired(json['fee']),
      sortOrder: _intFromJsonRequired(json['sort_order']),
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$DeliveryFeeTierToJson(DeliveryFeeTier instance) =>
    <String, dynamic>{
      'id': instance.id,
      'config_id': instance.configId,
      'min_distance': instance.minDistance,
      'max_distance': instance.maxDistance,
      'fee': instance.fee,
      'sort_order': instance.sortOrder,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };
