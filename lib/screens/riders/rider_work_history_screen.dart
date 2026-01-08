import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../widgets/pagination_widget.dart';

class RiderWorkHistoryScreen extends StatefulWidget {
  final String riderId;
  final String riderName;

  const RiderWorkHistoryScreen({
    super.key,
    required this.riderId,
    required this.riderName,
  });

  @override
  State<RiderWorkHistoryScreen> createState() => _RiderWorkHistoryScreenState();
}

class _RiderWorkHistoryScreenState extends State<RiderWorkHistoryScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _allWorkHistory = [];
  List<Map<String, dynamic>> _workHistory = [];
  bool _isLoading = true;
  String _searchQuery = '';

  // Pagination variables
  int _currentPage = 1;
  int _itemsPerPage = 10;
  int _totalItems = 0;
  final List<int> _itemsPerPageOptions =
      PaginationService.defaultItemsPerPageOptions;

  @override
  void initState() {
    super.initState();
    _loadWorkHistory();
  }

  Future<void> _loadWorkHistory() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final workHistory = await _supabaseService.getRiderWorkHistory(
        widget.riderId,
      );

      setState(() {
        _allWorkHistory = workHistory;
        _isLoading = false;
      });

      _applyFilters();
    } catch (e) {
      print('Error loading work history: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    final filtered = _allWorkHistory.where((work) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          (work['order_number'] ?? '').toString().contains(_searchQuery) ||
          (work['store_name'] ?? '').toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ) ||
          (work['customer_name'] ?? '').toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ) ||
          (work['delivery_address'] ?? '').toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );
      return matchesSearch;
    }).toList();

    final totalFilteredItems = filtered.length;
    final totalPages = PaginationService.calculateTotalPages(
      totalFilteredItems,
      _itemsPerPage,
    );

    if (_currentPage > totalPages && totalPages > 0) {
      _currentPage = totalPages;
    }

    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;

    setState(() {
      _totalItems = totalFilteredItems;
      _workHistory = filtered.sublist(
        startIndex,
        endIndex > totalFilteredItems ? totalFilteredItems : endIndex,
      );
    });
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
    _applyFilters();
  }

  void _onItemsPerPageChanged(int itemsPerPage) {
    setState(() {
      _itemsPerPage = itemsPerPage;
      _currentPage = 1;
    });
    _applyFilters();
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'delivered':
        return 'จัดส่งสำเร็จ';
      case 'cancelled':
        return 'ยกเลิก';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Search Bar
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
            ),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'ค้นหาประวัติการทำงาน...',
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
                setState(() {
                  _searchQuery = value;
                  _currentPage = 1;
                });
                _applyFilters();
              },
            ),
          ),
          const SizedBox(height: 16),

          // Content Area
          Expanded(
            child: _isLoading
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('กำลังโหลดข้อมูล...'),
                      ],
                    ),
                  )
                : _workHistory.isEmpty
                ? _buildEmptyState()
                : Column(
                    children: [
                      // Work History List
                      Expanded(
                        child: ListView.builder(
                          itemCount: _workHistory.length,
                          itemBuilder: (context, index) {
                            return _buildWorkHistoryItem(_workHistory[index]);
                          },
                        ),
                      ),

                      // Pagination Widget - อยู่ใต้ตาราง
                      if (!_isLoading && _workHistory.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 16),
                          child: PaginationWidget(
                            currentPage: _currentPage,
                            totalPages: PaginationService.calculateTotalPages(
                              _totalItems,
                              _itemsPerPage,
                            ),
                            totalItems: _totalItems,
                            itemsPerPage: _itemsPerPage,
                            itemsPerPageOptions: _itemsPerPageOptions,
                            onPageChanged: _onPageChanged,
                            onItemsPerPageChanged: _onItemsPerPageChanged,
                            isLoading: _isLoading,
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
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
            child: Icon(Icons.history, size: 32, color: _primaryColor),
          ),
          const SizedBox(height: 16),
          Text(
            'ไม่พบประวัติการทำงาน',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'ไรเดอร์ยังไม่มีประวัติการทำงานในระบบ',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildWorkHistoryItem(Map<String, dynamic> work) {
    final orderNumber = work['order_number'] ?? 'ไม่ระบุ';
    final storeName = work['store_name'] ?? 'ไม่ระบุ';
    final customerName = work['customer_name'] ?? 'ไม่ระบุ';
    final deliveryAddress = work['delivery_address'] ?? 'ไม่ระบุ';
    final totalAmount = work['total_amount'] ?? 0.0;
    final deliveryFee = work['delivery_fee'] ?? 0.0;
    final status = work['assignment_status'] ?? '';
    final assignedAt = work['assigned_at'] != null
        ? DateTime.parse(work['assigned_at'])
        : null;
    final completedAt = work['completed_at'] != null
        ? DateTime.parse(work['completed_at'])
        : null;
    final paymentMethod = work['payment_method'] ?? 'ไม่ระบุ';
    final paymentStatus = work['payment_status'] ?? 'ไม่ระบุ';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: _primaryColor.withValues(alpha: 0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ExpansionTile(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'ออเดอร์: $orderNumber',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _getStatusColor(status).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    _getStatusText(status),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _getStatusColor(status),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'ร้าน: $storeName',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'ลูกค้า: $customerName',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                Icon(
                  Icons.location_on,
                  size: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    deliveryAddress,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.attach_money,
                  size: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  'ยอดรวม: ฿${totalAmount.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.local_shipping,
                  size: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  'ค่าส่ง: ฿${deliveryFee.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'รับงาน: ${assignedAt != null ? '${assignedAt.add(const Duration(hours: 7)).day}/${assignedAt.add(const Duration(hours: 7)).month}/${assignedAt.add(const Duration(hours: 7)).year} ${assignedAt.add(const Duration(hours: 7)).hour}:${assignedAt.add(const Duration(hours: 7)).minute.toString().padLeft(2, '0')}' : 'ไม่ระบุ'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                if (completedAt != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 14,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'เสร็จสิ้น: ${completedAt.add(const Duration(hours: 7)).day}/${completedAt.add(const Duration(hours: 7)).month}/${completedAt.add(const Duration(hours: 7)).year} ${completedAt.add(const Duration(hours: 7)).hour}:${completedAt.add(const Duration(hours: 7)).minute.toString().padLeft(2, '0')}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.payment,
                      size: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'วิธีชำระ: $paymentMethod',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.account_balance_wallet,
                      size: 14,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'สถานะ: $paymentStatus',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
