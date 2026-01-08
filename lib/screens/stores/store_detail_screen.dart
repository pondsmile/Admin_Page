import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import 'store_edit_screen.dart';

class StoreDetailScreen extends StatefulWidget {
  final Map<String, dynamic> store;

  const StoreDetailScreen({super.key, required this.store});

  @override
  State<StoreDetailScreen> createState() => _StoreDetailScreenState();
}

class _StoreDetailScreenState extends State<StoreDetailScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  Map<String, dynamic>? _ownerData;
  bool _isLoadingOwner = true;
  bool _isUpdatingStatus = false;
  List<Map<String, dynamic>> _monthlySalesData = [];
  bool _isLoadingMonthlySales = false;

  @override
  void initState() {
    super.initState();
    _loadOwnerData();
    _loadMonthlySalesData();
  }

  Future<void> _loadOwnerData() async {
    try {
      setState(() {
        _isLoadingOwner = true;
      });

      // ตรวจสอบว่ามีข้อมูล owner อยู่ใน store data หรือไม่
      if (widget.store['users'] != null) {
        setState(() {
          _ownerData = widget.store['users'];
          _isLoadingOwner = false;
        });
      } else {
        // ถ้าไม่มีข้อมูล owner ให้ดึงจาก API
        final ownerId = widget.store['owner_id'];
        if (ownerId != null) {
          final ownerResponse = await _supabaseService.client
              .from('users')
              .select()
              .eq('id', ownerId)
              .single();

          setState(() {
            _ownerData = ownerResponse;
            _isLoadingOwner = false;
          });
        } else {
          setState(() {
            _isLoadingOwner = false;
          });
        }
      }
    } catch (e) {
      print('Error loading owner data: $e');
      setState(() {
        _isLoadingOwner = false;
      });
    }
  }

  Future<void> _loadMonthlySalesData() async {
    try {
      setState(() {
        _isLoadingMonthlySales = true;
      });

      final storeId = widget.store['id'];
      if (storeId != null) {
        final monthlyData = await _supabaseService
            .getMonthlySalesReportFromView(storeId, months: 12);

        setState(() {
          _monthlySalesData = monthlyData;
          _isLoadingMonthlySales = false;
        });
      } else {
        setState(() {
          _isLoadingMonthlySales = false;
        });
      }
    } catch (e) {
      print('Error loading monthly sales data: $e');
      setState(() {
        _isLoadingMonthlySales = false;
      });
    }
  }

  Future<void> _toggleStoreStatus(String field, bool currentValue) async {
    try {
      setState(() {
        _isUpdatingStatus = true;
      });

      await _supabaseService.updateStoreStatus(widget.store['id'], {
        field: !currentValue,
      });

      // อัปเดตข้อมูลในหน้าจอ
      widget.store[field] = !currentValue;

      setState(() {
        _isUpdatingStatus = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('อัปเดตสถานะร้านค้าเรียบร้อยแล้ว'),
            backgroundColor: _primaryColor,
          ),
        );
      }
    } catch (e) {
      print('Error updating store status: $e');
      setState(() {
        _isUpdatingStatus = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการอัปเดตสถานะ'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'active':
        return 'เปิด';
      case 'inactive':
        return 'ปิด';
      case 'suspended':
        return 'ระงับ';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active':
        return _primaryColor;
      case 'inactive':
        return Theme.of(context).colorScheme.onSurfaceVariant;
      case 'suspended':
        return Theme.of(context).colorScheme.error;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'รายละเอียดร้านค้า',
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
          IconButton(
            icon: Icon(Icons.edit_rounded, color: _primaryColor),
            onPressed: () async {
              final result = await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => StoreEditScreen(store: widget.store),
                ),
              );

              // ถ้าบันทึกสำเร็จ ให้รีเฟรชข้อมูล
              if (result == true) {
                setState(() {
                  // อัปเดต UI เพื่อแสดงข้อมูลใหม่
                });
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Store Header
            _buildStoreHeader(),
            const SizedBox(height: 32),

            // Store Information
            _buildStoreInformation(),
            const SizedBox(height: 24),

            // Owner Information
            _buildOwnerInformation(),
            const SizedBox(height: 24),

            // Monthly Sales Report
            _buildMonthlySalesReport(),
            const SizedBox(height: 24),

            // Store Controls
            _buildStoreControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildStoreHeader() {
    final storeName = widget.store['name'] ?? 'ไม่ระบุชื่อ';
    final status = widget.store['status'] ?? 'unknown';
    final logoUrl = widget.store['logo_url'];
    final bannerUrl = widget.store['banner_url'];

    return Column(
      children: [
        // Banner Image
        if (bannerUrl != null)
          Container(
            width: double.infinity,
            height: 200,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: _primaryColor.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                bannerUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    decoration: BoxDecoration(
                      color: _primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.image_rounded,
                      size: 60,
                      color: _primaryColor,
                    ),
                  );
                },
              ),
            ),
          ),

        // Store Info Container
        Container(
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
          child: Row(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: _primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: logoUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(
                          logoUrl,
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
                      storeName,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(status).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _getStatusText(status),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: _getStatusColor(status),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStoreInformation() {
    final address = widget.store['address'] ?? 'ไม่ระบุที่อยู่';
    final phoneNumber = widget.store['phone_number'] ?? 'ไม่ระบุเบอร์โทร';
    final description = widget.store['description'] ?? 'ไม่มีคำอธิบาย';
    final createdAt = widget.store['created_at'] != null
        ? DateTime.parse(widget.store['created_at'])
        : DateTime.now();
    final deliveryRadius = widget.store['delivery_radius'] ?? 0.0;
    final minimumOrderAmount = widget.store['minimum_order_amount'] ?? 0.0;
    final autoAcceptOrders = widget.store['auto_accept_orders'] ?? false;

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
            'ข้อมูลร้านค้า',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 20),
          _buildInfoRow('ที่อยู่', address, Icons.location_on_rounded),
          const SizedBox(height: 16),
          _buildInfoRow('เบอร์โทร', phoneNumber, Icons.phone_rounded),
          if (widget.store['line_id'] != null) ...[
            const SizedBox(height: 16),
            _buildInfoRow(
              'Line ID',
              widget.store['line_id'],
              Icons.chat_rounded,
            ),
          ],
          const SizedBox(height: 16),
          _buildInfoRow('คำอธิบาย', description, Icons.description_rounded),
          const SizedBox(height: 16),
          _buildInfoRow(
            'วันที่สมัคร',
            '${createdAt.add(const Duration(hours: 7)).day}/${createdAt.add(const Duration(hours: 7)).month}/${createdAt.add(const Duration(hours: 7)).year}',
            Icons.calendar_today_rounded,
          ),
          const SizedBox(height: 16),
          _buildInfoRow(
            'รัศมีการจัดส่ง',
            '${deliveryRadius.toStringAsFixed(1)} กม.',
            Icons.delivery_dining_rounded,
          ),
          const SizedBox(height: 16),
          _buildInfoRow(
            'ยอดสั่งซื้อขั้นต่ำ',
            '฿${minimumOrderAmount.toStringAsFixed(2)}',
            Icons.payment_rounded,
          ),
          const SizedBox(height: 16),
          _buildInfoRow(
            'รับคำสั่งซื้ออัตโนมัติ',
            autoAcceptOrders ? 'เปิดใช้งาน' : 'ปิดใช้งาน',
            Icons.auto_awesome_rounded,
          ),
          const SizedBox(height: 16),
          _buildInfoRow(
            'เปิด/ปิดร้านอัตโนมัติ',
            (widget.store['is_auto_open'] ?? false)
                ? 'เปิดใช้งาน'
                : 'ปิดใช้งาน',
            Icons.access_time,
          ),
          if (widget.store['opening_hours'] != null) ...[
            const SizedBox(height: 16),
            _buildInfoRow(
              'เวลาทำการ',
              widget.store['opening_hours'],
              Icons.access_time_rounded,
            ),
          ],
          if (widget.store['updated_at'] != null) ...[
            const SizedBox(height: 16),
            Builder(
              builder: (context) {
                final updatedAt = DateTime.parse(widget.store['updated_at']);
                return _buildInfoRow(
                  'อัปเดตล่าสุด',
                  '${updatedAt.add(const Duration(hours: 7)).day}/${updatedAt.add(const Duration(hours: 7)).month}/${updatedAt.add(const Duration(hours: 7)).year} ${updatedAt.add(const Duration(hours: 7)).hour}:${updatedAt.add(const Duration(hours: 7)).minute.toString().padLeft(2, '0')}',
                  Icons.update_rounded,
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOwnerInformation() {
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
            'ข้อมูลเจ้าของร้าน',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 20),
          if (_isLoadingOwner)
            const Center(child: CircularProgressIndicator())
          else if (_ownerData != null)
            Column(
              children: [
                _buildInfoRow(
                  'ชื่อ',
                  _ownerData!['full_name'] ?? 'ไม่ระบุชื่อ',
                  Icons.person_rounded,
                ),
                const SizedBox(height: 16),
                _buildInfoRow(
                  'อีเมล',
                  _ownerData!['email'] ?? 'ไม่ระบุอีเมล',
                  Icons.email_rounded,
                ),
                const SizedBox(height: 16),
                _buildInfoRow(
                  'เบอร์โทร',
                  _ownerData!['phone'] ?? 'ไม่ระบุเบอร์โทร',
                  Icons.phone_rounded,
                ),
                if (_ownerData!['line_id'] != null) ...[
                  const SizedBox(height: 16),
                  _buildInfoRow(
                    'Line ID',
                    _ownerData!['line_id'],
                    Icons.chat_rounded,
                  ),
                ],
              ],
            )
          else
            Text(
              'ไม่พบข้อมูลเจ้าของร้าน',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMonthlySalesReport() {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'รายงานการขายประจำเดือน',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              if (_isLoadingMonthlySales)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (_isLoadingMonthlySales)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_monthlySalesData.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      Icons.bar_chart_rounded,
                      size: 48,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'ไม่มีข้อมูลการขาย',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: [
                // สรุปข้อมูลรวม
                _buildMonthlySummary(),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildMonthlySummary() {
    if (_monthlySalesData.isEmpty) return const SizedBox.shrink();

    // คำนวณข้อมูลรวม
    double totalRevenue = 0;
    num totalOrders = 0;
    num totalCompletedOrders = 0;
    num totalCancelledOrders = 0;

    for (final data in _monthlySalesData) {
      totalRevenue += (data['monthly_revenue'] ?? 0).toDouble();
      totalOrders += (data['monthly_orders'] ?? 0);
      totalCompletedOrders += (data['completed_orders'] ?? 0);
      totalCancelledOrders += (data['cancelled_orders'] ?? 0);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          Text(
            'สรุปยอดรวม ${_monthlySalesData.length} เดือนล่าสุด',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: _primaryColor,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  'ยอดขายรวม',
                  '฿${totalRevenue.toStringAsFixed(2)}',
                  Icons.attach_money_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryCard(
                  'ออเดอร์รวม',
                  totalOrders.toString(),
                  Icons.shopping_cart_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  'ออเดอร์สำเร็จ',
                  totalCompletedOrders.toString(),
                  Icons.check_circle_rounded,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryCard(
                  'ออเดอร์ยกเลิก',
                  totalCancelledOrders.toString(),
                  Icons.cancel_rounded,
                  color: Colors.red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon, {
    Color? color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: (color ?? _primaryColor).withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: color ?? _primaryColor),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: color ?? _primaryColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStoreControls() {
    final isActive = widget.store['is_active'] ?? false;
    final isOpen = widget.store['is_open'] ?? false;
    final isSuspended = widget.store['is_suspended'] ?? false;
    final isAutoOpen = widget.store['is_auto_open'] ?? false;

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
          _buildControlSwitch(
            'สถานะร้านค้า',
            'เปิด/ปิดการใช้งานร้านค้า',
            isActive,
            (value) => _toggleStoreStatus('is_active', isActive),
          ),
          const SizedBox(height: 16),
          _buildControlSwitch(
            'ร้านเปิด',
            'เปิด/ปิดร้านค้า',
            isOpen,
            (value) => _toggleStoreStatus('is_open', isOpen),
          ),
          const SizedBox(height: 16),
          _buildControlSwitch(
            'ระงับร้านค้า',
            'ระงับการใช้งานร้านค้า',
            isSuspended,
            (value) => _toggleStoreStatus('is_suspended', isSuspended),
          ),
          const SizedBox(height: 16),
          _buildControlSwitch(
            'เปิด/ปิดร้านอัตโนมัติ',
            'เปิด/ปิดร้านค้าตามเวลาทำการที่กำหนด',
            isAutoOpen,
            (value) => _toggleStoreStatus('is_auto_open', isAutoOpen),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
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
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildControlSwitch(
    String title,
    String subtitle,
    bool value,
    Function(bool) onChanged,
  ) {
    return Row(
      children: [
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
        Switch(
          value: value,
          onChanged: _isUpdatingStatus ? null : onChanged,
          activeColor: _primaryColor,
        ),
      ],
    );
  }
}
