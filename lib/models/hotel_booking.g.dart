// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hotel_booking.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HotelBooking _$HotelBookingFromJson(Map<String, dynamic> json) => HotelBooking(
  id: json['id'] as String,
  bookingNumber: json['bookingNumber'] as String,
  customerName: json['customerName'] as String,
  customerEmail: json['customerEmail'] as String,
  customerPhone: json['customerPhone'] as String,
  customerLineId: json['customerLineId'] as String?,
  hotelId: json['hotelId'] as String?,
  roomId: json['roomId'] as String?,
  checkInDate: json['checkInDate'] == null
      ? null
      : DateTime.parse(json['checkInDate'] as String),
  checkOutDate: json['checkOutDate'] == null
      ? null
      : DateTime.parse(json['checkOutDate'] as String),
  totalNights: (json['totalNights'] as num?)?.toInt(),
  checkInTime: json['checkInTime'] as String?,
  checkOutTime: json['checkOutTime'] as String?,
  totalHours: (json['totalHours'] as num?)?.toInt(),
  bookingType: json['bookingType'] as String? ?? 'daily',
  guestsCount: (json['guestsCount'] as num).toInt(),
  totalAmount: (json['totalAmount'] as num).toDouble(),
  depositAmount: (json['depositAmount'] as num?)?.toDouble() ?? 0,
  paymentMethod: json['paymentMethod'] as String? ?? 'cash',
  paymentStatus: json['paymentStatus'] as String? ?? 'pending',
  bookingStatus: json['bookingStatus'] as String? ?? 'pending',
  guests: json['guests'] as List<dynamic>?,
  extras: json['extras'] as List<dynamic>?,
  notes: json['notes'] as List<dynamic>?,
  paymentInfo: json['paymentInfo'] as Map<String, dynamic>?,
  specialRequests: json['specialRequests'] as String?,
  cancellationReason: json['cancellationReason'] as String?,
  cancelledAt: json['cancelledAt'] == null
      ? null
      : DateTime.parse(json['cancelledAt'] as String),
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$HotelBookingToJson(HotelBooking instance) =>
    <String, dynamic>{
      'id': instance.id,
      'bookingNumber': instance.bookingNumber,
      'customerName': instance.customerName,
      'customerEmail': instance.customerEmail,
      'customerPhone': instance.customerPhone,
      'customerLineId': instance.customerLineId,
      'hotelId': instance.hotelId,
      'roomId': instance.roomId,
      'checkInDate': instance.checkInDate?.toIso8601String(),
      'checkOutDate': instance.checkOutDate?.toIso8601String(),
      'totalNights': instance.totalNights,
      'checkInTime': instance.checkInTime,
      'checkOutTime': instance.checkOutTime,
      'totalHours': instance.totalHours,
      'bookingType': instance.bookingType,
      'guestsCount': instance.guestsCount,
      'totalAmount': instance.totalAmount,
      'depositAmount': instance.depositAmount,
      'paymentMethod': instance.paymentMethod,
      'paymentStatus': instance.paymentStatus,
      'bookingStatus': instance.bookingStatus,
      'guests': instance.guests,
      'extras': instance.extras,
      'notes': instance.notes,
      'paymentInfo': instance.paymentInfo,
      'specialRequests': instance.specialRequests,
      'cancellationReason': instance.cancellationReason,
      'cancelledAt': instance.cancelledAt?.toIso8601String(),
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
