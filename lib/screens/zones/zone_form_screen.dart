import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/zone_service.dart';

class ZoneFormScreen extends StatefulWidget {
  final Map<String, dynamic>? zone;

  const ZoneFormScreen({super.key, this.zone});

  @override
  State<ZoneFormScreen> createState() => _ZoneFormScreenState();
}

class _ZoneFormScreenState extends State<ZoneFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ZoneService _zoneService = ZoneService();

  late TextEditingController _nameController;
  late TextEditingController _codeController;
  late TextEditingController _provinceController;
  late TextEditingController _districtController;
  late TextEditingController _latitudeController;
  late TextEditingController _longitudeController;
  late TextEditingController _radiusController;
  late TextEditingController _descriptionController;

  bool _isActive = true;
  bool _isSaving = false;
  bool get _isEditing => widget.zone != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.zone?['name'] ?? '');
    _codeController = TextEditingController(text: widget.zone?['code'] ?? '');
    _provinceController = TextEditingController(
      text: widget.zone?['province'] ?? '',
    );
    _districtController = TextEditingController(
      text: widget.zone?['district'] ?? '',
    );
    _latitudeController = TextEditingController(
      text: widget.zone?['latitude']?.toString() ?? '',
    );
    _longitudeController = TextEditingController(
      text: widget.zone?['longitude']?.toString() ?? '',
    );
    _radiusController = TextEditingController(
      text: widget.zone?['radius']?.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.zone?['description'] ?? '',
    );
    _isActive = widget.zone?['is_active'] ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _provinceController.dispose();
    _districtController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _radiusController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveZone() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final zoneData = {
        'name': _nameController.text.trim(),
        'code': _codeController.text.trim(),
        'province': _provinceController.text.trim(),
        'district': _districtController.text.trim().isEmpty
            ? null
            : _districtController.text.trim(),
        'latitude': _latitudeController.text.trim().isEmpty
            ? null
            : double.tryParse(_latitudeController.text.trim()),
        'longitude': _longitudeController.text.trim().isEmpty
            ? null
            : double.tryParse(_longitudeController.text.trim()),
        'radius': _radiusController.text.trim().isEmpty
            ? null
            : double.tryParse(_radiusController.text.trim()),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'is_active': _isActive,
      };

      if (_isEditing) {
        await _zoneService.updateZone(widget.zone!['id'], zoneData);
      } else {
        await _zoneService.createZone(zoneData);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? 'แก้ไขโซนสำเร็จ' : 'เพิ่มโซนสำเร็จ'),
            backgroundColor: Colors.green,
          ),
        );
        context.pop(true);
      }
    } catch (e) {
      setState(() {
        _isSaving = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(_isEditing ? 'แก้ไขโซน' : 'เพิ่มโซนใหม่'),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ข้อมูลโซน',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Zone Name
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'ชื่อโซน *',
                      hintText: 'เช่น กรุงเทพมหานคร',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'กรุณากรอกชื่อโซน';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Zone Code
                  TextFormField(
                    controller: _codeController,
                    decoration: const InputDecoration(
                      labelText: 'รหัสโซน *',
                      hintText: 'เช่น BKK',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'กรุณากรอกรหัสโซน';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Province
                  TextFormField(
                    controller: _provinceController,
                    decoration: const InputDecoration(
                      labelText: 'จังหวัด *',
                      hintText: 'เช่น กรุงเทพมหานคร',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'กรุณากรอกจังหวัด';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // District
                  TextFormField(
                    controller: _districtController,
                    decoration: const InputDecoration(
                      labelText: 'อำเภอ',
                      hintText: 'เช่น บางกอกน้อย',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text(
                    'พิกัดและรัศมี',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Latitude
                  TextFormField(
                    controller: _latitudeController,
                    decoration: const InputDecoration(
                      labelText: 'ละติจูด',
                      hintText: 'เช่น 13.7563',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) {
                      if (value != null && value.trim().isNotEmpty) {
                        if (double.tryParse(value.trim()) == null) {
                          return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                        }
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Longitude
                  TextFormField(
                    controller: _longitudeController,
                    decoration: const InputDecoration(
                      labelText: 'ลองจิจูด',
                      hintText: 'เช่น 100.5018',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) {
                      if (value != null && value.trim().isNotEmpty) {
                        if (double.tryParse(value.trim()) == null) {
                          return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                        }
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Radius
                  TextFormField(
                    controller: _radiusController,
                    decoration: const InputDecoration(
                      labelText: 'รัศมี (กิโลเมตร)',
                      hintText: 'เช่น 10',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) {
                      if (value != null && value.trim().isNotEmpty) {
                        if (double.tryParse(value.trim()) == null) {
                          return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                        }
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // Description
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'คำอธิบาย',
                      hintText: 'รายละเอียดเพิ่มเติมเกี่ยวกับโซน',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 24),

                  // Active Status
                  SwitchListTile(
                    title: const Text('สถานะการใช้งาน'),
                    subtitle: Text(_isActive ? 'เปิดใช้งาน' : 'ปิดใช้งาน'),
                    value: _isActive,
                    onChanged: (value) {
                      setState(() {
                        _isActive = value;
                      });
                    },
                    activeColor: const Color(0xFF0BC514),
                  ),
                  const SizedBox(height: 32),

                  // Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _isSaving ? null : () => context.pop(),
                        child: const Text('ยกเลิก'),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: _isSaving ? null : _saveZone,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0BC514),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : Text(_isEditing ? 'บันทึก' : 'เพิ่มโซน'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
