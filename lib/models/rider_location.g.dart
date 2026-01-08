// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rider_location.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RiderLocation _$RiderLocationFromJson(Map<String, dynamic> json) =>
    RiderLocation(
      id: json['id'] as String,
      orderId: json['order_id'] as String,
      riderId: json['rider_id'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      recordedAt: DateTime.parse(json['recorded_at'] as String),
      orderStatus: json['order_status'] as String?,
    );

Map<String, dynamic> _$RiderLocationToJson(RiderLocation instance) =>
    <String, dynamic>{
      'id': instance.id,
      'order_id': instance.orderId,
      'rider_id': instance.riderId,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'recorded_at': instance.recordedAt.toIso8601String(),
      'order_status': instance.orderStatus,
    };
