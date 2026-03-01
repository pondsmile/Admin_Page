import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import '../../services/zone_service.dart';

import 'package:shared_preferences/shared_preferences.dart';

class TodayOrdersScreen extends StatefulWidget {
  const TodayOrdersScreen({super.key});

  @override
  State<TodayOrdersScreen> createState() => _TodayOrdersScreenState();
}

class _TodayOrdersScreenState extends State<TodayOrdersScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<dynamic> _todayStats = [];
  Map<String, dynamic> _summaryData = {};
  bool _isLoading = true;
  String? _selectedZoneId;

  @override
  void initState() {
    super.initState();
    _loadTodayOrdersData();

    // Listen to zone changes
    ZoneService.selectedZoneNotifier.addListener(_onZoneChanged);
  }

  void _onZoneChanged() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedZoneId = prefs.getString('selected_zone_id');
    _loadTodayOrdersData();
  }

  @override
  void dispose() {
    ZoneService.selectedZoneNotifier.removeListener(_onZoneChanged);
    super.dispose();
  }

  Future<void> _loadTodayOrdersData() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final prefs = await SharedPreferences.getInstance();
      final zoneService = ZoneService();
      final isSuperAdmin = await zoneService.isSuperAdmin();

      if (isSuperAdmin) {
        _selectedZoneId = prefs.getString('selected_zone_id');
      } else {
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

      final dashboardData = await _supabaseService.getDashboardStats(
        zoneId: _selectedZoneId,
      );
      final todayStats = dashboardData['todayStats'] is List<dynamic>
          ? dashboardData['todayStats'] as List<dynamic>
          : <dynamic>[];

      print('Today stats data: $todayStats');
      print('Today stats length: ${todayStats.length}');

      // คำนวณข้อมูลสรุป
      _calculateSummaryData(todayStats);

      setState(() {
        _todayStats = todayStats;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading today orders data: $e');
      setState(() {
        _isLoading = false;
      });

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

  void _calculateSummaryData(List<dynamic> stats) {
    num totalOrders = 0;
    num completedOrders = 0;
    num pendingOrders = 0;
    num cancelledOrders = 0;
    num inProgressOrders = 0;

    print('Calculating summary data from ${stats.length} stats');

    for (var stat in stats) {
      final count = stat['order_count'] ?? stat['count'] ?? 0;
      final status = stat['status'] ?? stat['status_text'] ?? '';

      print('Processing stat: status=$status, count=$count');

      totalOrders += count;

      if (status == 'delivered' ||
          status == 'completed' ||
          status.contains('ส่งสำเร็จ') ||
          status.contains('สำเร็จ')) {
        completedOrders += count;
      } else if (status == 'cancelled' ||
          status == 'rejected' ||
          status.contains('ยกเลิก')) {
        cancelledOrders += count;
      } else if (status == 'pending' ||
          status == 'created' ||
          status.contains('รอ') ||
          status.contains('pending')) {
        pendingOrders += count;
      } else {
        inProgressOrders += count;
      }
    }

    print(
      'Summary calculated: total=$totalOrders, completed=$completedOrders, pending=$pendingOrders, cancelled=$cancelledOrders, inProgress=$inProgressOrders',
    );

    _summaryData = {
      'totalOrders': totalOrders,
      'completedOrders': completedOrders,
      'pendingOrders': pendingOrders,
      'cancelledOrders': cancelledOrders,
      'inProgressOrders': inProgressOrders,
      'completionRate': totalOrders > 0
          ? (completedOrders / totalOrders) * 100
          : 0,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'สถิติออเดอร์วันนี้',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            onPressed: _loadTodayOrdersData,
            icon: const Icon(Icons.refresh),
            tooltip: 'รีเฟรชข้อมูล',
          ),
          const SizedBox(width: 8),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _todayStats.isEmpty || _summaryData['totalOrders'] == 0
          ? _buildEmptyState()
          : _buildTodayOrdersContent(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.shopping_cart_outlined,
              size: 64,
              color: _primaryColor,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'ไม่มีออเดอร์วันนี้',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'ยังไม่มีออเดอร์ที่เข้ามาในระบบวันนี้\nลองตรวจสอบอีกครั้งในภายหลัง',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          // แสดงข้อมูล debug
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(
                context,
              ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Text(
                  'ข้อมูล Debug:',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'จำนวนสถิติ: ${_todayStats.length}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  'ออเดอร์ทั้งหมด: ${_summaryData['totalOrders']}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_todayStats.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'ข้อมูลสถิติ: ${_todayStats.toString()}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 10,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayOrdersContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with date
          _buildHeader(),
          const SizedBox(height: 24),

          // Summary Cards
          _buildSummaryCards(),
          const SizedBox(height: 24),

          // Performance Metrics
          _buildPerformanceMetrics(),
          const SizedBox(height: 24),

          // Detailed Status Cards
          _buildDetailedStatusCards(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final now = DateTime.now();
    final thaiMonths = [
      'มกราคม',
      'กุมภาพันธ์',
      'มีนาคม',
      'เมษายน',
      'พฤษภาคม',
      'มิถุนายน',
      'กรกฎาคม',
      'สิงหาคม',
      'กันยายน',
      'ตุลาคม',
      'พฤศจิกายน',
      'ธันวาคม',
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primaryColor, _primaryColor.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(
                context,
              ).colorScheme.surface.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.calendar_today,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'สถิติออเดอร์วันนี้',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${now.day} ${thaiMonths[now.month - 1]} ${now.year}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.2,
      children: [
        _buildSummaryCard(
          'ออเดอร์ทั้งหมด',
          _summaryData['totalOrders'].toString(),
          Icons.shopping_cart,
          _primaryColor,
          'รายการ',
        ),
        _buildSummaryCard(
          'ออเดอร์สำเร็จ',
          _summaryData['completedOrders'].toString(),
          Icons.check_circle,
          Colors.green,
          'รายการ',
        ),
        _buildSummaryCard(
          'ออเดอร์รอดำเนินการ',
          _summaryData['pendingOrders'].toString(),
          Icons.pending,
          Colors.orange,
          'รายการ',
        ),
        _buildSummaryCard(
          'ออเดอร์ยกเลิก',
          _summaryData['cancelledOrders'].toString(),
          Icons.cancel,
          Colors.red,
          'รายการ',
        ),
        _buildSummaryCard(
          'ออเดอร์ดำเนินการอยู่',
          _summaryData['inProgressOrders'].toString(),
          Icons.hourglass_empty,
          Colors.purple,
          'รายการ',
        ),
        _buildSummaryCard(
          'อัตราความสำเร็จ',
          '${_summaryData['completionRate'].toStringAsFixed(1)}%',
          Icons.trending_up,
          Colors.blue,
          'เปอร์เซ็นต์',
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String unit,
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
            Text(
              unit,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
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

  Widget _buildPerformanceMetrics() {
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
                    Icons.analytics_rounded,
                    size: 20,
                    color: _primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'สรุปสถานะออเดอร์',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildMetricItem(
                    'ออเดอร์ที่รอดำเนินการ',
                    _summaryData['pendingOrders'].toString(),
                    Icons.pending,
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildMetricItem(
                    'ออเดอร์ดำเนินการอยู่',
                    _summaryData['inProgressOrders'].toString(),
                    Icons.hourglass_empty,
                    Colors.purple,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedStatusCards() {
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
                    Icons.list_alt_rounded,
                    size: 20,
                    color: _primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'รายละเอียดสถานะออเดอร์',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...List.generate(_todayStats.length, (index) {
              final stat = _todayStats[index];
              final statusText = _getStatusText(stat['status'] ?? '');
              final count = stat['order_count'] ?? stat['count'] ?? 0;
              final storeNames = stat['store_names'] ?? '';
              final color = _getStatusColor(stat['status'] ?? '');

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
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
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                statusText,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w500,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                              ),
                              if (storeNames.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  storeNames,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                        fontStyle: FontStyle.italic,
                                      ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            count.toString(),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: color,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatItem(
                            'จำนวนออเดอร์',
                            count.toString(),
                            Icons.shopping_bag,
                            color,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatItem(
                            'สัดส่วน',
                            '${((count / _summaryData['totalOrders']) * 100).toStringAsFixed(1)}%',
                            Icons.analytics,
                            color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildProgressBar(count, color),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(int count, Color color) {
    int totalOrders = _summaryData['totalOrders'] as int;
    double percentage = totalOrders > 0 ? (count / totalOrders) * 100 : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'สัดส่วนจากทั้งหมด',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              '${percentage.toStringAsFixed(1)}%',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(3),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: percentage / 100,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.8)],
                ),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    );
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
}
