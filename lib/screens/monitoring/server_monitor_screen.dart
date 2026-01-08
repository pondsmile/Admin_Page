import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/supabase_service.dart';

class ServerMonitorScreen extends StatefulWidget {
  const ServerMonitorScreen({super.key});

  @override
  State<ServerMonitorScreen> createState() => _ServerMonitorScreenState();
}

class _ServerMonitorScreenState extends State<ServerMonitorScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);

  bool _isLoading = false;
  DateTime? _lastUpdated;
  String? _errorMessage;

  // Data
  Map<String, dynamic>? _overview;
  List<Map<String, dynamic>> _connections = [];
  List<Map<String, dynamic>> _tables = [];
  Map<String, dynamic>? _performance;

  // Filters
  String _connectionStateFilter = 'all';
  String _connectionSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _supabaseService.getDatabaseOverview(),
        _supabaseService.getActiveConnections(
          state: _connectionStateFilter != 'all'
              ? _connectionStateFilter
              : null,
          searchQuery: _connectionSearchQuery.isNotEmpty
              ? _connectionSearchQuery
              : null,
        ),
        _supabaseService.getTableStatistics(),
        _supabaseService.getPerformanceMetrics(),
      ]);

      setState(() {
        _overview = results[0] as Map<String, dynamic>;
        _connections = results[1] as List<Map<String, dynamic>>;
        _tables = results[2] as List<Map<String, dynamic>>;
        _performance = results[3] as Map<String, dynamic>;
        _lastUpdated = DateTime.now();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'เกิดข้อผิดพลาดในการโหลดข้อมูล: $e';
        _isLoading = false;
      });
    }
  }

  String _formatBytes(dynamic bytes) {
    if (bytes == null) return '0 B';
    final value = bytes is int ? bytes.toDouble() : (bytes as num).toDouble();

    if (value < 1024) return '${value.toStringAsFixed(0)} B';
    if (value < 1024 * 1024) return '${(value / 1024).toStringAsFixed(2)} KB';
    if (value < 1024 * 1024 * 1024)
      return '${(value / (1024 * 1024)).toStringAsFixed(2)} MB';
    return '${(value / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  String _formatNumber(dynamic number) {
    if (number == null) return '0';
    final value = number is int ? number : (number as num).toInt();
    return NumberFormat('#,###').format(value);
  }

  String _formatDuration(dynamic seconds) {
    if (seconds == null) return '-';
    final value = seconds is num
        ? seconds.toDouble()
        : double.tryParse(seconds.toString()) ?? 0;

    if (value < 60) return '${value.toStringAsFixed(1)}s';
    if (value < 3600) return '${(value / 60).toStringAsFixed(1)}m';
    return '${(value / 3600).toStringAsFixed(1)}h';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            if (_errorMessage != null) _buildErrorCard(),
            if (_errorMessage != null) const SizedBox(height: 24),
            if (_overview != null && _performance != null) ...[
              _buildSystemHealthStatus(),
              const SizedBox(height: 24),
            ],
            if (_overview != null && _performance != null) ...[
              _buildCostEstimationCard(),
              const SizedBox(height: 24),
            ],
            if (_overview != null) ...[
              _buildOverviewSection(),
              const SizedBox(height: 24),
            ],
            if (_performance != null) ...[
              _buildPerformanceSection(),
              const SizedBox(height: 24),
            ],
            if (_performance != null) ...[
              _buildIOStatisticsSection(),
              const SizedBox(height: 24),
            ],
            if (_connections.isNotEmpty) ...[
              _buildConnectionsSection(),
              const SizedBox(height: 24),
            ],
            if (_tables.isNotEmpty) _buildTablesSection(),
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
              'Server Monitor',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _lastUpdated != null
                  ? 'อัพเดทล่าสุด: ${DateFormat('HH:mm:ss').format(_lastUpdated!)}'
                  : 'กำลังโหลดข้อมูล...',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        ElevatedButton.icon(
          onPressed: _isLoading ? null : _loadAllData,
          icon: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(Icons.refresh_rounded, color: Colors.white),
          label: Text(
            _isLoading ? 'กำลังโหลด...' : 'รีเฟรช',
            style: const TextStyle(color: Colors.white),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red.shade700),
            ),
          ),
          TextButton(onPressed: _loadAllData, child: const Text('ลองอีกครั้ง')),
        ],
      ),
    );
  }

  Widget _buildSystemHealthStatus() {
    // ประเมินสถานะระบบ
    final cacheHitRatio = _performance!['cache_hit_ratio'] ?? 0;
    final totalConns = _overview!['total_connections'] ?? 0;
    final activeConns = _overview!['active_connections'] ?? 0;

    // เกณฑ์การประเมิน
    bool isHealthy = true;
    List<String> warnings = [];

    // ตรวจสอบ Cache Hit Ratio (ควรมากกว่า 90%)
    if (cacheHitRatio < 90) {
      isHealthy = false;
      warnings.add(
        'Cache Hit Ratio ต่ำ (${cacheHitRatio.toStringAsFixed(1)}%)',
      );
    }

    // ตรวจสอบจำนวน connections
    if (totalConns > 500) {
      isHealthy = false;
      warnings.add('🔴 อันตราย! ควรอัปเกรดแพ็คเกจ ($totalConns connections)');
    } else if (totalConns > 250) {
      isHealthy = false;
      warnings.add('⚠️ อาจมีความล่าช้า ($totalConns connections)');
    } else if (totalConns > 150) {
      isHealthy = false;
      warnings.add('มีการเชื่อมต่อค่อนข้างเยอะ ($totalConns connections)');
    }

    // ตรวจสอบ active connections (ถ้ามากกว่า 50 อาจมีปัญหา)
    if (activeConns > 50) {
      isHealthy = false;
      warnings.add('Active connections สูง ($activeConns active)');
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = isHealthy ? Colors.green : Colors.orange;
    final statusText = isHealthy ? 'ปกติ' : 'ไม่ปกติ';
    final statusIcon = isHealthy ? Icons.check_circle : Icons.warning;

    // Theme-aware colors
    final statusBgColor = isDark
        ? (isHealthy
              ? Colors.green.withOpacity(0.15)
              : Colors.orange.withOpacity(0.15))
        : (isHealthy ? Colors.green.shade50 : Colors.orange.shade50);

    final statusBorderColor = isDark
        ? (isHealthy
              ? Colors.green.withOpacity(0.3)
              : Colors.orange.withOpacity(0.3))
        : (isHealthy ? Colors.green.shade200 : Colors.orange.shade200);

    final textColor = isDark
        ? (isHealthy ? Colors.green.shade300 : Colors.orange.shade300)
        : (isHealthy ? Colors.green.shade700 : Colors.orange.shade700);

    // สีสำหรับ Cache Hit Ratio
    Color cacheProgressColor;
    if (cacheHitRatio >= 90) {
      cacheProgressColor = Colors.green;
    } else if (cacheHitRatio >= 70) {
      cacheProgressColor = Colors.orange;
    } else {
      cacheProgressColor = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: statusBgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusBorderColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: statusColor.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Status Icon
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(statusIcon, color: statusColor, size: 48),
          ),
          const SizedBox(width: 24),
          // Status Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'สถานะระบบ: ',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        statusText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (isHealthy)
                  Text(
                    'ระบบทำงานได้ดี ไม่พบปัญหา',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: textColor),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'พบปัญหาที่ควรตรวจสอบ:',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: textColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...warnings.map(
                        (warning) => Padding(
                          padding: const EdgeInsets.only(left: 16, top: 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.arrow_right,
                                color: textColor,
                                size: 20,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                warning,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: textColor),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(width: 24),
          // Cache Hit Ratio Circular Progress
          Column(
            children: [
              Text(
                'Cache Hit Ratio',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 100,
                height: 100,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Background circle
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: 1.0,
                        strokeWidth: 10,
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.surfaceVariant.withOpacity(0.3),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(
                            context,
                          ).colorScheme.surfaceVariant.withOpacity(0.3),
                        ),
                      ),
                    ),
                    // Progress circle
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: cacheHitRatio / 100,
                        strokeWidth: 10,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          cacheProgressColor,
                        ),
                      ),
                    ),
                    // Value text
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          cacheHitRatio.toStringAsFixed(1),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: cacheProgressColor,
                              ),
                        ),
                        Text(
                          '%',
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
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCostEstimationCard() {
    // คำนวณค่าใช้จ่ายโดยประมาณ
    final dbSizeBytes = _overview!['database_size_bytes'] ?? 0;
    final totalConns = _overview!['total_connections'] ?? 0;

    // ค่าพื้นฐาน (ประมาณ 150 บาท/วัน)
    double baseCost = 150.0;

    // ค่า Storage (10 บาท ต่อ GB/วัน)
    double storageCost = (dbSizeBytes / (1024 * 1024 * 1024)) * 10;

    // ค่า Compute (ขึ้นกับ connections: 2 บาท ต่อ 10 connections/วัน)
    double computeCost = (totalConns / 10) * 2;

    // ค่า Data Transfer (คำนวณจาก connections)
    // 1 connection = 0.75 บาท/วัน
    double transferCost = totalConns * 0.75;

    // รวมค่าใช้จ่ายทั้งหมด
    double totalCost = baseCost + storageCost + computeCost + transferCost;

    // คำนวณเปอร์เซ็นต์เทียบกับค่าเฉลี่ย 250 บาท
    double costPercentage = (totalCost / 250) * 100;

    // กำหนดสีตามระดับค่าใช้จ่าย
    Color costColor;
    String costStatus;
    if (totalCost < 200) {
      costColor = Colors.green;
      costStatus = 'ต่ำกว่าค่าเฉลี่ย';
    } else if (totalCost < 300) {
      costColor = Colors.blue;
      costStatus = 'ปกติ';
    } else {
      costColor = Colors.orange;
      costStatus = 'สูงกว่าค่าเฉลี่ย';
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark
        ? Theme.of(context).colorScheme.surfaceVariant.withValues(alpha: 0.3)
        : Theme.of(context).colorScheme.surfaceVariant.withValues(alpha: 0.5);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _primaryColor.withValues(alpha: 0.2),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          // Cost Icon
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: costColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.account_balance_wallet_rounded,
              color: costColor,
              size: 48,
            ),
          ),
          const SizedBox(width: 24),
          // Cost Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'ค่าใช้จ่ายประจำวัน (โดยประมาณ)',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: costColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        costStatus,
                        style: TextStyle(
                          color: costColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      '฿${totalCost.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: costColor,
                          ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '/ วัน',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Cost Breakdown
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _buildCostBreakdownItem(
                      'Base',
                      baseCost,
                      Icons.dns_rounded,
                    ),
                    _buildCostBreakdownItem(
                      'Storage',
                      storageCost,
                      Icons.storage_rounded,
                    ),
                    _buildCostBreakdownItem(
                      'Compute',
                      computeCost,
                      Icons.memory_rounded,
                    ),
                    _buildCostBreakdownItem(
                      'Transfer',
                      transferCost,
                      Icons.swap_horiz_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 24),
          // Cost Percentage Indicator
          Column(
            children: [
              Text(
                'เทียบค่าเฉลี่ย',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 100,
                height: 100,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Background circle
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: 1.0,
                        strokeWidth: 10,
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(
                            context,
                          ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
                        ),
                      ),
                    ),
                    // Progress circle
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: (costPercentage / 100).clamp(0.0, 1.0),
                        strokeWidth: 10,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(costColor),
                      ),
                    ),
                    // Value text
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          costPercentage.toStringAsFixed(0),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: costColor,
                              ),
                        ),
                        Text(
                          '%',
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
              ),
              const SizedBox(height: 8),
              Text(
                'ค่าเฉลี่ย ฿250',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCostBreakdownItem(String label, double cost, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            '฿${cost.toStringAsFixed(2)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewSection() {
    final dbName = _overview!['database_name'] ?? 'Unknown';
    final dbSize = _formatBytes(_overview!['database_size_bytes']);
    final activeConns = _overview!['active_connections'] ?? 0;
    final idleConns = _overview!['idle_connections'] ?? 0;
    final totalConns = _overview!['total_connections'] ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Database Overview',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatCard('Database', dbName, Icons.storage_rounded),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard('ขนาด', dbSize, Icons.folder_rounded),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Active',
                '$activeConns',
                Icons.play_circle_outline,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Idle',
                '$idleConns',
                Icons.pause_circle_outline,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Total Connections',
                '$totalConns',
                Icons.cable_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: _primaryColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _primaryColor, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceSection() {
    final commits = _formatNumber(_performance!['transactions_committed']);
    final rollbacks = _formatNumber(_performance!['transactions_rolled_back']);
    final tuplesReturned = _formatNumber(_performance!['tuples_returned']);
    final tuplesInserted = _formatNumber(_performance!['tuples_inserted']);
    final tuplesUpdated = _formatNumber(_performance!['tuples_updated']);
    final tuplesDeleted = _formatNumber(_performance!['tuples_deleted']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Performance Metrics',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Commits',
                commits,
                Icons.check_circle_outline,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Rollbacks',
                rollbacks,
                Icons.cancel_outlined,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Rows Returned',
                tuplesReturned,
                Icons.arrow_upward,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Inserts',
                tuplesInserted,
                Icons.add_circle_outline,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Updates',
                tuplesUpdated,
                Icons.edit_outlined,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Deletes',
                tuplesDeleted,
                Icons.delete_outline,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(child: SizedBox()),
            const SizedBox(width: 16),
            const Expanded(child: SizedBox()),
          ],
        ),
      ],
    );
  }

  Widget _buildIOStatisticsSection() {
    final blocksRead = _formatNumber(_performance!['blocks_read']);
    final blocksHit = _formatNumber(_performance!['blocks_hit']);
    final tempFiles = _formatNumber(_performance!['temp_files'] ?? 0);
    final tempBytes = _formatBytes(_performance!['temp_bytes'] ?? 0);
    final deadlocks = _formatNumber(_performance!['deadlocks'] ?? 0);
    final readTime = _performance!['block_read_time'] ?? 0;
    final writeTime = _performance!['block_write_time'] ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'I/O Statistics',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Blocks Read',
                blocksRead,
                Icons.download_rounded,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Blocks Hit (Cache)',
                blocksHit,
                Icons.flash_on_rounded,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Temp Files',
                tempFiles,
                Icons.file_copy_rounded,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Temp Size',
                tempBytes,
                Icons.storage_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Deadlocks',
                deadlocks,
                Icons.lock_clock_rounded,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Read Time (ms)',
                readTime.toStringAsFixed(2),
                Icons.access_time_rounded,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildStatCard(
                'Write Time (ms)',
                writeTime.toStringAsFixed(2),
                Icons.edit_note_rounded,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(child: SizedBox()),
          ],
        ),
      ],
    );
  }

  Widget _buildConnectionsSection() {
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Active Connections',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${_connections.length} connections',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildConnectionsFilters(),
            const SizedBox(height: 16),
            _buildConnectionsTable(),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionsFilters() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: TextField(
            decoration: InputDecoration(
              hintText: 'ค้นหา user, app, query...',
              prefixIcon: Icon(Icons.search_rounded, color: _primaryColor),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
            onChanged: (value) {
              setState(() {
                _connectionSearchQuery = value;
              });
              _loadAllData();
            },
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: DropdownButtonFormField<String>(
            value: _connectionStateFilter,
            decoration: InputDecoration(
              labelText: 'State',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All')),
              DropdownMenuItem(value: 'active', child: Text('Active')),
              DropdownMenuItem(value: 'idle', child: Text('Idle')),
              DropdownMenuItem(
                value: 'idle in transaction',
                child: Text('Idle in Transaction'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _connectionStateFilter = value;
                });
                _loadAllData();
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildConnectionsTable() {
    if (_connections.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Text(
            'ไม่พบ connections',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(
          _primaryColor.withValues(alpha: 0.1),
        ),
        columns: const [
          DataColumn(label: Text('PID')),
          DataColumn(label: Text('User')),
          DataColumn(label: Text('Application')),
          DataColumn(label: Text('State')),
          DataColumn(label: Text('Duration')),
          DataColumn(label: Text('Query')),
        ],
        rows: _connections.map((conn) {
          return DataRow(
            cells: [
              DataCell(Text(conn['pid']?.toString() ?? '-')),
              DataCell(Text(conn['usename']?.toString() ?? '-')),
              DataCell(Text(conn['application_name']?.toString() ?? '-')),
              DataCell(_buildStateChip(conn['state']?.toString() ?? '-')),
              DataCell(Text(_formatDuration(conn['duration_seconds']))),
              DataCell(
                SizedBox(
                  width: 300,
                  child: Text(
                    conn['query']?.toString() ?? '-',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStateChip(String state) {
    Color color;
    switch (state.toLowerCase()) {
      case 'active':
        color = Colors.green;
        break;
      case 'idle':
        color = Colors.blue;
        break;
      case 'idle in transaction':
        color = Colors.orange;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        state,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildTablesSection() {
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
            Text(
              'Table Statistics (Top 20)',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  _primaryColor.withValues(alpha: 0.1),
                ),
                columns: const [
                  DataColumn(label: Text('Schema')),
                  DataColumn(label: Text('Table')),
                  DataColumn(label: Text('Total Size')),
                  DataColumn(label: Text('Table Size')),
                  DataColumn(label: Text('Indexes Size')),
                  DataColumn(label: Text('Row Count')),
                  DataColumn(label: Text('Last Vacuum')),
                  DataColumn(label: Text('Last Analyze')),
                ],
                rows: _tables.map((table) {
                  return DataRow(
                    cells: [
                      DataCell(Text(table['schema_name']?.toString() ?? '-')),
                      DataCell(Text(table['table_name']?.toString() ?? '-')),
                      DataCell(Text(_formatBytes(table['total_size_bytes']))),
                      DataCell(Text(_formatBytes(table['table_size_bytes']))),
                      DataCell(Text(_formatBytes(table['indexes_size_bytes']))),
                      DataCell(Text(_formatNumber(table['row_count']))),
                      DataCell(
                        Text(
                          table['last_vacuum'] != null
                              ? DateFormat('yyyy-MM-dd HH:mm').format(
                                  DateTime.parse(
                                    table['last_vacuum'].toString(),
                                  ),
                                )
                              : '-',
                        ),
                      ),
                      DataCell(
                        Text(
                          table['last_analyze'] != null
                              ? DateFormat('yyyy-MM-dd HH:mm').format(
                                  DateTime.parse(
                                    table['last_analyze'].toString(),
                                  ),
                                )
                              : '-',
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
