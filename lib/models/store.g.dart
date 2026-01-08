// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Store _$StoreFromJson(Map<String, dynamic> json) => Store(
  id: json['id'] as String,
  name: json['name'] as String,
  description: json['description'] as String?,
  address: json['address'] as String,
  phoneNumber: json['phoneNumber'] as String?,
  lineId: json['lineId'] as String?,
  logoUrl: json['logoUrl'] as String?,
  bannerUrl: json['bannerUrl'] as String?,
  categoryId: json['categoryId'] as String,
  ownerId: json['ownerId'] as String,
  isActive: json['isActive'] as bool,
  isOpen: json['isOpen'] as bool,
  isSuspended: json['isSuspended'] as bool,
  autoAcceptOrders: json['autoAcceptOrders'] as bool,
  deliveryRadius: (json['deliveryRadius'] as num).toDouble(),
  minimumOrderAmount: (json['minimumOrderAmount'] as num).toDouble(),
  averageRating: (json['averageRating'] as num).toDouble(),
  totalReviews: (json['totalReviews'] as num).toInt(),
  totalOrders: (json['totalOrders'] as num).toInt(),
  totalSales: (json['totalSales'] as num).toDouble(),
  openingHours: json['openingHours'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$StoreToJson(Store instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'description': instance.description,
  'address': instance.address,
  'phoneNumber': instance.phoneNumber,
  'lineId': instance.lineId,
  'logoUrl': instance.logoUrl,
  'bannerUrl': instance.bannerUrl,
  'categoryId': instance.categoryId,
  'ownerId': instance.ownerId,
  'isActive': instance.isActive,
  'isOpen': instance.isOpen,
  'isSuspended': instance.isSuspended,
  'autoAcceptOrders': instance.autoAcceptOrders,
  'deliveryRadius': instance.deliveryRadius,
  'minimumOrderAmount': instance.minimumOrderAmount,
  'averageRating': instance.averageRating,
  'totalReviews': instance.totalReviews,
  'totalOrders': instance.totalOrders,
  'totalSales': instance.totalSales,
  'openingHours': instance.openingHours,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
};
