import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../widgets/pagination_widget.dart';
import 'rider_work_history_screen.dart';
import 'rider_monthly_stats_screen.dart';
import 'rider_daily_stats_screen.dart';

class RiderReportsScreen extends StatefulWidget {
  final String riderId;
  final String riderName;

  const RiderReportsScreen({
    super.key,
    required this.riderId,
    required this.riderName,
  });

  @override
  State<RiderReportsScreen> createState() => _RiderReportsScreenState();
}

class _RiderReportsScreenState extends State<RiderReportsScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  String _selectedReport = 'work_history';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text('รายงานไรเดอร์: ${widget.riderName}'),
        backgroundColor: _primaryColor,
        foregroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: Column(
        children: [
          // เมนูเลือกประเภทรายงาน
          _buildReportMenu(),

          // เนื้อหารายงาน
          Expanded(child: _buildReportContent()),
        ],
      ),
    );
  }

  Widget _buildReportMenu() {
    return Container(
      margin: const EdgeInsets.all(16),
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
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'เลือกประเภทรายงาน',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _buildReportMenuItem(
                  'work_history',
                  'ประวัติการทำงาน',
                  Icons.history,
                  'ดูประวัติการทำงานทั้งหมดของไรเดอร์',
                ),
              ),
              Expanded(
                child: _buildReportMenuItem(
                  'monthly_stats',
                  'สถิติรายเดือน',
                  Icons.calendar_month,
                  'ดูสถิติการทำงานรายเดือน',
                ),
              ),
              Expanded(
                child: _buildReportMenuItem(
                  'daily_stats',
                  'สถิติรายวัน',
                  Icons.calendar_today,
                  'ดูสถิติการทำงานรายวัน',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildReportMenuItem(
    String reportType,
    String title,
    IconData icon,
    String description,
  ) {
    final isSelected = _selectedReport == reportType;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedReport = reportType;
        });
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? _primaryColor.withValues(alpha: 0.1)
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? _primaryColor
                : _primaryColor.withValues(alpha: 0.1),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? _primaryColor
                  : Theme.of(context).colorScheme.onSurfaceVariant,
              size: 24,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected
                    ? _primaryColor
                    : Theme.of(context).colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportContent() {
    switch (_selectedReport) {
      case 'work_history':
        return RiderWorkHistoryScreen(
          riderId: widget.riderId,
          riderName: widget.riderName,
        );
      case 'monthly_stats':
        return RiderMonthlyStatsScreen(
          riderId: widget.riderId,
          riderName: widget.riderName,
        );
      case 'daily_stats':
        return RiderDailyStatsScreen(
          riderId: widget.riderId,
          riderName: widget.riderName,
        );
      default:
        return const Center(child: Text('กรุณาเลือกประเภทรายงาน'));
    }
  }
}
