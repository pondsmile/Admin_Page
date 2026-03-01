import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../services/zone_service.dart';

class RiderZoneManagementScreen extends StatefulWidget {
  const RiderZoneManagementScreen({super.key});

  @override
  State<RiderZoneManagementScreen> createState() =>
      _RiderZoneManagementScreenState();
}

class _RiderZoneManagementScreenState extends State<RiderZoneManagementScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final ZoneService _zoneService = ZoneService();
  final Color _primaryColor = const Color(0xFF0BC514);

  List<Map<String, dynamic>> _riders = [];
  List<Zone> _allZones = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Load all riders and all zones
      final riders = await _supabaseService.getRiders();
      final zones = await _zoneService.getAllZones();

      // Load zone assignments for each rider
      for (var rider in riders) {
        final riderId = rider['rider_id'];
        final legacyZoneId = rider['zone_id'];

        List<Map<String, dynamic>> riderZones = [];
        if (riderId != null) {
          riderZones = await _supabaseService.getRiderZones(riderId);
        }

        // If no zones in new table but has legacy zone_id, add it for display
        if (riderZones.isEmpty && legacyZoneId != null) {
          try {
            var legacyZone = _allZones.firstWhere(
              (z) => z.id == legacyZoneId,
              orElse: () => Zone(
                id: legacyZoneId,
                name: 'Unknown Zone',
                code: '???',
                province: '',
                isActive: false,
              ),
            );

            // If not found in loaded zones, try to fetch it directly
            if (legacyZone.name == 'Unknown Zone') {
              try {
                final zoneResponse = await _supabaseService.client
                    .from('zones')
                    .select()
                    .eq('id', legacyZoneId)
                    .maybeSingle();

                if (zoneResponse != null) {
                  legacyZone = Zone.fromJson(zoneResponse);
                  // Add to _allZones to avoid refetching
                  _allZones.add(legacyZone);
                }
              } catch (e) {
                // Ignore error, keep as Unknown Zone
              }
            }

            if (legacyZone.name != 'Unknown Zone') {
              riderZones.add({
                'id': 'legacy_${legacyZoneId}', // Temporary ID
                'rider_id': riderId,
                'zone_id': legacyZoneId,
                'is_primary': true, // Assume legacy zone is primary
                'created_at': DateTime.now().toIso8601String(),
                'zones': legacyZone.toJson(),
              });
            }
          } catch (e) {
            print('Error mapping legacy zone: $e');
          }
        }

        rider['assigned_zones'] = riderZones;
      }

      setState(() {
        _riders = riders;
        _allZones = zones;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading data: $e');
      setState(() {
        _isLoading = false;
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

  List<Map<String, dynamic>> get _filteredRiders {
    if (_searchQuery.isEmpty) return _riders;

    return _riders.where((rider) {
      final name = (rider['full_name'] ?? '').toString().toLowerCase();
      final phone = (rider['phone'] ?? '').toString().toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || phone.contains(query);
    }).toList();
  }

  Future<void> _showZoneManagementDialog(Map<String, dynamic> rider) async {
    final riderId = rider['rider_id'];
    if (riderId == null) return;

    final assignedZones = List<Map<String, dynamic>>.from(
      rider['assigned_zones'] ?? [],
    );

    await showDialog(
      context: context,
      builder: (context) => _ZoneManagementDialog(
        rider: rider,
        assignedZones: assignedZones,
        allZones: _allZones,
        onZoneChanged: (zoneId) async {
          // Remove all existing zones first
          for (var zone in assignedZones) {
            await _supabaseService.removeZoneFromRider(
              riderId,
              zone['zone_id'],
            );
          }
          // Assign new zone as primary
          await _supabaseService.assignZoneToRider(
            riderId,
            zoneId,
            isPrimary: true,
          );
          await _loadData();
        },
        onZoneRemoved: () async {
          // Remove all existing zones
          for (var zone in assignedZones) {
            await _supabaseService.removeZoneFromRider(
              riderId,
              zone['zone_id'],
            );
          }
          await _loadData();
        },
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
                  // Header
                  _buildHeader(),
                  const SizedBox(height: 24),

                  // Search Bar
                  _buildSearchBar(),
                  const SizedBox(height: 24),

                  // Riders List
                  _buildRidersList(),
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
              'จัดการโซนไรเดอร์',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'กำหนดโซนการทำงานให้กับไรเดอร์ (พบ ${_filteredRiders.length} คน)',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        IconButton(
          onPressed: _loadData,
          icon: Icon(Icons.refresh_rounded, color: _primaryColor),
          tooltip: 'รีเฟรชข้อมูล',
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'ค้นหาไรเดอร์ด้วยชื่อหรือเบอร์โทร...',
          hintStyle: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          prefixIcon: Icon(Icons.search_rounded, color: _primaryColor),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildRidersList() {
    if (_filteredRiders.isEmpty) {
      return Container(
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
                Icons.delivery_dining_outlined,
                size: 32,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'ไม่พบไรเดอร์',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ลองเปลี่ยนเงื่อนไขการค้นหา',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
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
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _filteredRiders.length,
        separatorBuilder: (context, index) =>
            Divider(height: 1, color: _primaryColor.withValues(alpha: 0.1)),
        itemBuilder: (context, index) {
          return _buildRiderItem(_filteredRiders[index]);
        },
      ),
    );
  }

  Widget _buildRiderItem(Map<String, dynamic> rider) {
    final riderName = rider['full_name'] ?? 'ไม่ระบุชื่อ';
    final phone = rider['phone'] ?? 'ไม่ระบุเบอร์โทร';
    final assignedZones = List<Map<String, dynamic>>.from(
      rider['assigned_zones'] ?? [],
    );

    // For single zone mode, we take the first one or null
    final currentZoneAssignment = assignedZones.isNotEmpty
        ? assignedZones.first
        : null;
    final currentZone = currentZoneAssignment != null
        ? currentZoneAssignment['zones']
        : null;

    return ListTile(
      contentPadding: const EdgeInsets.all(16),
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: _primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          Icons.delivery_dining_rounded,
          color: _primaryColor,
          size: 24,
        ),
      ),
      title: Text(
        riderName,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(phone),
          const SizedBox(height: 8),
          if (currentZone != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _primaryColor.withValues(alpha: 0.3)),
              ),
              child: Text(
                zoneDataToString(currentZone), // Helper needed or inline
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _primaryColor,
                ),
              ),
            )
          else
            Text(
              'ยังไม่ได้กำหนดโซน',
              style: TextStyle(
                fontSize: 12,
                color: Colors.orange.shade700,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
      trailing: ElevatedButton.icon(
        onPressed: () => _showZoneManagementDialog(rider),
        icon: const Icon(Icons.edit_location_alt, size: 18),
        label: const Text('จัดการโซน'),
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  String zoneDataToString(Map<String, dynamic> zone) {
    return '${zone['name'] ?? ''} (${zone['province'] ?? ''})';
  }
}

// Zone Management Dialog
class _ZoneManagementDialog extends StatefulWidget {
  final Map<String, dynamic> rider;
  final List<Map<String, dynamic>> assignedZones;
  final List<Zone> allZones;
  final Function(String zoneId) onZoneChanged;
  final Function() onZoneRemoved;

  const _ZoneManagementDialog({
    required this.rider,
    required this.assignedZones,
    required this.allZones,
    required this.onZoneChanged,
    required this.onZoneRemoved,
  });

  @override
  State<_ZoneManagementDialog> createState() => _ZoneManagementDialogState();
}

class _ZoneManagementDialogState extends State<_ZoneManagementDialog> {
  final Color _primaryColor = const Color(0xFF0BC514);
  bool _isProcessing = false;

  Map<String, dynamic>? get _currentAssignment {
    if (widget.assignedZones.isEmpty) return null;
    return widget.assignedZones.first;
  }

  List<Zone> get _availableZones {
    // Show all zones except the currently assigned one (if any)
    // Actually for "Change Zone", we want to show ALL zones, but maybe visually mark the current one?
    // But logic-wise, we just list options.
    return widget.allZones;
  }

  Future<void> _changeZone(String zoneId) async {
    setState(() {
      _isProcessing = true;
    });

    try {
      await widget.onZoneChanged(zoneId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('เปลี่ยนโซนเรียบร้อยแล้ว'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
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
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _removeCurrentZone() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      await widget.onZoneRemoved();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ลบโซนเรียบร้อยแล้ว'),
            backgroundColor: Colors.orange,
          ),
        );
        Navigator.of(context).pop();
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
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final riderName = widget.rider['full_name'] ?? 'ไม่ระบุชื่อ';
    final currentAssignment = _currentAssignment;
    final currentZone = currentAssignment?['zones'];

    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.edit_location_alt, color: _primaryColor),
          const SizedBox(width: 12),
          Expanded(child: Text('จัดการโซน: $riderName')),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: _isProcessing
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('กำลังดำเนินการ...'),
                  ],
                ),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Current Zone
                    Text(
                      'โซนปัจจุบัน',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (currentZone == null)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Colors.orange.shade700,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(child: Text('ยังไม่ได้กำหนดโซน')),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _primaryColor),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.location_on, color: _primaryColor),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    currentZone['name'] ?? '',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    '${currentZone['province']} ${currentZone['district'] ?? ''}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: _removeCurrentZone,
                              icon: const Icon(Icons.delete_outline),
                              color: Colors.red,
                              tooltip: 'นำออกจากโซน',
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 24),

                    // Change Zone List
                    Text(
                      currentZone == null ? 'เลือกโซน' : 'เปลี่ยนโซน',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 300, // Limit height for list
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade200),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.separated(
                        itemCount: _availableZones.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final zone = _availableZones[index];
                          final isCurrent =
                              currentZone != null &&
                              zone.id == _currentAssignment!['zone_id'];

                          if (isCurrent)
                            return const SizedBox.shrink(); // Don't show current zone in list

                          return ListTile(
                            title: Text(zone.name),
                            subtitle: Text(
                              '${zone.province} ${zone.district ?? ''}',
                            ),
                            trailing: OutlinedButton(
                              onPressed: () => _changeZone(zone.id),
                              child: const Text('เลือก'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _primaryColor,
                                side: BorderSide(color: _primaryColor),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: _isProcessing ? null : () => Navigator.of(context).pop(),
          child: const Text('ปิด'),
        ),
      ],
    );
  }
}
