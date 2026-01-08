import 'package:json_annotation/json_annotation.dart';

part 'hotel_property.g.dart';

@JsonSerializable()
class HotelProperty {
  final String id;
  final String ownerId;
  final String ownerName;
  final String ownerEmail;
  final String ownerPhone;
  final String hotelName;
  final String? description;
  final String address;
  final String? hotelPhone;
  final String? hotelEmail;
  final String? website;
  final double? latitude;
  final double? longitude;
  final int? starRating;
  final String? priceRange; // budget, mid-range, luxury
  final String? hotelSize; // small, medium, large, resort
  final int maxRooms;
  final int totalRooms;
  final Map<String, dynamic>? amenities;
  final List<dynamic>? images;
  final Map<String, dynamic>? policies;
  final List<dynamic>? verificationDocuments;
  final bool isActive;
  final bool isVerified;
  final String verificationStatus; // pending, verified, rejected
  final DateTime createdAt;
  final DateTime updatedAt;

  HotelProperty({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.ownerEmail,
    required this.ownerPhone,
    required this.hotelName,
    this.description,
    required this.address,
    this.hotelPhone,
    this.hotelEmail,
    this.website,
    this.latitude,
    this.longitude,
    this.starRating,
    this.priceRange,
    this.hotelSize,
    this.maxRooms = 100,
    this.totalRooms = 0,
    this.amenities,
    this.images,
    this.policies,
    this.verificationDocuments,
    this.isActive = true,
    this.isVerified = false,
    this.verificationStatus = 'pending',
    required this.createdAt,
    required this.updatedAt,
  });

  factory HotelProperty.fromJson(Map<String, dynamic> json) =>
      _$HotelPropertyFromJson(json);
  Map<String, dynamic> toJson() => _$HotelPropertyToJson(this);
}
