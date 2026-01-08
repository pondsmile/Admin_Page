import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../services/supabase_service.dart';

class DiscountFormScreen extends StatefulWidget {
  final Map<String, dynamic>? discountCode;

  const DiscountFormScreen({super.key, this.discountCode});

  @override
  State<DiscountFormScreen> createState() => _DiscountFormScreenState();
}

class _DiscountFormScreenState extends State<DiscountFormScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final _formKey = GlobalKey<FormState>();
  final Color _primaryColor = const Color(0xFF0BC514);

  // Form Controllers
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _discountValueController = TextEditingController();
  final _minimumOrderAmountController = TextEditingController();
  final _maximumDiscountAmountController = TextEditingController();
  final _usageLimitController = TextEditingController();

  // Form Values
  String _discountType = 'percentage';
  bool _isActive = true;
  DateTime _validFrom = DateTime.now();
  DateTime _validUntil = DateTime.now().add(const Duration(days: 30));
  List<String> _selectedStores = [];
  List<String> _selectedProducts = [];

  // Data
  List<Map<String, dynamic>> _stores = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadStores();
    if (widget.discountCode != null) {
      _loadDiscountCodeData();
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _descriptionController.dispose();
    _discountValueController.dispose();
    _minimumOrderAmountController.dispose();
    _maximumDiscountAmountController.dispose();
    _usageLimitController.dispose();
    super.dispose();
  }

  Future<void> _loadStores() async {
    try {
      final stores = await _supabaseService.getStoresForDiscount();
      setState(() {
        _stores = stores;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('เกิดข้อผิดพลาดในการโหลดข้อมูลร้านค้า: $e');
    }
  }

  void _loadDiscountCodeData() {
    final discountCode = widget.discountCode!;
    _codeController.text = discountCode['code'] as String;
    _nameController.text = discountCode['name'] as String;
    _descriptionController.text = discountCode['description'] as String? ?? '';
    _discountType = discountCode['discount_type'] as String;
    _discountValueController.text = (discountCode['discount_value'] as num)
        .toString();
    _minimumOrderAmountController.text =
        (discountCode['minimum_order_amount'] as num).toString();

    final maximumDiscountAmount =
        discountCode['maximum_discount_amount'] as num?;
    if (maximumDiscountAmount != null) {
      _maximumDiscountAmountController.text = maximumDiscountAmount.toString();
    }

    final usageLimit = discountCode['usage_limit'] as int?;
    if (usageLimit != null) {
      _usageLimitController.text = usageLimit.toString();
    }

    _isActive = discountCode['is_active'] as bool;
    _validFrom = DateTime.parse(discountCode['valid_from'] as String);
    _validUntil = DateTime.parse(discountCode['valid_until'] as String);

    final applicableStores =
        discountCode['applicable_stores'] as List<dynamic>?;
    if (applicableStores != null) {
      _selectedStores = applicableStores.cast<String>();
    }

    final applicableProducts =
        discountCode['applicable_products'] as List<dynamic>?;
    if (applicableProducts != null) {
      _selectedProducts = applicableProducts.cast<String>();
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

  Future<void> _selectDate(BuildContext context, bool isFromDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isFromDate ? _validFrom : _validUntil,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        if (isFromDate) {
          _validFrom = picked;
          if (_validUntil.isBefore(_validFrom)) {
            _validUntil = _validFrom.add(const Duration(days: 30));
          }
        } else {
          _validUntil = picked;
        }
      });
    }
  }

  Future<void> _saveDiscountCode() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final data = {
        'code': _codeController.text.trim().toUpperCase(),
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'discount_type': _discountType,
        'discount_value': double.parse(_discountValueController.text),
        'minimum_order_amount': double.parse(
          _minimumOrderAmountController.text,
        ),
        'maximum_discount_amount':
            _maximumDiscountAmountController.text.trim().isEmpty
            ? null
            : double.parse(_maximumDiscountAmountController.text),
        'usage_limit': _usageLimitController.text.trim().isEmpty
            ? null
            : int.parse(_usageLimitController.text),
        'is_active': _isActive,
        'valid_from': _validFrom.toIso8601String(),
        'valid_until': _validUntil.toIso8601String(),
        'applicable_stores': _selectedStores.isEmpty ? null : _selectedStores,
        'applicable_products': _selectedProducts.isEmpty
            ? null
            : _selectedProducts,
      };

      bool success;
      if (widget.discountCode != null) {
        // Update existing discount code
        final result = await _supabaseService.updateDiscountCode(
          widget.discountCode!['id'] as String,
          data,
        );
        success = result != null;
      } else {
        // Create new discount code
        final result = await _supabaseService.createDiscountCode(data);
        success = result != null;
      }

      if (success) {
        _showSuccessSnackBar(
          widget.discountCode != null
              ? 'อัปเดตโค้ดส่วนลดเรียบร้อยแล้ว'
              : 'สร้างโค้ดส่วนลดเรียบร้อยแล้ว',
        );
        context.pop();
      } else {
        _showErrorSnackBar(
          widget.discountCode != null
              ? 'เกิดข้อผิดพลาดในการอัปเดตโค้ดส่วนลด'
              : 'เกิดข้อผิดพลาดในการสร้างโค้ดส่วนลด',
        );
      }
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
          widget.discountCode != null
              ? 'แก้ไขโค้ดส่วนลด'
              : 'เพิ่มโค้ดส่วนลดใหม่',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: _primaryColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                                      color: _primaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      Icons.info_outline,
                                      color: _primaryColor,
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
                              // Code
                              TextFormField(
                                controller: _codeController,
                                decoration: InputDecoration(
                                  labelText: 'รหัสโค้ด *',
                                  hintText: 'เช่น WELCOME10',
                                  prefixIcon: Icon(
                                    Icons.tag,
                                    color: _primaryColor,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: _primaryColor,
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
                                textCapitalization:
                                    TextCapitalization.characters,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'กรุณากรอกรหัสโค้ด';
                                  }
                                  if (value.trim().length < 3) {
                                    return 'รหัสโค้ดต้องมีอย่างน้อย 3 ตัวอักษร';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              // Name
                              TextFormField(
                                controller: _nameController,
                                decoration: InputDecoration(
                                  labelText: 'ชื่อโค้ด *',
                                  hintText: 'เช่น ยินดีต้อนรับ 10%',
                                  prefixIcon: Icon(
                                    Icons.label,
                                    color: _primaryColor,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: _primaryColor,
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
                                    return 'กรุณากรอกชื่อโค้ด';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              // Description
                              TextFormField(
                                controller: _descriptionController,
                                decoration: InputDecoration(
                                  labelText: 'คำอธิบาย',
                                  hintText: 'คำอธิบายเพิ่มเติม (ไม่บังคับ)',
                                  prefixIcon: Icon(
                                    Icons.description,
                                    color: _primaryColor,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: _primaryColor,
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
                              // Active Status
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: _isActive
                                      ? _primaryColor.withOpacity(0.1)
                                      : Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _isActive
                                        ? _primaryColor
                                        : Colors.grey[300]!,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Checkbox(
                                      value: _isActive,
                                      onChanged: (value) {
                                        setState(() {
                                          _isActive = value ?? true;
                                        });
                                      },
                                      activeColor: _primaryColor,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      _isActive
                                          ? Icons.check_circle
                                          : Icons.radio_button_unchecked,
                                      color: _isActive
                                          ? _primaryColor
                                          : Colors.grey,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'เปิดใช้งานโค้ดส่วนลด',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        color: _isActive
                                            ? _primaryColor
                                            : Colors.grey[600],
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
                    const SizedBox(height: 16),

                    // Discount Settings Card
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
                                      color: _primaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      Icons.percent,
                                      color: _primaryColor,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    'การตั้งค่าส่วนลด',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              // Discount Type
                              DropdownButtonFormField<String>(
                                value: _discountType,
                                decoration: InputDecoration(
                                  labelText: 'ประเภทส่วนลด *',
                                  prefixIcon: Icon(
                                    Icons.category,
                                    color: _primaryColor,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: _primaryColor,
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
                                items: const [
                                  DropdownMenuItem(
                                    value: 'percentage',
                                    child: Text('เปอร์เซ็นต์ (%)'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'fixed_amount',
                                    child: Text('จำนวนเงินคงที่ (บาท)'),
                                  ),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    _discountType = value!;
                                  });
                                },
                              ),
                              const SizedBox(height: 20),
                              // Discount Value
                              TextFormField(
                                controller: _discountValueController,
                                decoration: InputDecoration(
                                  labelText: _discountType == 'percentage'
                                      ? 'เปอร์เซ็นต์ส่วนลด *'
                                      : 'จำนวนเงินส่วนลด (บาท) *',
                                  hintText: _discountType == 'percentage'
                                      ? 'เช่น 10'
                                      : 'เช่น 50',
                                  prefixIcon: Icon(
                                    _discountType == 'percentage'
                                        ? Icons.percent
                                        : Icons.attach_money,
                                    color: _primaryColor,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: _primaryColor,
                                      width: 2,
                                    ),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                  suffixText: _discountType == 'percentage'
                                      ? '%'
                                      : 'บาท',
                                ),
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d*\.?\d*'),
                                  ),
                                ],
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'กรุณากรอกค่าส่วนลด';
                                  }
                                  final numValue = double.tryParse(value);
                                  if (numValue == null || numValue <= 0) {
                                    return 'ค่าส่วนลดต้องมากกว่า 0';
                                  }
                                  if (_discountType == 'percentage' &&
                                      numValue > 100) {
                                    return 'เปอร์เซ็นต์ส่วนลดต้องไม่เกิน 100%';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              // Minimum Order Amount
                              TextFormField(
                                controller: _minimumOrderAmountController,
                                decoration: InputDecoration(
                                  labelText: 'ยอดสั่งซื้อขั้นต่ำ (บาท) *',
                                  hintText: 'เช่น 100',
                                  prefixIcon: Icon(
                                    Icons.shopping_cart,
                                    color: _primaryColor,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: _primaryColor,
                                      width: 2,
                                    ),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                  suffixText: 'บาท',
                                ),
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d*\.?\d*'),
                                  ),
                                ],
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'กรุณากรอกยอดสั่งซื้อขั้นต่ำ';
                                  }
                                  final numValue = double.tryParse(value);
                                  if (numValue == null || numValue < 0) {
                                    return 'ยอดสั่งซื้อขั้นต่ำต้องไม่น้อยกว่า 0';
                                  }
                                  return null;
                                },
                              ),
                              if (_discountType == 'percentage') ...[
                                const SizedBox(height: 20),
                                // Maximum Discount Amount
                                TextFormField(
                                  controller: _maximumDiscountAmountController,
                                  decoration: InputDecoration(
                                    labelText: 'ส่วนลดสูงสุด (บาท)',
                                    hintText: 'เช่น 100 (ไม่บังคับ)',
                                    prefixIcon: Icon(
                                      Icons.trending_up,
                                      color: _primaryColor,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: Colors.grey[300]!,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: Colors.grey[300]!,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: _primaryColor,
                                        width: 2,
                                      ),
                                    ),
                                    filled: true,
                                    fillColor: Colors.grey[50],
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 16,
                                    ),
                                    suffixText: 'บาท',
                                  ),
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^\d*\.?\d*'),
                                    ),
                                  ],
                                  validator: (value) {
                                    if (value != null &&
                                        value.trim().isNotEmpty) {
                                      final numValue = double.tryParse(value);
                                      if (numValue == null || numValue <= 0) {
                                        return 'ส่วนลดสูงสุดต้องมากกว่า 0';
                                      }
                                    }
                                    return null;
                                  },
                                ),
                              ],
                              const SizedBox(height: 20),
                              // Usage Limit
                              TextFormField(
                                controller: _usageLimitController,
                                decoration: InputDecoration(
                                  labelText: 'จำนวนครั้งที่ใช้ได้',
                                  hintText: 'เช่น 100 (ไม่บังคับ = ไม่จำกัด)',
                                  prefixIcon: Icon(
                                    Icons.repeat,
                                    color: _primaryColor,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: _primaryColor,
                                      width: 2,
                                    ),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                  suffixText: 'ครั้ง',
                                ),
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                validator: (value) {
                                  if (value != null &&
                                      value.trim().isNotEmpty) {
                                    final numValue = int.tryParse(value);
                                    if (numValue == null || numValue <= 0) {
                                      return 'จำนวนครั้งที่ใช้ได้ต้องมากกว่า 0';
                                    }
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Validity Period Card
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
                                      color: _primaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      Icons.schedule,
                                      color: _primaryColor,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    'ระยะเวลาการใช้งาน',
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
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.grey[50],
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.grey[300]!,
                                        ),
                                      ),
                                      child: ListTile(
                                        title: const Text(
                                          'วันที่เริ่มใช้',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w500,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        subtitle: Text(
                                          '${_validFrom.day}/${_validFrom.month}/${_validFrom.year}',
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: _primaryColor,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        trailing: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: _primaryColor.withOpacity(
                                              0.1,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.calendar_today,
                                            color: _primaryColor,
                                            size: 20,
                                          ),
                                        ),
                                        onTap: () => _selectDate(context, true),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.grey[50],
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: Colors.grey[300]!,
                                        ),
                                      ),
                                      child: ListTile(
                                        title: const Text(
                                          'วันที่หมดอายุ',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w500,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        subtitle: Text(
                                          '${_validUntil.day}/${_validUntil.month}/${_validUntil.year}',
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: _primaryColor,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        trailing: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: _primaryColor.withOpacity(
                                              0.1,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.calendar_today,
                                            color: _primaryColor,
                                            size: 20,
                                          ),
                                        ),
                                        onTap: () =>
                                            _selectDate(context, false),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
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
                    const SizedBox(height: 16),

                    // Store Selection Card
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
                                      color: _primaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      Icons.store,
                                      color: _primaryColor,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Text(
                                    'ร้านค้าที่ใช้ได้',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue[50],
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.blue[200]!),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      color: Colors.blue[600],
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'ไม่เลือก = ใช้ได้ทุกร้าน',
                                      style: TextStyle(
                                        color: Colors.blue[700],
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (_stores.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[50],
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  child: Wrap(
                                    spacing: 12,
                                    runSpacing: 12,
                                    children: _stores.map((store) {
                                      final storeId = store['id'] as String;
                                      final storeName = store['name'] as String;
                                      final isSelected = _selectedStores
                                          .contains(storeId);

                                      return Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          boxShadow: isSelected
                                              ? [
                                                  BoxShadow(
                                                    color: _primaryColor
                                                        .withOpacity(0.3),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: FilterChip(
                                          label: Text(
                                            storeName,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w500,
                                              color: isSelected
                                                  ? Colors.white
                                                  : Colors.black87,
                                            ),
                                          ),
                                          selected: isSelected,
                                          onSelected: (selected) {
                                            setState(() {
                                              if (selected) {
                                                _selectedStores.add(storeId);
                                              } else {
                                                _selectedStores.remove(storeId);
                                              }
                                            });
                                          },
                                          selectedColor: _primaryColor,
                                          checkmarkColor: Colors.white,
                                          backgroundColor: Colors.white,
                                          side: BorderSide(
                                            color: isSelected
                                                ? _primaryColor
                                                : Colors.grey[300]!,
                                            width: 1,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.store_outlined,
                                        color: Colors.grey[600],
                                        size: 24,
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        'ไม่พบร้านค้า',
                                        style: TextStyle(
                                          color: Colors.grey[600],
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
                    const SizedBox(height: 16),

                    // Save Button
                    Container(
                      width: double.infinity,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            _primaryColor,
                            _primaryColor.withOpacity(0.8),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _primaryColor.withOpacity(0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveDiscountCode,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    widget.discountCode != null
                                        ? Icons.update
                                        : Icons.add_circle_outline,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    widget.discountCode != null
                                        ? 'อัปเดตโค้ดส่วนลด'
                                        : 'สร้างโค้ดส่วนลด',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }
}
