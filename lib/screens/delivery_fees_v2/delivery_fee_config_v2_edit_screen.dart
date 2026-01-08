import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../models/delivery_fee_config_v2.dart';
import '../../services/supabase_service.dart';
import '../../constants/routes.dart';

class DeliveryFeeConfigV2EditScreen extends StatefulWidget {
  final DeliveryFeeConfigV2? config;

  const DeliveryFeeConfigV2EditScreen({super.key, this.config});

  @override
  State<DeliveryFeeConfigV2EditScreen> createState() =>
      _DeliveryFeeConfigV2EditScreenState();
}

class _DeliveryFeeConfigV2EditScreenState
    extends State<DeliveryFeeConfigV2EditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _maxDistanceController;
  late final TextEditingController _freeDeliveryController;
  late final TextEditingController _peakMultiplierController;
  late final TextEditingController _peakStartController;
  late final TextEditingController _peakEndController;
  late bool _isActive;
  late bool _isDefault;
  bool _isLoading = false;
  bool _isLoadingTiers = false;
  List<DeliveryFeeTier> _tiers = [];
  final Map<int, TextEditingController> _minDistanceControllers = {};
  final Map<int, TextEditingController> _maxDistanceControllers = {};
  final Map<int, TextEditingController> _feeControllers = {};

  final SupabaseService _supabaseService = SupabaseService();
  late final bool _isEditMode;

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.config != null;

    _nameController = TextEditingController(text: widget.config?.name ?? '');
    _descriptionController = TextEditingController(
      text: widget.config?.description ?? '',
    );
    _maxDistanceController = TextEditingController(
      text: widget.config?.maxDeliveryDistance?.toString() ?? '10.0',
    );
    _freeDeliveryController = TextEditingController(
      text: widget.config?.freeDeliveryThreshold?.toString() ?? '0',
    );
    _peakMultiplierController = TextEditingController(
      text: widget.config?.peakHourMultiplier?.toString() ?? '1.0',
    );
    _peakStartController = TextEditingController(
      text: widget.config?.peakHourStart ?? '17:00:00',
    );
    _peakEndController = TextEditingController(
      text: widget.config?.peakHourEnd ?? '20:00:00',
    );
    _isActive = widget.config?.isActive ?? true;
    _isDefault = widget.config?.isDefault ?? false;

    if (_isEditMode && widget.config != null) {
      _loadTiers();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _maxDistanceController.dispose();
    _freeDeliveryController.dispose();
    _peakMultiplierController.dispose();
    _peakStartController.dispose();
    _peakEndController.dispose();
    // Dispose all tier controllers
    for (final controller in _minDistanceControllers.values) {
      controller.dispose();
    }
    for (final controller in _maxDistanceControllers.values) {
      controller.dispose();
    }
    for (final controller in _feeControllers.values) {
      controller.dispose();
    }
    _minDistanceControllers.clear();
    _maxDistanceControllers.clear();
    _feeControllers.clear();
    super.dispose();
  }

  Future<void> _loadTiers() async {
    if (widget.config == null) return;

    setState(() {
      _isLoadingTiers = true;
    });

    try {
      final response = await _supabaseService.getDeliveryFeeTiers(
        widget.config!.id,
      );

      final tiers = response
          .map((json) => DeliveryFeeTier.fromJson(json))
          .toList();

      setState(() {
        _tiers = tiers;
        _initializeTierControllers();
        _isLoadingTiers = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingTiers = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการโหลด tiers: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveConfig() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_tiers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('กรุณาเพิ่ม tiers อย่างน้อย 1 tier'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final configData = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'max_delivery_distance':
            double.tryParse(_maxDistanceController.text) ?? 10.0,
        'free_delivery_threshold': _freeDeliveryController.text.isNotEmpty
            ? double.tryParse(_freeDeliveryController.text) ?? 0.0
            : 0.0,
        'peak_hour_multiplier': _peakMultiplierController.text.isNotEmpty
            ? double.tryParse(_peakMultiplierController.text) ?? 1.0
            : 1.0,
        'peak_hour_start': _peakStartController.text.trim().isEmpty
            ? null
            : _peakStartController.text.trim(),
        'peak_hour_end': _peakEndController.text.trim().isEmpty
            ? null
            : _peakEndController.text.trim(),
        'is_active': _isActive,
        'is_default': _isDefault,
        'updated_at': DateTime.now().toIso8601String(),
      };

      String? configId;

      if (_isEditMode && widget.config != null) {
        // Update existing config
        final success = await _supabaseService.updateDeliveryFeeConfigV2(
          widget.config!.id,
          configData,
        );
        if (!success) {
          throw Exception('ไม่สามารถอัปเดตการตั้งค่าได้');
        }
        configId = widget.config!.id;
      } else {
        // Create new config
        configId = await _supabaseService.createDeliveryFeeConfigV2(configData);
        if (configId == null) {
          throw Exception('ไม่สามารถสร้างการตั้งค่าได้');
        }
      }

      // Save tiers - read values from controllers to get latest user input
      final tiersData = <Map<String, dynamic>>[];
      for (int i = 0; i < _tiers.length; i++) {
        final tier = _tiers[i];
        final minController = _minDistanceControllers[i];
        final maxController = _maxDistanceControllers[i];
        final feeController = _feeControllers[i];

        final minDistance =
            minController != null && minController.text.isNotEmpty
            ? (double.tryParse(minController.text) ?? tier.minDistance)
            : tier.minDistance;
        final maxDistance =
            maxController != null && maxController.text.trim().isNotEmpty
            ? double.tryParse(maxController.text)
            : tier.maxDistance;
        final fee = feeController != null && feeController.text.isNotEmpty
            ? (double.tryParse(feeController.text) ?? tier.fee)
            : tier.fee;

        tiersData.add({
          'config_id': configId,
          'min_distance': minDistance,
          'max_distance': maxDistance,
          'fee': fee,
          'sort_order': tier.sortOrder,
        });
      }

      final tiersSuccess = await _supabaseService.upsertDeliveryFeeTiers(
        configId,
        tiersData,
      );

      if (!tiersSuccess) {
        throw Exception('ไม่สามารถบันทึก tiers ได้');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? 'อัปเดตการตั้งค่าค่าส่งสำเร็จ'
                  : 'สร้างการตั้งค่าค่าส่งสำเร็จ',
            ),
            backgroundColor: Colors.green,
          ),
        );
        context.go(AppRoutes.deliveryFeeConfigV2);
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

  void _addTier() {
    setState(() {
      final nextSortOrder = _tiers.isEmpty
          ? 1
          : (_tiers.map((t) => t.sortOrder).reduce((a, b) => a > b ? a : b) +
                1);
      final newIndex = _tiers.length;
      _tiers.add(
        DeliveryFeeTier(
          id: '',
          configId: widget.config?.id ?? '',
          minDistance: _tiers.isEmpty
              ? 0.0
              : (_tiers.last.maxDistance ?? 0.0) + 0.1,
          maxDistance: null,
          fee: 0.0,
          sortOrder: nextSortOrder,
        ),
      );
      _createTierControllers(newIndex);
    });
  }

  void _removeTier(int index) {
    setState(() {
      _disposeTierControllers(index);
      _tiers.removeAt(index);
      // Reorder sort_order and controllers
      final keysToUpdate = <int>[];
      for (int i = index; i < _tiers.length; i++) {
        keysToUpdate.add(i);
        _tiers[i] = _tiers[i].copyWith(sortOrder: i + 1);
      }
      _reindexControllers(index);
    });
  }

  void _updateTier(int index, DeliveryFeeTier tier) {
    // Update tier without modifying controller text to avoid cursor jumping
    // Controllers maintain their own state while user is typing
    setState(() {
      _tiers[index] = tier;
    });
  }

  void _initializeTierControllers() {
    for (int i = 0; i < _tiers.length; i++) {
      _createTierControllers(i);
    }
  }

  void _createTierControllers(int index) {
    if (index >= _tiers.length) return;

    final tier = _tiers[index];
    _minDistanceControllers[index] = TextEditingController(
      text: tier.minDistance.toString(),
    );
    _maxDistanceControllers[index] = TextEditingController(
      text: tier.maxDistance?.toString() ?? '',
    );
    _feeControllers[index] = TextEditingController(text: tier.fee.toString());
  }

  void _disposeTierControllers(int index) {
    _minDistanceControllers[index]?.dispose();
    _maxDistanceControllers[index]?.dispose();
    _feeControllers[index]?.dispose();
    _minDistanceControllers.remove(index);
    _maxDistanceControllers.remove(index);
    _feeControllers.remove(index);
  }

  void _reindexControllers(int removedIndex) {
    // Move all controllers after removed index down by 1
    final minKeys = _minDistanceControllers.keys.toList()..sort();
    final maxKeys = _maxDistanceControllers.keys.toList()..sort();
    final feeKeys = _feeControllers.keys.toList()..sort();

    for (final key in minKeys.reversed) {
      if (key > removedIndex) {
        final controller = _minDistanceControllers.remove(key);
        if (controller != null) {
          _minDistanceControllers[key - 1] = controller;
        }
      }
    }

    for (final key in maxKeys.reversed) {
      if (key > removedIndex) {
        final controller = _maxDistanceControllers.remove(key);
        if (controller != null) {
          _maxDistanceControllers[key - 1] = controller;
        }
      }
    }

    for (final key in feeKeys.reversed) {
      if (key > removedIndex) {
        final controller = _feeControllers.remove(key);
        if (controller != null) {
          _feeControllers[key - 1] = controller;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(_isEditMode ? 'แก้ไขค่าส่ง' : 'เพิ่มค่าส่งใหม่'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.deliveryFeeConfigV2),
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
                _isEditMode ? 'แก้ไขค่าส่งแบบใหม่' : 'เพิ่มค่าส่งแบบใหม่',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'จัดการการตั้งค่าค่าส่งตามช่วงระยะทาง (Tier-based)',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),

              // Config Form Fields
              _buildFormField(
                controller: _nameController,
                label: 'ชื่อการตั้งค่า',
                hint: 'เช่น ค่าส่งแบบใหม่ (Tier-based)',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณากรอกชื่อการตั้งค่า';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _descriptionController,
                label: 'คำอธิบาย',
                hint: 'คำอธิบายการตั้งค่านี้ (ไม่บังคับ)',
                maxLines: 3,
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _maxDistanceController,
                label: 'ระยะการจัดส่งสูงสุด (กม.)',
                hint: '10.0',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณากรอกระยะการจัดส่งสูงสุด';
                  }
                  final distance = double.tryParse(value);
                  if (distance == null || distance <= 0) {
                    return 'กรุณากรอกตัวเลขที่มากกว่า 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _freeDeliveryController,
                label: 'ส่งฟรีเมื่อยอดถึง (บาท)',
                hint: '0.00',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    final amount = double.tryParse(value);
                    if (amount == null || amount < 0) {
                      return 'กรุณากรอกตัวเลขที่ไม่น้อยกว่า 0';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _peakMultiplierController,
                label: 'ตัวคูณช่วงเวลาเร่งด่วน',
                hint: '1.0',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    final multiplier = double.tryParse(value);
                    if (multiplier == null || multiplier < 1.0) {
                      return 'ตัวคูณต้องไม่น้อยกว่า 1.0';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              _buildFormField(
                controller: _peakStartController,
                label: 'เวลาเริ่มต้นช่วงเร่งด่วน (HH:MM:SS)',
                hint: '17:00:00',
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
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

              // Active/Default Status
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

              // Tiers Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ช่วงระยะทางและราคา (Tiers)',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _addTier,
                    icon: const Icon(Icons.add),
                    label: const Text('เพิ่ม Tier'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0BC514),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (_isLoadingTiers)
                const Center(child: CircularProgressIndicator())
              else if (_tiers.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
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
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 48,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'ยังไม่มี tiers',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'คลิกปุ่ม "เพิ่ม Tier" เพื่อเพิ่มช่วงระยะทาง',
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
                )
              else
                ..._tiers.asMap().entries.map((entry) {
                  final index = entry.key;
                  final tier = entry.value;
                  return _buildTierCard(index, tier);
                }),

              const SizedBox(height: 32),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading
                          ? null
                          : () => context.go(AppRoutes.deliveryFeeConfigV2),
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
                      onPressed: _isLoading ? null : _saveConfig,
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
                          : Text(_isEditMode ? 'บันทึก' : 'สร้าง'),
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
    int? maxLines,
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
          maxLines: maxLines,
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

  Widget _buildTierCard(int index, DeliveryFeeTier tier) {
    // Get or create controllers for this tier
    if (!_minDistanceControllers.containsKey(index)) {
      _createTierControllers(index);
    }

    final minDistanceController = _minDistanceControllers[index]!;
    final maxDistanceController = _maxDistanceControllers[index]!;
    final feeController = _feeControllers[index]!;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tier ${index + 1}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              IconButton(
                onPressed: () => _removeTier(index),
                icon: const Icon(Icons.delete, color: Colors.red),
                tooltip: 'ลบ Tier',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: minDistanceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'ระยะต่ำสุด (กม.)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onChanged: (value) {
                    if (value.isEmpty) return;
                    // Allow intermediate values like "0." or "0.0" while typing
                    // Only update if value can be parsed as a valid number
                    final minDistance = double.tryParse(value);
                    if (minDistance != null) {
                      _updateTier(
                        index,
                        tier.copyWith(minDistance: minDistance),
                      );
                    }
                    // If parse fails, don't update tier but allow user to continue typing
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  controller: maxDistanceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'ระยะสูงสุด (กม.)',
                    hintText: 'ว่าง = ไม่จำกัด',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onChanged: (value) {
                    if (value.trim().isEmpty) {
                      _updateTier(index, tier.copyWith(maxDistance: null));
                    } else {
                      // Allow intermediate values like "0." or "0.0" while typing
                      final maxDistance = double.tryParse(value);
                      if (maxDistance != null) {
                        _updateTier(
                          index,
                          tier.copyWith(maxDistance: maxDistance),
                        );
                      }
                      // If parse fails, don't update tier but allow user to continue typing
                    }
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  controller: feeController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'ค่าส่ง (บาท)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onChanged: (value) {
                    if (value.isEmpty) return;
                    // Allow intermediate values like "0." or "0.0" while typing
                    final fee = double.tryParse(value);
                    if (fee != null) {
                      _updateTier(index, tier.copyWith(fee: fee));
                    }
                    // If parse fails, don't update tier but allow user to continue typing
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
