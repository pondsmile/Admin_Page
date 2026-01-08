import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/job_fee_setting.dart';
import '../../services/supabase_service.dart';
import '../../constants/routes.dart';

class JobFeeSettingEditScreen extends StatefulWidget {
  final JobFeeSetting jobFeeSetting;

  const JobFeeSettingEditScreen({super.key, required this.jobFeeSetting});

  @override
  State<JobFeeSettingEditScreen> createState() =>
      _JobFeeSettingEditScreenState();
}

class _JobFeeSettingEditScreenState extends State<JobFeeSettingEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _feePercentageController;
  late final TextEditingController _minimumFeeController;
  late final TextEditingController _maximumFeeController;
  late final TextEditingController _effectiveFromController;
  late final TextEditingController _effectiveToController;
  bool _isLoading = false;
  DateTime? _selectedEffectiveFrom;
  DateTime? _selectedEffectiveTo;

  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.jobFeeSetting.name);
    _descriptionController = TextEditingController(
      text: widget.jobFeeSetting.description ?? '',
    );
    _feePercentageController = TextEditingController(
      text: widget.jobFeeSetting.feePercentage,
    );
    _minimumFeeController = TextEditingController(
      text: widget.jobFeeSetting.minimumFee,
    );
    _maximumFeeController = TextEditingController(
      text: widget.jobFeeSetting.maximumFee ?? '',
    );
    _selectedEffectiveFrom = widget.jobFeeSetting.effectiveFrom;
    _selectedEffectiveTo = widget.jobFeeSetting.effectiveTo;
    _effectiveFromController = TextEditingController(
      text: _selectedEffectiveFrom != null
          ? '${_selectedEffectiveFrom!.add(const Duration(hours: 7)).day}/${_selectedEffectiveFrom!.add(const Duration(hours: 7)).month}/${_selectedEffectiveFrom!.add(const Duration(hours: 7)).year}'
          : '',
    );
    _effectiveToController = TextEditingController(
      text: _selectedEffectiveTo != null
          ? '${_selectedEffectiveTo!.add(const Duration(hours: 7)).day}/${_selectedEffectiveTo!.add(const Duration(hours: 7)).month}/${_selectedEffectiveTo!.add(const Duration(hours: 7)).year}'
          : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _feePercentageController.dispose();
    _minimumFeeController.dispose();
    _maximumFeeController.dispose();
    _effectiveFromController.dispose();
    _effectiveToController.dispose();
    super.dispose();
  }

  Future<void> _selectEffectiveFromDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedEffectiveFrom ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _selectedEffectiveFrom = picked;
        _effectiveFromController.text =
            '${picked.day}/${picked.month}/${picked.year}';
      });
    }
  }

  Future<void> _selectEffectiveToDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedEffectiveTo ?? DateTime.now(),
      firstDate: _selectedEffectiveFrom ?? DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _selectedEffectiveTo = picked;
        _effectiveToController.text =
            '${picked.day}/${picked.month}/${picked.year}';
      });
    }
  }

  Future<void> _updateJobFeeSetting() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final data = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'fee_percentage': double.tryParse(_feePercentageController.text) ?? 0.0,
        'minimum_fee': double.tryParse(_minimumFeeController.text) ?? 0.0,
        'maximum_fee': _maximumFeeController.text.isNotEmpty
            ? double.tryParse(_maximumFeeController.text)
            : null,
        'effective_from': _selectedEffectiveFrom?.toIso8601String(),
        'effective_to': _selectedEffectiveTo?.toIso8601String(),
        'is_active': widget.jobFeeSetting.isActive,
        'is_default': widget.jobFeeSetting.isDefault,
        'updated_at': DateTime.now().toIso8601String(),
      };

      final success = await _supabaseService.updateJobFeeSetting(
        widget.jobFeeSetting.id,
        data,
      );

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('อัปเดตค่าธรรมเนียมงานสำเร็จ'),
              backgroundColor: _primaryColor,
            ),
          );
          context.go(AppRoutes.jobFeeSettings);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('เกิดข้อผิดพลาดในการอัปเดตค่าธรรมเนียมงาน'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'แก้ไขค่าธรรมเนียมงาน',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'แก้ไขข้อมูลค่าธรรมเนียมระบบจ้างงาน',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),

              // Form Fields
              _buildFormField(
                controller: _nameController,
                label: 'ชื่อค่าธรรมเนียม',
                hint: 'เช่น ค่าธรรมเนียมมาตรฐาน',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณากรอกชื่อค่าธรรมเนียม';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _feePercentageController,
                label: 'ค่าธรรมเนียม (%)',
                hint: '0.00',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณากรอกค่าธรรมเนียม';
                  }
                  final fee = double.tryParse(value);
                  if (fee == null) {
                    return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                  }
                  if (fee < 0 || fee > 100) {
                    return 'ค่าธรรมเนียมต้องอยู่ระหว่าง 0-100%';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _minimumFeeController,
                label: 'ค่าธรรมเนียมขั้นต่ำ (บาท)',
                hint: '0.00',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณากรอกค่าธรรมเนียมขั้นต่ำ';
                  }
                  if (double.tryParse(value) == null) {
                    return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                  }
                  if (double.parse(value) < 0) {
                    return 'ค่าธรรมเนียมขั้นต่ำต้องไม่น้อยกว่า 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _maximumFeeController,
                label: 'ค่าธรรมเนียมสูงสุด (บาท)',
                hint: '0.00 (ไม่บังคับ)',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    if (double.tryParse(value) == null) {
                      return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                    }
                    final maxFee = double.parse(value);
                    if (maxFee < 0) {
                      return 'ค่าธรรมเนียมสูงสุดต้องไม่น้อยกว่า 0';
                    }
                    final minFee = double.tryParse(_minimumFeeController.text);
                    if (minFee != null && maxFee < minFee) {
                      return 'ค่าธรรมเนียมสูงสุดต้องไม่น้อยกว่าค่าธรรมเนียมขั้นต่ำ';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _descriptionController,
                label: 'คำอธิบาย',
                hint: 'คำอธิบายค่าธรรมเนียมนี้',
                maxLines: 3,
              ),
              const SizedBox(height: 24),

              // Date pickers
              _buildDatePickerField(
                controller: _effectiveFromController,
                label: 'เริ่มใช้ตั้งแต่วันที่',
                onTap: _selectEffectiveFromDate,
              ),
              const SizedBox(height: 24),

              _buildDatePickerField(
                controller: _effectiveToController,
                label: 'ใช้จนถึงวันที่ (ไม่บังคับ)',
                onTap: _selectEffectiveToDate,
                allowClear: true,
              ),
              const SizedBox(height: 32),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading
                          ? null
                          : () => context.go(AppRoutes.jobFeeSettings),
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
                      onPressed: _isLoading ? null : _updateJobFeeSetting,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        foregroundColor: Theme.of(context).colorScheme.surface,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: _isLoading
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Theme.of(context).colorScheme.surface,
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
    int maxLines = 1,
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
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Theme.of(
                  context,
                ).colorScheme.outline.withValues(alpha: 0.3),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Theme.of(
                  context,
                ).colorScheme.outline.withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: _primaryColor, width: 2),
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
            ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
          ),
        ),
      ],
    );
  }

  Widget _buildDatePickerField({
    required TextEditingController controller,
    required String label,
    required VoidCallback onTap,
    bool allowClear = false,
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
          readOnly: true,
          onTap: onTap,
          decoration: InputDecoration(
            hintText: 'เลือกวันที่',
            suffixIcon: allowClear && controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        if (label.contains('ถึง')) {
                          _selectedEffectiveTo = null;
                        } else {
                          _selectedEffectiveFrom = null;
                        }
                        controller.clear();
                      });
                    },
                  )
                : const Icon(Icons.calendar_today),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Theme.of(
                  context,
                ).colorScheme.outline.withValues(alpha: 0.3),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: Theme.of(
                  context,
                ).colorScheme.outline.withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
            filled: true,
            fillColor: Theme.of(
              context,
            ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
          ),
        ),
      ],
    );
  }
}
