import 'package:json_annotation/json_annotation.dart';

part 'rider.g.dart';

@JsonSerializable()
class Rider {
  final String id;
  final String userId;
  final String firstName;
  final String lastName;
  final String phoneNumber;
  final String? lineId;
  final String vehicleType; // motorcycle, car, bicycle
  final String? licensePlate;
  final String? vehicleBrand;
  final String? vehicleModel;
  final String? vehicleColor;
  final String? licenseNumber;
  final String? taxNumber;
  final String? insuranceNumber;
  final String? bankAccountNumber;
  final String? bankName;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final bool isAvailable;
  final bool isActive;
  final bool documentsVerified;
  final double averageRating;
  final int totalReviews;
  final int totalDeliveries;
  final double totalEarnings;
  final DateTime createdAt;
  final DateTime updatedAt;

  Rider({
    required this.id,
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.phoneNumber,
    this.lineId,
    required this.vehicleType,
    this.licensePlate,
    this.vehicleBrand,
    this.vehicleModel,
    this.vehicleColor,
    this.licenseNumber,
    this.taxNumber,
    this.insuranceNumber,
    this.bankAccountNumber,
    this.bankName,
    this.emergencyContactName,
    this.emergencyContactPhone,
    required this.isAvailable,
    required this.isActive,
    required this.documentsVerified,
    required this.averageRating,
    required this.totalReviews,
    required this.totalDeliveries,
    required this.totalEarnings,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Rider.fromJson(Map<String, dynamic> json) => _$RiderFromJson(json);
  Map<String, dynamic> toJson() => _$RiderToJson(this);

  String get fullName => '$firstName $lastName';
  
  String get vehicleTypeText {
    switch (vehicleType) {
      case 'motorcycle': return 'มอเตอร์ไซค์';
      case 'car': return 'รถยนต์';
      case 'bicycle': return 'จักรยาน';
      default: return vehicleType;
    }
  }

  String get status {
    if (!isActive) return 'ปิดใช้งาน';
    if (!isAvailable) return 'ไม่ว่าง';
    return 'ว่าง';
  }

  bool get canAcceptOrders => isActive && isAvailable && documentsVerified;
}
