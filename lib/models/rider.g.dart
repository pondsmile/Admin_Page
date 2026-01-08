// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rider.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Rider _$RiderFromJson(Map<String, dynamic> json) => Rider(
  id: json['id'] as String,
  userId: json['userId'] as String,
  firstName: json['firstName'] as String,
  lastName: json['lastName'] as String,
  phoneNumber: json['phoneNumber'] as String,
  lineId: json['lineId'] as String?,
  vehicleType: json['vehicleType'] as String,
  licensePlate: json['licensePlate'] as String?,
  vehicleBrand: json['vehicleBrand'] as String?,
  vehicleModel: json['vehicleModel'] as String?,
  vehicleColor: json['vehicleColor'] as String?,
  licenseNumber: json['licenseNumber'] as String?,
  taxNumber: json['taxNumber'] as String?,
  insuranceNumber: json['insuranceNumber'] as String?,
  bankAccountNumber: json['bankAccountNumber'] as String?,
  bankName: json['bankName'] as String?,
  emergencyContactName: json['emergencyContactName'] as String?,
  emergencyContactPhone: json['emergencyContactPhone'] as String?,
  isAvailable: json['isAvailable'] as bool,
  isActive: json['isActive'] as bool,
  documentsVerified: json['documentsVerified'] as bool,
  averageRating: (json['averageRating'] as num).toDouble(),
  totalReviews: (json['totalReviews'] as num).toInt(),
  totalDeliveries: (json['totalDeliveries'] as num).toInt(),
  totalEarnings: (json['totalEarnings'] as num).toDouble(),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$RiderToJson(Rider instance) => <String, dynamic>{
  'id': instance.id,
  'userId': instance.userId,
  'firstName': instance.firstName,
  'lastName': instance.lastName,
  'phoneNumber': instance.phoneNumber,
  'lineId': instance.lineId,
  'vehicleType': instance.vehicleType,
  'licensePlate': instance.licensePlate,
  'vehicleBrand': instance.vehicleBrand,
  'vehicleModel': instance.vehicleModel,
  'vehicleColor': instance.vehicleColor,
  'licenseNumber': instance.licenseNumber,
  'taxNumber': instance.taxNumber,
  'insuranceNumber': instance.insuranceNumber,
  'bankAccountNumber': instance.bankAccountNumber,
  'bankName': instance.bankName,
  'emergencyContactName': instance.emergencyContactName,
  'emergencyContactPhone': instance.emergencyContactPhone,
  'isAvailable': instance.isAvailable,
  'isActive': instance.isActive,
  'documentsVerified': instance.documentsVerified,
  'averageRating': instance.averageRating,
  'totalReviews': instance.totalReviews,
  'totalDeliveries': instance.totalDeliveries,
  'totalEarnings': instance.totalEarnings,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
};
