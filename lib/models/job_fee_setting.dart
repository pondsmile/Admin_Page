import 'package:json_annotation/json_annotation.dart';

part 'job_fee_setting.g.dart';

String _stringFromJson(dynamic value) {
  if (value == null) return '0';
  return value.toString();
}

DateTime? _dateTimeFromJson(dynamic value) {
  if (value == null) return null;
  if (value is String) {
    return DateTime.tryParse(value);
  }
  return null;
}

@JsonSerializable()
class JobFeeSetting {
  final int? idx;
  @JsonKey(name: 'id')
  final String id;
  @JsonKey(name: 'name')
  final String name;
  @JsonKey(name: 'description')
  final String? description;
  @JsonKey(name: 'fee_percentage', fromJson: _stringFromJson)
  final String feePercentage;
  @JsonKey(name: 'minimum_fee', fromJson: _stringFromJson)
  final String minimumFee;
  @JsonKey(name: 'maximum_fee', fromJson: _stringFromJson)
  final String? maximumFee;
  @JsonKey(name: 'is_active')
  final bool isActive;
  @JsonKey(name: 'is_default')
  final bool isDefault;
  @JsonKey(name: 'effective_from', fromJson: _dateTimeFromJson)
  final DateTime? effectiveFrom;
  @JsonKey(name: 'effective_to', fromJson: _dateTimeFromJson)
  final DateTime? effectiveTo;
  @JsonKey(name: 'created_by')
  final String? createdBy;
  @JsonKey(name: 'created_at', fromJson: _dateTimeFromJson)
  final DateTime? createdAt;
  @JsonKey(name: 'updated_at', fromJson: _dateTimeFromJson)
  final DateTime? updatedAt;

  JobFeeSetting({
    this.idx,
    required this.id,
    required this.name,
    this.description,
    required this.feePercentage,
    required this.minimumFee,
    this.maximumFee,
    required this.isActive,
    required this.isDefault,
    this.effectiveFrom,
    this.effectiveTo,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory JobFeeSetting.fromJson(Map<String, dynamic> json) =>
      _$JobFeeSettingFromJson(json);

  Map<String, dynamic> toJson() => _$JobFeeSettingToJson(this);
}
