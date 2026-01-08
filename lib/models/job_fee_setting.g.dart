// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'job_fee_setting.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

JobFeeSetting _$JobFeeSettingFromJson(Map<String, dynamic> json) =>
    JobFeeSetting(
      idx: (json['idx'] as num?)?.toInt(),
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      feePercentage: _stringFromJson(json['fee_percentage']),
      minimumFee: _stringFromJson(json['minimum_fee']),
      maximumFee: _stringFromJson(json['maximum_fee']),
      isActive: json['is_active'] as bool,
      isDefault: json['is_default'] as bool,
      effectiveFrom: _dateTimeFromJson(json['effective_from']),
      effectiveTo: _dateTimeFromJson(json['effective_to']),
      createdBy: json['created_by'] as String?,
      createdAt: _dateTimeFromJson(json['created_at']),
      updatedAt: _dateTimeFromJson(json['updated_at']),
    );

Map<String, dynamic> _$JobFeeSettingToJson(JobFeeSetting instance) =>
    <String, dynamic>{
      'idx': instance.idx,
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'fee_percentage': instance.feePercentage,
      'minimum_fee': instance.minimumFee,
      'maximum_fee': instance.maximumFee,
      'is_active': instance.isActive,
      'is_default': instance.isDefault,
      'effective_from': instance.effectiveFrom?.toIso8601String(),
      'effective_to': instance.effectiveTo?.toIso8601String(),
      'created_by': instance.createdBy,
      'created_at': instance.createdAt?.toIso8601String(),
      'updated_at': instance.updatedAt?.toIso8601String(),
    };
