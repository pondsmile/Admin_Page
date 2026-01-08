import 'package:json_annotation/json_annotation.dart';

part 'delivery_fee_config_v2.g.dart';

double? _doubleFromJson(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  return double.tryParse(value.toString());
}

double _doubleFromJsonRequired(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0.0;
}

int _intFromJsonRequired(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is double) return value.toInt();
  return int.tryParse(value.toString()) ?? 0;
}

@JsonSerializable()
class DeliveryFeeConfigV2 {
  @JsonKey(name: 'id')
  final String id;

  @JsonKey(name: 'name')
  final String name;

  @JsonKey(name: 'description')
  final String? description;

  @JsonKey(name: 'is_active')
  final bool isActive;

  @JsonKey(name: 'is_default')
  final bool isDefault;

  @JsonKey(name: 'minimum_order_amount', fromJson: _doubleFromJson)
  final double? minimumOrderAmount;

  @JsonKey(name: 'free_delivery_threshold', fromJson: _doubleFromJson)
  final double? freeDeliveryThreshold;

  @JsonKey(name: 'peak_hour_multiplier', fromJson: _doubleFromJson)
  final double? peakHourMultiplier;

  @JsonKey(name: 'peak_hour_start')
  final String? peakHourStart;

  @JsonKey(name: 'peak_hour_end')
  final String? peakHourEnd;

  @JsonKey(name: 'max_delivery_distance', fromJson: _doubleFromJson)
  final double? maxDeliveryDistance;

  @JsonKey(name: 'created_by')
  final String? createdBy;

  @JsonKey(name: 'created_at')
  final DateTime? createdAt;

  @JsonKey(name: 'updated_at')
  final DateTime? updatedAt;

  @JsonKey(name: 'tiers', includeFromJson: false, includeToJson: false)
  final List<DeliveryFeeTier>? tiers;

  DeliveryFeeConfigV2({
    required this.id,
    required this.name,
    this.description,
    required this.isActive,
    required this.isDefault,
    this.minimumOrderAmount,
    this.freeDeliveryThreshold,
    this.peakHourMultiplier,
    this.peakHourStart,
    this.peakHourEnd,
    this.maxDeliveryDistance,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
    this.tiers,
  });

  factory DeliveryFeeConfigV2.fromJson(Map<String, dynamic> json) =>
      _$DeliveryFeeConfigV2FromJson(json);

  Map<String, dynamic> toJson() => _$DeliveryFeeConfigV2ToJson(this);

  DeliveryFeeConfigV2 copyWith({
    String? id,
    String? name,
    String? description,
    bool? isActive,
    bool? isDefault,
    double? minimumOrderAmount,
    double? freeDeliveryThreshold,
    double? peakHourMultiplier,
    String? peakHourStart,
    String? peakHourEnd,
    double? maxDeliveryDistance,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<DeliveryFeeTier>? tiers,
  }) {
    return DeliveryFeeConfigV2(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      isDefault: isDefault ?? this.isDefault,
      minimumOrderAmount: minimumOrderAmount ?? this.minimumOrderAmount,
      freeDeliveryThreshold:
          freeDeliveryThreshold ?? this.freeDeliveryThreshold,
      peakHourMultiplier: peakHourMultiplier ?? this.peakHourMultiplier,
      peakHourStart: peakHourStart ?? this.peakHourStart,
      peakHourEnd: peakHourEnd ?? this.peakHourEnd,
      maxDeliveryDistance: maxDeliveryDistance ?? this.maxDeliveryDistance,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      tiers: tiers ?? this.tiers,
    );
  }
}

@JsonSerializable()
class DeliveryFeeTier {
  @JsonKey(name: 'id')
  final String id;

  @JsonKey(name: 'config_id')
  final String configId;

  @JsonKey(name: 'min_distance', fromJson: _doubleFromJsonRequired)
  final double minDistance;

  @JsonKey(name: 'max_distance', fromJson: _doubleFromJson)
  final double? maxDistance;

  @JsonKey(name: 'fee', fromJson: _doubleFromJsonRequired)
  final double fee;

  @JsonKey(name: 'sort_order', fromJson: _intFromJsonRequired)
  final int sortOrder;

  @JsonKey(name: 'created_at')
  final DateTime? createdAt;

  @JsonKey(name: 'updated_at')
  final DateTime? updatedAt;

  DeliveryFeeTier({
    required this.id,
    required this.configId,
    required this.minDistance,
    this.maxDistance,
    required this.fee,
    required this.sortOrder,
    this.createdAt,
    this.updatedAt,
  });

  factory DeliveryFeeTier.fromJson(Map<String, dynamic> json) =>
      _$DeliveryFeeTierFromJson(json);

  Map<String, dynamic> toJson() => _$DeliveryFeeTierToJson(this);

  DeliveryFeeTier copyWith({
    String? id,
    String? configId,
    double? minDistance,
    double? maxDistance,
    double? fee,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DeliveryFeeTier(
      id: id ?? this.id,
      configId: configId ?? this.configId,
      minDistance: minDistance ?? this.minDistance,
      maxDistance: maxDistance ?? this.maxDistance,
      fee: fee ?? this.fee,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
