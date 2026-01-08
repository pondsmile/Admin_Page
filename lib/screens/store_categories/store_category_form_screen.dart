import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/supabase_service.dart';
import '../../constants/app_constants.dart';

class StoreCategoryFormScreen extends StatefulWidget {
  final Map<String, dynamic>? category;

  const StoreCategoryFormScreen({super.key, this.category});

  @override
  State<StoreCategoryFormScreen> createState() =>
      _StoreCategoryFormScreenState();
}

class _StoreCategoryFormScreenState extends State<StoreCategoryFormScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final _formKey = GlobalKey<FormState>();
  final Color _primaryColor = const Color(0xFF0BC514);
  final ImagePicker _picker = ImagePicker();

  // Form Controllers
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _displayOrderController = TextEditingController();

  // Form Values
  bool _isActive = true;
  String? _imagePath;
  String? _imageUrl;
  Uint8List? _imageBytes;
  String? _imageName; // เก็บชื่อไฟล์จริง
  bool _isUploadingImage = false;

  // Loading state
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.category != null) {
      _loadCategoryData();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _displayOrderController.dispose();
    super.dispose();
  }

  void _loadCategoryData() {
    final category = widget.category!;
    _nameController.text = category['name'] as String? ?? '';
    _descriptionController.text = category['description'] as String? ?? '';
    _displayOrderController.text =
        (category['display_order'] as num?)?.toString() ?? '0';
    _isActive = category['is_active'] as bool? ?? true;
    _imageUrl = category['icon_url'] as String?;
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (image != null) {
        // อ่าน bytes ทันที (เหมือน store_edit_screen.dart)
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

        // ถ้ามี categoryId แล้ว (edit mode) ให้อัปโหลดทันที
        if (widget.category != null && widget.category!['id'] != null) {
          await _uploadImageImmediately(widget.category!['id'] as String);
        }
      }
    } catch (e) {
      _showErrorSnackBar('เกิดข้อผิดพลาดในการเลือกรูปภาพ: $e');
    }
  }

  Future<void> _uploadImageImmediately(String categoryId) async {
    if (_imageBytes == null || _imageName == null) return;

    setState(() {
      _isUploadingImage = true;
    });

    try {
      final fileName = _imageName!.isNotEmpty
          ? _imageName!
          : 'category_icon.jpg';

      final uploadedUrl = await _supabaseService.uploadStoreCategoryImageBytes(
        categoryId,
        _imageBytes!,
        fileName,
      );

      if (uploadedUrl != null) {
        setState(() {
          _imageUrl = uploadedUrl;
          // Clear bytes หลังจากอัปโหลดสำเร็จ เพื่อไม่ให้อัปโหลดซ้ำตอน save
          _imageBytes = null;
        });
        _showSuccessSnackBar('อัปโหลดไอคอนเรียบร้อยแล้ว');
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

  Future<void> _saveCategory() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      Map<String, dynamic> data = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'display_order': _displayOrderController.text.trim().isEmpty
            ? 0
            : int.tryParse(_displayOrderController.text.trim()) ?? 0,
        'is_active': _isActive,
      };

      String? categoryId;
      if (widget.category != null) {
        // Update existing category
        categoryId = widget.category!['id'] as String;
        final result = await _supabaseService.updateStoreCategory(
          categoryId,
          data,
        );
        if (result == null) {
          throw Exception('Failed to update category');
        }
      } else {
        // Create new category
        final result = await _supabaseService.createStoreCategory(data);
        if (result == null) {
          throw Exception('Failed to create category');
        }
        categoryId = result['id'] as String;
      }

      // Upload image if new image is selected (เฉพาะกรณี create mode)
      // สำหรับ edit mode จะอัปโหลดทันทีเมื่อเลือกรูปแล้ว
      if (widget.category == null &&
          _imageBytes != null &&
          _imageName != null) {
        setState(() {
          _isUploadingImage = true;
        });

        try {
          final fileName = _imageName!.isNotEmpty
              ? _imageName!
              : 'category_icon.jpg';

          final uploadedUrl = await _supabaseService
              .uploadStoreCategoryImageBytes(
                categoryId,
                _imageBytes!,
                fileName,
              );

          if (uploadedUrl != null) {
            // Update icon_url in database
            await _supabaseService.updateStoreCategory(categoryId, {
              'icon_url': uploadedUrl,
            });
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
        widget.category != null
            ? 'อัปเดตหมวดหมู่เรียบร้อยแล้ว'
            : 'สร้างหมวดหมู่เรียบร้อยแล้ว',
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

  Widget _buildImagePlaceholder() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 8),
          Text(
            'กดเพื่อเลือกรูปภาพ',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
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
      return SizedBox(
        width: 150,
        height: 150,
        child: Image.memory(
          _imageBytes!,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            debugPrint('Error loading image from memory: $error');
            return _buildImagePlaceholder();
          },
        ),
      );
    }

    // สำหรับ Mobile ใช้ Image.file จาก path หรือ Image.memory
    if (_imagePath != null) {
      try {
        final file = File(_imagePath!);
        return SizedBox(
          width: 150,
          height: 150,
          child: Image.file(
            file,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              // ถ้า Image.file ไม่ได้ ให้ลองใช้ Image.memory
              return SizedBox(
                width: 150,
                height: 150,
                child: Image.memory(
                  _imageBytes!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return _buildImagePlaceholder();
                  },
                ),
              );
            },
          ),
        );
      } catch (e) {
        // ถ้า File ไม่ได้ ให้ใช้ Image.memory
        return SizedBox(
          width: 150,
          height: 150,
          child: Image.memory(
            _imageBytes!,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return _buildImagePlaceholder();
            },
          ),
        );
      }
    }

    // ถ้าไม่มี path แต่มี bytes ให้ใช้ Image.memory
    return SizedBox(
      width: 150,
      height: 150,
      child: Image.memory(
        _imageBytes!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _buildImagePlaceholder();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          widget.category != null ? 'แก้ไขหมวดหมู่' : 'เพิ่มหมวดหมู่ใหม่',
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
                              'ไอคอนหมวดหมู่',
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
                            height: 150,
                            width: 150,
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
                                      width: 150,
                                      height: 150,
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
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                        if (_isUploadingImage) ...[
                          const SizedBox(height: 12),
                          const Center(child: CircularProgressIndicator()),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Name Field
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.label, color: Colors.grey[700], size: 20),
                          const SizedBox(width: 8),
                          const Text(
                            'ชื่อหมวดหมู่',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(' *', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          hintText: 'กรอกชื่อหมวดหมู่',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'กรุณากรอกชื่อหมวดหมู่';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Description Field
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.description,
                            color: Colors.grey[700],
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'คำอธิบาย',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descriptionController,
                        decoration: InputDecoration(
                          hintText: 'กรอกคำอธิบายหมวดหมู่ (ไม่บังคับ)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Display Order Field
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.sort, color: Colors.grey[700], size: 20),
                          const SizedBox(width: 8),
                          const Text(
                            'ลำดับการแสดงผล',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _displayOrderController,
                        decoration: InputDecoration(
                          hintText: '0',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value != null && value.isNotEmpty) {
                            final order = int.tryParse(value);
                            if (order == null || order < 0) {
                              return 'กรุณากรอกตัวเลขที่ถูกต้อง';
                            }
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Active Status
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.power_settings_new,
                        color: Colors.grey[700],
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'สถานะ',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Switch(
                        value: _isActive,
                        onChanged: (value) {
                          setState(() {
                            _isActive = value;
                          });
                        },
                        activeColor: _primaryColor,
                      ),
                      Text(
                        _isActive ? 'เปิดใช้งาน' : 'ปิดใช้งาน',
                        style: TextStyle(
                          color: _isActive ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveCategory,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: _isSaving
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
                      : Text(
                          widget.category != null
                              ? 'อัปเดตหมวดหมู่'
                              : 'สร้างหมวดหมู่',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
