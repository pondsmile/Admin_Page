import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/supabase_service.dart';
import '../../constants/app_constants.dart';

class AdsFormScreen extends StatefulWidget {
  final Map<String, dynamic>? ad;

  const AdsFormScreen({super.key, this.ad});

  @override
  State<AdsFormScreen> createState() => _AdsFormScreenState();
}

class _AdsFormScreenState extends State<AdsFormScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final _formKey = GlobalKey<FormState>();
  final Color _primaryColor = const Color(0xFF0BC514);
  final ImagePicker _picker = ImagePicker();

  // Form Controllers
  final _nameController = TextEditingController();
  final _contentController = TextEditingController();
  final _targetUrlController = TextEditingController();
  final _priorityController = TextEditingController();

  // Form Values
  bool _isActive = true;
  DateTime? _startDate;
  DateTime? _endDate;
  String? _imagePath;
  String? _imageUrl;
  Uint8List? _imageBytes;
  String? _imageName; // เก็บชื่อไฟล์จริง
  bool _isUploadingImage = false;
  Map<String, dynamic>? _selectedShop;

  // Loading state
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.ad != null) {
      _loadAdData();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contentController.dispose();
    _targetUrlController.dispose();
    _priorityController.dispose();
    super.dispose();
  }

  void _loadAdData() {
    final ad = widget.ad!;
    _nameController.text = ad['name'] as String? ?? '';
    _contentController.text = ad['content'] as String? ?? '';
    _targetUrlController.text = ad['target_url'] as String? ?? '';
    _priorityController.text = (ad['priority'] as num?)?.toString() ?? '0';
    _isActive = ad['is_active'] as bool? ?? true;
    _imageUrl = ad['image_url'] as String?;

    // Load shop if store_id exists
    if (ad['store_id'] != null) {
      _loadShopData(ad['store_id'] as String);
    }

    if (ad['start_date'] != null) {
      _startDate = DateTime.parse(ad['start_date'] as String);
    }
    if (ad['end_date'] != null) {
      _endDate = DateTime.parse(ad['end_date'] as String);
    }
  }

  Future<void> _loadShopData(String storeId) async {
    try {
      final shop = await _supabaseService.getStoreById(storeId);
      if (shop != null) {
        setState(() {
          _selectedShop = shop;
        });
      }
    } catch (e) {
      print('Error loading shop data: $e');
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        // อ่าน bytes ทันที (เหมือน store_category_form_screen.dart)
        final bytes = await image.readAsBytes();

        // ตรวจสอบขนาดไฟล์
        final fileSize = bytes.length;
        if (fileSize > AppConstants.maxImageSize) {
          _showErrorSnackBar(
            'ขนาดไฟล์ใหญ่เกินไป (สูงสุด ${AppConstants.maxImageSize ~/ (1024 * 1024)}MB)',
          );
          return;
        }

        // ตรวจสอบประเภทไฟล์
        String? fileExtension;
        if (kIsWeb) {
          fileExtension = image.name.split('.').last.toLowerCase();
        } else {
          fileExtension = image.path.split('.').last.toLowerCase();
        }

        if (!AppConstants.allowedImageTypes.contains(fileExtension)) {
          _showErrorSnackBar(
            'ประเภทไฟล์ไม่ถูกต้อง (รองรับ: ${AppConstants.allowedImageTypes.join(', ')})',
          );
          return;
        }

        // เก็บข้อมูลรูปภาพ
        setState(() {
          _imageBytes = bytes;
          _imagePath = image.path;
          _imageName = image.name;
          _imageUrl = null;
        });

        // ถ้ามี adsId แล้ว (edit mode) ให้อัปโหลดทันที
        if (widget.ad != null && widget.ad!['id'] != null) {
          await _uploadImageImmediately(widget.ad!['id'] as String);
        }
      }
    } catch (e) {
      _showErrorSnackBar('เกิดข้อผิดพลาดในการเลือกรูปภาพ: $e');
    }
  }

  Future<void> _uploadImageImmediately(String adsId) async {
    if (_imageBytes == null || _imageName == null) return;

    setState(() {
      _isUploadingImage = true;
    });

    try {
      final fileName = _imageName!.isNotEmpty ? _imageName! : 'ads_image.jpg';

      final uploadedUrl = await _supabaseService.uploadAdsImageBytes(
        adsId,
        _imageBytes!,
        fileName,
      );

      if (uploadedUrl != null) {
        setState(() {
          _imageUrl = uploadedUrl;
          // Clear bytes หลังจากอัปโหลดสำเร็จ เพื่อไม่ให้อัปโหลดซ้ำตอน save
          _imageBytes = null;
        });
        _showSuccessSnackBar('อัปโหลดรูปภาพเรียบร้อยแล้ว');
      } else {
        _showErrorSnackBar('เกิดข้อผิดพลาดในการอัปโหลดรูปภาพ');
      }
    } catch (e) {
      _showErrorSnackBar('เกิดข้อผิดพลาดในการอัปโหลดรูปภาพ: $e');
    } finally {
      setState(() {
        _isUploadingImage = false;
      });
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate
          ? (_startDate ?? DateTime.now())
          : (_endDate ?? DateTime.now().add(const Duration(days: 30))),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = _startDate!.add(const Duration(days: 30));
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _saveAd() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      Map<String, dynamic> data = {
        'name': _nameController.text.trim(),
        'content': _contentController.text.trim().isEmpty
            ? null
            : _contentController.text.trim(),
        'target_url': _targetUrlController.text.trim().isEmpty
            ? null
            : _targetUrlController.text.trim(),
        'priority': _priorityController.text.trim().isEmpty
            ? 0
            : int.tryParse(_priorityController.text.trim()) ?? 0,
        'is_active': _isActive,
        'store_id': _selectedShop?['id'],
      };

      if (_startDate != null) {
        data['start_date'] = _startDate!.toIso8601String();
      }
      if (_endDate != null) {
        data['end_date'] = _endDate!.toIso8601String();
      }

      String? adId;
      if (widget.ad != null) {
        // Update existing ad
        adId = widget.ad!['id'] as String;
        final result = await _supabaseService.updateAd(adId, data);
        if (result == null) {
          throw Exception('Failed to update ad');
        }
      } else {
        // Create new ad
        final result = await _supabaseService.createAd(data);
        if (result == null) {
          throw Exception('Failed to create ad');
        }
        adId = result['id'] as String;
      }

      // Upload image if new image is selected (เฉพาะกรณี create mode)
      // สำหรับ edit mode จะอัปโหลดทันทีเมื่อเลือกรูปแล้ว
      if (widget.ad == null && _imageBytes != null && _imageName != null) {
        setState(() {
          _isUploadingImage = true;
        });

        try {
          final fileName = _imageName!.isNotEmpty
              ? _imageName!
              : 'ads_image.jpg';

          final uploadedUrl = await _supabaseService.uploadAdsImageBytes(
            adId,
            _imageBytes!,
            fileName,
          );

          if (uploadedUrl != null) {
            // Update image_url in database
            await _supabaseService.updateAd(adId, {'image_url': uploadedUrl});
          } else {
            _showErrorSnackBar('เกิดข้อผิดพลาดในการอัปโหลดรูปภาพ');
          }
        } catch (e) {
          _showErrorSnackBar('เกิดข้อผิดพลาดในการอัปโหลดรูปภาพ: $e');
        } finally {
          setState(() {
            _isUploadingImage = false;
          });
        }
      }

      _showSuccessSnackBar(
        widget.ad != null
            ? 'อัปเดตโฆษณาเรียบร้อยแล้ว'
            : 'สร้างโฆษณาเรียบร้อยแล้ว',
      );
      context.pop();
    } catch (e) {
      _showErrorSnackBar('เกิดข้อผิดพลาด: $e');
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          widget.ad != null ? 'แก้ไขโฆษณา' : 'เพิ่มโฆษณาใหม่',
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image Section
              Card(
                elevation: 4,
                shadowColor: Colors.black.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.white, Colors.grey[50]!],
                    ),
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
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.image,
                                color: Colors.grey[700],
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'รูปภาพโฆษณา',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            height: 200,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.grey[200],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.grey[300]!,
                                width: 2,
                                style: BorderStyle.solid,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: _isUploadingImage
                                  ? const Center(
                                      child: CircularProgressIndicator(),
                                    )
                                  : _imageBytes != null
                                  ? _buildImageFromBytes()
                                  : _imageUrl != null
                                  ? Image.network(
                                      _imageUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return _buildImagePlaceholder();
                                          },
                                      loadingBuilder:
                                          (context, child, loadingProgress) {
                                            if (loadingProgress == null) {
                                              return child;
                                            }
                                            return Center(
                                              child: CircularProgressIndicator(
                                                value:
                                                    loadingProgress
                                                            .expectedTotalBytes !=
                                                        null
                                                    ? loadingProgress
                                                              .cumulativeBytesLoaded /
                                                          loadingProgress
                                                              .expectedTotalBytes!
                                                    : null,
                                              ),
                                            );
                                          },
                                    )
                                  : _buildImagePlaceholder(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _pickImage,
                            icon: const Icon(Icons.image),
                            label: const Text('เลือกรูปภาพ'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.black87,
                              side: BorderSide(
                                color: Colors.grey[400]!,
                                width: 2,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Basic Information Card
              Card(
                elevation: 4,
                shadowColor: Colors.black.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.white, Colors.grey[50]!],
                    ),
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
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.info_outline,
                                color: Colors.grey[700],
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'ข้อมูลพื้นฐาน',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Name
                        TextFormField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            labelText: 'ชื่อโฆษณา *',
                            hintText: 'เช่น โปรโมชั่นพิเศษ',
                            prefixIcon: Icon(
                              Icons.campaign,
                              color: Colors.grey[700],
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Colors.grey[600]!,
                                width: 2,
                              ),
                            ),
                            filled: true,
                            fillColor: Colors.grey[50],
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'กรุณากรอกชื่อโฆษณา';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        // Content
                        TextFormField(
                          controller: _contentController,
                          decoration: InputDecoration(
                            labelText: 'เนื้อหาโฆษณา',
                            hintText: 'คำอธิบายหรือเนื้อหาโฆษณา (ไม่บังคับ)',
                            prefixIcon: Icon(
                              Icons.description,
                              color: Colors.grey[700],
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Colors.grey[600]!,
                                width: 2,
                              ),
                            ),
                            filled: true,
                            fillColor: Colors.grey[50],
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                          maxLines: 3,
                        ),
                        const SizedBox(height: 20),
                        // Shop Selection
                        InkWell(
                          onTap: _showShopSelectionDialog,
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.store,
                                  color: Colors.grey[700],
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'ร้านค้า (ไม่บังคับ)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _selectedShop != null
                                            ? _selectedShop!['name']
                                            : 'เลือกร้านค้า',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: _selectedShop != null
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: _selectedShop != null
                                              ? Colors.black87
                                              : Colors.grey[500],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_selectedShop != null)
                                  IconButton(
                                    icon: const Icon(Icons.close),
                                    iconSize: 20,
                                    color: Colors.grey[600],
                                    onPressed: () {
                                      setState(() {
                                        _selectedShop = null;
                                      });
                                    },
                                  )
                                else
                                  Icon(
                                    Icons.arrow_forward_ios,
                                    size: 16,
                                    color: Colors.grey[400],
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        // Target URL
                        TextFormField(
                          controller: _targetUrlController,
                          decoration: InputDecoration(
                            labelText: 'URL ปลายทาง',
                            hintText: 'https://example.com (ไม่บังคับ)',
                            prefixIcon: Icon(
                              Icons.link,
                              color: Colors.grey[700],
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Colors.grey[600]!,
                                width: 2,
                              ),
                            ),
                            filled: true,
                            fillColor: Colors.grey[50],
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        // Priority
                        TextFormField(
                          controller: _priorityController,
                          decoration: InputDecoration(
                            labelText: 'ลำดับความสำคัญ',
                            hintText: '0 (ตัวเลขที่มากกว่าจะแสดงก่อน)',
                            prefixIcon: Icon(Icons.sort, color: _primaryColor),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Colors.grey[600]!,
                                width: 2,
                              ),
                            ),
                            filled: true,
                            fillColor: Colors.grey[50],
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Active Status
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[200]!),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    _isActive
                                        ? Icons.check_circle
                                        : Icons.cancel,
                                    color: _isActive
                                        ? Colors.green
                                        : Colors.grey,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'เปิดใช้งาน',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                ],
                              ),
                              Switch(
                                value: _isActive,
                                onChanged: (value) {
                                  setState(() {
                                    _isActive = value;
                                  });
                                },
                                activeColor: Colors.grey[700],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Date Section
              Card(
                elevation: 4,
                shadowColor: Colors.black.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.white, Colors.grey[50]!],
                    ),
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
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.calendar_today,
                                color: Colors.grey[700],
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'วันที่เริ่มต้นและสิ้นสุด',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => _selectDate(context, true),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[50],
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.calendar_today,
                                        color: Colors.grey[700],
                                        size: 20,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'วันที่เริ่มต้น',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _startDate != null
                                                  ? '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}'
                                                  : 'ไม่ระบุ',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: () => _selectDate(context, false),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[50],
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.event,
                                        color: Colors.grey[700],
                                        size: 20,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'วันที่สิ้นสุด',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _endDate != null
                                                  ? '${_endDate!.day}/${_endDate!.month}/${_endDate!.year}'
                                                  : 'ไม่ระบุ',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_isSaving || _isUploadingImage) ? null : _saveAd,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black87,
                    elevation: 2,
                    side: BorderSide(color: Colors.grey[300]!),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: (_isSaving || _isUploadingImage)
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.grey,
                            ),
                          ),
                        )
                      : Text(
                          widget.ad != null ? 'อัปเดตโฆษณา' : 'สร้างโฆษณา',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 8),
          Text(
            'แตะเพื่อเลือกรูปภาพ',
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildImageFromBytes() {
    // แสดงรูปภาพจาก bytes ที่เลือกไว้ (สำหรับทั้ง Web และ Mobile)
    if (_imageBytes == null) {
      return _buildImagePlaceholder();
    }

    // สำหรับ Web ใช้ Image.memory
    if (kIsWeb) {
      return Image.memory(
        _imageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: 200,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('Error loading image from memory: $error');
          return _buildImagePlaceholder();
        },
      );
    }

    // สำหรับ Mobile ใช้ Image.file จาก path หรือ Image.memory
    if (_imagePath != null) {
      try {
        final file = File(_imagePath!);
        return Image.file(
          file,
          fit: BoxFit.cover,
          width: double.infinity,
          height: 200,
          errorBuilder: (context, error, stackTrace) {
            // ถ้า Image.file ไม่ได้ ให้ลองใช้ Image.memory
            return Image.memory(
              _imageBytes!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: 200,
              errorBuilder: (context, error, stackTrace) {
                return _buildImagePlaceholder();
              },
            );
          },
        );
      } catch (e) {
        // ถ้า File ไม่ได้ ให้ใช้ Image.memory
        return Image.memory(
          _imageBytes!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: 200,
          errorBuilder: (context, error, stackTrace) {
            return _buildImagePlaceholder();
          },
        );
      }
    }

    // ถ้าไม่มี path แต่มี bytes ให้ใช้ Image.memory
    return Image.memory(
      _imageBytes!,
      fit: BoxFit.cover,
      width: double.infinity,
      height: 200,
      errorBuilder: (context, error, stackTrace) {
        return _buildImagePlaceholder();
      },
    );
  }

  Future<void> _showShopSelectionDialog() async {
    String searchQuery = '';
    List<Map<String, dynamic>> shops = [];
    bool isSearching = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> searchShops(String query) async {
            setDialogState(() {
              isSearching = true;
            });

            final results = await _supabaseService.searchStores(
              searchQuery: query.isNotEmpty ? query : null,
              limit: 20,
            );

            setDialogState(() {
              shops = results;
              isSearching = false;
            });
          }

          return AlertDialog(
            title: const Text('เลือกร้าน'),
            content: SizedBox(
              width: 400,
              height: 500,
              child: Column(
                children: [
                  // Search Field
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'ค้นหาร้าน...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (value) {
                      searchQuery = value;
                      searchShops(value);
                    },
                    autofocus: true,
                  ),
                  const SizedBox(height: 16),
                  // Shop List
                  Expanded(
                    child: isSearching
                        ? const Center(child: CircularProgressIndicator())
                        : shops.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.store_outlined,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  searchQuery.isEmpty
                                      ? 'พิมพ์เพื่อค้นหาร้าน'
                                      : 'ไม่พบร้านที่ค้นหา',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: shops.length,
                            itemBuilder: (context, index) {
                              final shop = shops[index];
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.blue[100],
                                  child: Icon(
                                    Icons.store,
                                    color: Colors.blue[700],
                                  ),
                                ),
                                title: Text(
                                  shop['name'] ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  shop['address'] ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () {
                                  Navigator.of(context).pop();
                                  setState(() {
                                    _selectedShop = shop;
                                  });
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('ยกเลิก'),
              ),
            ],
          );
        },
      ),
    );
  }
}
