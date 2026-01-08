import 'package:json_annotation/json_annotation.dart';

part 'hotel_booking.g.dart';

@JsonSerializable()
class HotelBooking {
  final String id;
  final String bookingNumber;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String? customerLineId;
  final String? hotelId;
  final String? roomId;
  final DateTime? checkInDate;
  final DateTime? checkOutDate;
  final int? totalNights;
  final String? checkInTime;
  final String? checkOutTime;
  final int? totalHours;
  final String bookingType; // daily, hourly
  final int guestsCount;
  final double totalAmount;
  final double depositAmount;
  final String paymentMethod; // cash, bank_transfer, credit_card
  final String paymentStatus; // pending, paid, failed, refunded
  final String
  bookingStatus; // pending, confirmed, cancelled, completed, no_show
  final List<dynamic>? guests;
  final List<dynamic>? extras;
  final List<dynamic>? notes;
  final Map<String, dynamic>? paymentInfo;
  final String? specialRequests;
  final String? cancellationReason;
  final DateTime? cancelledAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  HotelBooking({
    required this.id,
    required this.bookingNumber,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    this.customerLineId,
    this.hotelId,
    this.roomId,
    this.checkInDate,
    this.checkOutDate,
    this.totalNights,
    this.checkInTime,
    this.checkOutTime,
    this.totalHours,
    this.bookingType = 'daily',
    required this.guestsCount,
    required this.totalAmount,
    this.depositAmount = 0,
    this.paymentMethod = 'cash',
    this.paymentStatus = 'pending',
    this.bookingStatus = 'pending',
    this.guests,
    this.extras,
    this.notes,
    this.paymentInfo,
    this.specialRequests,
    this.cancellationReason,
    this.cancelledAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory HotelBooking.fromJson(Map<String, dynamic> json) =>
      _$HotelBookingFromJson(json);
  Map<String, dynamic> toJson() => _$HotelBookingToJson(this);
}
