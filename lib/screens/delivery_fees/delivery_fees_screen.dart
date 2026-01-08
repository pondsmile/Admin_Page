import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/delivery_fee_setting.dart';
import '../../services/supabase_service.dart';
import '../../constants/routes.dart';

class DeliveryFeesScreen extends StatefulWidget {
  const DeliveryFeesScreen({super.key});

  @override
  State<DeliveryFeesScreen> createState() => _DeliveryFeesScreenState();
}

class _DeliveryFeesScreenState extends State<DeliveryFeesScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  List<DeliveryFeeSetting> _deliveryFeeSettings = [];
  bool _isLoading = true;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _loadDeliveryFeeSettings();
  }

  Future<void> _loadDeliveryFeeSettings() async {
    if (!_isRefreshing) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final response = await _supabaseService.getDeliveryFeeSettings();

      final settings = response
          .map((json) {
            try {
              return DeliveryFeeSetting.fromJson(json);
            } catch (e) {
              print('Error parsing delivery fee setting: $e');
              print('JSON data: $json');
              return null;
            }
          })
          .where((setting) => setting != null)
          .cast<DeliveryFeeSetting>()
          .toList();

      setState(() {
        _deliveryFeeSettings = settings;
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
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _isRefreshing = true;
    });
    await _loadDeliveryFeeSettings();
  }

  Future<void> _toggleStatus(DeliveryFeeSetting setting) async {
    try {
      final success = await _supabaseService.toggleDeliveryFeeSettingStatus(
        setting.id,
        !setting.isActive,
      );

      if (success) {
        await _refreshData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                setting.isActive
                    ? 'ปิดใช้งานค่าส่งสำเร็จ'
                    : 'เปิดใช้งานค่าส่งสำเร็จ',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('เกิดข้อผิดพลาดในการอัปเดตสถานะ'),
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
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteDeliveryFeeSetting(DeliveryFeeSetting setting) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการลบ'),
        content: Text('คุณต้องการลบค่าส่ง "${setting.name}" หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final success = await _supabaseService.deleteDeliveryFeeSetting(
          setting.id,
        );
        if (success) {
          await _refreshData();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('ลบค่าส่งสำเร็จ'),
                backgroundColor: Colors.green,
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
              backgroundColor: Colors.red,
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
      appBar: AppBar(
        title: const Text('จัดการค่าส่ง'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'จัดการค่าส่ง',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'จัดการการตั้งค่าค่าส่งสำหรับการจัดส่ง',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),

              // Content
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _deliveryFeeSettings.isEmpty
                  ? _buildEmptyState()
                  : _buildDeliveryFeeSettingsList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.local_shipping_outlined,
            size: 80,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'ไม่มีค่าส่งที่เปิดใช้งาน',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'แก้ไขค่าส่งที่มีอยู่แล้ว',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryFeeSettingsList() {
    return Column(
      children: [
        ..._deliveryFeeSettings
            .map((setting) => _buildDeliveryFeeSettingCard(setting))
            .toList(),
      ],
    );
  }

  Widget _buildDeliveryFeeSettingCard(DeliveryFeeSetting setting) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: setting.isActive
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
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
            'ค่าส่งพื้นฐาน',
            '฿${double.tryParse(setting.baseFee)?.toStringAsFixed(2) ?? '0.00'}',
          ),
          if (setting.distanceFeePerKm != null)
            _buildDetailRow(
              'ค่าส่ง/กม.',
              '฿${double.tryParse(setting.distanceFeePerKm!)?.toStringAsFixed(2) ?? '0.00'}/km',
            ),
          if (setting.maxDeliveryDistance != null)
            _buildDetailRow(
              'ระยะทางสูงสุด',
              '${setting.maxDeliveryDistance} กม.',
            ),
          if (setting.minimumOrderAmount != null)
            _buildDetailRow(
              'ยอดขั้นต่ำ',
              '฿${double.tryParse(setting.minimumOrderAmount!)?.toStringAsFixed(2) ?? '0.00'}',
            ),
          if (setting.freeDeliveryThreshold != null)
            _buildDetailRow(
              'ส่งฟรีเมื่อ',
              '฿${double.tryParse(setting.freeDeliveryThreshold!)?.toStringAsFixed(2) ?? '0.00'}',
            ),

          const SizedBox(height: 16),

          // Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Toggle Status Button
              IconButton(
                onPressed: () => _toggleStatus(setting),
                icon: Icon(
                  setting.isActive ? Icons.toggle_on : Icons.toggle_off,
                  color: setting.isActive ? Colors.green : Colors.grey,
                ),
                tooltip: setting.isActive ? 'ปิดใช้งาน' : 'เปิดใช้งาน',
              ),
              // Edit Button
              IconButton(
                onPressed: () =>
                    context.go(AppRoutes.deliveryFeeEdit, extra: setting),
                icon: Icon(
                  Icons.edit,
                  color: Theme.of(context).colorScheme.primary,
                ),
                tooltip: 'แก้ไข',
              ),
              // Delete Button
              IconButton(
                onPressed: () => _deleteDeliveryFeeSetting(setting),
                icon: Icon(Icons.delete, color: Colors.red),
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
            width: 120,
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
