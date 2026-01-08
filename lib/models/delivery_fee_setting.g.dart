// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'delivery_fee_setting.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DeliveryFeeSetting _$DeliveryFeeSettingFromJson(Map<String, dynamic> json) =>
    DeliveryFeeSetting(
      idx: (json['idx'] as num?)?.toInt(),
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      baseFee: _stringFromJson(json['base_fee']),
      distanceFeePerKm: _stringFromJson(json['distance_fee_per_km']),
      maxDeliveryDistance: (json['max_delivery_distance'] as num?)?.toInt(),
      minimumOrderAmount: _stringFromJson(json['minimum_order_amount']),
      freeDeliveryThreshold: _stringFromJson(json['free_delivery_threshold']),
      peakHourMultiplier: _stringFromJson(json['peak_hour_multiplier']),
      peakHourStart: json['peak_hour_start'] as String?,
      peakHourEnd: json['peak_hour_end'] as String?,
      isActive: json['is_active'] as bool,
      isDefault: json['is_default'] as bool,
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$DeliveryFeeSettingToJson(DeliveryFeeSetting instance) =>
    <String, dynamic>{
      'idx': instance.idx,
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'base_fee': instance.baseFee,
      'distance_fee_per_km': instance.distanceFeePerKm,
      'max_delivery_distance': instance.maxDeliveryDistance,
      'minimum_order_amount': instance.minimumOrderAmount,
      'free_delivery_threshold': instance.freeDeliveryThreshold,
      'peak_hour_multiplier': instance.peakHourMultiplier,
      'peak_hour_start': instance.peakHourStart,
      'peak_hour_end': instance.peakHourEnd,
      'is_active': instance.isActive,
      'is_default': instance.isDefault,
      'created_by': instance.createdBy,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };
