import 'package:json_annotation/json_annotation.dart';

part 'delivery_fee_setting.g.dart';

String _stringFromJson(dynamic value) {
  if (value == null) return '0';
  return value.toString();
}

@JsonSerializable()
class DeliveryFeeSetting {
  final int? idx;
  @JsonKey(name: 'id')
  final String id;
  @JsonKey(name: 'name')
  final String name;
  @JsonKey(name: 'description')
  final String? description;
  @JsonKey(name: 'base_fee', fromJson: _stringFromJson)
  final String baseFee;
  @JsonKey(name: 'distance_fee_per_km', fromJson: _stringFromJson)
  final String? distanceFeePerKm;
  @JsonKey(name: 'max_delivery_distance')
  final int? maxDeliveryDistance;
  @JsonKey(name: 'minimum_order_amount', fromJson: _stringFromJson)
  final String? minimumOrderAmount;
  @JsonKey(name: 'free_delivery_threshold', fromJson: _stringFromJson)
  final String? freeDeliveryThreshold;
  @JsonKey(name: 'peak_hour_multiplier', fromJson: _stringFromJson)
  final String? peakHourMultiplier;
  @JsonKey(name: 'peak_hour_start')
  final String? peakHourStart;
  @JsonKey(name: 'peak_hour_end')
  final String? peakHourEnd;
  @JsonKey(name: 'is_active')
  final bool isActive;
  @JsonKey(name: 'is_default')
  final bool isDefault;
  @JsonKey(name: 'created_by')
  final String? createdBy;
  @JsonKey(name: 'created_at')
  final DateTime? createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime? updatedAt;

  DeliveryFeeSetting({
    this.idx,
    required this.id,
    required this.name,
    this.description,
    required this.baseFee,
    this.distanceFeePerKm,
    this.maxDeliveryDistance,
    this.minimumOrderAmount,
    this.freeDeliveryThreshold,
    this.peakHourMultiplier,
    this.peakHourStart,
    this.peakHourEnd,
    required this.isActive,
    required this.isDefault,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory DeliveryFeeSetting.fromJson(Map<String, dynamic> json) =>
      _$DeliveryFeeSettingFromJson(json);

  Map<String, dynamic> toJson() => _$DeliveryFeeSettingToJson(this);

  DeliveryFeeSetting copyWith({
    int? idx,
    String? id,
    String? name,
    String? description,
    String? baseFee,
    String? distanceFeePerKm,
    int? maxDeliveryDistance,
    String? minimumOrderAmount,
    String? freeDeliveryThreshold,
    String? peakHourMultiplier,
    String? peakHourStart,
    String? peakHourEnd,
    bool? isActive,
    bool? isDefault,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DeliveryFeeSetting(
      idx: idx ?? this.idx,
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      baseFee: baseFee ?? this.baseFee,
      distanceFeePerKm: distanceFeePerKm ?? this.distanceFeePerKm,
      maxDeliveryDistance: maxDeliveryDistance ?? this.maxDeliveryDistance,
      minimumOrderAmount: minimumOrderAmount ?? this.minimumOrderAmount,
      freeDeliveryThreshold:
          freeDeliveryThreshold ?? this.freeDeliveryThreshold,
      peakHourMultiplier: peakHourMultiplier ?? this.peakHourMultiplier,
      peakHourStart: peakHourStart ?? this.peakHourStart,
      peakHourEnd: peakHourEnd ?? this.peakHourEnd,
      isActive: isActive ?? this.isActive,
      isDefault: isDefault ?? this.isDefault,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
