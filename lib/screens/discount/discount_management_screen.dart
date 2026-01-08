import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/supabase_service.dart';

class DiscountManagementScreen extends StatefulWidget {
  const DiscountManagementScreen({super.key});

  @override
  State<DiscountManagementScreen> createState() =>
      _DiscountManagementScreenState();
}

class _DiscountManagementScreenState extends State<DiscountManagementScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);

  List<Map<String, dynamic>> _discountCodes = [];
  bool _isLoading = true;
  String _searchQuery = '';
  bool? _filterActive;
  int _currentPage = 0;
  final int _pageSize = 20;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadDiscountCodes();
  }

  Future<void> _loadDiscountCodes({bool refresh = false}) async {
    try {
      if (refresh) {
        setState(() {
          _currentPage = 0;
          _hasMore = true;
          _discountCodes.clear();
        });
      }

      setState(() {
        _isLoading = true;
      });

      final offset = _currentPage * _pageSize;
      print(
        'Loading discount codes - offset: $offset, limit: $_pageSize, search: "$_searchQuery", filter: $_filterActive',
      );

      final newCodes = await _supabaseService.getDiscountCodes(
        limit: _pageSize,
        offset: offset,
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
        isActive: _filterActive,
      );

      print('Received ${newCodes.length} discount codes from database');
      for (var code in newCodes) {
        print('  - ${code['code']}: ${code['name']} (ID: ${code['id']})');
      }

      setState(() {
        if (refresh) {
          _discountCodes = newCodes;
        } else {
          _discountCodes.addAll(newCodes);
        }
        _hasMore = newCodes.length == _pageSize;
        _isLoading = false;
      });

      print('UI updated with ${_discountCodes.length} total codes');
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('เกิดข้อผิดพลาดในการโหลดข้อมูล: $e');
    }
  }

  Future<void> _refresh() async {
    print('Starting refresh operation...');
    await _loadDiscountCodes(refresh: true);
    print('Refresh completed. Current list has ${_discountCodes.length} items');
  }

  Future<void> _testDatabaseConnection() async {
    print('Testing database connection and permissions...');
    await _supabaseService.testDatabaseConnection();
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

  Future<void> _deleteDiscountCode(String id, String code) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการลบ'),
        content: Text('คุณต้องการลบโค้ดส่วนลด "$code" หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      print('Attempting to delete discount code with ID: $id');
      final success = await _supabaseService.deleteDiscountCode(id);
      print('Delete operation result: $success');

      if (success) {
        _showSuccessSnackBar('ลบโค้ดส่วนลดเรียบร้อยแล้ว');
        print('Refreshing list after successful delete...');
        _refresh();
      } else {
        _showErrorSnackBar('เกิดข้อผิดพลาดในการลบโค้ดส่วนลด');
      }
    }
  }

  Future<void> _toggleDiscountCodeStatus(String id, bool currentStatus) async {
    final success = await _supabaseService.updateDiscountCode(id, {
      'is_active': !currentStatus,
    });

    if (success != null) {
      _showSuccessSnackBar(
        !currentStatus
            ? 'เปิดใช้งานโค้ดส่วนลดเรียบร้อยแล้ว'
            : 'ปิดใช้งานโค้ดส่วนลดเรียบร้อยแล้ว',
      );
      _refresh();
    } else {
      _showErrorSnackBar('เกิดข้อผิดพลาดในการอัปเดตสถานะ');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'จัดการโค้ดส่วนลด',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: _primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: _testDatabaseConnection,
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'ทดสอบการเชื่อมต่อ',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[200]!),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'ค้นหาโค้ดส่วนลด...',
                      hintStyle: TextStyle(color: Colors.grey[500]),
                      prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                      // Debounce search
                      Future.delayed(const Duration(milliseconds: 500), () {
                        if (_searchQuery == value) {
                          _refresh();
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(height: 16),
                // Filter Chips and Add Button
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildFilterChip(
                            'ทั้งหมด',
                            _filterActive == null,
                            () {
                              setState(() {
                                _filterActive = null;
                              });
                              _refresh();
                            },
                          ),
                          _buildFilterChip(
                            'ใช้งานได้',
                            _filterActive == true,
                            () {
                              setState(() {
                                _filterActive = true;
                              });
                              _refresh();
                            },
                          ),
                          _buildFilterChip(
                            'ไม่ใช้งาน',
                            _filterActive == false,
                            () {
                              setState(() {
                                _filterActive = false;
                              });
                              _refresh();
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _primaryColor,
                            _primaryColor.withOpacity(0.8),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: _primaryColor.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () {
                          context
                              .push('/discount/form')
                              .then((_) => _refresh());
                        },
                        icon: const Icon(Icons.add, size: 20),
                        label: const Text('เพิ่มโค้ดส่วนลด'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Discount Codes List
          Expanded(
            child: _isLoading && _discountCodes.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _primaryColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'กำลังโหลดข้อมูล...',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : _discountCodes.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.local_offer_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'ไม่พบโค้ดส่วนลด',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'กดปุ่ม + เพื่อเพิ่มโค้ดส่วนลดใหม่',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _refresh,
                    color: _primaryColor,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: _discountCodes.length + (_hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _discountCodes.length) {
                          return Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _primaryColor,
                                ),
                              ),
                            ),
                          );
                        }

                        final discountCode = _discountCodes[index];
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          child: _buildDiscountCodeCard(discountCode),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscountCodeCard(Map<String, dynamic> discountCode) {
    final code = discountCode['code'] as String;
    final name = discountCode['name'] as String;
    final description = discountCode['description'] as String?;
    final discountType = discountCode['discount_type'] as String;
    final discountValue = (discountCode['discount_value'] as num).toDouble();
    final minimumOrderAmount = (discountCode['minimum_order_amount'] as num)
        .toDouble();
    final maximumDiscountAmount =
        discountCode['maximum_discount_amount'] as num?;
    final usageLimit = discountCode['usage_limit'] as int?;
    final usedCount = discountCode['used_count'] as int;
    final isActive = discountCode['is_active'] as bool;
    final validFrom = DateTime.parse(discountCode['valid_from'] as String);
    final validUntil = DateTime.parse(discountCode['valid_until'] as String);
    final id = discountCode['id'] as String;

    final isUsable =
        isActive &&
        DateTime.now().isAfter(validFrom) &&
        DateTime.now().isBefore(validUntil) &&
        (usageLimit == null || usedCount < usageLimit);

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: isUsable ? _primaryColor.withOpacity(0.2) : Colors.grey[200]!,
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // Header with gradient
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isUsable
                      ? [
                          _primaryColor.withOpacity(0.1),
                          _primaryColor.withOpacity(0.05),
                        ]
                      : [Colors.grey[100]!, Colors.grey[50]!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Row
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _primaryColor,
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: _primaryColor.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                code,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[800],
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Status Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isUsable ? Colors.green : Colors.red,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: (isUsable ? Colors.green : Colors.red)
                                  .withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isUsable ? Icons.check_circle : Icons.cancel,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isUsable ? 'ใช้งานได้' : 'ไม่ใช้งาน',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (description != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Text(
                        description,
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Content Section
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Discount Details
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoItem(
                          'ส่วนลด',
                          discountType == 'percentage'
                              ? '${discountValue.toInt()}%'
                              : '${discountValue.toInt()} บาท',
                          Icons.local_offer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildInfoItem(
                          'ยอดขั้นต่ำ',
                          '${minimumOrderAmount.toInt()} บาท',
                          Icons.shopping_cart,
                        ),
                      ),
                    ],
                  ),
                  if (maximumDiscountAmount != null) ...[
                    const SizedBox(height: 12),
                    _buildInfoItem(
                      'ส่วนลดสูงสุด',
                      '${maximumDiscountAmount.toInt()} บาท',
                      Icons.trending_up,
                    ),
                  ],
                  const SizedBox(height: 16),
                  // Usage Info
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoItem(
                          'ใช้แล้ว',
                          '$usedCount${usageLimit != null ? '/$usageLimit' : ''} ครั้ง',
                          Icons.people,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildInfoItem(
                          'หมดอายุ',
                          '${validUntil.day}/${validUntil.month}/${validUntil.year}',
                          Icons.schedule,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _primaryColor,
                                _primaryColor.withOpacity(0.8),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: _primaryColor.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ElevatedButton.icon(
                            onPressed: () {
                              context
                                  .push('/discount/form', extra: discountCode)
                                  .then((_) => _refresh());
                            },
                            icon: const Icon(Icons.edit, size: 18),
                            label: const Text('แก้ไข'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              shadowColor: Colors.transparent,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _toggleDiscountCodeStatus(id, isActive),
                          icon: Icon(
                            isActive ? Icons.visibility_off : Icons.visibility,
                            size: 18,
                          ),
                          label: Text(isActive ? 'ปิดใช้งาน' : 'เปิดใช้งาน'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: isActive
                                ? Colors.orange
                                : Colors.green,
                            side: BorderSide(
                              color: isActive ? Colors.orange : Colors.green,
                              width: 2,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _deleteDiscountCode(id, code),
                          icon: const Icon(Icons.delete, size: 18),
                          label: const Text('ลบ'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red, width: 2),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        backgroundColor: Colors.grey[100],
        selectedColor: _primaryColor.withOpacity(0.2),
        checkmarkColor: _primaryColor,
        labelStyle: TextStyle(
          color: selected ? _primaryColor : Colors.grey[700],
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
        side: BorderSide(
          color: selected ? _primaryColor : Colors.grey[300]!,
          width: selected ? 2 : 1,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: selected ? 2 : 0,
        shadowColor: _primaryColor.withOpacity(0.3),
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, size: 16, color: _primaryColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
