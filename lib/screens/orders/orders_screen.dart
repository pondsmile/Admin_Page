import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../services/zone_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/pagination_widget.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);

  // ใช้ ValueNotifier เพื่อ rebuild เฉพาะส่วนที่จำเป็น
  final ValueNotifier<List<Map<String, dynamic>>> _ordersNotifier =
      ValueNotifier<List<Map<String, dynamic>>>([]);
  final ValueNotifier<bool> _isLoadingNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<int> _totalItemsNotifier = ValueNotifier<int>(0);

  // State ที่ไม่ต้อง rebuild เมื่อเปลี่ยน
  String _selectedStatus = 'pending';
  String _searchQuery = '';
  String? _selectedZoneId; // null = All Zones for Super Admin

  // Pagination variables
  int _currentPage = 1;
  int _itemsPerPage = 10;
  final List<int> _itemsPerPageOptions =
      PaginationService.defaultItemsPerPageOptions;

  // Search debounce timer
  Timer? _searchDebounceTimer;

  // Search text controller
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadOrders();

    // Listen to zone changes
    ZoneService.selectedZoneNotifier.addListener(_onZoneChanged);
  }

  void _onZoneChanged() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedZoneId = prefs.getString('selected_zone_id');

    setState(() {
      _currentPage = 1; // Reset to first page when zone changes
    });
    _loadOrders();
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _searchController.dispose();
    _ordersNotifier.dispose();
    _isLoadingNotifier.dispose();
    _totalItemsNotifier.dispose();
    ZoneService.selectedZoneNotifier.removeListener(_onZoneChanged);
    super.dispose();
  }

  Future<void> _loadOrders() async {
    try {
      // อัปเดต loading state โดยไม่ rebuild ทั้งหน้า
      _isLoadingNotifier.value = true;

      final prefs = await SharedPreferences.getInstance();
      final zoneService = ZoneService();
      final isSuperAdmin = await zoneService.isSuperAdmin();

      if (isSuperAdmin) {
        // Super Admin: can use any zone or null (all zones)
        _selectedZoneId = prefs.getString('selected_zone_id');
      } else {
        // Regular Admin: ALWAYS use assigned zone
        final adminZones = await zoneService.getAdminZones();
        if (adminZones.isNotEmpty) {
          final savedZoneId = prefs.getString('selected_zone_id');
          final isValidZone = adminZones.any((z) => z.id == savedZoneId);

          if (isValidZone && savedZoneId != null) {
            _selectedZoneId = savedZoneId;
          } else {
            _selectedZoneId = adminZones.first.id;
            await prefs.setString('selected_zone_id', _selectedZoneId!);
          }
        }
      }

      // ดึงข้อมูลพร้อม filter และ pagination จากฐานข้อมูล
      final orders = await _supabaseService.getOrders(
        page: _currentPage,
        itemsPerPage: _itemsPerPage,
        status: _selectedStatus,
        searchQuery: _searchQuery,
        zoneId: _selectedZoneId,
      );

      // นับจำนวนทั้งหมดที่ผ่าน filter
      final totalCount = await _supabaseService.getOrdersCount(
        status: _selectedStatus,
        searchQuery: _searchQuery,
        zoneId: _selectedZoneId,
      );

      // อัปเดตข้อมูลโดยไม่ rebuild ทั้งหน้า
      _ordersNotifier.value = orders;
      _totalItemsNotifier.value = totalCount;
      _isLoadingNotifier.value = false;
    } catch (e) {
      print('Error loading orders: $e');
      _isLoadingNotifier.value = false;

      // แสดงข้อความแจ้งเตือนเมื่อเกิดข้อผิดพลาด
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการโหลดข้อมูล: $e'),
            backgroundColor: AppConstants.errorColor,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _applyFilters() {
    // โหลดข้อมูลใหม่พร้อม filter
    // _currentPage ถูกอัปเดตใน onChanged แล้ว ไม่ต้อง setState อีก
    _loadOrders();
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
    _loadOrders();
  }

  void _onItemsPerPageChanged(int itemsPerPage) {
    setState(() {
      _itemsPerPage = itemsPerPage;
      _currentPage = 1; // กลับไปหน้าแรกเมื่อเปลี่ยนจำนวนรายการต่อหน้า
    });
    _loadOrders();
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'created':
        return 'สร้างออเดอร์แล้ว';
      case 'pending':
        return 'รอการยืนยัน';
      case 'accepted':
        return 'ยืนยันแล้ว';
      case 'preparing':
        return 'กำลังเตรียม';
      case 'ready':
        return 'พร้อมจัดส่ง';
      case 'assigned':
        return 'มอบหมายให้ไรเดอร์แล้ว';
      case 'picked_up':
        return 'ไรเดอร์รับสินค้าแล้ว';
      case 'delivering':
        return 'กำลังจัดส่ง';
      case 'delivered':
        return 'จัดส่งเสร็จแล้ว';
      case 'cancelled':
        return 'ยกเลิก';
      case 'rejected':
        return 'ปฏิเสธ';
      case 'waiting_payment':
        return 'รอการชำระเงิน';
      case 'waiting_rider_payment':
        return 'รอไรเดอร์จ่ายเงิน';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'created':
        return _primaryColor;
      case 'pending':
        return AppConstants.warningColor;
      case 'accepted':
        return _primaryColor;
      case 'preparing':
        return AppConstants.infoColor;
      case 'ready':
        return AppConstants.successColor;
      case 'assigned':
        return _primaryColor;
      case 'picked_up':
        return AppConstants.warningColor;
      case 'delivering':
        return _primaryColor;
      case 'delivered':
        return AppConstants.successColor;
      case 'cancelled':
        return AppConstants.errorColor;
      case 'rejected':
        return AppConstants.errorColor;
      case 'waiting_payment':
        return AppConstants.warningColor;
      case 'waiting_rider_payment':
        return AppConstants.warningColor;
      default:
        return AppConstants.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: ValueListenableBuilder<bool>(
        valueListenable: _isLoadingNotifier,
        builder: (context, isLoading, child) {
          if (isLoading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('กำลังโหลดข้อมูล...'),
                ],
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Section
                _buildHeader(),
                const SizedBox(height: 32),

                // Content
                _buildContent(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'จัดการออเดอร์',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'จัดการข้อมูลออเดอร์ทั้งหมดในระบบ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            // Zone Selector
            // Zone Selector Removed
            const SizedBox(width: 12),
            const SizedBox(width: 12),
            IconButton(
              onPressed: _loadOrders,
              icon: Icon(Icons.refresh_rounded, color: _primaryColor),
              tooltip: 'รีเฟรชข้อมูล',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Container(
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
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Search and Filter
            _buildSearchAndFilter(),
            const SizedBox(height: 24),

            // Orders List - ใช้ ValueListenableBuilder เพื่อ rebuild เฉพาะส่วนนี้
            ValueListenableBuilder<bool>(
              valueListenable: _isLoadingNotifier,
              builder: (context, isLoading, child) {
                return ValueListenableBuilder<List<Map<String, dynamic>>>(
                  valueListenable: _ordersNotifier,
                  builder: (context, orders, child) {
                    return Column(
                      children: [
                        _buildOrdersList(isLoading, orders),
                        // Pagination Widget
                        if (!isLoading && orders.isNotEmpty)
                          ValueListenableBuilder<int>(
                            valueListenable: _totalItemsNotifier,
                            builder: (context, totalItems, child) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 24),
                                child: PaginationWidget(
                                  currentPage: _currentPage,
                                  totalPages:
                                      PaginationService.calculateTotalPages(
                                        totalItems,
                                        _itemsPerPage,
                                      ),
                                  totalItems: totalItems,
                                  itemsPerPage: _itemsPerPage,
                                  itemsPerPageOptions: _itemsPerPageOptions,
                                  onPageChanged: _onPageChanged,
                                  onItemsPerPageChanged: _onItemsPerPageChanged,
                                  isLoading: isLoading,
                                ),
                              );
                            },
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Column(
      children: [
        // Search Bar
        Container(
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
          ),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText:
                  'ค้นหาออเดอร์, ลูกค้า, ร้านค้า, ไรเดอร์, โค้ดส่วนลด, หรือหมายเหตุ...',
              hintStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              prefixIcon: Icon(Icons.search_rounded, color: _primaryColor),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
            onChanged: (value) {
              // อัปเดต searchQuery โดยไม่ rebuild ทั้งหน้า
              _searchQuery = value;
              _currentPage = 1; // กลับไปหน้าแรกเมื่อค้นหา

              // ยกเลิก timer เดิมถ้ามี
              _searchDebounceTimer?.cancel();

              // สร้าง timer ใหม่เพื่อรอให้ผู้ใช้พิมพ์เสร็จ (500ms)
              _searchDebounceTimer = Timer(
                const Duration(milliseconds: 500),
                () {
                  // เมื่อพิมพ์เสร็จแล้วค่อย rebuild และโหลดข้อมูล
                  _applyFilters();
                },
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        // Filter Row
        Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
              ),
              child: DropdownButton<String>(
                value: _selectedStatus,
                underline: Container(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('สถานะทั้งหมด')),
                  DropdownMenuItem(
                    value: 'created',
                    child: Text('สร้างออเดอร์แล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'pending',
                    child: Text('รอการยืนยัน'),
                  ),
                  DropdownMenuItem(
                    value: 'accepted',
                    child: Text('ยืนยันแล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'preparing',
                    child: Text('กำลังเตรียม'),
                  ),
                  DropdownMenuItem(value: 'ready', child: Text('พร้อมจัดส่ง')),
                  DropdownMenuItem(
                    value: 'assigned',
                    child: Text('มอบหมายให้ไรเดอร์แล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'picked_up',
                    child: Text('ไรเดอร์รับสินค้าแล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'delivering',
                    child: Text('กำลังจัดส่ง'),
                  ),
                  DropdownMenuItem(
                    value: 'delivered',
                    child: Text('จัดส่งเสร็จแล้ว'),
                  ),
                  DropdownMenuItem(value: 'cancelled', child: Text('ยกเลิก')),
                  DropdownMenuItem(value: 'rejected', child: Text('ปฏิเสธ')),
                  DropdownMenuItem(
                    value: 'waiting_payment',
                    child: Text('รอการชำระเงิน'),
                  ),
                  DropdownMenuItem(
                    value: 'waiting_rider_payment',
                    child: Text('รอไรเดอร์จ่ายเงิน'),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedStatus = value!;
                    _currentPage = 1; // กลับไปหน้าแรกเมื่อเปลี่ยนสถานะ
                  });
                  _applyFilters();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOrdersList(bool isLoading, List<Map<String, dynamic>> orders) {
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('กำลังโหลดข้อมูล...'),
          ],
        ),
      );
    }

    if (orders.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.shopping_cart_outlined,
                size: 32,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'ไม่พบออเดอร์',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ลองเปลี่ยนเงื่อนไขการค้นหาหรือรอออเดอร์ใหม่',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        return _buildOrderItem(context, orders[index]);
      },
    );
  }

  Widget _buildOrderItem(BuildContext context, Map<String, dynamic> order) {
    final orderId = order['id'] ?? '';
    final orderNumber = order['order_number'] ?? orderId;
    final customerName = order['users']?['full_name'] ?? 'ไม่ระบุชื่อ';
    final storeName = order['stores']?['name'] ?? 'ไม่ระบุร้านค้า';
    final riderName =
        order['rider_profile_view']?['full_name'] ?? 'ไม่ระบุไรเดอร์';
    final totalAmount =
        double.tryParse(order['total_amount']?.toString() ?? '0') ?? 0.0;
    final status = order['status'] ?? 'unknown';
    final createdAt = order['created_at'] != null
        ? DateTime.parse(order['created_at'])
        : DateTime.now();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.shopping_cart_rounded,
            color: _primaryColor,
            size: 24,
          ),
        ),
        title: Row(
          children: [
            Text(
              '#$orderNumber',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: _primaryColor,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getStatusColor(status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _getStatusColor(status).withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Text(
                _getStatusText(status),
                style: TextStyle(
                  color: _getStatusColor(status),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.person_rounded, size: 14, color: _primaryColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    customerName,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.store_rounded, size: 14, color: _primaryColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    storeName,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            if (riderName != 'ไม่ระบุไรเดอร์') ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.delivery_dining_rounded,
                    size: 14,
                    color: _primaryColor,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      riderName,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.attach_money_rounded, size: 14, color: Colors.green),
                const SizedBox(width: 4),
                Text(
                  '฿${totalAmount.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '${createdAt.add(const Duration(hours: 7)).day}/${createdAt.add(const Duration(hours: 7)).month}/${createdAt.add(const Duration(hours: 7)).year}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            // แสดงข้อมูลโค้ดส่วนลด
            if (order['discount_code'] != null &&
                order['discount_code'].toString().isNotEmpty) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.orange.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_offer_rounded,
                      size: 12,
                      color: Colors.orange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${order['discount_code']}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.orange,
                        fontWeight: FontWeight.w600,
                        fontSize: 10,
                      ),
                    ),
                    if (order['discount_amount'] != null &&
                        double.tryParse(order['discount_amount'].toString()) !=
                            null &&
                        double.parse(order['discount_amount'].toString()) >
                            0) ...[
                      const SizedBox(width: 4),
                      Text(
                        '-฿${(double.parse(order['discount_amount'].toString())).toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.orange,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            // แสดงหมายเหตุของลูกค้า
            if (order['special_instructions'] != null &&
                order['special_instructions'].toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppConstants.infoColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppConstants.infoColor.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.note_rounded,
                      size: 14,
                      color: AppConstants.infoColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        order['special_instructions'].toString(),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppConstants.infoColor,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ปุ่มดูแผนที่นำส่ง
            if (order['delivery_latitude'] != null &&
                order['delivery_longitude'] != null)
              Container(
                decoration: BoxDecoration(
                  color: AppConstants.infoColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppConstants.infoColor.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: IconButton(
                  icon: Icon(
                    Icons.map_rounded,
                    size: 18,
                    color: AppConstants.infoColor,
                  ),
                  onPressed: () => _showDeliveryMap(order),
                  tooltip: 'ดูแผนที่นำส่ง',
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                ),
              ),
            if (order['delivery_latitude'] != null &&
                order['delivery_longitude'] != null)
              const SizedBox(width: 8),
            // ปุ่มแก้ไขสถานะ - ง่ายต่อการใช้งาน
            Container(
              decoration: BoxDecoration(
                color: _getStatusColor(status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _getStatusColor(status).withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: IconButton(
                icon: Icon(
                  Icons.edit_note_rounded,
                  size: 18,
                  color: _getStatusColor(status),
                ),
                onPressed: () => _showStatusEditDialog(order),
                tooltip: 'แก้ไขสถานะ',
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
            ),
            const SizedBox(width: 8),
            // ปุ่มอื่นๆ ใน PopupMenu
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded, color: _primaryColor),
              onSelected: (value) {
                switch (value) {
                  case 'view':
                    _showOrderDetails(order);
                    break;
                  case 'edit':
                    _showEditOrderDialog(order);
                    break;
                  case 'delete':
                    _showDeleteConfirmation(order);
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'view',
                  child: Row(
                    children: [
                      Icon(Icons.visibility_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('ดูรายละเอียด'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('แก้ไขข้อมูล'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_rounded, size: 18, color: Colors.red),
                      SizedBox(width: 8),
                      Text('ลบ', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        onTap: () => _showOrderDetails(order),
      ),
    );
  }

  void _showDeliveryMap(Map<String, dynamic> order) {
    final deliveryLat = order['delivery_latitude'];
    final deliveryLng = order['delivery_longitude'];
    final deliveryAddress = order['delivery_address'] ?? 'ไม่ระบุที่อยู่';
    final orderNumber = order['order_number'] ?? order['id'];
    final customerName = order['users']?['full_name'] ?? 'ไม่ระบุชื่อ';

    if (deliveryLat == null || deliveryLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('ไม่พบข้อมูลพิกัดการจัดส่ง'),
          backgroundColor: AppConstants.warningColor,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.map_rounded, color: AppConstants.infoColor),
              const SizedBox(width: 8),
              Text('แผนที่นำส่ง'),
            ],
          ),
          content: Container(
            width: double.maxFinite,
            height: 400,
            decoration: BoxDecoration(
              color: Theme.of(
                context,
              ).colorScheme.surfaceVariant.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _primaryColor.withOpacity(0.2)),
            ),
            child: Column(
              children: [
                // ข้อมูลออเดอร์
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _primaryColor.withOpacity(0.1),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shopping_cart_rounded,
                        color: _primaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ออเดอร์ #$orderNumber',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _primaryColor,
                              ),
                            ),
                            Text(
                              'ลูกค้า: $customerName',
                              style: Theme.of(context).textTheme.bodySmall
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
                ),
                // พื้นที่แผนที่ (placeholder)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.map_rounded,
                          size: 64,
                          color: AppConstants.infoColor.withOpacity(0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'พิกัดการจัดส่ง',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppConstants.infoColor,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'ละติจูด: ${deliveryLat.toStringAsFixed(6)}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        Text(
                          'ลองจิจูด: ${deliveryLng.toStringAsFixed(6)}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          deliveryAddress,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () async {
                                // เปิด Google Maps
                                final url =
                                    'https://www.google.com/maps/search/?api=1&query=$deliveryLat,$deliveryLng';
                                final uri = Uri.parse(url);
                                if (await canLaunchUrl(uri)) {
                                  await launchUrl(
                                    uri,
                                    mode: LaunchMode.externalApplication,
                                  );
                                } else {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text(
                                          'ไม่สามารถเปิด Google Maps ได้',
                                        ),
                                        backgroundColor:
                                            AppConstants.errorColor,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                }
                              },
                              icon: const Icon(
                                Icons.open_in_new_rounded,
                                size: 18,
                              ),
                              label: const Text('เปิด Google Maps'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppConstants.infoColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () async {
                                // คัดลอกพิกัด
                                final coordinates = '$deliveryLat,$deliveryLng';
                                await Clipboard.setData(
                                  ClipboardData(text: coordinates),
                                );
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text('คัดลอกพิกัดแล้ว'),
                                      backgroundColor:
                                          AppConstants.successColor,
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: const Text('คัดลอกพิกัด'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppConstants.successColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('ปิด'),
            ),
          ],
        );
      },
    );
  }

  void _showOrderDetails(Map<String, dynamic> order) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.9,
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _primaryColor.withOpacity(0.1),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.shopping_cart_rounded,
                        color: _primaryColor,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'รายละเอียดออเดอร์ #${order['order_number'] ?? order['id']}',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: _primaryColor,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDetailRow(
                          'รหัสออเดอร์',
                          '#${order['order_number'] ?? order['id']}',
                        ),
                        _buildDetailRow(
                          'ลูกค้า',
                          order['users']?['full_name'] ?? 'ไม่ระบุ',
                        ),
                        _buildDetailRow(
                          'เบอร์โทรลูกค้า',
                          order['users']?['phone'] ?? 'ไม่ระบุ',
                        ),
                        _buildDetailRow(
                          'อีเมลลูกค้า',
                          order['users']?['email'] ?? 'ไม่ระบุ',
                        ),
                        if (order['users']?['latitude'] != null &&
                            order['users']?['longitude'] != null) ...[
                          _buildDetailRow(
                            'พิกัดลูกค้า',
                            '${order['users']['latitude']}, ${order['users']['longitude']}',
                          ),
                        ],
                        _buildDetailRow(
                          'ร้านค้า',
                          order['stores']?['name'] ?? 'ไม่ระบุ',
                        ),
                        _buildDetailRow(
                          'ไรเดอร์',
                          order['rider_profile_view']?['full_name'] ??
                              'ไม่ระบุ',
                        ),
                        _buildDetailRow(
                          'เบอร์โทรไรเดอร์',
                          order['rider_profile_view']?['phone'] ?? 'ไม่ระบุ',
                        ),
                        _buildDetailRow(
                          'เลขทะเบียนรถ',
                          order['rider_profile_view']?['license_plate'] ??
                              'ไม่ระบุ',
                        ),
                        // แสดงยอดเงิน
                        if (order['discount_amount'] != null &&
                            double.tryParse(
                                  order['discount_amount'].toString(),
                                ) !=
                                null &&
                            double.parse(order['discount_amount'].toString()) >
                                0) ...[
                          _buildDetailRow(
                            'ยอดรวมก่อนหักส่วนลด',
                            '฿${((double.tryParse(order['total_amount']?.toString() ?? '0') ?? 0.0) + (double.parse(order['discount_amount'].toString()))).toStringAsFixed(2)}',
                          ),
                          _buildDetailRow(
                            'ยอดรวมหลังหักส่วนลด',
                            '฿${(double.tryParse(order['total_amount']?.toString() ?? '0') ?? 0.0).toStringAsFixed(2)}',
                          ),
                        ] else ...[
                          _buildDetailRow(
                            'ยอดรวม',
                            '฿${(double.tryParse(order['total_amount']?.toString() ?? '0') ?? 0.0).toStringAsFixed(2)}',
                          ),
                        ],
                        // แสดงข้อมูลโค้ดส่วนลด
                        if (order['discount_code'] != null &&
                            order['discount_code'].toString().isNotEmpty) ...[
                          _buildDetailRow(
                            'โค้ดส่วนลด',
                            order['discount_code'].toString(),
                          ),
                          if (order['discount_description'] != null &&
                              order['discount_description']
                                  .toString()
                                  .isNotEmpty)
                            _buildDetailRow(
                              'ชื่อโค้ดส่วนลด',
                              order['discount_description'].toString(),
                            ),
                          if (order['discount_amount'] != null &&
                              double.tryParse(
                                    order['discount_amount'].toString(),
                                  ) !=
                                  null &&
                              double.parse(
                                    order['discount_amount'].toString(),
                                  ) >
                                  0)
                            _buildDetailRow(
                              'ส่วนลดที่ได้รับ',
                              '-฿${(double.parse(order['discount_amount'].toString())).toStringAsFixed(2)}',
                            ),
                          if (order['discount_codes'] != null) ...[
                            _buildDetailRow(
                              'ประเภทส่วนลด',
                              order['discount_codes']['discount_type'] ==
                                      'percentage'
                                  ? 'เปอร์เซ็นต์ (${order['discount_codes']['discount_value']}%)'
                                  : 'จำนวนเงิน (฿${order['discount_codes']['discount_value']})',
                            ),
                            if (order['discount_codes']['minimum_order_amount'] !=
                                    null &&
                                double.tryParse(
                                      order['discount_codes']['minimum_order_amount']
                                          .toString(),
                                    ) !=
                                    null &&
                                double.parse(
                                      order['discount_codes']['minimum_order_amount']
                                          .toString(),
                                    ) >
                                    0)
                              _buildDetailRow(
                                'ยอดสั่งซื้อขั้นต่ำ',
                                '฿${(double.parse(order['discount_codes']['minimum_order_amount'].toString())).toStringAsFixed(2)}',
                              ),
                            if (order['discount_codes']['maximum_discount_amount'] !=
                                    null &&
                                double.tryParse(
                                      order['discount_codes']['maximum_discount_amount']
                                          .toString(),
                                    ) !=
                                    null &&
                                double.parse(
                                      order['discount_codes']['maximum_discount_amount']
                                          .toString(),
                                    ) >
                                    0)
                              _buildDetailRow(
                                'ส่วนลดสูงสุด',
                                '฿${(double.parse(order['discount_codes']['maximum_discount_amount'].toString())).toStringAsFixed(2)}',
                              ),
                            if (order['discount_codes']['usage_limit'] != null)
                              _buildDetailRow(
                                'จำนวนครั้งที่ใช้ได้',
                                '${order['discount_codes']['usage_limit']} ครั้ง',
                              ),
                            if (order['discount_codes']['used_count'] != null)
                              _buildDetailRow(
                                'จำนวนครั้งที่ใช้แล้ว',
                                '${order['discount_codes']['used_count']} ครั้ง',
                              ),
                            if (order['discount_codes']['valid_from'] != null)
                              _buildDetailRow(
                                'เริ่มใช้ได้ตั้งแต่',
                                DateTime.parse(
                                      order['discount_codes']['valid_from'],
                                    )
                                    .add(const Duration(hours: 7))
                                    .toString()
                                    .substring(0, 19),
                              ),
                            if (order['discount_codes']['valid_until'] != null)
                              _buildDetailRow(
                                'ใช้ได้จนถึง',
                                DateTime.parse(
                                      order['discount_codes']['valid_until'],
                                    )
                                    .add(const Duration(hours: 7))
                                    .toString()
                                    .substring(0, 19),
                              ),
                          ],
                        ],
                        _buildDetailRow(
                          'สถานะ',
                          _getStatusText(order['status'] ?? 'unknown'),
                        ),
                        _buildDetailRow(
                          'ที่อยู่จัดส่ง',
                          order['delivery_address'] ?? 'ไม่ระบุ',
                        ),
                        if (order['delivery_latitude'] != null &&
                            order['delivery_longitude'] != null) ...[
                          _buildDetailRow(
                            'พิกัดการจัดส่ง',
                            '${order['delivery_latitude']}, ${order['delivery_longitude']}',
                          ),
                        ],
                        _buildDetailRow(
                          'วันที่สร้าง',
                          order['created_at'] != null
                              ? DateTime.parse(order['created_at'])
                                    .add(const Duration(hours: 7))
                                    .toString()
                                    .substring(0, 19)
                              : 'ไม่ระบุ',
                        ),
                        if (order['special_instructions'] != null &&
                            order['special_instructions'].toString().isNotEmpty)
                          _buildDetailRow(
                            'หมายเหตุลูกค้า',
                            order['special_instructions'].toString(),
                          ),
                        const SizedBox(height: 16),
                        // แสดงรายการสินค้า
                        FutureBuilder<List<Map<String, dynamic>>>(
                          future: _supabaseService.getOrderItems(
                            order['id'].toString(),
                          ),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            if (snapshot.hasError) {
                              return Container(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  'เกิดข้อผิดพลาดในการโหลดรายการสินค้า: ${snapshot.error}',
                                  style: TextStyle(
                                    color: AppConstants.errorColor,
                                  ),
                                ),
                              );
                            }

                            final orderItems = snapshot.data ?? [];

                            if (orderItems.isEmpty) {
                              return Container(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  'ไม่พบรายการสินค้า',
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              );
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'รายการสินค้า (${orderItems.length} รายการ)',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: _primaryColor,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                ...orderItems
                                    .map((item) => _buildOrderItemDetail(item))
                                    .toList(),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                // Footer with close button
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceVariant.withOpacity(0.3),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('ปิด'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildOrderItemDetail(Map<String, dynamic> item) {
    final productName = item['product_name'] ?? 'ไม่ระบุชื่อสินค้า';
    final quantity = item['quantity'] ?? 0;
    final productPrice =
        double.tryParse(item['product_price']?.toString() ?? '0') ?? 0.0;
    final totalPrice =
        double.tryParse(item['total_price']?.toString() ?? '0') ?? 0.0;
    final specialInstructions = item['special_instructions'];
    final options = item['order_item_options'] as List<dynamic>? ?? [];

    // แยกชื่อสินค้าจากตัวเลือก
    String cleanProductName = productName;
    List<String> extractedOptions = [];

    // ตรวจสอบว่ามีวงเล็บหรือไม่
    if (productName.contains('(') && productName.contains(')')) {
      // หาชื่อสินค้าหลัก (ส่วนที่อยู่ก่อนวงเล็บ)
      final mainProductMatch = RegExp(r'^([^(]+)').firstMatch(productName);
      if (mainProductMatch != null) {
        cleanProductName = mainProductMatch.group(1)?.trim() ?? productName;
      }

      // หาตัวเลือกทั้งหมดในวงเล็บ
      final optionMatches = RegExp(r'\(([^)]+)\)').allMatches(productName);
      for (final match in optionMatches) {
        final optionText = match.group(1)?.trim() ?? '';
        if (optionText.isNotEmpty) {
          // แยกตัวเลือกด้วยเครื่องหมาย ,
          final optionParts = optionText.split(',');
          for (final part in optionParts) {
            String cleanPart = part.trim();

            // ตัดคำ "เลือก" ออก
            cleanPart = cleanPart.replaceAll(RegExp(r'เลือก\s*'), '');

            // ตัดคำ "เพิ่ม" ออก
            cleanPart = cleanPart.replaceAll(RegExp(r'เพิ่ม\s*'), '');

            // ตัดคำ "รวม" ออก
            cleanPart = cleanPart.replaceAll(RegExp(r'รวม\s*'), '');

            // ตัดส่วนที่มี : ออก (เช่น รธรรมดา/พิเศษ:)
            if (cleanPart.contains(':')) {
              final colonParts = cleanPart.split(':');
              if (colonParts.length >= 2) {
                cleanPart = colonParts[1].trim();
              }
            }

            // ตัดช่องว่างที่ซ้ำกัน
            cleanPart = cleanPart.replaceAll(RegExp(r'\s+'), ' ').trim();

            if (cleanPart.isNotEmpty &&
                !RegExp(
                  r'^(ไม่ระบุ|ไม่มี|ไม่เลือก|ไม่|ว่าง|empty|null|undefined)$',
                  caseSensitive: false,
                ).hasMatch(cleanPart)) {
              extractedOptions.add(cleanPart);
            }
          }
        }
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _primaryColor.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ชื่อสินค้าและจำนวน
          Row(
            children: [
              Expanded(
                child: Text(
                  cleanProductName,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'x$quantity',
                  style: TextStyle(
                    color: _primaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // ราคา
          Row(
            children: [
              Text(
                '฿${productPrice.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const Text(' × '),
              Text(
                '$quantity',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Text(
                '฿${totalPrice.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.green,
                ),
              ),
            ],
          ),

          // ตัวเลือกสินค้า (จาก product_name)
          if (extractedOptions.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...extractedOptions.map((option) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: _primaryColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        option,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],

          // ตัวเลือกสินค้า (จาก order_item_options)
          if (options.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...options
                .map((option) {
                  final optionName = option['option_name'] ?? '';
                  final selectedValue = option['selected_value_name'] ?? '';
                  final priceAdjustment =
                      double.tryParse(
                        option['price_adjustment']?.toString() ?? '0',
                      ) ??
                      0.0;

                  // ตัดคำที่ไม่จำเป็นออก
                  String cleanOptionName = optionName;
                  String cleanSelectedValue = selectedValue;

                  // ตรวจสอบว่าค่าที่เลือกว่างหรือไม่ต้องการ
                  if (cleanSelectedValue.isEmpty ||
                      RegExp(
                        r'^(ไม่ระบุ|ไม่มี|ไม่เลือก|ไม่|ว่าง|empty|null|undefined)$',
                        caseSensitive: false,
                      ).hasMatch(cleanSelectedValue.trim())) {
                    return const SizedBox.shrink(); // ไม่แสดงถ้าไม่มีค่า
                  }

                  // ตัดวงเล็บออกจากชื่อตัวเลือก
                  cleanOptionName = cleanOptionName.replaceAll(
                    RegExp(r'[()]'),
                    '',
                  );

                  // หาคำที่อยู่หลังเครื่องหมาย : และตัดเครื่องหมาย , ออก
                  if (cleanOptionName.contains(':')) {
                    final parts = cleanOptionName.split(':');
                    if (parts.length >= 2) {
                      // เก็บส่วนที่อยู่หลัง : และตัด , ออก
                      cleanOptionName = parts[1].replaceAll(',', '').trim();

                      // ถ้ายังมี : อยู่ ให้ตัดส่วนแรกออก
                      if (cleanOptionName.contains(':')) {
                        final subParts = cleanOptionName.split(':');
                        if (subParts.length >= 2) {
                          cleanOptionName = subParts[1]
                              .replaceAll(',', '')
                              .trim();
                        }
                      }
                    }
                  }

                  // ตัดคำที่ไม่ต้องการออก
                  cleanOptionName = cleanOptionName
                      .replaceAll(RegExp(r'เลือก\s*'), '')
                      .replaceAll(RegExp(r'เพิ่ม\s*'), '')
                      .replaceAll(RegExp(r'รวม\s*'), '')
                      .replaceAll(RegExp(r'หมูลวก\s*'), '')
                      .trim();

                  // ตัดเครื่องหมาย / ที่อาจมีอยู่
                  cleanOptionName = cleanOptionName.replaceAll('/', ' ');

                  // ตัดช่องว่างที่ซ้ำกัน
                  cleanOptionName = cleanOptionName
                      .replaceAll(RegExp(r'\s+'), ' ')
                      .trim();

                  // ถ้าชื่อตัวเลือกว่างหลังจากตัดแล้ว ให้ไม่แสดง
                  if (cleanOptionName.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: _primaryColor,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '$cleanOptionName',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                        if (priceAdjustment > 0)
                          Text(
                            '+฿${priceAdjustment.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Colors.green,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                      ],
                    ),
                  );
                })
                .where((widget) => widget != const SizedBox.shrink())
                .toList(),
          ],

          // หมายเหตุพิเศษ
          if (specialInstructions != null &&
              specialInstructions.toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppConstants.infoColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AppConstants.infoColor.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.note_rounded,
                    size: 14,
                    color: AppConstants.infoColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      specialInstructions.toString(),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppConstants.infoColor,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showStatusEditDialog(Map<String, dynamic> order) {
    String selectedStatus = order['status'] ?? 'pending';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(
                Icons.edit_note_rounded,
                color: _getStatusColor(selectedStatus),
                size: 24,
              ),
              const SizedBox(width: 8),
              Text('แก้ไขสถานะออเดอร์'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ออเดอร์ #${order['order_number'] ?? order['id']}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: _primaryColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'สถานะปัจจุบัน: ${_getStatusText(selectedStatus)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedStatus,
                decoration: InputDecoration(
                  labelText: 'สถานะใหม่',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: Icon(Icons.flag_rounded, color: _primaryColor),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'created',
                    child: Text('สร้างออเดอร์แล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'pending',
                    child: Text('รอการยืนยัน'),
                  ),
                  DropdownMenuItem(
                    value: 'accepted',
                    child: Text('ยืนยันแล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'preparing',
                    child: Text('กำลังเตรียม'),
                  ),
                  DropdownMenuItem(value: 'ready', child: Text('พร้อมจัดส่ง')),
                  DropdownMenuItem(
                    value: 'assigned',
                    child: Text('มอบหมายให้ไรเดอร์แล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'picked_up',
                    child: Text('ไรเดอร์รับสินค้าแล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'delivering',
                    child: Text('กำลังจัดส่ง'),
                  ),
                  DropdownMenuItem(
                    value: 'delivered',
                    child: Text('จัดส่งเสร็จแล้ว'),
                  ),
                  DropdownMenuItem(value: 'cancelled', child: Text('ยกเลิก')),
                  DropdownMenuItem(value: 'rejected', child: Text('ปฏิเสธ')),
                  DropdownMenuItem(
                    value: 'waiting_payment',
                    child: Text('รอการชำระเงิน'),
                  ),
                  DropdownMenuItem(
                    value: 'waiting_rider_payment',
                    child: Text('รอไรเดอร์จ่ายเงิน'),
                  ),
                ],
                onChanged: (value) {
                  selectedStatus = value!;
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.of(context).pop();
                try {
                  await _supabaseService.updateOrderStatus(
                    order['id'].toString(),
                    selectedStatus,
                  );
                  await _loadOrders();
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
                              'อัปเดตสถานะออเดอร์ #${order['order_number'] ?? order['id']} เป็น ${_getStatusText(selectedStatus)}',
                            ),
                          ),
                        ],
                      ),
                      backgroundColor: AppConstants.successColor,
                      duration: const Duration(seconds: 3),
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          Icon(
                            Icons.error_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text('เกิดข้อผิดพลาด: $e')),
                        ],
                      ),
                      backgroundColor: AppConstants.errorColor,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.save_rounded),
              label: const Text('บันทึก'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }

  void _showEditOrderDialog(Map<String, dynamic> order) {
    String selectedStatus = order['status'] ?? 'pending';
    double totalAmount =
        double.tryParse(order['total_amount']?.toString() ?? '0') ?? 0.0;
    String specialInstructions = order['special_instructions'] ?? '';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'แก้ไขข้อมูลออเดอร์ #${order['order_number'] ?? order['id']}',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedStatus,
                decoration: const InputDecoration(labelText: 'สถานะ'),
                items: const [
                  DropdownMenuItem(
                    value: 'created',
                    child: Text('สร้างออเดอร์แล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'pending',
                    child: Text('รอการยืนยัน'),
                  ),
                  DropdownMenuItem(
                    value: 'accepted',
                    child: Text('ยืนยันแล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'preparing',
                    child: Text('กำลังเตรียม'),
                  ),
                  DropdownMenuItem(value: 'ready', child: Text('พร้อมจัดส่ง')),
                  DropdownMenuItem(
                    value: 'assigned',
                    child: Text('มอบหมายให้ไรเดอร์แล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'picked_up',
                    child: Text('ไรเดอร์รับสินค้าแล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'delivering',
                    child: Text('กำลังจัดส่ง'),
                  ),
                  DropdownMenuItem(
                    value: 'delivered',
                    child: Text('จัดส่งเสร็จแล้ว'),
                  ),
                  DropdownMenuItem(value: 'cancelled', child: Text('ยกเลิก')),
                  DropdownMenuItem(value: 'rejected', child: Text('ปฏิเสธ')),
                  DropdownMenuItem(
                    value: 'waiting_payment',
                    child: Text('รอการชำระเงิน'),
                  ),
                  DropdownMenuItem(
                    value: 'waiting_rider_payment',
                    child: Text('รอไรเดอร์จ่ายเงิน'),
                  ),
                ],
                onChanged: (value) {
                  selectedStatus = value!;
                },
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(labelText: 'ยอดรวม'),
                keyboardType: TextInputType.number,
                controller: TextEditingController(text: totalAmount.toString()),
                onChanged: (value) {
                  totalAmount = double.tryParse(value) ?? 0.0;
                },
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'หมายเหตุลูกค้า',
                  hintText: 'หมายเหตุพิเศษจากลูกค้า',
                ),
                maxLines: 3,
                controller: TextEditingController(text: specialInstructions),
                onChanged: (value) {
                  specialInstructions = value;
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('ยกเลิก'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                try {
                  await _supabaseService.updateOrderStatus(
                    order['id'].toString(),
                    selectedStatus,
                  );
                  await _supabaseService.updateOrderTotal(
                    order['id'].toString(),
                    totalAmount,
                  );
                  await _supabaseService.updateOrderSpecialInstructions(
                    order['id'].toString(),
                    specialInstructions,
                  );
                  await _loadOrders();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'อัปเดตออเดอร์ #${order['order_number'] ?? order['id']} สำเร็จ',
                      ),
                      backgroundColor: AppConstants.successColor,
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('เกิดข้อผิดพลาด: $e'),
                      backgroundColor: AppConstants.errorColor,
                    ),
                  );
                }
              },
              child: const Text('บันทึก'),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteConfirmation(Map<String, dynamic> order) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('ยืนยันการลบ'),
          content: Text('คุณต้องการลบออเดอร์ #${order['id']} ใช่หรือไม่?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('ยกเลิก'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                try {
                  await _supabaseService.deleteOrder(order['id'].toString());
                  await _loadOrders();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('ลบออเดอร์ #${order['id']} สำเร็จ'),
                      backgroundColor: AppConstants.successColor,
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('เกิดข้อผิดพลาด: $e'),
                      backgroundColor: AppConstants.errorColor,
                    ),
                  );
                }
              },
              child: const Text('ลบ', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }
}
