import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import '../../services/zone_service.dart';

class StoreEditScreen extends StatefulWidget {
  final Map<String, dynamic> store;

  const StoreEditScreen({super.key, required this.store});

  @override
  State<StoreEditScreen> createState() => _StoreEditScreenState();
}

class _StoreEditScreenState extends State<StoreEditScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  // Controllers สำหรับ form fields
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _addressController;
  late TextEditingController _phoneController;
  late TextEditingController _lineIdController;
  late TextEditingController _openingHoursController;
  late TextEditingController _deliveryRadiusController;
  late TextEditingController _minimumOrderController;

  // Form values
  bool _isActive = true;
  bool _isOpen = true;
  bool _isSuspended = false;
  bool _autoAcceptOrders = false;
  bool _isAutoOpen = false;
  String? _selectedCategoryId;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUploadingLogo = false;
  bool _isUploadingBanner = false;
  bool _isLoadingCategories = false;
  bool _isSuperAdmin = false;
  bool _isLoadingZones = false;

  // Image URLs
  String? _logoUrl;
  String? _bannerUrl;

  // Store Categories
  List<Map<String, dynamic>> _storeCategories = [];

  // Zones
  List<Zone> _zones = [];
  String? _selectedZoneId;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _checkSuperAdmin();
    _loadStoreData();
    _loadStoreCategories();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _lineIdController.dispose();
    _openingHoursController.dispose();
    _deliveryRadiusController.dispose();
    _minimumOrderController.dispose();
    super.dispose();
  }

  void _initializeControllers() {
    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
    _addressController = TextEditingController();
    _phoneController = TextEditingController();
    _lineIdController = TextEditingController();
    _openingHoursController = TextEditingController();
    _deliveryRadiusController = TextEditingController();
    _minimumOrderController = TextEditingController();
  }

  void _loadStoreData() {
    final store = widget.store;

    _nameController.text = store['name'] ?? '';
    _descriptionController.text = store['description'] ?? '';
    _addressController.text = store['address'] ?? '';
    _phoneController.text = store['phone_number'] ?? store['phone'] ?? '';
    _lineIdController.text = store['line_id'] ?? '';
    _openingHoursController.text = store['opening_hours'] ?? '';

    final deliveryRadius = store['delivery_radius'] ?? 5.0;
    _deliveryRadiusController.text = deliveryRadius.toString();

    final minimumOrder =
        store['minimum_order_amount'] ?? store['minimum_order'] ?? 0.0;
    _minimumOrderController.text = minimumOrder.toString();

    _isActive = store['is_active'] ?? true;
    _isOpen = store['is_open'] ?? true;
    _isSuspended = store['is_suspended'] ?? false;
    _autoAcceptOrders = store['auto_accept_orders'] ?? false;
    _isAutoOpen = store['is_auto_open'] ?? false;

    // Load category ID
    _selectedCategoryId = store['store_type_id'];

    // Load image URLs
    _logoUrl = store['logo_url'];
    _bannerUrl = store['banner_url'];

    // Load zone ID
    _selectedZoneId = store['zone_id'];
  }

  Future<void> _checkSuperAdmin() async {
    final isSuperAdmin = await ZoneService().isSuperAdmin();
    setState(() {
      _isSuperAdmin = isSuperAdmin;
    });

    if (isSuperAdmin) {
      _loadZones();
    }
  }

  Future<void> _loadZones() async {
    setState(() {
      _isLoadingZones = true;
    });

    try {
      final zones = await ZoneService().getAllZones();
      setState(() {
        _zones = zones;
        _isLoadingZones = false;
      });
    } catch (e) {
      print('Error loading zones: $e');
      setState(() {
        _isLoadingZones = false;
      });
    }
  }

  Future<void> _loadStoreCategories() async {
    try {
      setState(() {
        _isLoadingCategories = true;
      });

      // โหลดเฉพาะหมวดหมู่ที่ active
      final categories = await _supabaseService.getStoreCategories(
        isActive: true,
      );

      setState(() {
        _storeCategories = categories;
        _isLoadingCategories = false;
      });
    } catch (e) {
      print('Error loading store categories: $e');
      setState(() {
        _isLoadingCategories = false;
      });
    }
  }

  Future<void> _saveStoreData() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      setState(() {
        _isSaving = true;
      });

      final updates = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'address': _addressController.text.trim(),
        'phone_number': _phoneController.text.trim(),
        'line_id': _lineIdController.text.trim(),
        'opening_hours': _openingHoursController.text.trim(),
        'delivery_radius':
            double.tryParse(_deliveryRadiusController.text) ?? 5.0,
        'minimum_order_amount':
            double.tryParse(_minimumOrderController.text) ?? 0.0,
        'is_active': _isActive,
        'is_open': _isOpen,
        'is_suspended': _isSuspended,
        'auto_accept_orders': _autoAcceptOrders,
        'is_auto_open': _isAutoOpen,
        'store_type_id': _selectedCategoryId,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (_isSuperAdmin && _selectedZoneId != null) {
        updates['zone_id'] = _selectedZoneId;
      }

      await _supabaseService.updateStoreStatus(widget.store['id'], updates);

      // อัปเดตข้อมูลใน widget.store เพื่อให้หน้าจออื่นเห็นการเปลี่ยนแปลง
      widget.store.addAll(updates);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                const Expanded(child: Text('บันทึกข้อมูลร้านค้าเรียบร้อยแล้ว')),
              ],
            ),
            backgroundColor: _primaryColor,
            duration: const Duration(seconds: 3),
          ),
        );

        Navigator.of(
          context,
        ).pop(true); // ส่งค่า true กลับไปเพื่อบอกว่าบันทึกสำเร็จ
      }
    } catch (e) {
      print('Error saving store data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                const Expanded(child: Text('เกิดข้อผิดพลาดในการบันทึกข้อมูล')),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 3),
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

  Future<void> _pickAndUploadImage(String imageType) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: imageType == 'logo' ? 512 : 1024,
        maxHeight: imageType == 'logo' ? 512 : 400,
        imageQuality: 85,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();

        // ตรวจสอบขนาดไฟล์
        final fileSize = bytes.length;
        if (fileSize > AppConstants.maxImageSize) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'ขนาดไฟล์ใหญ่เกินไป (สูงสุด ${AppConstants.maxImageSize ~/ (1024 * 1024)}MB)',
                ),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
          return;
        }

        // ตรวจสอบประเภทไฟล์
        String? fileExtension;
        if (kIsWeb) {
          // ใน Web ใช้ name แทน path
          fileExtension = image.name.split('.').last.toLowerCase();
          print(
            'Web: image.name = ${image.name}, fileExtension = $fileExtension',
          );
        } else {
          fileExtension = image.path.split('.').last.toLowerCase();
          print(
            'Mobile: image.path = ${image.path}, fileExtension = $fileExtension',
          );
        }

        print('Allowed types: ${AppConstants.allowedImageTypes}');
        print('File extension: $fileExtension');
        print(
          'Is allowed: ${AppConstants.allowedImageTypes.contains(fileExtension)}',
        );

        // ตรวจสอบว่า fileExtension อยู่ในรายการที่อนุญาต
        if (!AppConstants.allowedImageTypes.contains(fileExtension)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'ประเภทไฟล์ไม่ถูกต้อง (รองรับ: ${AppConstants.allowedImageTypes.join(', ')}) - พบ: $fileExtension',
                ),
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
            );
          }
          return;
        }

        setState(() {
          if (imageType == 'logo') {
            _isUploadingLogo = true;
          } else {
            _isUploadingBanner = true;
          }
        });

        final imageUrl = await _supabaseService.uploadStoreImageBytes(
          widget.store['id'],
          imageType,
          bytes,
        );

        if (imageUrl != null) {
          setState(() {
            if (imageType == 'logo') {
              _logoUrl = imageUrl;
              widget.store['logo_url'] = imageUrl;
            } else {
              _bannerUrl = imageUrl;
              widget.store['banner_url'] = imageUrl;
            }
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'อัปโหลดรูป${imageType == 'logo' ? 'โลโก้' : 'แบนเนอร์'}เรียบร้อยแล้ว',
                      ),
                    ),
                  ],
                ),
                backgroundColor: _primaryColor,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.error_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text('เกิดข้อผิดพลาดในการอัปโหลดรูปภาพ'),
                    ),
                  ],
                ),
                backgroundColor: Theme.of(context).colorScheme.error,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      }
    } catch (e) {
      print('Error picking/uploading image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('เกิดข้อผิดพลาดในการเลือกหรืออัปโหลดรูปภาพ'),
                ),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingLogo = false;
          _isUploadingBanner = false;
        });
      }
    }
  }

  Future<void> _deleteImage(String imageType) async {
    try {
      final success = await _supabaseService.deleteStoreImage(
        widget.store['id'],
        imageType,
      );

      if (success) {
        setState(() {
          if (imageType == 'logo') {
            _logoUrl = null;
            widget.store['logo_url'] = null;
          } else {
            _bannerUrl = null;
            widget.store['banner_url'] = null;
          }
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ลบรูป${imageType == 'logo' ? 'โลโก้' : 'แบนเนอร์'}เรียบร้อยแล้ว',
                    ),
                  ),
                ],
              ),
              backgroundColor: _primaryColor,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('เกิดข้อผิดพลาดในการลบรูปภาพ')),
                ],
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      print('Error deleting image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                const Expanded(child: Text('เกิดข้อผิดพลาดในการลบรูปภาพ')),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: const Duration(seconds: 3),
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
        title: Text(
          'แก้ไขข้อมูลร้านค้า',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: _primaryColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton.icon(
              onPressed: _saveStoreData,
              icon: Icon(Icons.save_rounded, color: _primaryColor),
              label: Text(
                'บันทึก',
                style: TextStyle(
                  color: _primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Store Header
                    _buildStoreHeader(),
                    const SizedBox(height: 32),

                    // Basic Information
                    _buildBasicInformation(),
                    const SizedBox(height: 24),

                    // Contact Information
                    _buildContactInformation(),
                    const SizedBox(height: 24),

                    // Business Settings
                    _buildBusinessSettings(),
                    const SizedBox(height: 24),

                    // Store Controls
                    _buildStoreControls(),
                    const SizedBox(height: 32),

                    // Save Button
                    _buildSaveButton(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStoreHeader() {
    final storeName = widget.store['name'] ?? 'ไม่ระบุชื่อ';

    return Container(
      padding: const EdgeInsets.all(24),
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
      child: Column(
        children: [
          // Store Logo Section
          Row(
            children: [
              // Logo Display
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: _primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _logoUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(
                          _logoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.store_rounded,
                              size: 40,
                              color: _primaryColor,
                            );
                          },
                        ),
                      )
                    : Icon(Icons.store_rounded, size: 40, color: _primaryColor),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'แก้ไขข้อมูลร้านค้า',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      storeName,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              // Logo Upload Button
              Column(
                children: [
                  IconButton(
                    onPressed: _isUploadingLogo
                        ? null
                        : () => _pickAndUploadImage('logo'),
                    icon: _isUploadingLogo
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(Icons.camera_alt_rounded, color: _primaryColor),
                    tooltip: 'อัปโหลดโลโก้',
                  ),
                  if (_logoUrl != null)
                    IconButton(
                      onPressed: () => _deleteImage('logo'),
                      icon: Icon(
                        Icons.delete_rounded,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      tooltip: 'ลบโลโก้',
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Store Banner Section
          if (_bannerUrl != null) ...[
            Container(
              width: double.infinity,
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  Image.network(
                    _bannerUrl!,
                    width: double.infinity,
                    height: 120,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: double.infinity,
                        height: 120,
                        color: _primaryColor.withValues(alpha: 0.1),
                        child: Icon(
                          Icons.image_rounded,
                          size: 40,
                          color: _primaryColor,
                        ),
                      );
                    },
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: _isUploadingBanner
                              ? null
                              : () => _pickAndUploadImage('banner'),
                          icon: _isUploadingBanner
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                            padding: const EdgeInsets.all(8),
                          ),
                          tooltip: 'อัปโหลดแบนเนอร์',
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: () => _deleteImage('banner'),
                          icon: const Icon(
                            Icons.delete_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.red.withValues(alpha: 0.8),
                            padding: const EdgeInsets.all(8),
                          ),
                          tooltip: 'ลบแบนเนอร์',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Upload Banner Button (when no banner exists)
            Container(
              width: double.infinity,
              height: 120,
              decoration: BoxDecoration(
                color: _primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _primaryColor.withValues(alpha: 0.3),
                  style: BorderStyle.solid,
                ),
              ),
              child: InkWell(
                onTap: _isUploadingBanner
                    ? null
                    : () => _pickAndUploadImage('banner'),
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _isUploadingBanner
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            Icons.add_photo_alternate_rounded,
                            size: 32,
                            color: _primaryColor,
                          ),
                    const SizedBox(height: 8),
                    Text(
                      'อัปโหลดแบนเนอร์ร้านค้า',
                      style: TextStyle(
                        color: _primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBasicInformation() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ข้อมูลพื้นฐาน',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 20),

          // Store Name
          _buildTextField(
            controller: _nameController,
            label: 'ชื่อร้านค้า',
            icon: Icons.store_rounded,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'กรุณากรอกชื่อร้านค้า';
              }
              return null;
            },
          ),

          if (_isSuperAdmin) ...[
            const SizedBox(height: 16),
            _isLoadingZones
                ? const Center(child: CircularProgressIndicator())
                : DropdownButtonFormField<String>(
                    value: _zones.any((z) => z.id == _selectedZoneId)
                        ? _selectedZoneId
                        : null,
                    decoration: InputDecoration(
                      labelText: 'โซน',
                      labelStyle: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      prefixIcon: Icon(
                        Icons.location_on_rounded,
                        color: _primaryColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: _primaryColor, width: 2),
                      ),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                    ),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    dropdownColor: Theme.of(context).colorScheme.surface,
                    items: _zones.map((zone) {
                      return DropdownMenuItem<String>(
                        value: zone.id,
                        child: Text(
                          zone.name,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedZoneId = value;
                      });
                    },
                  ),
          ],

          const SizedBox(height: 16),

          // Description
          _buildTextField(
            controller: _descriptionController,
            label: 'คำอธิบายร้านค้า',
            icon: Icons.description_rounded,
            maxLines: 3,
          ),
          const SizedBox(height: 16),

          // Address
          _buildTextField(
            controller: _addressController,
            label: 'ที่อยู่ร้านค้า',
            icon: Icons.location_on_rounded,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'กรุณากรอกที่อยู่ร้านค้า';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Category Selection
          _buildCategorySelector(),
          const SizedBox(height: 16),

          // Image Management Section
          _buildImageManagementSection(),
        ],
      ),
    );
  }

  Widget _buildContactInformation() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ข้อมูลการติดต่อ',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 20),

          // Phone Number
          _buildTextField(
            controller: _phoneController,
            label: 'เบอร์โทรศัพท์',
            icon: Icons.phone_rounded,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 16),

          // Line ID
          _buildTextField(
            controller: _lineIdController,
            label: 'Line ID',
            icon: Icons.chat_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessSettings() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'การตั้งค่าธุรกิจ',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 20),

          // Opening Hours
          _buildTextField(
            controller: _openingHoursController,
            label: 'เวลาทำการ',
            icon: Icons.access_time_rounded,
            hintText: 'เช่น 08:00-22:00',
          ),
          const SizedBox(height: 16),

          // Delivery Radius
          _buildTextField(
            controller: _deliveryRadiusController,
            label: 'รัศมีการจัดส่ง (กิโลเมตร)',
            icon: Icons.delivery_dining_rounded,
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'กรุณากรอกรัศมีการจัดส่ง';
              }
              final radius = double.tryParse(value);
              if (radius == null || radius <= 0) {
                return 'กรุณากรอกตัวเลขที่มากกว่า 0';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Minimum Order Amount
          _buildTextField(
            controller: _minimumOrderController,
            label: 'ยอดสั่งซื้อขั้นต่ำ (บาท)',
            icon: Icons.payment_rounded,
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'กรุณากรอกยอดสั่งซื้อขั้นต่ำ';
              }
              final amount = double.tryParse(value);
              if (amount == null || amount < 0) {
                return 'กรุณากรอกตัวเลขที่มากกว่าหรือเท่ากับ 0';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Auto Accept Orders
          _buildSwitchTile(
            title: 'รับคำสั่งซื้ออัตโนมัติ',
            subtitle: 'เปิดใช้งานการรับออเดอร์อัตโนมัติ',
            value: _autoAcceptOrders,
            onChanged: (value) {
              setState(() {
                _autoAcceptOrders = value;
              });
            },
            icon: Icons.auto_awesome_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildStoreControls() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ควบคุมร้านค้า',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 20),

          // Store Active Status
          _buildSwitchTile(
            title: 'สถานะร้านค้า',
            subtitle: 'เปิด/ปิดการใช้งานร้านค้า',
            value: _isActive,
            onChanged: (value) {
              setState(() {
                _isActive = value;
                if (!value) {
                  _isOpen = false; // ถ้าปิดร้านค้า ให้ปิดร้านด้วย
                }
              });
            },
            icon: Icons.store_rounded,
          ),
          const SizedBox(height: 16),

          // Store Open Status
          _buildSwitchTile(
            title: 'ร้านเปิด',
            subtitle: 'เปิด/ปิดร้านค้า',
            value: _isOpen,
            onChanged: _isActive
                ? (value) {
                    setState(() {
                      _isOpen = value;
                    });
                  }
                : null, // ถ้าร้านค้าปิดอยู่ ไม่ให้เปลี่ยนสถานะร้านเปิด
            icon: Icons.storefront_rounded,
          ),
          const SizedBox(height: 16),

          // Store Suspended Status
          _buildSwitchTile(
            title: 'ระงับร้านค้า',
            subtitle: 'ระงับการใช้งานร้านค้า',
            value: _isSuspended,
            onChanged: (value) {
              setState(() {
                _isSuspended = value;
                if (value) {
                  _isOpen = false; // ถ้าระงับ ให้ปิดร้านด้วย
                }
              });
            },
            icon: Icons.block_rounded,
          ),
          const SizedBox(height: 16),

          // Auto Open/Close Store
          _buildSwitchTile(
            title: 'เปิด/ปิดร้านอัตโนมัติ',
            subtitle: 'เปิด/ปิดร้านค้าตามเวลาทำการที่กำหนด',
            value: _isAutoOpen,
            onChanged: (value) {
              setState(() {
                _isAutoOpen = value;
              });
            },
            icon: Icons.access_time,
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hintText,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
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
              child: Icon(icon, size: 20, color: _primaryColor),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hintText,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: _primaryColor.withValues(alpha: 0.2),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: _primaryColor.withValues(alpha: 0.2),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _primaryColor, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
    required IconData icon,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: _primaryColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged, activeColor: _primaryColor),
      ],
    );
  }

  Widget _buildCategorySelector() {
    return Column(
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
              child: Icon(
                Icons.category_rounded,
                size: 20,
                color: _primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'หมวดหมู่ร้านค้า',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _isLoadingCategories
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: CircularProgressIndicator(),
                ),
              )
            : DropdownButtonFormField<String>(
                value: _selectedCategoryId,
                isExpanded: true,
                menuMaxHeight: 400,
                itemHeight: null,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: _primaryColor.withValues(alpha: 0.2),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: _primaryColor.withValues(alpha: 0.2),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _primaryColor, width: 2),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 24,
                  ),
                  isDense: false,
                ),
                selectedItemBuilder: (BuildContext context) {
                  return _storeCategories.map((category) {
                    return Row(
                      children: [
                        if (category['icon_url'] != null &&
                            (category['icon_url'] as String).isNotEmpty)
                          Container(
                            width: 24,
                            height: 24,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: _primaryColor.withValues(alpha: 0.2),
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.network(
                                category['icon_url'] as String,
                                fit: BoxFit.cover,
                                width: 24,
                                height: 24,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 24,
                                    height: 24,
                                    color: _primaryColor.withValues(alpha: 0.1),
                                    child: Icon(
                                      Icons.category_rounded,
                                      size: 14,
                                      color: _primaryColor,
                                    ),
                                  );
                                },
                              ),
                            ),
                          )
                        else
                          Container(
                            width: 24,
                            height: 24,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: _primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              Icons.category_rounded,
                              size: 14,
                              color: _primaryColor,
                            ),
                          ),
                        Flexible(
                          child: Text(
                            category['name'] as String,
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    );
                  }).toList();
                },
                hint: Text(
                  _storeCategories.isEmpty
                      ? 'ไม่มีหมวดหมู่ให้เลือก'
                      : 'เลือกหมวดหมู่ร้านค้า',
                  style: TextStyle(
                    color: _storeCategories.isEmpty
                        ? Colors.grey[400]
                        : Colors.grey[600],
                  ),
                ),
                items: _storeCategories.isEmpty
                    ? []
                    : _storeCategories.map((category) {
                        final hasDescription =
                            category['description'] != null &&
                            (category['description'] as String).isNotEmpty;

                        return DropdownMenuItem<String>(
                          value: category['id'] as String,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 4,
                            ),
                            child: Row(
                              children: [
                                if (category['icon_url'] != null &&
                                    (category['icon_url'] as String).isNotEmpty)
                                  Container(
                                    width: 36,
                                    height: 36,
                                    margin: const EdgeInsets.only(right: 12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _primaryColor.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        category['icon_url'] as String,
                                        fit: BoxFit.cover,
                                        width: 36,
                                        height: 36,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                              return Container(
                                                width: 36,
                                                height: 36,
                                                color: _primaryColor.withValues(
                                                  alpha: 0.1,
                                                ),
                                                child: Icon(
                                                  Icons.category_rounded,
                                                  size: 20,
                                                  color: _primaryColor,
                                                ),
                                              );
                                            },
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    width: 36,
                                    height: 36,
                                    margin: const EdgeInsets.only(right: 12),
                                    decoration: BoxDecoration(
                                      color: _primaryColor.withValues(
                                        alpha: 0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      Icons.category_rounded,
                                      size: 20,
                                      color: _primaryColor,
                                    ),
                                  ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        category['name'] as String,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                          fontSize: 15,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (hasDescription) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          category['description'] as String,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCategoryId = value;
                  });
                },
              ),
      ],
    );
  }

  Widget _buildImageManagementSection() {
    return Column(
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
              child: Icon(Icons.image_rounded, size: 20, color: _primaryColor),
            ),
            const SizedBox(width: 12),
            Text(
              'จัดการรูปภาพ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Logo Management
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'โลโก้ร้านค้า',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: _primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _logoUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              _logoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Icon(
                                  Icons.store_rounded,
                                  size: 24,
                                  color: _primaryColor,
                                );
                              },
                            ),
                          )
                        : Icon(
                            Icons.store_rounded,
                            size: 24,
                            color: _primaryColor,
                          ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  onPressed: _isUploadingLogo
                      ? null
                      : () => _pickAndUploadImage('logo'),
                  icon: _isUploadingLogo
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          Icons.camera_alt_rounded,
                          color: _primaryColor,
                          size: 20,
                        ),
                  tooltip: 'อัปโหลดโลโก้',
                ),
                if (_logoUrl != null)
                  IconButton(
                    onPressed: () => _deleteImage('logo'),
                    icon: Icon(
                      Icons.delete_rounded,
                      color: Theme.of(context).colorScheme.error,
                      size: 20,
                    ),
                    tooltip: 'ลบโลโก้',
                  ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Banner Management
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'แบนเนอร์ร้านค้า',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            if (_bannerUrl != null) ...[
              Container(
                width: double.infinity,
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        _bannerUrl!,
                        width: double.infinity,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: double.infinity,
                            height: 80,
                            color: _primaryColor.withValues(alpha: 0.1),
                            child: Icon(
                              Icons.image_rounded,
                              size: 24,
                              color: _primaryColor,
                            ),
                          );
                        },
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: _isUploadingBanner
                                ? null
                                : () => _pickAndUploadImage('banner'),
                            icon: _isUploadingBanner
                                ? const SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.camera_alt_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black54,
                              padding: const EdgeInsets.all(4),
                              minimumSize: const Size(24, 24),
                            ),
                            tooltip: 'อัปโหลดแบนเนอร์',
                          ),
                          const SizedBox(width: 2),
                          IconButton(
                            onPressed: () => _deleteImage('banner'),
                            icon: const Icon(
                              Icons.delete_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.red.withValues(
                                alpha: 0.8,
                              ),
                              padding: const EdgeInsets.all(4),
                              minimumSize: const Size(24, 24),
                            ),
                            tooltip: 'ลบแบนเนอร์',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                width: double.infinity,
                height: 80,
                decoration: BoxDecoration(
                  color: _primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _primaryColor.withValues(alpha: 0.3),
                    style: BorderStyle.solid,
                  ),
                ),
                child: InkWell(
                  onTap: _isUploadingBanner
                      ? null
                      : () => _pickAndUploadImage('banner'),
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _isUploadingBanner
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              Icons.add_photo_alternate_rounded,
                              size: 20,
                              color: _primaryColor,
                            ),
                      const SizedBox(height: 4),
                      Text(
                        'อัปโหลดแบนเนอร์',
                        style: TextStyle(
                          color: _primaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isSaving ? null : _saveStoreData,
        icon: _isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.save_rounded),
        label: Text(_isSaving ? 'กำลังบันทึก...' : 'บันทึกข้อมูลร้านค้า'),
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
      ),
    );
  }
}
