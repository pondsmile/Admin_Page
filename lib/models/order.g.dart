// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Order _$OrderFromJson(Map<String, dynamic> json) => Order(
  id: json['id'] as String,
  customerId: json['customerId'] as String,
  storeId: json['storeId'] as String,
  riderId: json['riderId'] as String?,
  status: json['status'] as String,
  paymentStatus: json['paymentStatus'] as String,
  paymentMethod: json['paymentMethod'] as String,
  subtotal: (json['subtotal'] as num).toDouble(),
  deliveryFee: (json['deliveryFee'] as num).toDouble(),
  tax: (json['tax'] as num).toDouble(),
  discount: (json['discount'] as num).toDouble(),
  total: (json['total'] as num).toDouble(),
  specialInstructions: json['specialInstructions'] as String?,
  estimatedDeliveryTime: json['estimatedDeliveryTime'] == null
      ? null
      : DateTime.parse(json['estimatedDeliveryTime'] as String),
  actualDeliveryTime: json['actualDeliveryTime'] == null
      ? null
      : DateTime.parse(json['actualDeliveryTime'] as String),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  isBookmarked: json['isBookmarked'] as bool,
);

Map<String, dynamic> _$OrderToJson(Order instance) => <String, dynamic>{
  'id': instance.id,
  'customerId': instance.customerId,
  'storeId': instance.storeId,
  'riderId': instance.riderId,
  'status': instance.status,
  'paymentStatus': instance.paymentStatus,
  'paymentMethod': instance.paymentMethod,
  'subtotal': instance.subtotal,
  'deliveryFee': instance.deliveryFee,
  'tax': instance.tax,
  'discount': instance.discount,
  'total': instance.total,
  'specialInstructions': instance.specialInstructions,
  'estimatedDeliveryTime': instance.estimatedDeliveryTime?.toIso8601String(),
  'actualDeliveryTime': instance.actualDeliveryTime?.toIso8601String(),
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
  'isBookmarked': instance.isBookmarked,
};
