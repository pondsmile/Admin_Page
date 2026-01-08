import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';

class HotelFormScreen extends StatefulWidget {
  final Map<String, dynamic>? hotel;

  const HotelFormScreen({super.key, this.hotel});

  @override
  State<HotelFormScreen> createState() => _HotelFormScreenState();
}

class _HotelFormScreenState extends State<HotelFormScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  final _formKey = GlobalKey<FormState>();

  // Controllers
  late TextEditingController _ownerIdController;
  late TextEditingController _ownerNameController;
  late TextEditingController _ownerEmailController;
  late TextEditingController _ownerPhoneController;
  late TextEditingController _hotelNameController;
  late TextEditingController _descriptionController;
  late TextEditingController _addressController;
  late TextEditingController _hotelPhoneController;
  late TextEditingController _hotelEmailController;
  late TextEditingController _websiteController;
  late TextEditingController _latitudeController;
  late TextEditingController _longitudeController;
  late TextEditingController _starRatingController;
  late TextEditingController _maxRoomsController;
  late TextEditingController _totalRoomsController;

  // Form values
  String? _priceRange;
  String? _hotelSize;
  bool _isActive = true;
  bool _isVerified = false;
  String _verificationStatus = 'pending';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    if (widget.hotel != null) {
      _loadHotelData();
    }
  }

  @override
  void dispose() {
    _ownerIdController.dispose();
    _ownerNameController.dispose();
    _ownerEmailController.dispose();
    _ownerPhoneController.dispose();
    _hotelNameController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _hotelPhoneController.dispose();
    _hotelEmailController.dispose();
    _websiteController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _starRatingController.dispose();
    _maxRoomsController.dispose();
    _totalRoomsController.dispose();
    super.dispose();
  }

  void _initializeControllers() {
    _ownerIdController = TextEditingController();
    _ownerNameController = TextEditingController();
    _ownerEmailController = TextEditingController();
    _ownerPhoneController = TextEditingController();
    _hotelNameController = TextEditingController();
    _descriptionController = TextEditingController();
    _addressController = TextEditingController();
    _hotelPhoneController = TextEditingController();
    _hotelEmailController = TextEditingController();
    _websiteController = TextEditingController();
    _latitudeController = TextEditingController();
    _longitudeController = TextEditingController();
    _starRatingController = TextEditingController();
    _maxRoomsController = TextEditingController(text: '100');
    _totalRoomsController = TextEditingController(text: '0');
  }

  void _loadHotelData() {
    final hotel = widget.hotel!;

    _ownerIdController.text = hotel['owner_id'] ?? '';
    _ownerNameController.text = hotel['owner_name'] ?? '';
    _ownerEmailController.text = hotel['owner_email'] ?? '';
    _ownerPhoneController.text = hotel['owner_phone'] ?? '';
    _hotelNameController.text = hotel['hotel_name'] ?? '';
    _descriptionController.text = hotel['description'] ?? '';
    _addressController.text = hotel['address'] ?? '';
    _hotelPhoneController.text = hotel['hotel_phone'] ?? '';
    _hotelEmailController.text = hotel['hotel_email'] ?? '';
    _websiteController.text = hotel['website'] ?? '';
    _latitudeController.text = hotel['latitude']?.toString() ?? '';
    _longitudeController.text = hotel['longitude']?.toString() ?? '';
    _starRatingController.text = hotel['star_rating']?.toString() ?? '';
    _maxRoomsController.text = hotel['max_rooms']?.toString() ?? '100';
    _totalRoomsController.text = hotel['total_rooms']?.toString() ?? '0';

    _priceRange = hotel['price_range'];
    _hotelSize = hotel['hotel_size'];
    _isActive = hotel['is_active'] ?? true;
    _isVerified = hotel['is_verified'] ?? false;
    _verificationStatus = hotel['verification_status'] ?? 'pending';
  }

  Future<void> _saveHotelData() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      setState(() {
        _isSaving = true;
      });

      final hotelData = {
        'owner_id': _ownerIdController.text.trim(),
        'owner_name': _ownerNameController.text.trim(),
        'owner_email': _ownerEmailController.text.trim(),
        'owner_phone': _ownerPhoneController.text.trim(),
        'hotel_name': _hotelNameController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'address': _addressController.text.trim(),
        'hotel_phone': _hotelPhoneController.text.trim().isEmpty
            ? null
            : _hotelPhoneController.text.trim(),
        'hotel_email': _hotelEmailController.text.trim().isEmpty
            ? null
            : _hotelEmailController.text.trim(),
        'website': _websiteController.text.trim().isEmpty
            ? null
            : _websiteController.text.trim(),
        'latitude': _latitudeController.text.trim().isEmpty
            ? null
            : double.tryParse(_latitudeController.text),
        'longitude': _longitudeController.text.trim().isEmpty
            ? null
            : double.tryParse(_longitudeController.text),
        'star_rating': _starRatingController.text.trim().isEmpty
            ? null
            : int.tryParse(_starRatingController.text),
        'price_range': _priceRange,
        'hotel_size': _hotelSize,
        'max_rooms': int.tryParse(_maxRoomsController.text) ?? 100,
        'total_rooms': int.tryParse(_totalRoomsController.text) ?? 0,
        'is_active': _isActive,
        'is_verified': _isVerified,
        'verification_status': _verificationStatus,
        'amenities': {},
        'images': [],
        'policies': {},
        'verification_documents': [],
      };

      if (widget.hotel != null) {
        await _supabaseService.updateHotelProperty(
          widget.hotel!['id'],
          hotelData,
        );
      } else {
        await _supabaseService.createHotelProperty(hotelData);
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
                    widget.hotel != null
                        ? 'บันทึกข้อมูลโรงแรมเรียบร้อยแล้ว'
                        : 'เพิ่มโรงแรมเรียบร้อยแล้ว',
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
      print('Error saving hotel: $e');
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(widget.hotel != null ? 'แก้ไขข้อมูลโรงแรม' : 'เพิ่มโรงแรม'),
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
              onPressed: _saveHotelData,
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
              _buildSectionTitle('ข้อมูลเจ้าของโรงแรม'),
              const SizedBox(height: 16),
              _buildOwnerInfoSection(),
              const SizedBox(height: 32),
              _buildSectionTitle('ข้อมูลโรงแรม'),
              const SizedBox(height: 16),
              _buildHotelInfoSection(),
              const SizedBox(height: 32),
              _buildSectionTitle('ข้อมูลเพิ่มเติม'),
              const SizedBox(height: 16),
              _buildAdditionalInfoSection(),
              const SizedBox(height: 32),
              _buildSectionTitle('สถานะ'),
              const SizedBox(height: 16),
              _buildStatusSection(),
              const SizedBox(height: 32),
              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  Widget _buildOwnerInfoSection() {
    return Column(
      children: [
        TextFormField(
          controller: _ownerIdController,
          decoration: const InputDecoration(
            labelText: 'ID เจ้าของ',
            hintText: 'กรอก UUID ของเจ้าของโรงแรม',
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'กรุณากรอก ID เจ้าของ';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _ownerNameController,
          decoration: const InputDecoration(
            labelText: 'ชื่อเจ้าของ',
            hintText: 'กรอกชื่อเจ้าของโรงแรม',
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'กรุณากรอกชื่อเจ้าของ';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _ownerEmailController,
          decoration: const InputDecoration(
            labelText: 'อีเมลเจ้าของ',
            hintText: 'example@email.com',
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
          controller: _ownerPhoneController,
          decoration: const InputDecoration(
            labelText: 'เบอร์โทรเจ้าของ',
            hintText: '0812345678',
          ),
          keyboardType: TextInputType.phone,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'กรุณากรอกเบอร์โทร';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildHotelInfoSection() {
    return Column(
      children: [
        TextFormField(
          controller: _hotelNameController,
          decoration: const InputDecoration(
            labelText: 'ชื่อโรงแรม',
            hintText: 'กรอกชื่อโรงแรม',
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'กรุณากรอกชื่อโรงแรม';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _descriptionController,
          decoration: const InputDecoration(
            labelText: 'รายละเอียด',
            hintText: 'กรอกรายละเอียดโรงแรม',
          ),
          maxLines: 3,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _addressController,
          decoration: const InputDecoration(
            labelText: 'ที่อยู่',
            hintText: 'กรอกที่อยู่โรงแรม',
          ),
          maxLines: 2,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'กรุณากรอกที่อยู่';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _hotelPhoneController,
                decoration: const InputDecoration(
                  labelText: 'เบอร์โทรโรงแรม',
                  hintText: '0812345678',
                ),
                keyboardType: TextInputType.phone,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _hotelEmailController,
                decoration: const InputDecoration(
                  labelText: 'อีเมลโรงแรม',
                  hintText: 'hotel@example.com',
                ),
                keyboardType: TextInputType.emailAddress,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _websiteController,
          decoration: const InputDecoration(
            labelText: 'เว็บไซต์',
            hintText: 'https://example.com',
          ),
          keyboardType: TextInputType.url,
        ),
      ],
    );
  }

  Widget _buildAdditionalInfoSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _latitudeController,
                decoration: const InputDecoration(
                  labelText: 'ละติจูด',
                  hintText: '13.7563',
                ),
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _longitudeController,
                decoration: const InputDecoration(
                  labelText: 'ลองจิจูด',
                  hintText: '100.5018',
                ),
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _priceRange,
                decoration: const InputDecoration(labelText: 'ช่วงราคา'),
                items: const [
                  DropdownMenuItem(value: 'budget', child: Text('ประหยัด')),
                  DropdownMenuItem(value: 'mid-range', child: Text('ปานกลาง')),
                  DropdownMenuItem(value: 'luxury', child: Text('หรูหรา')),
                ],
                onChanged: (value) {
                  setState(() {
                    _priceRange = value;
                  });
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _hotelSize,
                decoration: const InputDecoration(labelText: 'ขนาดโรงแรม'),
                items: const [
                  DropdownMenuItem(value: 'small', child: Text('เล็ก')),
                  DropdownMenuItem(value: 'medium', child: Text('กลาง')),
                  DropdownMenuItem(value: 'large', child: Text('ใหญ่')),
                  DropdownMenuItem(value: 'resort', child: Text('รีสอร์ท')),
                ],
                onChanged: (value) {
                  setState(() {
                    _hotelSize = value;
                  });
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
                controller: _starRatingController,
                decoration: const InputDecoration(
                  labelText: 'ระดับดาว (1-5)',
                  hintText: '4',
                ),
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _maxRoomsController,
                decoration: const InputDecoration(labelText: 'จำนวนห้องสูงสุด'),
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _totalRoomsController,
                decoration: const InputDecoration(
                  labelText: 'จำนวนห้องทั้งหมด',
                ),
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusSection() {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('เปิดใช้งาน'),
          value: _isActive,
          onChanged: (value) {
            setState(() {
              _isActive = value;
            });
          },
          activeColor: _primaryColor,
        ),
        SwitchListTile(
          title: const Text('ยืนยันแล้ว'),
          value: _isVerified,
          onChanged: (value) {
            setState(() {
              _isVerified = value;
            });
          },
          activeColor: _primaryColor,
        ),
        DropdownButtonFormField<String>(
          value: _verificationStatus,
          decoration: const InputDecoration(labelText: 'สถานะการยืนยัน'),
          items: const [
            DropdownMenuItem(value: 'pending', child: Text('รอตรวจสอบ')),
            DropdownMenuItem(value: 'verified', child: Text('ยืนยันแล้ว')),
            DropdownMenuItem(value: 'rejected', child: Text('ปฏิเสธ')),
          ],
          onChanged: (value) {
            setState(() {
              _verificationStatus = value!;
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
        onPressed: _isSaving ? null : _saveHotelData,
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
                widget.hotel != null ? 'บันทึกการแก้ไข' : 'เพิ่มโรงแรม',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}
