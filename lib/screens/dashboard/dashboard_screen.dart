import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import '../../constants/routes.dart';
import '../../services/supabase_service.dart';
import '../../services/excel_export_service.dart';
import '../../services/zone_service.dart';
import '../orders/today_orders_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  Map<String, dynamic> _dashboardData = {
    'salesSummary': {},
    'todayStats': [],
    'dailyStats': [],
    'weeklySales': [],
    'monthlySales': [],
    'yearlySales': [],
    'dailySales': [],
    'topProducts': [],
  };
  bool _isLoading = true;
  String? _selectedZoneId;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();

    // Listen to zone changes
    ZoneService.selectedZoneNotifier.addListener(_onZoneChanged);
  }

  void _onZoneChanged() async {
    // Read the new zone from SharedPreferences before reloading
    final prefs = await SharedPreferences.getInstance();
    _selectedZoneId = prefs.getString('selected_zone_id');

    // Reload data with the new zone
    _loadDashboardData();
  }

  @override
  void dispose() {
    ZoneService.selectedZoneNotifier.removeListener(_onZoneChanged);
    super.dispose();
  }

  Future<void> _loadDashboardData({String? period}) async {
    try {
      setState(() {
        _isLoading = true;
      });

      final prefs = await SharedPreferences.getInstance();
      final zoneService = ZoneService();
      final isSuperAdmin = await zoneService.isSuperAdmin();

      print('=== DASHBOARD ZONE DEBUG ===');
      print('isSuperAdmin: $isSuperAdmin');
      print('SharedPreferences zone: ${prefs.getString('selected_zone_id')}');

      if (isSuperAdmin) {
        // Super Admin: can use any zone or null (all zones)
        _selectedZoneId = prefs.getString('selected_zone_id');
        print('Super Admin - using zone from prefs: $_selectedZoneId');
      } else {
        // Regular Admin: ALWAYS use assigned zone, ignore SharedPreferences if invalid
        final adminZones = await zoneService.getAdminZones();
        print('Regular Admin - fetched adminZones count: ${adminZones.length}');
        for (var z in adminZones) {
          print('  - Zone: ${z.id} (${z.name})');
        }

        if (adminZones.isNotEmpty) {
          // Check if saved zone is one of admin's assigned zones
          final savedZoneId = prefs.getString('selected_zone_id');
          final isValidZone = adminZones.any((z) => z.id == savedZoneId);
          print('savedZoneId: $savedZoneId, isValidZone: $isValidZone');

          if (isValidZone && savedZoneId != null) {
            _selectedZoneId = savedZoneId;
          } else {
            // Use first assigned zone and save it
            _selectedZoneId = adminZones.first.id;
            await prefs.setString('selected_zone_id', _selectedZoneId!);
            print('Set new zone to: $_selectedZoneId');
          }
        } else {
          // No zones assigned - this shouldn't happen for regular admin
          _selectedZoneId = null;
          print('WARNING: No zones assigned to regular admin!');
        }
      }

      print('FINAL _selectedZoneId: $_selectedZoneId');
      print('=== END ZONE DEBUG ===');

      final dashboardData = await _supabaseService.getDashboardStats(
        period: period,
        zoneId: _selectedZoneId,
      );

      //  print('Dashboard Yearly Sales: ${dashboardData['yearlySales']}');
      //  print(
      //    'Dashboard Yearly Sales Count: ${dashboardData['yearlySales']?.length ?? 0}',
      //  );

      setState(() {
        _dashboardData = dashboardData;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading dashboard data: $e');
      setState(() {
        _isLoading = false;
      });
    }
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
                  // Header Section
                  _buildHeader(),
                  const SizedBox(height: 32),

                  // Stats Overview
                  _buildStatsOverview(),
                  const SizedBox(height: 32),

                  // Quick Actions
                  _buildQuickActions(),
                  const SizedBox(height: 32),

                  // Sales Charts
                  _buildSalesCharts(),
                  const SizedBox(height: 32),

                  // Top Products
                  _buildClickableTopProducts(),
                ],
              ),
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
              'แดชบอร์ด',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'ภาพรวมการขายและสถิติ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            const SizedBox(width: 8),
            InkWell(
              onTap: () => _showExportDialog(),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _primaryColor.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.download_rounded,
                      color: _primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'ส่งออกรายงาน',
                      style: TextStyle(
                        color: _primaryColor,
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _loadDashboardData,
              icon: Icon(Icons.refresh_rounded, color: _primaryColor),
              tooltip: 'รีเฟรชข้อมูล',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsOverview() {
    final salesSummary = _dashboardData['salesSummary'] is Map<String, dynamic>
        ? _dashboardData['salesSummary'] as Map<String, dynamic>
        : <String, dynamic>{};

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          'ออเดอร์ทั้งหมด',
          (salesSummary['total_orders'] ?? 0).toString(),
          Icons.shopping_cart_outlined,
          _primaryColor,
        ),
        _buildStatCard(
          'ยอดขายรวม',
          '฿${(salesSummary['total_revenue'] ?? 0).toStringAsFixed(0)}',
          Icons.attach_money_rounded,
          _primaryColor,
        ),
        _buildStatCard(
          'ออเดอร์สำเร็จ',
          (salesSummary['completed_orders'] ?? 0).toString(),
          Icons.check_circle_outline_rounded,
          _primaryColor,
        ),
        _buildStatCard(
          'ร้านค้าที่ใช้งาน',
          (salesSummary['active_stores'] ?? 0).toString(),
          Icons.store_outlined,
          _primaryColor,
        ),
      ],
    );
  }

  Widget _buildStatCard(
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

  Widget _buildQuickActions() {
    final secondaryColor = Theme.of(context).colorScheme.secondary;

    return Column(
      children: [
        _buildQuickActionCard(
          icon: Icons.today_rounded,
          title: 'สถานะออเดอร์วันนี้',
          description: 'ดูรายละเอียดสถานะออเดอร์ทั้งหมดในวันนี้',
          gradientColors: [_primaryColor, _primaryColor.withValues(alpha: 0.8)],
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const TodayOrdersScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        _buildQuickActionCard(
          icon: Icons.insights_rounded,
          title: 'สรุปยอดคำสั่งซื้อผู้ใช้',
          description:
              'ดูยอดรวม ยอดสูงสุด/ต่ำสุด และสถานะออเดอร์ของผู้ใช้แต่ละคน',
          gradientColors: [
            secondaryColor,
            secondaryColor.withValues(alpha: 0.85),
          ],
          onTap: () => context.go(AppRoutes.userOrderSummary),
        ),
      ],
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String title,
    required String description,
    required List<Color> gradientColors,
    required VoidCallback onTap,
  }) {
    final surfaceColor = Theme.of(context).colorScheme.surface;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: surfaceColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, size: 32, color: surfaceColor),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: surfaceColor,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: surfaceColor.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: surfaceColor,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClickableYearlySalesCard() {
    final yearlySales = _dashboardData['yearlySales'] is List<dynamic>
        ? _dashboardData['yearlySales'] as List<dynamic>
        : <dynamic>[];

    if (yearlySales.isEmpty) {
      return _buildEmptyCard(
        'ยอดขายรายปี (Top 10)',
        Icons.calendar_today_rounded,
        _primaryColor,
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go('/reports/yearly-sales'),
        borderRadius: BorderRadius.circular(16),
        child: _buildYearlySalesCardContent(yearlySales),
      ),
    );
  }

  Widget _buildYearlySalesCardContent(List<dynamic> yearlySales) {
    print('Original Yearly Sales Count: ${yearlySales.length}');

    // เรียงลำดับตามยอดขายและเอาเฉพาะ top 10
    final sortedYearlySales = List<dynamic>.from(yearlySales)
      ..sort(
        (a, b) =>
            (b['yearly_revenue'] ?? 0).compareTo(a['yearly_revenue'] ?? 0),
      );

    final top10YearlySales = sortedYearlySales.take(10).toList();
    // print('Top 10 Yearly Sales Count: ${top10YearlySales.length}');
    // print('Top 10 Yearly Sales: $top10YearlySales');

    final List<BarChartGroupData> barChartData = top10YearlySales
        .asMap()
        .entries
        .map((entry) {
          final index = entry.key;
          final item = entry.value;
          final revenue = (item['yearly_revenue'] ?? 0).toDouble();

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
                Expanded(
                  child: Text(
                    'ยอดขายรายปี (Top 10)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: _primaryColor,
                  size: 16,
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
                      top10YearlySales
                          .map(
                            (item) => (item['yearly_revenue'] ?? 0).toDouble(),
                          )
                          .reduce((a, b) => a > b ? a : b) *
                      1.2,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (touchedSpot) =>
                          Theme.of(context).colorScheme.surface,

                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final item = top10YearlySales[group.x];
                        final storeName = item['store_name'] ?? '';

                        return BarTooltipItem(
                          '${group.x + 1}. $storeName',
                          TextStyle(
                            color: _primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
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
                              value.toInt() < top10YearlySales.length) {
                            final item = top10YearlySales[value.toInt()];
                            final storeName = item['store_name'] ?? '';
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                storeName.length > 8
                                    ? '${storeName.substring(0, 8)}...'
                                    : storeName,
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
            const SizedBox(height: 16),
            // แสดงสรุปข้อมูล top 10
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'สรุป Top 10 ร้านค้าขายดีประจำปี',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...top10YearlySales.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    final storeName = item['store_name'] ?? '';
                    final revenue = (item['yearly_revenue'] ?? 0).toDouble();

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: _primaryColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Center(
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              storeName,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                            ),
                          ),
                          Text(
                            '฿${revenue.toStringAsFixed(0)}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: _primaryColor,
                                ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSalesCharts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'รายงานยอดขาย',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 20),

        // Daily Sales
        _buildClickableChartCard(
          'ยอดขายรายวัน',
          _dashboardData['dailySales'] is List<dynamic>
              ? _dashboardData['dailySales'] as List<dynamic>
              : <dynamic>[],
          'sale_date',
          'daily_revenue',
          Icons.calendar_today_rounded,
          _primaryColor,
          () => context.go('/reports/daily-sales'),
        ),

        const SizedBox(height: 16),

        // Weekly Sales
        _buildClickableChartCard(
          'ยอดขายรายสัปดาห์',
          _dashboardData['weeklySales'] is List<dynamic>
              ? _dashboardData['weeklySales'] as List<dynamic>
              : <dynamic>[],
          'week_start',
          'weekly_revenue',
          Icons.calendar_view_week_rounded,
          _primaryColor,
          () => context.go('/reports/weekly-sales'),
        ),

        const SizedBox(height: 16),

        // Monthly Sales
        _buildClickableChartCard(
          'ยอดขายรายเดือน',
          _dashboardData['monthlySales'] is List<dynamic>
              ? _dashboardData['monthlySales'] as List<dynamic>
              : <dynamic>[],
          'month_start',
          'monthly_revenue',
          Icons.calendar_month_rounded,
          _primaryColor,
          () => context.go('/reports/monthly-sales'),
        ),

        const SizedBox(height: 16),

        // Yearly Sales
        _buildClickableYearlySalesCard(),
      ],
    );
  }

  Widget _buildClickableChartCard(
    String title,
    List<dynamic> data,
    String dateField,
    String valueField,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    if (data.isEmpty) {
      return _buildEmptyCard(title, icon, color);
    }

    // เรียงลำดับตามยอดขายและเอาเฉพาะ top 5
    final sortedData = List<dynamic>.from(data)
      ..sort((a, b) => (b[valueField] ?? 0).compareTo(a[valueField] ?? 0));

    final top5Data = sortedData.take(5).toList();

    // สร้างข้อมูลสำหรับกราฟแท่ง
    final List<BarChartGroupData> barChartData = top5Data.asMap().entries.map((
      entry,
    ) {
      final index = entry.key;
      final item = entry.value;
      final revenue = (item[valueField] ?? 0).toDouble();

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: revenue,
            color: color,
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.2)),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.05),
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
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, size: 20, color: color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: color,
                      size: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // กราฟแท่ง
                SizedBox(
                  height: 300,
                  child: BarChart(
                    BarChartData(
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      alignment: BarChartAlignment.spaceAround,
                      maxY:
                          top5Data
                              .map((item) => (item[valueField] ?? 0).toDouble())
                              .reduce((a, b) => a > b ? a : b) *
                          1.2,
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (touchedSpot) =>
                              Theme.of(context).colorScheme.surface,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final item = top5Data[group.x];
                            final storeName = item['store_name'] ?? '';

                            return BarTooltipItem(
                              '${group.x + 1}. $storeName',
                              TextStyle(
                                color: color,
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
                                  value.toInt() < top5Data.length) {
                                final item = top5Data[value.toInt()];
                                final storeName = item['store_name'] ?? '';
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    storeName.length > 8
                                        ? '${storeName.substring(0, 8)}...'
                                        : storeName,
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
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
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
                const SizedBox(height: 16),
                // แสดงสรุปข้อมูล top 10
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'สรุป Top 5 ร้านค้าขายดี',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...top5Data.asMap().entries.map((entry) {
                        final index = entry.key;
                        final item = entry.value;
                        final storeName = item['store_name'] ?? '';
                        final revenue = (item[valueField] ?? 0).toDouble();

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Center(
                                  child: Text(
                                    '${index + 1}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  storeName,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                      ),
                                ),
                              ),
                              Text(
                                '฿${revenue.toStringAsFixed(0)}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: color,
                                    ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyCard(String title, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 32, color: color),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ไม่มีข้อมูลยอดขายรายปี',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClickableTopProducts() {
    final topProducts = _dashboardData['topProducts'] is List<dynamic>
        ? _dashboardData['topProducts'] as List<dynamic>
        : <dynamic>[];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go('/reports/top-products'),
        borderRadius: BorderRadius.circular(16),
        child: _buildTopProductsContent(topProducts),
      ),
    );
  }

  Widget _buildTopProductsContent(List<dynamic> topProducts) {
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
                    Icons.trending_up_rounded,
                    size: 20,
                    color: _primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'สินค้าขายดีประจำวัน',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    DateTime.now().toString().substring(0, 10),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _primaryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: _primaryColor,
                  size: 16,
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (topProducts.isEmpty)
              _buildEmptyCard(
                'สินค้าขายดีประจำวัน',
                Icons.trending_up_rounded,
                _primaryColor,
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: topProducts.length > 5 ? 5 : topProducts.length,
                itemBuilder: (context, index) {
                  final product = topProducts[index];
                  final productName = product['product_name'] ?? '';
                  final storeName = product['store_name'] ?? '';
                  final revenue = (product['total_revenue'] ?? 0).toDouble();
                  final quantity = product['total_quantity_sold'] ?? 0;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                color: _primaryColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                productName,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w500,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                              ),
                              Text(
                                storeName,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                              Text(
                                'วันที่: ${product['sale_date'] ?? DateTime.now().toString().substring(0, 10)}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                      fontSize: 11,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '฿${revenue.toStringAsFixed(0)}',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: _primaryColor,
                                  ),
                            ),
                            Text(
                              '${quantity} ชิ้น',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800, maxHeight: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _primaryColor.withOpacity(0.05),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.file_download,
                        color: _primaryColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Export ข้อมูล Excel',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              // Content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'เลือกประเภทรายงานที่ต้องการ Export:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _buildExportOptionCard(
                              icon: Icons.calendar_today,
                              title: 'รายวัน',
                              subtitle: 'เลือกวันที่จากปฏิทิน',
                              onTap: () {
                                Navigator.of(context).pop();
                                _showDailyExportDialog();
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildExportOptionCard(
                              icon: Icons.date_range,
                              title: 'รายสัปดาห์',
                              subtitle: 'เลือกช่วงสัปดาห์',
                              onTap: () {
                                Navigator.of(context).pop();
                                _showWeeklyExportDialog();
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildExportOptionCard(
                              icon: Icons.calendar_month,
                              title: 'รายเดือน',
                              subtitle: 'เลือกช่วงเดือน',
                              onTap: () {
                                Navigator.of(context).pop();
                                _showMonthlyExportDialog();
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // Actions
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('ยกเลิก'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExportOptionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: _primaryColor.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(12),
          color: _primaryColor.withOpacity(0.05),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: _primaryColor, size: 32),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showDailyExportDialog() {
    final paymentThresholdController = TextEditingController();
    DateTime? selectedDate;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.calendar_today,
                  color: _primaryColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Export รายวัน',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // เลือกวันที่
                const Text(
                  'เลือกวันที่:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),

                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                      builder: (context, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: Theme.of(
                              context,
                            ).colorScheme.copyWith(primary: _primaryColor),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (date != null) {
                      setState(() {
                        selectedDate = date;
                      });
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 8),
                        Text(
                          selectedDate != null
                              ? '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}'
                              : 'เลือกวันที่',
                          style: TextStyle(
                            color: selectedDate != null
                                ? Colors.black
                                : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // เกณฑ์ชำระเงิน
                const Text(
                  'เกณฑ์ชำระเงิน (บาท):',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: paymentThresholdController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: '0 (ไม่ใช้เกณฑ์)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'ร้านที่มียอดขาย >= เกณฑ์นี้จะแสดงในคอลัมน์ "ครบชำระ"',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton(
              onPressed: () {
                // ตรวจสอบข้อมูล
                if (selectedDate == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('กรุณาเลือกวันที่'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                Navigator.of(context).pop();
                _exportDailyData(
                  'custom',
                  paymentThresholdController.text,
                  selectedDate: selectedDate,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Export'),
            ),
          ],
        ),
      ),
    );
  }

  void _showWeeklyExportDialog() {
    Map<String, dynamic>? selectedWeek;
    List<Map<String, dynamic>> availableWeeks = [];
    bool isLoadingWeeks = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          // โหลดข้อมูลสัปดาห์เมื่อเปิด dialog
          if (availableWeeks.isEmpty && !isLoadingWeeks) {
            isLoadingWeeks = true;
            _loadAvailableWeeks().then((weeks) {
              setState(() {
                availableWeeks = weeks;
                isLoadingWeeks = false;
              });
            });
          }

          return Dialog(
            backgroundColor: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 700, maxHeight: 600),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _primaryColor.withOpacity(0.05),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.date_range,
                            color: _primaryColor,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Export รายสัปดาห์',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Content
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // เลือกสัปดาห์
                          const Text(
                            'เลือกสัปดาห์:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),

                          if (isLoadingWeeks) ...[
                            Container(
                              padding: const EdgeInsets.all(20),
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                          ] else if (availableWeeks.isEmpty) ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'ไม่พบข้อมูลสัปดาห์',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          ] else ...[
                            Container(
                              constraints: const BoxConstraints(
                                maxHeight: 200,
                                minHeight: 100,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: availableWeeks.length,
                                itemBuilder: (context, index) {
                                  final week = availableWeeks[index];
                                  final weekStart = DateTime.tryParse(
                                    week['week_start']?.toString() ?? '',
                                  );
                                  final weekEnd = DateTime.tryParse(
                                    week['week_end']?.toString() ?? '',
                                  );
                                  final isSelected =
                                      selectedWeek != null &&
                                      selectedWeek!['week_start'] ==
                                          week['week_start'] &&
                                      selectedWeek!['week_end'] ==
                                          week['week_end'];

                                  return InkWell(
                                    onTap: () {
                                      setState(() {
                                        selectedWeek = week;
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? _primaryColor.withOpacity(0.1)
                                            : null,
                                        border: Border(
                                          bottom: BorderSide(
                                            color: Colors.grey.withOpacity(0.3),
                                            width: 0.5,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isSelected
                                                ? Icons.radio_button_checked
                                                : Icons.radio_button_unchecked,
                                            color: isSelected
                                                ? _primaryColor
                                                : Colors.grey,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  weekStart != null &&
                                                          weekEnd != null
                                                      ? '${weekStart.day}/${weekStart.month}/${weekStart.year} - ${weekEnd.day}/${weekEnd.month}/${weekEnd.year}'
                                                      : 'สัปดาห์ที่ ${week['week_number'] ?? 'N/A'}',
                                                  style: TextStyle(
                                                    fontWeight: isSelected
                                                        ? FontWeight.w600
                                                        : FontWeight.normal,
                                                    color: isSelected
                                                        ? _primaryColor
                                                        : Colors.black,
                                                  ),
                                                ),
                                                if (week['year'] != null) ...[
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'ปี ${week['year']}',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.grey[600],
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  // Actions
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('ยกเลิก'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () {
                            // ตรวจสอบข้อมูล
                            if (selectedWeek == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('กรุณาเลือกสัปดาห์'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            Navigator.of(context).pop();
                            _exportWeeklyData(
                              'custom',
                              '0', // ไม่ใช้เกณฑ์ชำระเงินสำหรับรายสัปดาห์
                              selectedWeek: selectedWeek,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Export'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showMonthlyExportDialog() {
    Map<String, dynamic>? selectedMonth;
    List<Map<String, dynamic>> availableMonths = [];
    bool isLoadingMonths = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          // โหลดข้อมูลเดือนเมื่อเปิด dialog
          if (availableMonths.isEmpty && !isLoadingMonths) {
            isLoadingMonths = true;
            _loadAvailableMonths().then((months) {
              setState(() {
                availableMonths = months;
                isLoadingMonths = false;
              });
            });
          }

          return Dialog(
            backgroundColor: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 700, maxHeight: 600),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _primaryColor.withOpacity(0.05),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.calendar_month,
                            color: _primaryColor,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Export รายเดือน',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Content
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // เลือกเดือน
                          const Text(
                            'เลือกเดือน:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),

                          if (isLoadingMonths) ...[
                            Container(
                              padding: const EdgeInsets.all(20),
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                          ] else if (availableMonths.isEmpty) ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'ไม่พบข้อมูลเดือน',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          ] else ...[
                            Container(
                              constraints: const BoxConstraints(
                                maxHeight: 200,
                                minHeight: 100,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: availableMonths.length,
                                itemBuilder: (context, index) {
                                  final month = availableMonths[index];
                                  final monthStart = DateTime.tryParse(
                                    month['month_start']?.toString() ?? '',
                                  );
                                  final monthEnd = DateTime.tryParse(
                                    month['month_end']?.toString() ?? '',
                                  );
                                  final isSelected =
                                      selectedMonth != null &&
                                      selectedMonth!['month_start'] ==
                                          month['month_start'] &&
                                      selectedMonth!['month_end'] ==
                                          month['month_end'];

                                  return InkWell(
                                    onTap: () {
                                      setState(() {
                                        selectedMonth = month;
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? _primaryColor.withOpacity(0.1)
                                            : null,
                                        border: Border(
                                          bottom: BorderSide(
                                            color: Colors.grey.withOpacity(0.3),
                                            width: 0.5,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isSelected
                                                ? Icons.radio_button_checked
                                                : Icons.radio_button_unchecked,
                                            color: isSelected
                                                ? _primaryColor
                                                : Colors.grey,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  monthStart != null &&
                                                          monthEnd != null
                                                      ? '${monthStart.day}/${monthStart.month}/${monthStart.year} - ${monthEnd.day}/${monthEnd.month}/${monthEnd.year}'
                                                      : '${month['month_name'] ?? 'N/A'} ${month['year'] ?? ''}',
                                                  style: TextStyle(
                                                    fontWeight: isSelected
                                                        ? FontWeight.w600
                                                        : FontWeight.normal,
                                                    color: isSelected
                                                        ? _primaryColor
                                                        : Colors.black,
                                                  ),
                                                ),
                                                if (month['year'] != null) ...[
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'ปี ${month['year']} - เดือนที่ ${month['month_number'] ?? 'N/A'}',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.grey[600],
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  // Actions
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('ยกเลิก'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () {
                            // ตรวจสอบข้อมูล
                            if (selectedMonth == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('กรุณาเลือกเดือน'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            Navigator.of(context).pop();
                            _exportMonthlyData(
                              'custom',
                              '0', // ไม่ใช้เกณฑ์ชำระเงินสำหรับรายเดือน
                              selectedMonth: selectedMonth,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Export'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ฟังก์ชันโหลดข้อมูลสัปดาห์ที่มีข้อมูล
  Future<List<Map<String, dynamic>>> _loadAvailableWeeks() async {
    try {
      return await _supabaseService.getAvailableWeeks();
    } catch (e) {
      print('Error loading available weeks: $e');
      return [];
    }
  }

  // ฟังก์ชันโหลดข้อมูลเดือนที่มีข้อมูล
  Future<List<Map<String, dynamic>>> _loadAvailableMonths() async {
    try {
      return await _supabaseService.getAvailableMonths();
    } catch (e) {
      print('Error loading available months: $e');
      return [];
    }
  }

  Future<void> _exportDailyData(
    String period,
    String paymentThreshold, {
    DateTime? selectedDate,
  }) async {
    try {
      DateTime? startDate;
      DateTime? endDate;

      // กำหนดช่วงวันที่ตาม period ที่เลือก
      if (period == 'custom' && selectedDate != null) {
        startDate = selectedDate;
        endDate = selectedDate;
      }

      // ดึงข้อมูลตามช่วงเวลาที่เลือก (กรองตามโซนที่เลือก)
      final dashboardData = await _supabaseService.getDashboardStats(
        period: period,
        startDate: startDate,
        endDate: endDate,
        zoneId: _selectedZoneId, // ส่งโซนที่เลือกไปด้วย
      );

      // แปลงเกณฑ์ชำระเงินเป็น double
      final threshold = double.tryParse(paymentThreshold) ?? 0.0;

      // สร้างชื่อไฟล์ที่แสดงช่วงวันที่
      String periodLabel = period;
      if (period == 'custom' && selectedDate != null) {
        periodLabel =
            'daily_${selectedDate.day}-${selectedDate.month}-${selectedDate.year}';
      }

      // Export ข้อมูลรายวัน
      await ExcelExportService.exportDashboardData(
        dashboardData: dashboardData,
        period: periodLabel,
        context: context,
        paymentThreshold: threshold,
        reportType: 'daily', // เพิ่มพารามิเตอร์ reportType
      );

      // แสดงข้อความสำเร็จ
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export ข้อมูลรายวันสำเร็จ! ช่วงเวลา: $periodLabel'),
            backgroundColor: _primaryColor,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      // แสดงข้อความ error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการ Export รายวัน: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
      print('Daily export error: $e');
    }
  }

  Future<void> _exportWeeklyData(
    String period,
    String paymentThreshold, {
    Map<String, dynamic>? selectedWeek,
  }) async {
    try {
      DateTime? startDate;
      DateTime? endDate;

      // กำหนดช่วงวันที่ตาม period ที่เลือก
      if (period == 'custom' && selectedWeek != null) {
        startDate = DateTime.tryParse(
          selectedWeek['week_start']?.toString() ?? '',
        );
        endDate = DateTime.tryParse(selectedWeek['week_end']?.toString() ?? '');
      }

      // ดึงข้อมูลตามช่วงเวลาที่เลือก (กรองตามโซนที่เลือก)
      final dashboardData = await _supabaseService.getDashboardStats(
        period: period,
        startDate: startDate,
        endDate: endDate,
        zoneId: _selectedZoneId, // ส่งโซนที่เลือกไปด้วย
      );

      // แปลงเกณฑ์ชำระเงินเป็น double
      final threshold = double.tryParse(paymentThreshold) ?? 0.0;

      // สร้างชื่อไฟล์ที่แสดงช่วงวันที่
      String periodLabel = period;
      if (period == 'custom' &&
          selectedWeek != null &&
          startDate != null &&
          endDate != null) {
        periodLabel =
            'weekly_${startDate.day}-${startDate.month}-${startDate.year}_to_${endDate.day}-${endDate.month}-${endDate.year}';
      }

      // Export ข้อมูลรายสัปดาห์
      await ExcelExportService.exportDashboardData(
        dashboardData: dashboardData,
        period: periodLabel,
        context: context,
        paymentThreshold: threshold,
        reportType: 'weekly', // เพิ่มพารามิเตอร์ reportType
      );

      // แสดงข้อความสำเร็จ
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Export ข้อมูลรายสัปดาห์สำเร็จ! ช่วงเวลา: $periodLabel',
            ),
            backgroundColor: _primaryColor,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      // แสดงข้อความ error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการ Export รายสัปดาห์: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
      print('Weekly export error: $e');
    }
  }

  Future<void> _exportMonthlyData(
    String period,
    String paymentThreshold, {
    Map<String, dynamic>? selectedMonth,
  }) async {
    try {
      DateTime? startDate;
      DateTime? endDate;

      // กำหนดช่วงวันที่ตาม period ที่เลือก
      if (period == 'custom' && selectedMonth != null) {
        startDate = DateTime.tryParse(
          selectedMonth['month_start']?.toString() ?? '',
        );
        endDate = DateTime.tryParse(
          selectedMonth['month_end']?.toString() ?? '',
        );
      }

      // ดึงข้อมูลตามช่วงเวลาที่เลือก (กรองตามโซนที่เลือก)
      final dashboardData = await _supabaseService.getDashboardStats(
        period: period,
        startDate: startDate,
        endDate: endDate,
        zoneId: _selectedZoneId, // ส่งโซนที่เลือกไปด้วย
      );

      // แปลงเกณฑ์ชำระเงินเป็น double
      final threshold = double.tryParse(paymentThreshold) ?? 0.0;

      // สร้างชื่อไฟล์ที่แสดงช่วงวันที่
      String periodLabel = period;
      if (period == 'custom' &&
          selectedMonth != null &&
          startDate != null &&
          endDate != null) {
        periodLabel =
            'monthly_${startDate.day}-${startDate.month}-${startDate.year}_to_${endDate.day}-${endDate.month}-${endDate.year}';
      }

      // Export ข้อมูลรายเดือน
      await ExcelExportService.exportDashboardData(
        dashboardData: dashboardData,
        period: periodLabel,
        context: context,
        paymentThreshold: threshold,
        reportType: 'monthly', // เพิ่มพารามิเตอร์ reportType
      );

      // แสดงข้อความสำเร็จ
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Export ข้อมูลรายเดือนสำเร็จ! ช่วงเวลา: $periodLabel',
            ),
            backgroundColor: _primaryColor,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      // แสดงข้อความ error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการ Export รายเดือน: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
      print('Monthly export error: $e');
    }
  }
}
