// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hotel_property.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HotelProperty _$HotelPropertyFromJson(Map<String, dynamic> json) =>
    HotelProperty(
      id: json['id'] as String,
      ownerId: json['ownerId'] as String,
      ownerName: json['ownerName'] as String,
      ownerEmail: json['ownerEmail'] as String,
      ownerPhone: json['ownerPhone'] as String,
      hotelName: json['hotelName'] as String,
      description: json['description'] as String?,
      address: json['address'] as String,
      hotelPhone: json['hotelPhone'] as String?,
      hotelEmail: json['hotelEmail'] as String?,
      website: json['website'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      starRating: (json['starRating'] as num?)?.toInt(),
      priceRange: json['priceRange'] as String?,
      hotelSize: json['hotelSize'] as String?,
      maxRooms: (json['maxRooms'] as num?)?.toInt() ?? 100,
      totalRooms: (json['totalRooms'] as num?)?.toInt() ?? 0,
      amenities: json['amenities'] as Map<String, dynamic>?,
      images: json['images'] as List<dynamic>?,
      policies: json['policies'] as Map<String, dynamic>?,
      verificationDocuments: json['verificationDocuments'] as List<dynamic>?,
      isActive: json['isActive'] as bool? ?? true,
      isVerified: json['isVerified'] as bool? ?? false,
      verificationStatus: json['verificationStatus'] as String? ?? 'pending',
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$HotelPropertyToJson(HotelProperty instance) =>
    <String, dynamic>{
      'id': instance.id,
      'ownerId': instance.ownerId,
      'ownerName': instance.ownerName,
      'ownerEmail': instance.ownerEmail,
      'ownerPhone': instance.ownerPhone,
      'hotelName': instance.hotelName,
      'description': instance.description,
      'address': instance.address,
      'hotelPhone': instance.hotelPhone,
      'hotelEmail': instance.hotelEmail,
      'website': instance.website,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'starRating': instance.starRating,
      'priceRange': instance.priceRange,
      'hotelSize': instance.hotelSize,
      'maxRooms': instance.maxRooms,
      'totalRooms': instance.totalRooms,
      'amenities': instance.amenities,
      'images': instance.images,
      'policies': instance.policies,
      'verificationDocuments': instance.verificationDocuments,
      'isActive': instance.isActive,
      'isVerified': instance.isVerified,
      'verificationStatus': instance.verificationStatus,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
