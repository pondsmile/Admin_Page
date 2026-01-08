import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/job_fee_setting.dart';
import '../../services/supabase_service.dart';
import '../../constants/routes.dart';

class JobFeeSettingsScreen extends StatefulWidget {
  const JobFeeSettingsScreen({super.key});

  @override
  State<JobFeeSettingsScreen> createState() => _JobFeeSettingsScreenState();
}

class _JobFeeSettingsScreenState extends State<JobFeeSettingsScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  List<JobFeeSetting> _jobFeeSettings = [];
  bool _isLoading = true;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _loadJobFeeSettings();
  }

  Future<void> _loadJobFeeSettings() async {
    if (!_isRefreshing) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final response = await _supabaseService.getJobFeeSettings();

      final settings = response
          .map((json) {
            try {
              return JobFeeSetting.fromJson(json);
            } catch (e) {
              print('Error parsing job fee setting: $e');
              print('JSON data: $json');
              return null;
            }
          })
          .where((setting) => setting != null)
          .cast<JobFeeSetting>()
          .toList();

      setState(() {
        _jobFeeSettings = settings;
        _isLoading = false;
        _isRefreshing = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isRefreshing = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการโหลดข้อมูล: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _isRefreshing = true;
    });
    await _loadJobFeeSettings();
  }

  Future<void> _deleteJobFeeSetting(JobFeeSetting setting) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการลบ'),
        content: Text('คุณต้องการลบค่าธรรมเนียม "${setting.name}" หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final success = await _supabaseService.deleteJobFeeSetting(setting.id);
        if (success) {
          await _refreshData();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('ลบค่าธรรมเนียมสำเร็จ'),
                backgroundColor: Color(0xFF0BC514),
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('เกิดข้อผิดพลาดในการลบ'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('เกิดข้อผิดพลาด: $e'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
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
          : RefreshIndicator(
              onRefresh: _refreshData,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 32),
                    _jobFeeSettings.isEmpty
                        ? _buildEmptyState()
                        : _buildJobFeeSettingsList(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeader() {
    final primaryColor = const Color(0xFF0BC514);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'จัดการค่าธรรมเนียมงาน',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'จัดการการตั้งค่าค่าธรรมเนียมระบบจ้างงาน',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              onPressed: _refreshData,
              icon: Icon(Icons.refresh_rounded, color: primaryColor),
              tooltip: 'รีเฟรชข้อมูล',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 80,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'ไม่มีค่าธรรมเนียมงานที่เปิดใช้งาน',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'แก้ไขค่าธรรมเนียมที่มีอยู่แล้ว',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJobFeeSettingsList() {
    return Column(
      children: [
        ..._jobFeeSettings
            .map((setting) => _buildJobFeeSettingCard(setting))
            .toList(),
      ],
    );
  }

  Widget _buildJobFeeSettingCard(JobFeeSetting setting) {
    final primaryColor = const Color(0xFF0BC514);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryColor.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with name and status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  setting.name,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              Row(
                children: [
                  if (setting.isDefault)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'ค่าเริ่มต้น',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: primaryColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: setting.isActive
                          ? Colors.green.withValues(alpha: 0.1)
                          : Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      setting.isActive ? 'เปิดใช้งาน' : 'ปิดใช้งาน',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: setting.isActive ? Colors.green : Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Description
          if (setting.description != null && setting.description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                setting.description!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),

          // Fee details
          _buildDetailRow(
            'ค่าธรรมเนียม (%)',
            '${double.tryParse(setting.feePercentage)?.toStringAsFixed(2) ?? '0.00'}%',
          ),
          _buildDetailRow(
            'ค่าธรรมเนียมขั้นต่ำ',
            '฿${double.tryParse(setting.minimumFee)?.toStringAsFixed(2) ?? '0.00'}',
          ),
          if (setting.maximumFee != null && setting.maximumFee!.isNotEmpty)
            _buildDetailRow(
              'ค่าธรรมเนียมสูงสุด',
              '฿${double.tryParse(setting.maximumFee!)?.toStringAsFixed(2) ?? '0.00'}',
            ),
          if (setting.effectiveFrom != null)
            _buildDetailRow(
              'เริ่มใช้ตั้งแต่',
              '${setting.effectiveFrom!.add(const Duration(hours: 7)).day}/${setting.effectiveFrom!.add(const Duration(hours: 7)).month}/${setting.effectiveFrom!.add(const Duration(hours: 7)).year}',
            ),
          if (setting.effectiveTo != null)
            _buildDetailRow(
              'ใช้จนถึง',
              '${setting.effectiveTo!.add(const Duration(hours: 7)).day}/${setting.effectiveTo!.add(const Duration(hours: 7)).month}/${setting.effectiveTo!.add(const Duration(hours: 7)).year}',
            ),
          if (setting.effectiveTo == null && setting.effectiveFrom != null)
            _buildDetailRow('ใช้จนถึง', 'ไม่จำกัด'),

          const SizedBox(height: 16),

          // Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Edit Button
              IconButton(
                onPressed: () =>
                    context.go(AppRoutes.jobFeeSettingEdit, extra: setting),
                icon: Icon(Icons.edit_rounded, color: primaryColor),
                tooltip: 'แก้ไข',
              ),
              // Delete Button
              IconButton(
                onPressed: () => _deleteJobFeeSetting(setting),
                icon: Icon(
                  Icons.delete_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
                tooltip: 'ลบ',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
