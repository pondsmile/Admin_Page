import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/delivery_fee_config_v2.dart';
import '../../services/supabase_service.dart';
import '../../constants/routes.dart';

class DeliveryFeeConfigV2Screen extends StatefulWidget {
  const DeliveryFeeConfigV2Screen({super.key});

  @override
  State<DeliveryFeeConfigV2Screen> createState() =>
      _DeliveryFeeConfigV2ScreenState();
}

class _DeliveryFeeConfigV2ScreenState extends State<DeliveryFeeConfigV2Screen> {
  final SupabaseService _supabaseService = SupabaseService();
  List<DeliveryFeeConfigV2> _configs = [];
  bool _isLoading = true;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _loadConfigs();
  }

  Future<void> _loadConfigs() async {
    if (!_isRefreshing) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final response = await _supabaseService.getDeliveryFeeConfigsV2();

      final configs = response
          .map((json) {
            try {
              return DeliveryFeeConfigV2.fromJson(json);
            } catch (e) {
              print('Error parsing delivery fee config v2: $e');
              print('JSON data: $json');
              return null;
            }
          })
          .where((config) => config != null)
          .cast<DeliveryFeeConfigV2>()
          .toList();

      setState(() {
        _configs = configs;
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
    await _loadConfigs();
  }

  Future<void> _toggleStatus(DeliveryFeeConfigV2 config) async {
    try {
      final success = await _supabaseService.toggleDeliveryFeeConfigV2Status(
        config.id,
        !config.isActive,
      );

      if (success) {
        await _refreshData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                config.isActive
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

  Future<void> _setAsDefault(DeliveryFeeConfigV2 config) async {
    try {
      final success = await _supabaseService.setDeliveryFeeConfigV2AsDefault(
        config.id,
      );

      if (success) {
        await _refreshData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('ตั้งเป็นค่าเริ่มต้นสำเร็จ'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('เกิดข้อผิดพลาดในการตั้งค่าเริ่มต้น'),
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

  Future<void> _deleteConfig(DeliveryFeeConfigV2 config) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการลบ'),
        content: Text('คุณต้องการลบการตั้งค่าค่าส่ง "${config.name}" หรือไม่?'),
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
        final success = await _supabaseService.deleteDeliveryFeeConfigV2(
          config.id,
        );
        if (success) {
          await _refreshData();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('ลบการตั้งค่าค่าส่งสำเร็จ'),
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
        title: const Text('จัดการค่าส่งแบบใหม่ (Tier-based)'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.go(AppRoutes.deliveryFeeConfigV2Create),
            tooltip: 'เพิ่มการตั้งค่าใหม่',
          ),
        ],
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
                'จัดการค่าส่งแบบใหม่ (Tier-based)',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'จัดการการตั้งค่าค่าส่งตามช่วงระยะทาง (Tier-based Pricing)',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),

              // Content
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _configs.isEmpty
                  ? _buildEmptyState()
                  : _buildConfigsList(),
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
            'ยังไม่มีการตั้งค่าค่าส่ง',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'คลิกปุ่ม + เพื่อเพิ่มการตั้งค่าใหม่',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfigsList() {
    return Column(
      children: [
        ..._configs.map((config) => _buildConfigCard(config)).toList(),
      ],
    );
  }

  Widget _buildConfigCard(DeliveryFeeConfigV2 config) {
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
          // Header with name and badges
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        config.name,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ),
                    if (config.isDefault)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'ค่าเริ่มต้น',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Colors.blue,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: config.isActive
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  config.isActive ? 'เปิดใช้งาน' : 'ปิดใช้งาน',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: config.isActive ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Description
          if (config.description != null && config.description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                config.description!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),

          // Details
          if (config.maxDeliveryDistance != null)
            _buildDetailRow(
              'ระยะการจัดส่งสูงสุด',
              '${config.maxDeliveryDistance} กม.',
            ),
          if (config.freeDeliveryThreshold != null &&
              config.freeDeliveryThreshold! > 0)
            _buildDetailRow(
              'ส่งฟรีเมื่อ',
              '฿${config.freeDeliveryThreshold!.toStringAsFixed(2)}',
            ),
          if (config.peakHourMultiplier != null &&
              config.peakHourMultiplier! > 1.0)
            _buildDetailRow(
              'ช่วงเวลาเร่งด่วน',
              '${config.peakHourStart ?? '-'} - ${config.peakHourEnd ?? '-'} (x${config.peakHourMultiplier})',
            ),

          const SizedBox(height: 16),

          // Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Set as Default Button
              if (!config.isDefault)
                IconButton(
                  onPressed: () => _setAsDefault(config),
                  icon: Icon(
                    Icons.star_outline,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  tooltip: 'ตั้งเป็นค่าเริ่มต้น',
                ),
              // Toggle Status Button
              IconButton(
                onPressed: () => _toggleStatus(config),
                icon: Icon(
                  config.isActive ? Icons.toggle_on : Icons.toggle_off,
                  color: config.isActive ? Colors.green : Colors.grey,
                ),
                tooltip: config.isActive ? 'ปิดใช้งาน' : 'เปิดใช้งาน',
              ),
              // Edit Button
              IconButton(
                onPressed: () => context.go(
                  AppRoutes.deliveryFeeConfigV2Edit,
                  extra: config,
                ),
                icon: Icon(
                  Icons.edit,
                  color: Theme.of(context).colorScheme.primary,
                ),
                tooltip: 'แก้ไข',
              ),
              // Delete Button
              IconButton(
                onPressed: () => _deleteConfig(config),
                icon: const Icon(Icons.delete, color: Colors.red),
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
            width: 140,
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
