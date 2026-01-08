import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/delivery_fee_setting.dart';
import '../../services/supabase_service.dart';
import '../../constants/routes.dart';

class DeliveryFeeEditScreen extends StatefulWidget {
  final DeliveryFeeSetting deliveryFeeSetting;

  const DeliveryFeeEditScreen({super.key, required this.deliveryFeeSetting});

  @override
  State<DeliveryFeeEditScreen> createState() => _DeliveryFeeEditScreenState();
}

class _DeliveryFeeEditScreenState extends State<DeliveryFeeEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _baseFeeController;
  late final TextEditingController _distanceFeeController;
  late final TextEditingController _maxDistanceController;
  late final TextEditingController _minOrderController;
  late final TextEditingController _freeDeliveryController;
  late final TextEditingController _peakMultiplierController;
  late final TextEditingController _peakStartController;
  late final TextEditingController _peakEndController;
  late bool _isActive;
  late bool _isDefault;
  bool _isLoading = false;

  final SupabaseService _supabaseService = SupabaseService();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.deliveryFeeSetting.name,
    );
    _descriptionController = TextEditingController(
      text: widget.deliveryFeeSetting.description ?? '',
    );
    _baseFeeController = TextEditingController(
      text: widget.deliveryFeeSetting.baseFee,
    );
    _distanceFeeController = TextEditingController(
      text: widget.deliveryFeeSetting.distanceFeePerKm ?? '',
    );
    _maxDistanceController = TextEditingController(
      text: widget.deliveryFeeSetting.maxDeliveryDistance?.toString() ?? '',
    );
    _minOrderController = TextEditingController(
      text: widget.deliveryFeeSetting.minimumOrderAmount ?? '',
    );
    _freeDeliveryController = TextEditingController(
      text: widget.deliveryFeeSetting.freeDeliveryThreshold ?? '',
    );
    _peakMultiplierController = TextEditingController(
      text: widget.deliveryFeeSetting.peakHourMultiplier ?? '',
    );
    _peakStartController = TextEditingController(
      text: widget.deliveryFeeSetting.peakHourStart ?? '',
    );
    _peakEndController = TextEditingController(
      text: widget.deliveryFeeSetting.peakHourEnd ?? '',
    );
    _isActive = widget.deliveryFeeSetting.isActive;
    _isDefault = widget.deliveryFeeSetting.isDefault;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _baseFeeController.dispose();
    _distanceFeeController.dispose();
    _maxDistanceController.dispose();
    _minOrderController.dispose();
    _freeDeliveryController.dispose();
    _peakMultiplierController.dispose();
    _peakStartController.dispose();
    _peakEndController.dispose();
    super.dispose();
  }

  Future<void> _updateDeliveryFeeSetting() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final data = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'base_fee': double.tryParse(_baseFeeController.text) ?? 0.0,
        'distance_fee_per_km': _distanceFeeController.text.isNotEmpty
            ? double.tryParse(_distanceFeeController.text)
            : null,
        'max_delivery_distance': _maxDistanceController.text.isNotEmpty
            ? int.tryParse(_maxDistanceController.text)
            : null,
        'minimum_order_amount': _minOrderController.text.isNotEmpty
            ? double.tryParse(_minOrderController.text)
            : null,
        'free_delivery_threshold': _freeDeliveryController.text.isNotEmpty
            ? double.tryParse(_freeDeliveryController.text)
            : null,
        'peak_hour_multiplier': _peakMultiplierController.text.isNotEmpty
            ? double.tryParse(_peakMultiplierController.text)
            : null,
        'peak_hour_start': _peakStartController.text.isNotEmpty
            ? _peakStartController.text
            : null,
        'peak_hour_end': _peakEndController.text.isNotEmpty
            ? _peakEndController.text
            : null,
        'is_active': _isActive,
        'is_default': _isDefault,
        'updated_at': DateTime.now().toIso8601String(),
      };

      final success = await _supabaseService.updateDeliveryFeeSetting(
        widget.deliveryFeeSetting.id,
        data,
      );

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('อัปเดตค่าส่งสำเร็จ'),
              backgroundColor: Colors.green,
            ),
          );
          context.go(AppRoutes.deliveryFees);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('เกิดข้อผิดพลาดในการอัปเดตค่าส่ง'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('แก้ไขค่าส่ง'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.deliveryFees),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'แก้ไขค่าส่ง',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'แก้ไขข้อมูลค่าส่งสำหรับการจัดส่ง',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),

              // Form Fields
              _buildFormField(
                controller: _nameController,
                label: 'ชื่อค่าส่ง',
                hint: 'เช่น ค่าส่งมาตรฐาน, ค่าส่งพิเศษ',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณากรอกชื่อค่าส่ง';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _baseFeeController,
                label: 'ค่าส่งพื้นฐาน (บาท)',
                hint: '0.00',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณากรอกค่าส่งพื้นฐาน';
                  }
                  if (double.tryParse(value) == null) {
                    return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                  }
                  if (double.parse(value) < 0) {
                    return 'ค่าส่งต้องไม่น้อยกว่า 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _distanceFeeController,
                label: 'ค่าส่งตามระยะทาง (บาท/กิโลเมตร)',
                hint: '0.00 (ไม่บังคับ)',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    if (double.tryParse(value) == null) {
                      return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                    }
                    if (double.parse(value) < 0) {
                      return 'ค่าส่งต้องไม่น้อยกว่า 0';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _descriptionController,
                label: 'คำอธิบาย',
                hint: 'คำอธิบายค่าส่งนี้',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณากรอกคำอธิบาย';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _maxDistanceController,
                label: 'ระยะทางสูงสุด (กิโลเมตร)',
                hint: '50',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    if (int.tryParse(value) == null) {
                      return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                    }
                    if (int.parse(value) < 0) {
                      return 'ระยะทางต้องไม่น้อยกว่า 0';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _minOrderController,
                label: 'ยอดสั่งซื้อขั้นต่ำ (บาท)',
                hint: '0.00',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    if (double.tryParse(value) == null) {
                      return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                    }
                    if (double.parse(value) < 0) {
                      return 'ยอดขั้นต่ำต้องไม่น้อยกว่า 0';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _freeDeliveryController,
                label: 'ส่งฟรีเมื่อยอดถึง (บาท)',
                hint: '500.00',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    if (double.tryParse(value) == null) {
                      return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                    }
                    if (double.parse(value) < 0) {
                      return 'ยอดต้องไม่น้อยกว่า 0';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _peakMultiplierController,
                label: 'ตัวคูณช่วงเวลาเร่งด่วน',
                hint: '0.00',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    if (double.tryParse(value) == null) {
                      return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                    }
                    if (double.parse(value) < 0) {
                      return 'ตัวคูณต้องไม่น้อยกว่า 0';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _peakStartController,
                label: 'เวลาเริ่มต้นช่วงเร่งด่วน (HH:MM:SS)',
                hint: '18:00:00',
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    // ตรวจสอบรูปแบบเวลา
                    final timeRegex = RegExp(
                      r'^([01]?[0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$',
                    );
                    if (!timeRegex.hasMatch(value)) {
                      return 'กรุณากรอกเวลาในรูปแบบ HH:MM:SS';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _peakEndController,
                label: 'เวลาสิ้นสุดช่วงเร่งด่วน (HH:MM:SS)',
                hint: '20:00:00',
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    // ตรวจสอบรูปแบบเวลา
                    final timeRegex = RegExp(
                      r'^([01]?[0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$',
                    );
                    if (!timeRegex.hasMatch(value)) {
                      return 'กรุณากรอกเวลาในรูปแบบ HH:MM:SS';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Active Status
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).colorScheme.outline.withOpacity(0.1),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Switch(
                          value: _isActive,
                          onChanged: (value) {
                            setState(() {
                              _isActive = value;
                            });
                          },
                          activeColor: const Color(0xFF0BC514),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'สถานะ',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                              ),
                              Text(
                                _isActive ? 'เปิดใช้งาน' : 'ปิดใช้งาน',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Switch(
                          value: _isDefault,
                          onChanged: (value) {
                            setState(() {
                              _isDefault = value;
                            });
                          },
                          activeColor: const Color(0xFF0BC514),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ค่าเริ่มต้น',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                              ),
                              Text(
                                _isDefault ? 'ใช่' : 'ไม่ใช่',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading
                          ? null
                          : () => context.go(AppRoutes.deliveryFees),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('ยกเลิก'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _updateDeliveryFeeSetting,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0BC514),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Text('บันทึก'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF0BC514), width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            filled: true,
            fillColor: Theme.of(
              context,
            ).colorScheme.surfaceVariant.withOpacity(0.3),
          ),
        ),
      ],
    );
  }
}
