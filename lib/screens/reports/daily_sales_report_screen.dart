import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/supabase_service.dart';
import '../../services/zone_service.dart';
import '../../widgets/pagination_widget.dart';

class DailySalesReportScreen extends StatefulWidget {
  const DailySalesReportScreen({super.key});

  @override
  State<DailySalesReportScreen> createState() => _DailySalesReportScreenState();
}

class _DailySalesReportScreenState extends State<DailySalesReportScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _dailySales = [];
  List<Map<String, dynamic>> _allDailySales = [];
  bool _isLoading = true;

  // Zone filter
  String? _selectedZoneId;

  // Pagination variables
  int _currentPage = 1;
  int _itemsPerPage = 10;
  final List<int> _itemsPerPageOptions = [5, 10, 20, 50];

  @override
  void initState() {
    super.initState();
    _loadDailySalesData();
    ZoneService.selectedZoneNotifier.addListener(_onZoneChanged);
  }

  void _onZoneChanged() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedZoneId = prefs.getString('selected_zone_id');
    _loadDailySalesData();
  }

  @override
  void dispose() {
    ZoneService.selectedZoneNotifier.removeListener(_onZoneChanged);
    super.dispose();
  }

  Future<void> _loadDailySalesData() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // อ่านโซนที่เลือกจาก sidebar
      final prefs = await SharedPreferences.getInstance();
      _selectedZoneId = prefs.getString('selected_zone_id');

      final result = await _supabaseService.getDailySalesReport(
        zoneId: _selectedZoneId,
      );

      setState(() {
        _allDailySales = result['data'] ?? [];
        _updatePaginatedData();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading daily sales data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _updatePaginatedData() {
    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;

    if (startIndex < _allDailySales.length) {
      _dailySales = _allDailySales.sublist(
        startIndex,
        endIndex > _allDailySales.length ? _allDailySales.length : endIndex,
      );
    } else {
      _dailySales = [];
    }
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
      _updatePaginatedData();
    });
  }

  void _onItemsPerPageChanged(int itemsPerPage) {
    setState(() {
      _itemsPerPage = itemsPerPage;
      _currentPage = 1; // Reset to first page
      _updatePaginatedData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('รายงานยอดขายรายวัน'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadDailySalesData,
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
                  // Header Section
                  _buildHeader(),
                  const SizedBox(height: 32),

                  // Summary Cards
                  _buildSummaryCards(),
                  const SizedBox(height: 32),

                  // Chart
                  _buildChart(),
                  const SizedBox(height: 32),

                  // Data Table
                  _buildDataTable(),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'รายงานยอดขายรายวัน',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'ข้อมูลยอดขายรายวันของร้านค้าทั้งหมด',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCards() {
    if (_allDailySales.isEmpty) return const SizedBox.shrink();

    // คำนวณสรุปข้อมูลจากข้อมูลทั้งหมด
    final totalRevenue = _allDailySales
        .map((item) => (item['daily_revenue'] ?? 0).toDouble())
        .reduce((a, b) => a + b);
    final totalOrders = _allDailySales
        .map((item) => (item['daily_orders'] ?? 0).toInt())
        .reduce((a, b) => a + b);
    final avgOrderValue = totalOrders > 0 ? totalRevenue / totalOrders : 0.0;
    final uniqueStores = _allDailySales
        .map((item) => item['store_id'])
        .toSet()
        .length;

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildSummaryCard(
          'ยอดขายรวม',
          '฿${totalRevenue.toStringAsFixed(0)}',
          Icons.attach_money_rounded,
          _primaryColor,
        ),
        _buildSummaryCard(
          'ออเดอร์ทั้งหมด',
          totalOrders.toString(),
          Icons.shopping_cart_outlined,
          _primaryColor,
        ),
        _buildSummaryCard(
          'ออเดอร์เฉลี่ย',
          '฿${avgOrderValue.toStringAsFixed(0)}',
          Icons.analytics_outlined,
          _primaryColor,
        ),
        _buildSummaryCard(
          'ร้านค้าที่ขาย',
          uniqueStores.toString(),
          Icons.store_outlined,
          _primaryColor,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 24, color: color),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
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
      ),
    );
  }

  Widget _buildChart() {
    if (_allDailySales.isEmpty) {
      return _buildEmptyChart();
    }

    // จัดกลุ่มข้อมูลตามวันที่จากข้อมูลทั้งหมด
    final Map<String, double> dailyRevenue = {};
    for (final item in _allDailySales) {
      final date = item['sale_date'] ?? '';
      final revenue = (item['daily_revenue'] ?? 0).toDouble();
      dailyRevenue[date] = (dailyRevenue[date] ?? 0) + revenue;
    }

    // เรียงลำดับตามวันที่
    final sortedDates = dailyRevenue.keys.toList()
      ..sort((a, b) => a.compareTo(b));

    final List<BarChartGroupData> barChartData = sortedDates
        .asMap()
        .entries
        .map((entry) {
          final index = entry.key;
          final date = entry.value;
          final revenue = dailyRevenue[date] ?? 0;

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
        })
        .toList();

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
                    Icons.calendar_today_rounded,
                    size: 20,
                    color: _primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'กราฟยอดขายรายวัน',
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
                  maxY: dailyRevenue.values.isNotEmpty
                      ? dailyRevenue.values.reduce((a, b) => a > b ? a : b) *
                            1.2
                      : 1000,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (touchedSpot) =>
                          Theme.of(context).colorScheme.surface,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final date = sortedDates[group.x];
                        final revenue = dailyRevenue[date] ?? 0;

                        return BarTooltipItem(
                          '${date}\n฿${revenue.toStringAsFixed(0)}',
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
                              value.toInt() < sortedDates.length) {
                            final date = sortedDates[value.toInt()];
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                date,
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

  Widget _buildEmptyChart() {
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
                Icons.calendar_today_rounded,
                size: 32,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'กราฟยอดขายรายวัน',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ไม่มีข้อมูลยอดขายรายวัน',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataTable() {
    if (_allDailySales.isEmpty) {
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
                'ตารางข้อมูลยอดขายรายวัน',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'ไม่มีข้อมูลยอดขายรายวัน',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                  'ตารางข้อมูลยอดขายรายวัน',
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
              child: DataTable(
                headingTextStyle: TextStyle(
                  color: _primaryColor,
                  fontWeight: FontWeight.w600,
                ),
                dataTextStyle: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                columns: const [
                  DataColumn(label: Text('วันที่')),
                  DataColumn(label: Text('ร้านค้า')),
                  DataColumn(label: Text('ออเดอร์')),
                  DataColumn(label: Text('ยอดขาย')),
                  DataColumn(label: Text('ออเดอร์สำเร็จ')),
                  DataColumn(label: Text('ออเดอร์ยกเลิก')),
                  DataColumn(label: Text('ลูกค้าไม่ซ้ำ')),
                ],
                rows: _dailySales.map((item) {
                  final saleDate = item['sale_date'] ?? '';
                  final storeName = item['store_name'] ?? '';
                  final dailyOrders = item['daily_orders'] ?? 0;
                  final dailyRevenue = (item['daily_revenue'] ?? 0).toDouble();
                  final completedOrders = item['completed_orders'] ?? 0;
                  final cancelledOrders = item['cancelled_orders'] ?? 0;
                  final uniqueCustomers = item['unique_customers'] ?? 0;

                  return DataRow(
                    cells: [
                      DataCell(Text(saleDate)),
                      DataCell(Text(storeName)),
                      DataCell(Text(dailyOrders.toString())),
                      DataCell(Text('฿${dailyRevenue.toStringAsFixed(0)}')),
                      DataCell(Text(completedOrders.toString())),
                      DataCell(Text(cancelledOrders.toString())),
                      DataCell(Text(uniqueCustomers.toString())),
                    ],
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            // Pagination Widget
            PaginationWidget(
              currentPage: _currentPage,
              totalPages: (_allDailySales.length / _itemsPerPage).ceil(),
              totalItems: _allDailySales.length,
              itemsPerPage: _itemsPerPage,
              itemsPerPageOptions: _itemsPerPageOptions,
              onPageChanged: _onPageChanged,
              onItemsPerPageChanged: _onItemsPerPageChanged,
              isLoading: _isLoading,
            ),
          ],
        ),
      ),
    );
  }
}
