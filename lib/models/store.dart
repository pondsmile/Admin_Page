import 'package:json_annotation/json_annotation.dart';

part 'store.g.dart';

@JsonSerializable()
class Store {
  final String id;
  final String name;
  final String? description;
  final String address;
  final String? phoneNumber;
  final String? lineId;
  final String? logoUrl;
  final String? bannerUrl;
  final String categoryId;
  final String ownerId;
  final bool isActive;
  final bool isOpen;
  final bool isSuspended;
  final bool autoAcceptOrders;
  final double deliveryRadius; // in kilometers
  final double minimumOrderAmount;
  final double averageRating;
  final int totalReviews;
  final int totalOrders;
  final double totalSales;
  final String? openingHours; // JSON string
  final DateTime createdAt;
  final DateTime updatedAt;

  Store({
    required this.id,
    required this.name,
    this.description,
    required this.address,
    this.phoneNumber,
    this.lineId,
    this.logoUrl,
    this.bannerUrl,
    required this.categoryId,
    required this.ownerId,
    required this.isActive,
    required this.isOpen,
    required this.isSuspended,
    required this.autoAcceptOrders,
    required this.deliveryRadius,
    required this.minimumOrderAmount,
    required this.averageRating,
    required this.totalReviews,
    required this.totalOrders,
    required this.totalSales,
    this.openingHours,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Store.fromJson(Map<String, dynamic> json) => _$StoreFromJson(json);
  Map<String, dynamic> toJson() => _$StoreToJson(this);

  bool get canAcceptOrders => isActive && isOpen && !isSuspended;
  String get status {
    if (isSuspended) return 'ระงับ';
    if (!isActive) return 'ปิดใช้งาน';
    if (!isOpen) return 'ปิด';
    return 'เปิด';
  }
}
