import 'package:json_annotation/json_annotation.dart';

part 'order.g.dart';

@JsonSerializable()
class Order {
  final String id;
  final String customerId;
  final String storeId;
  final String? riderId;
  final String status; // created, pending, accepted, preparing, ready, assigned, picked_up, delivering, delivered, cancelled, rejected, waiting_payment, waiting_rider_payment
  final String paymentStatus; // pending, paid, failed, cancelled
  final String paymentMethod; // cash, bank_transfer
  final double subtotal;
  final double deliveryFee;
  final double tax;
  final double discount;
  final double total;
  final String? specialInstructions;
  final DateTime? estimatedDeliveryTime;
  final DateTime? actualDeliveryTime;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isBookmarked;

  Order({
    required this.id,
    required this.customerId,
    required this.storeId,
    this.riderId,
    required this.status,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.subtotal,
    required this.deliveryFee,
    required this.tax,
    required this.discount,
    required this.total,
    this.specialInstructions,
    this.estimatedDeliveryTime,
    this.actualDeliveryTime,
    required this.createdAt,
    required this.updatedAt,
    required this.isBookmarked,
  });

  factory Order.fromJson(Map<String, dynamic> json) => _$OrderFromJson(json);
  Map<String, dynamic> toJson() => _$OrderToJson(this);

  String get statusText {
    switch (status) {
      case 'created': return 'สร้างออเดอร์แล้ว';
      case 'pending': return 'รอการยืนยัน';
      case 'accepted': return 'ยืนยันแล้ว';
      case 'preparing': return 'กำลังเตรียม';
      case 'ready': return 'พร้อมจัดส่ง';
      case 'assigned': return 'มอบหมายให้ไรเดอร์แล้ว';
      case 'picked_up': return 'ไรเดอร์รับสินค้าแล้ว';
      case 'delivering': return 'กำลังจัดส่ง';
      case 'delivered': return 'จัดส่งเสร็จแล้ว';
      case 'cancelled': return 'ยกเลิก';
      case 'rejected': return 'ปฏิเสธ';
      case 'waiting_payment': return 'รอการชำระเงิน';
      case 'waiting_rider_payment': return 'รอไรเดอร์จ่ายเงิน';
      default: return status;
    }
  }

  String get paymentStatusText {
    switch (paymentStatus) {
      case 'pending': return 'รอชำระ';
      case 'paid': return 'ชำระแล้ว';
      case 'failed': return 'ล้มเหลว';
      case 'cancelled': return 'ยกเลิก';
      default: return paymentStatus;
    }
  }

  bool get isCompleted => status == 'delivered';
  bool get isCancelled => status == 'cancelled' || status == 'rejected';
  bool get isActive => !isCompleted && !isCancelled;
}
