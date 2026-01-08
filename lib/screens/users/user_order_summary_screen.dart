import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../widgets/pagination_widget.dart';

class UserOrderSummaryScreen extends StatefulWidget {
  const UserOrderSummaryScreen({super.key});

  @override
  State<UserOrderSummaryScreen> createState() => _UserOrderSummaryScreenState();
}

class _UserOrderFilterOption {
  const _UserOrderFilterOption({
    required this.column,
    required this.label,
    required this.type,
  });

  final String column;
  final String label;
  final UserOrderFilterType type;
}

class _UserOrderSummaryScreenState extends State<UserOrderSummaryScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);

  bool _isLoading = true;
  List<Map<String, dynamic>> _pageSummaries = [];
  int _currentPage = 1;
  int _itemsPerPage = 10;
  int _totalItems = 0;
  int _totalPages = 1;
  final List<int> _itemsPerPageOptions =
      PaginationService.defaultItemsPerPageOptions;
  final List<_UserOrderFilterOption> _filterOptions = const [
    _UserOrderFilterOption(
      column: 'user_name',
      label: 'ชื่อผู้ใช้',
      type: UserOrderFilterType.string,
    ),
    _UserOrderFilterOption(
      column: 'user_email',
      label: 'อีเมล',
      type: UserOrderFilterType.string,
    ),
    _UserOrderFilterOption(
      column: 'total_orders',
      label: 'ออเดอร์ทั้งหมด',
      type: UserOrderFilterType.number,
    ),
    _UserOrderFilterOption(
      column: 'successful_orders',
      label: 'ออเดอร์สำเร็จ',
      type: UserOrderFilterType.number,
    ),
    _UserOrderFilterOption(
      column: 'cancelled_orders',
      label: 'ออเดอร์ยกเลิก',
      type: UserOrderFilterType.number,
    ),
    _UserOrderFilterOption(
      column: 'total_order_amount',
      label: 'ยอดรวมทั้งหมด',
      type: UserOrderFilterType.number,
    ),
    _UserOrderFilterOption(
      column: 'total_completed_amount',
      label: 'ยอดสำเร็จรวม',
      type: UserOrderFilterType.number,
    ),
    _UserOrderFilterOption(
      column: 'max_completed_order_amount',
      label: 'ยอดสำเร็จสูงสุด',
      type: UserOrderFilterType.number,
    ),
    _UserOrderFilterOption(
      column: 'min_completed_order_amount',
      label: 'ยอดสำเร็จน้อยสุด',
      type: UserOrderFilterType.number,
    ),
    _UserOrderFilterOption(
      column: 'last_order_at',
      label: 'คำสั่งซื้อล่าสุด',
      type: UserOrderFilterType.date,
    ),
  ];
  late _UserOrderFilterOption _selectedFilterOption;
  final TextEditingController _filterController = TextEditingController();
  String _filterValue = '';

  @override
  void initState() {
    super.initState();
    _selectedFilterOption = _filterOptions.first;
    _loadSummary(resetPage: true);
  }

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  Future<void> _loadSummary({bool resetPage = false}) async {
    if (resetPage) {
      _currentPage = 1;
    }

    try {
      setState(() {
        _isLoading = true;
      });

      final trimmedFilter = _filterValue.trim();
      final activeFilterValue =
          trimmedFilter.isEmpty ? null : trimmedFilter;

      final result = await _supabaseService.getUserOrderSummaryPage(
        page: _currentPage,
        itemsPerPage: _itemsPerPage,
        filterColumn: activeFilterValue == null
            ? null
            : _selectedFilterOption.column,
        filterValue: activeFilterValue,
        filterType: _selectedFilterOption.type,
      );
      if (!mounted) return;

      final List<Map<String, dynamic>> data = List<Map<String, dynamic>>.from(
        (result['data'] ?? []) as List<dynamic>,
      );

      final int totalCount = result['totalCount'] is int
          ? result['totalCount'] as int
          : int.tryParse(result['totalCount']?.toString() ?? '') ?? data.length;

      final calculatedTotalPages =
          totalCount == 0 ? 1 : PaginationService.calculateTotalPages(
                totalCount,
                _itemsPerPage,
              );

      setState(() {
        _pageSummaries = data;
        _totalItems = totalCount;
        _totalPages = calculatedTotalPages;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading user order summary: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _formatCurrency(num value) {
    return '฿${value.toStringAsFixed(2)}';
  }

  String _formatDate(dynamic value) {
    if (value == null) return '-';
    try {
      final date = value is DateTime ? value : DateTime.parse(value.toString());
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    } catch (_) {
      return '-';
    }
  }

  TextInputType _keyboardTypeForFilter() {
    switch (_selectedFilterOption.type) {
      case UserOrderFilterType.number:
        return const TextInputType.numberWithOptions(decimal: true);
      case UserOrderFilterType.date:
        return TextInputType.datetime;
      case UserOrderFilterType.string:
        return TextInputType.text;
    }
  }

  String _filterHintText() {
    switch (_selectedFilterOption.type) {
      case UserOrderFilterType.number:
        return 'กรอกตัวเลข';
      case UserOrderFilterType.date:
        return 'เช่น 2024-03-01';
      case UserOrderFilterType.string:
        return 'พิมพ์คำค้นหา';
    }
  }

  void _applyFilter() {
    final rawValue = _filterController.text.trim();

    if (rawValue.isNotEmpty &&
        _selectedFilterOption.type == UserOrderFilterType.number &&
        num.tryParse(rawValue) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกตัวเลขที่ถูกต้อง')),
      );
      return;
    }

    if (rawValue.isNotEmpty &&
        _selectedFilterOption.type == UserOrderFilterType.date &&
        DateTime.tryParse(rawValue) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกวันที่ในรูปแบบ YYYY-MM-DD')),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _filterValue = rawValue;
    });
    _loadSummary(resetPage: true);
  }

  void _clearFilter() {
    if (_filterValue.isEmpty && _filterController.text.trim().isEmpty) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _filterValue = '';
      _filterController.clear();
    });
    _loadSummary(resetPage: true);
  }

  Widget _buildFilterControls() {
    final bool canClearFilter =
        _filterValue.isNotEmpty || _filterController.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 220,
            child: DropdownButtonFormField<_UserOrderFilterOption>(
              value: _selectedFilterOption,
              decoration: InputDecoration(
                labelText: 'เลือกคอลัมน์',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
              items: _filterOptions
                  .map(
                    (option) => DropdownMenuItem<_UserOrderFilterOption>(
                      value: option,
                      child: Text(option.label),
                    ),
                  )
                  .toList(),
              onChanged: (option) {
                if (option == null) return;
                setState(() {
                  _selectedFilterOption = option;
                });
                if (_filterValue.isNotEmpty) {
                  _loadSummary(resetPage: true);
                }
              },
            ),
          ),
          SizedBox(
            width: 240,
            child: TextField(
              controller: _filterController,
              keyboardType: _keyboardTypeForFilter(),
              decoration: InputDecoration(
                labelText: 'ค่าที่ต้องการกรอง',
                hintText: _filterHintText(),
                prefixIcon: const Icon(Icons.filter_list_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onSubmitted: (_) => _applyFilter(),
            ),
          ),
          ElevatedButton.icon(
            onPressed: _applyFilter,
            icon: const Icon(Icons.search),
            label: const Text('ใช้ตัวกรอง'),
          ),
          TextButton.icon(
            onPressed: canClearFilter ? _clearFilter : null,
            icon: const Icon(Icons.clear),
            label: const Text('ล้างตัวกรอง'),
          ),
        ],
      ),
    );
  }

  Widget _buildTable() {
    if (_totalItems == 0) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inbox_outlined, size: 40, color: _primaryColor),
            const SizedBox(height: 12),
            Text(
              'ไม่พบข้อมูลที่ตรงกับเงื่อนไข',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'ลองใช้ค่าการกรองอื่น หรือรีเซ็ตตัวกรอง',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'รายการคำสั่งซื้อรายผู้ใช้',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                IconButton(
                  icon: Icon(Icons.refresh_rounded, color: _primaryColor),
                  tooltip: 'รีเฟรชข้อมูล',
                  onPressed: _loadSummary,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingTextStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
              columns: const [
                DataColumn(label: Text('ผู้ใช้')),
                DataColumn(label: Text('อีเมล')),
                DataColumn(label: Text('ทั้งหมด')),
                DataColumn(label: Text('สำเร็จ')),
                DataColumn(label: Text('ยกเลิก')),
                DataColumn(label: Text('ยอดรวม')),
                DataColumn(label: Text('ยอดสำเร็จรวม')),
                DataColumn(label: Text('ยอดสำเร็จสูงสุด')),
                DataColumn(label: Text('ยอดสำเร็จน้อยสุด')),
                DataColumn(label: Text('ล่าสุด')),
              ],
              rows: _pageSummaries.map((item) {
                final totalOrders = item['total_orders'] ?? 0;
                final successful = item['successful_orders'] ?? 0;
                final cancelled = item['cancelled_orders'] ?? 0;
                final totalAmount = _formatCurrency(
                  (item['total_order_amount'] is num)
                      ? item['total_order_amount'] as num
                      : num.tryParse(item['total_order_amount']?.toString() ?? '0') ?? 0,
                );
                final completedAmount = _formatCurrency(
                  (item['total_completed_amount'] is num)
                      ? item['total_completed_amount'] as num
                      : num.tryParse(item['total_completed_amount']?.toString() ?? '0') ?? 0,
                );
                final maxAmount = _formatCurrency(
                  (item['max_completed_order_amount'] is num)
                      ? item['max_completed_order_amount'] as num
                      : num.tryParse(item['max_completed_order_amount']?.toString() ?? '0') ?? 0,
                );
                final minAmount = _formatCurrency(
                  (item['min_completed_order_amount'] is num)
                      ? item['min_completed_order_amount'] as num
                      : num.tryParse(item['min_completed_order_amount']?.toString() ?? '0') ?? 0,
                );
                final lastOrder = _formatDate(item['last_order_at']);

                return DataRow(
                  cells: [
                    DataCell(Text(item['user_name'] ?? '-')),
                    DataCell(Text(item['user_email'] ?? '-')),
                    DataCell(Text('$totalOrders')),
                    DataCell(Text('$successful')),
                    DataCell(Text('$cancelled')),
                    DataCell(Text(totalAmount)),
                    DataCell(Text(completedAmount)),
                    DataCell(Text(maxAmount)),
                    DataCell(Text(minAmount)),
                    DataCell(Text(lastOrder)),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: _isLoading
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
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'รายการคำสั่งซื้อผู้ใช้',
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ตรวจสอบรายการคำสั่งซื้อและกรองข้อมูลตามคอลัมน์ที่ต้องการ',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 24),
                  _buildFilterControls(),
                  const SizedBox(height: 24),
                  _buildTable(),
                  if (_totalItems > 0) ...[
                    const SizedBox(height: 24),
                    PaginationWidget(
                      currentPage: _currentPage,
                      totalPages: _totalPages,
                      totalItems: _totalItems,
                      itemsPerPage: _itemsPerPage,
                      itemsPerPageOptions: _itemsPerPageOptions,
                      onPageChanged: _onPageChanged,
                      onItemsPerPageChanged: _onItemsPerPageChanged,
                      isLoading: _isLoading,
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
    _loadSummary();
  }

  void _onItemsPerPageChanged(int itemsPerPage) {
    setState(() {
      _itemsPerPage = itemsPerPage;
      _currentPage = 1;
    });
    _loadSummary(resetPage: true);
  }

}
