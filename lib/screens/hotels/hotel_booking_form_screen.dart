import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';

class HotelBookingFormScreen extends StatefulWidget {
  final Map<String, dynamic>? booking;
  final String? hotelId;

  const HotelBookingFormScreen({super.key, this.booking, this.hotelId});

  @override
  State<HotelBookingFormScreen> createState() => _HotelBookingFormScreenState();
}

class _HotelBookingFormScreenState extends State<HotelBookingFormScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  final _formKey = GlobalKey<FormState>();

  // Controllers
  late TextEditingController _bookingNumberController;
  late TextEditingController _customerNameController;
  late TextEditingController _customerEmailController;
  late TextEditingController _customerPhoneController;
  late TextEditingController _customerLineIdController;
  late TextEditingController _totalAmountController;
  late TextEditingController _depositAmountController;
  late TextEditingController _guestsCountController;
  late TextEditingController _specialRequestsController;

  // Form values
  String? _hotelId;
  String? _roomId;
  DateTime? _checkInDate;
  DateTime? _checkOutDate;
  String? _checkInTime;
  String? _checkOutTime;
  String _bookingType = 'daily';
  String _paymentMethod = 'cash';
  String _paymentStatus = 'pending';
  String _bookingStatus = 'pending';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    if (widget.booking != null) {
      _loadBookingData();
    } else {
      _hotelId = widget.hotelId;
      _generateBookingNumber();
    }
  }

  @override
  void dispose() {
    _bookingNumberController.dispose();
    _customerNameController.dispose();
    _customerEmailController.dispose();
    _customerPhoneController.dispose();
    _customerLineIdController.dispose();
    _totalAmountController.dispose();
    _depositAmountController.dispose();
    _guestsCountController.dispose();
    _specialRequestsController.dispose();
    super.dispose();
  }

  void _initializeControllers() {
    _bookingNumberController = TextEditingController();
    _customerNameController = TextEditingController();
    _customerEmailController = TextEditingController();
    _customerPhoneController = TextEditingController();
    _customerLineIdController = TextEditingController();
    _totalAmountController = TextEditingController();
    _depositAmountController = TextEditingController(text: '0');
    _guestsCountController = TextEditingController(text: '1');
    _specialRequestsController = TextEditingController();
  }

  void _generateBookingNumber() {
    final now = DateTime.now();
    final number =
        'HT${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}${now.millisecondsSinceEpoch.toString().substring(7)}';
    _bookingNumberController.text = number;
  }

  void _loadBookingData() {
    final booking = widget.booking!;

    _bookingNumberController.text = booking['booking_number'] ?? '';
    _customerNameController.text = booking['customer_name'] ?? '';
    _customerEmailController.text = booking['customer_email'] ?? '';
    _customerPhoneController.text = booking['customer_phone'] ?? '';
    _customerLineIdController.text = booking['customer_line_id'] ?? '';
    _totalAmountController.text = (booking['total_amount'] ?? 0.0).toString();
    _depositAmountController.text = (booking['deposit_amount'] ?? 0.0)
        .toString();
    _guestsCountController.text = (booking['guests_count'] ?? 1).toString();
    _specialRequestsController.text = booking['special_requests'] ?? '';

    _hotelId = booking['hotel_id'];
    _roomId = booking['room_id'];
    _checkInDate = booking['check_in_date'] != null
        ? DateTime.parse(booking['check_in_date'])
        : null;
    _checkOutDate = booking['check_out_date'] != null
        ? DateTime.parse(booking['check_out_date'])
        : null;
    _checkInTime = booking['check_in_time'];
    _checkOutTime = booking['check_out_time'];
    _bookingType = booking['booking_type'] ?? 'daily';
    _paymentMethod = booking['payment_method'] ?? 'cash';
    _paymentStatus = booking['payment_status'] ?? 'pending';
    _bookingStatus = booking['booking_status'] ?? 'pending';
  }

  Future<void> _saveBookingData() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      setState(() {
        _isSaving = true;
      });

      final bookingData = {
        'booking_number': _bookingNumberController.text.trim(),
        'customer_name': _customerNameController.text.trim(),
        'customer_email': _customerEmailController.text.trim(),
        'customer_phone': _customerPhoneController.text.trim(),
        'customer_line_id': _customerLineIdController.text.trim().isEmpty
            ? null
            : _customerLineIdController.text.trim(),
        'hotel_id': _hotelId,
        'room_id': _roomId,
        'check_in_date': _checkInDate?.toIso8601String().split('T')[0],
        'check_out_date': _checkOutDate?.toIso8601String().split('T')[0],
        'check_in_time': _checkInTime,
        'check_out_time': _checkOutTime,
        'booking_type': _bookingType,
        'guests_count': int.tryParse(_guestsCountController.text) ?? 1,
        'total_amount': double.tryParse(_totalAmountController.text) ?? 0.0,
        'deposit_amount': double.tryParse(_depositAmountController.text) ?? 0.0,
        'payment_method': _paymentMethod,
        'payment_status': _paymentStatus,
        'booking_status': _bookingStatus,
        'special_requests': _specialRequestsController.text.trim().isEmpty
            ? null
            : _specialRequestsController.text.trim(),
        'guests': [],
        'extras': [],
        'notes': [],
        'payment_info': {},
      };

      if (widget.booking != null) {
        await _supabaseService.updateHotelBooking(
          widget.booking!['id'],
          bookingData,
        );
      } else {
        await _supabaseService.createHotelBooking(bookingData);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppConstants.surfaceColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.booking != null
                        ? 'บันทึกข้อมูลการจองเรียบร้อยแล้ว'
                        : 'เพิ่มการจองเรียบร้อยแล้ว',
                  ),
                ),
              ],
            ),
            backgroundColor: _primaryColor,
          ),
        );

        Navigator.of(context).pop(true);
      }
    } catch (e) {
      print('Error saving booking: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: ${e.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _selectDate(BuildContext context, bool isCheckIn) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isCheckIn
          ? (_checkInDate ?? DateTime.now())
          : (_checkOutDate ?? DateTime.now().add(const Duration(days: 1))),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        if (isCheckIn) {
          _checkInDate = picked;
        } else {
          _checkOutDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(widget.booking != null ? 'แก้ไขการจอง' : 'เพิ่มการจอง'),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton.icon(
              onPressed: _saveBookingData,
              icon: const Icon(Icons.save_rounded),
              label: const Text('บันทึก'),
              style: TextButton.styleFrom(
                foregroundColor: AppConstants.surfaceColor,
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionCard(
                title: 'ข้อมูลการจอง',
                icon: Icons.book_rounded,
                child: _buildBookingInfoSection(),
              ),
              const SizedBox(height: 24),
              _buildSectionCard(
                title: 'ข้อมูลลูกค้า',
                icon: Icons.person_rounded,
                child: _buildCustomerInfoSection(),
              ),
              const SizedBox(height: 24),
              _buildSectionCard(
                title: 'รายละเอียดการจอง',
                icon: Icons.info_rounded,
                child: _buildBookingDetailsSection(),
              ),
              const SizedBox(height: 24),
              _buildSectionCard(
                title: 'สถานะ',
                icon: Icons.settings_rounded,
                child: _buildStatusSection(),
              ),
              const SizedBox(height: 32),
              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: _primaryColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: _primaryColor, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildBookingInfoSection() {
    return TextFormField(
      controller: _bookingNumberController,
      decoration: InputDecoration(
        labelText: 'หมายเลขการจอง',
        hintText: 'HT20240101001',
        prefixIcon: Icon(
          Icons.confirmation_number_rounded,
          color: _primaryColor,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _primaryColor, width: 2),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'กรุณากรอกหมายเลขการจอง';
        }
        return null;
      },
    );
  }

  Widget _buildCustomerInfoSection() {
    return Column(
      children: [
        TextFormField(
          controller: _customerNameController,
          decoration: InputDecoration(
            labelText: 'ชื่อลูกค้า',
            hintText: 'กรอกชื่อลูกค้า',
            prefixIcon: Icon(
              Icons.person_outline_rounded,
              color: _primaryColor,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'กรุณากรอกชื่อลูกค้า';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _customerEmailController,
          decoration: InputDecoration(
            labelText: 'อีเมล',
            hintText: 'customer@email.com',
            prefixIcon: Icon(Icons.email_outlined, color: _primaryColor),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
          ),
          keyboardType: TextInputType.emailAddress,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'กรุณากรอกอีเมล';
            }
            if (!value.contains('@')) {
              return 'รูปแบบอีเมลไม่ถูกต้อง';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _customerPhoneController,
          decoration: InputDecoration(
            labelText: 'เบอร์โทร',
            hintText: '0812345678',
            prefixIcon: Icon(Icons.phone_outlined, color: _primaryColor),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
          ),
          keyboardType: TextInputType.phone,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'กรุณากรอกเบอร์โทร';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _customerLineIdController,
          decoration: InputDecoration(
            labelText: 'Line ID (ไม่บังคับ)',
            hintText: 'line_id',
            prefixIcon: Icon(
              Icons.chat_bubble_outline_rounded,
              color: _primaryColor,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBookingDetailsSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => _selectDate(context, true),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'วัน Check-in',
                    prefixIcon: Icon(
                      Icons.calendar_today_outlined,
                      color: _primaryColor,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.withOpacity(0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: _primaryColor, width: 2),
                    ),
                  ),
                  child: Text(
                    _checkInDate != null
                        ? DateFormat('dd/MM/yyyy').format(_checkInDate!)
                        : 'เลือกวัน',
                    style: TextStyle(
                      color: _checkInDate != null
                          ? Theme.of(context).colorScheme.onSurface
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: InkWell(
                onTap: () => _selectDate(context, false),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'วัน Check-out',
                    prefixIcon: Icon(
                      Icons.event_outlined,
                      color: _primaryColor,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.withOpacity(0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: _primaryColor, width: 2),
                    ),
                  ),
                  child: Text(
                    _checkOutDate != null
                        ? DateFormat('dd/MM/yyyy').format(_checkOutDate!)
                        : 'เลือกวัน',
                    style: TextStyle(
                      color: _checkOutDate != null
                          ? Theme.of(context).colorScheme.onSurface
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _bookingType,
                decoration: InputDecoration(
                  labelText: 'ประเภทการจอง',
                  prefixIcon: Icon(
                    Icons.category_outlined,
                    color: _primaryColor,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withOpacity(0.3),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _primaryColor, width: 2),
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: 'daily', child: Text('รายวัน')),
                  DropdownMenuItem(value: 'hourly', child: Text('รายชั่วโมง')),
                ],
                onChanged: (value) {
                  setState(() {
                    _bookingType = value!;
                  });
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _guestsCountController,
                decoration: InputDecoration(
                  labelText: 'จำนวนผู้เข้าพัก',
                  prefixIcon: Icon(
                    Icons.people_outline_rounded,
                    color: _primaryColor,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withOpacity(0.3),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _primaryColor, width: 2),
                  ),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณากรอกจำนวนผู้เข้าพัก';
                  }
                  final count = int.tryParse(value);
                  if (count == null || count < 1) {
                    return 'กรุณากรอกจำนวนที่ถูกต้อง';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _totalAmountController,
                decoration: InputDecoration(
                  labelText: 'ยอดรวม',
                  prefixIcon: Icon(
                    Icons.attach_money_rounded,
                    color: _primaryColor,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withOpacity(0.3),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _primaryColor, width: 2),
                  ),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณากรอกยอดรวม';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _depositAmountController,
                decoration: InputDecoration(
                  labelText: 'มัดจำ',
                  prefixIcon: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: _primaryColor,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withOpacity(0.3),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _primaryColor, width: 2),
                  ),
                ),
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _specialRequestsController,
          decoration: InputDecoration(
            labelText: 'คำขอพิเศษ',
            hintText: 'กรอกคำขอพิเศษ (ถ้ามี)',
            prefixIcon: Icon(Icons.note_outlined, color: _primaryColor),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
          ),
          maxLines: 3,
        ),
      ],
    );
  }

  Widget _buildStatusSection() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          value: _paymentMethod,
          decoration: InputDecoration(
            labelText: 'วิธีการชำระเงิน',
            prefixIcon: Icon(Icons.payment_rounded, color: _primaryColor),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
          ),
          items: const [
            DropdownMenuItem(value: 'cash', child: Text('เงินสด')),
            DropdownMenuItem(value: 'bank_transfer', child: Text('โอนเงิน')),
            DropdownMenuItem(value: 'credit_card', child: Text('บัตรเครดิต')),
          ],
          onChanged: (value) {
            setState(() {
              _paymentMethod = value!;
            });
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _paymentStatus,
          decoration: InputDecoration(
            labelText: 'สถานะการชำระเงิน',
            prefixIcon: Icon(Icons.paid_outlined, color: _primaryColor),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
          ),
          items: const [
            DropdownMenuItem(value: 'pending', child: Text('รอการชำระเงิน')),
            DropdownMenuItem(value: 'paid', child: Text('ชำระเงินแล้ว')),
            DropdownMenuItem(value: 'failed', child: Text('ชำระเงินล้มเหลว')),
            DropdownMenuItem(value: 'refunded', child: Text('คืนเงินแล้ว')),
          ],
          onChanged: (value) {
            setState(() {
              _paymentStatus = value!;
            });
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _bookingStatus,
          decoration: InputDecoration(
            labelText: 'สถานะการจอง',
            prefixIcon: Icon(
              Icons.event_available_outlined,
              color: _primaryColor,
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
          ),
          items: const [
            DropdownMenuItem(value: 'pending', child: Text('รอการยืนยัน')),
            DropdownMenuItem(value: 'confirmed', child: Text('ยืนยันแล้ว')),
            DropdownMenuItem(value: 'completed', child: Text('เสร็จสิ้น')),
            DropdownMenuItem(value: 'cancelled', child: Text('ยกเลิก')),
            DropdownMenuItem(value: 'no_show', child: Text('ไม่มา')),
          ],
          onChanged: (value) {
            setState(() {
              _bookingStatus = value!;
            });
          },
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _saveBookingData,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryColor,
          foregroundColor: AppConstants.surfaceColor,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppConstants.surfaceColor,
                  ),
                ),
              )
            : Text(
                widget.booking != null ? 'บันทึกการแก้ไข' : 'เพิ่มการจอง',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}
