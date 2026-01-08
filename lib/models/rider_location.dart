import 'package:json_annotation/json_annotation.dart';

part 'rider_location.g.dart';

@JsonSerializable()
class RiderLocation {
  final String id;
  @JsonKey(name: 'order_id')
  final String orderId;
  @JsonKey(name: 'rider_id')
  final String riderId;
  final double latitude;
  final double longitude;
  @JsonKey(name: 'recorded_at')
  final DateTime recordedAt;
  @JsonKey(name: 'order_status')
  final String? orderStatus;

  RiderLocation({
    required this.id,
    required this.orderId,
    required this.riderId,
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    this.orderStatus,
  });

  factory RiderLocation.fromJson(Map<String, dynamic> json) =>
      _$RiderLocationFromJson(json);

  Map<String, dynamic> toJson() => _$RiderLocationToJson(this);
}
