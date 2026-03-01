import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import '../../services/zone_service.dart';
import '../../widgets/pagination_widget.dart';

class TopProductsReportScreen extends StatefulWidget {
  const TopProductsReportScreen({super.key});

  @override
  State<TopProductsReportScreen> createState() =>
      _TopProductsReportScreenState();
}

class _TopProductsReportScreenState extends State<TopProductsReportScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);

  List<Map<String, dynamic>> _topProducts = [];
  List<Map<String, dynamic>> _allTopProducts = [];
  bool _isLoading = true;
  int _currentPage = 1;
  int _itemsPerPage = 20;
  int _totalItems = 0;
  int _totalPages = 0;
  String _selectedDate = DateTime.now().toIso8601String().split('T')[0];
  String? _selectedZoneId;

  @override
  void initState() {
    super.initState();
    _loadTopProductsData();
    ZoneService.selectedZoneNotifier.addListener(_onZoneChanged);
  }

  void _onZoneChanged() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedZoneId = prefs.getString('selected_zone_id');
    _loadTopProductsData();
  }

  @override
  void dispose() {
    ZoneService.selectedZoneNotifier.removeListener(_onZoneChanged);
    super.dispose();
  }

  Future<void> _loadTopProductsData() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // อ่านโซนที่เลือกจาก sidebar
      final prefs = await SharedPreferences.getInstance();
      _selectedZoneId = prefs.getString('selected_zone_id');

      final result = await _supabaseService.getTopProductsReport(
        date: _selectedDate,
        zoneId: _selectedZoneId,
      );

      setState(() {
        _allTopProducts = result['data'] ?? [];
        _totalItems = result['total'] ?? 0;
        _totalPages = (_totalItems / _itemsPerPage).ceil();
        _isLoading = false;
      });

      // แสดงข้อมูลตาม pagination
      _updateDisplayedData();
    } catch (e) {
      print('Error loading top products data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _updateDisplayedData() {
    if (_allTopProducts.isEmpty) {
      setState(() {
        _topProducts = [];
      });
      return;
    }

    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;

    setState(() {
      _topProducts = _allTopProducts.sublist(
        startIndex,
        endIndex > _totalItems ? _totalItems : endIndex,
      );
    });
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
    _updateDisplayedData();
  }

  void _onItemsPerPageChanged(int itemsPerPage) {
    setState(() {
      _itemsPerPage = itemsPerPage;
      _currentPage = 1;
      _totalPages = (_totalItems / _itemsPerPage).ceil();
    });
    _updateDisplayedData();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(_selectedDate),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked.toIso8601String().split('T')[0];
        _currentPage = 1;
      });
      _loadTopProductsData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('รายงานสินค้าขายดี'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadTopProductsData,
            icon: Icon(Icons.refresh_rounded, color: _primaryColor),
            tooltip: 'รีเฟรชข้อมูล',
          ),
        ],
      ),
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
                  _buildDateSelector(),
                  const SizedBox(height: 24),
                  _buildSummaryCard(),
                  const SizedBox(height: 24),
                  _buildChart(),
                  const SizedBox(height: 24),
                  _buildDataTable(),
                  if (_totalPages > 1) ...[
                    const SizedBox(height: 16),
                    PaginationWidget(
                      currentPage: _currentPage,
                      totalPages: _totalPages,
                      totalItems: _totalItems,
                      itemsPerPage: _itemsPerPage,
                      itemsPerPageOptions: const [10, 20, 50, 100],
                      onPageChanged: _onPageChanged,
                      onItemsPerPageChanged: _onItemsPerPageChanged,
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildDateSelector() {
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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.calendar_today_rounded,
                size: 20,
                color: _primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'เลือกวันที่',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _selectedDate,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: _selectDate,
              icon: const Icon(Icons.edit_calendar_rounded),
              label: const Text('เปลี่ยนวันที่'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Theme.of(context).colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    if (_allTopProducts.isEmpty) return const SizedBox.shrink();

    final totalRevenue = _allTopProducts
        .map((item) => (item['total_revenue'] ?? 0).toDouble())
        .reduce((a, b) => a + b);

    final totalQuantity = _allTopProducts
        .map((item) => (item['total_quantity_sold'] ?? 0).toInt())
        .reduce((a, b) => a + b);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_primaryColor, _primaryColor.withValues(alpha: 0.8)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _primaryColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'สรุปสินค้าขายดี',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.surface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ข้อมูลทั้งหมด ${_totalItems} รายการ',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.surface.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '฿${totalRevenue.toStringAsFixed(0)}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.surface,
                  ),
                ),
                Text(
                  'ยอดขายรวม',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.surface.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$totalQuantity',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.surface,
                  ),
                ),
                Text(
                  'จำนวนรวม',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.surface.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart() {
    if (_allTopProducts.isEmpty) return const SizedBox.shrink();

    // เรียงลำดับตามยอดขายและเอาเฉพาะ top 10
    final sortedData = List<Map<String, dynamic>>.from(_allTopProducts)
      ..sort(
        (a, b) => (b['total_revenue'] ?? 0).compareTo(a['total_revenue'] ?? 0),
      );

    final top10Data = sortedData.take(10).toList();

    final List<BarChartGroupData> barChartData = top10Data.asMap().entries.map((
      entry,
    ) {
      final index = entry.key;
      final item = entry.value;
      final revenue = (item['total_revenue'] ?? 0).toDouble();

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: revenue,
            color: _primaryColor,
            width: 20,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
          ),
        ],
        showingTooltipIndicators: [0],
      );
    }).toList();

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
                    Icons.bar_chart_rounded,
                    size: 20,
                    color: _primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'กราฟสินค้าขายดี (Top 10)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 300,
              child: BarChart(
                BarChartData(
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  alignment: BarChartAlignment.spaceAround,
                  maxY:
                      top10Data
                          .map(
                            (item) => (item['total_revenue'] ?? 0).toDouble(),
                          )
                          .reduce((a, b) => a > b ? a : b) *
                      1.2,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (touchedSpot) =>
                          Theme.of(context).colorScheme.surface,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final item = top10Data[group.x];
                        final productName = item['product_name'] ?? '';
                        final revenue = (item['total_revenue'] ?? 0).toDouble();

                        return BarTooltipItem(
                          '${group.x + 1}. $productName\n฿${revenue.toStringAsFixed(0)}',
                          TextStyle(
                            color: _primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        reservedSize: 40,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 &&
                              value.toInt() < top10Data.length) {
                            final item = top10Data[value.toInt()];
                            final productName = item['product_name'] ?? '';
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                productName.length > 8
                                    ? '${productName.substring(0, 8)}...'
                                    : productName,
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontSize: 10,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        reservedSize: 60,
                        interval: 1000,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '฿${value.toInt()}',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 10,
                            ),
                          );
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: barChartData,
                  gridData: FlGridData(
                    show: true,
                    horizontalInterval: 1000,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
                        strokeWidth: 1,
                      );
                    },
                    drawVerticalLine: false,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataTable() {
    if (_allTopProducts.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
        ),
        child: Padding(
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
                  Icons.table_chart_rounded,
                  size: 32,
                  color: _primaryColor,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'ไม่มีข้อมูลสินค้าขายดี',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      );
    }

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
                    Icons.table_chart_rounded,
                    size: 20,
                    color: _primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'ตารางข้อมูลสินค้าขายดี',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: IntrinsicWidth(
                child: DataTable(
                  columnSpacing: 40,
                  horizontalMargin: 20,
                  headingTextStyle: TextStyle(
                    color: _primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                  dataTextStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  columns: [
                    DataColumn(label: const Text('ลำดับ'), numeric: true),
                    DataColumn(label: const Text('สินค้า'), numeric: false),
                    DataColumn(label: const Text('ร้านค้า'), numeric: false),
                    DataColumn(
                      label: const Text('ยอดขาย (บาท)'),
                      numeric: true,
                    ),
                    DataColumn(label: const Text('จำนวนที่ขาย'), numeric: true),
                    DataColumn(label: const Text('วันที่'), numeric: false),
                  ],
                  rows: _topProducts.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    final productName = item['product_name'] ?? '';
                    final storeName = item['store_name'] ?? '';
                    final revenue = (item['total_revenue'] ?? 0).toDouble();
                    final quantity = item['total_quantity_sold'] ?? 0;
                    final saleDate = item['sale_date'] ?? '';

                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            '${(_currentPage - 1) * _itemsPerPage + index + 1}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                        DataCell(
                          Text(
                            productName,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        DataCell(
                          Text(
                            storeName,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        DataCell(
                          Text(
                            '฿${revenue.toStringAsFixed(0)}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(
                          Text(
                            '$quantity',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                        DataCell(Text(saleDate)),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
