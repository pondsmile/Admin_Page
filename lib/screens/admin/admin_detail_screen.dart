import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../services/zone_service.dart';
import '../../widgets/zone_selector_widget.dart';

class AdminDetailScreen extends StatefulWidget {
  final Map<String, dynamic> admin;

  const AdminDetailScreen({super.key, required this.admin});

  @override
  State<AdminDetailScreen> createState() => _AdminDetailScreenState();
}

class _AdminDetailScreenState extends State<AdminDetailScreen> {
  final ZoneService _zoneService = ZoneService();
  final SupabaseService _supabaseService = SupabaseService();

  late bool _isSuperAdmin;
  List<Zone> _assignedZones = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _isSuperAdmin = widget.admin['is_super_admin'] ?? false;
    _loadAssignedZones();
  }

  bool _isCurrentUser() {
    final currentUserId = _supabaseService.currentUser?.id;
    return currentUserId == widget.admin['id'];
  }

  Future<void> _loadAssignedZones() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final zones = await _zoneService.getZonesForAdmin(widget.admin['id']);

      if (mounted) {
        setState(() {
          _assignedZones = zones;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading assigned zones: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleSuperAdmin(bool value) async {
    // Prevent users from disabling their own Super Admin status
    if (_isCurrentUser() && !value) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('คุณไม่สามารถปิด Super Admin ของตัวเองได้'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      // Optimistic update
      setState(() {
        _isSuperAdmin = value;
      });

      await _supabaseService.updateAdminSuperStatus(widget.admin['id'], value);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              value ? 'Promoted to Super Admin' : 'Demoted from Super Admin',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Revert on error
      setState(() {
        _isSuperAdmin = !value;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error updating status: $e')));
      }
    }
  }

  Future<void> _removeZone(Zone zone) async {
    try {
      await _zoneService.removeZoneFromAdmin(widget.admin['id'], zone.id);
      await _loadAssignedZones();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Zone removed successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error removing zone: $e')));
      }
    }
  }

  Future<void> _showAddZoneDialog() async {
    String? selectedZoneId;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Zone Access'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select a zone to assign to this admin:'),
            const SizedBox(height: 16),
            ZoneSelectorWidget(
              showAllZonesOption: false,
              onZoneChanged: (zoneId) {
                selectedZoneId = zoneId;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (selectedZoneId != null) {
                try {
                  await _zoneService.assignZoneToAdmin(
                    widget.admin['id'],
                    selectedZoneId!,
                  );
                  if (context.mounted) {
                    Navigator.pop(context);
                    await _loadAssignedZones();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Zone assigned successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error assigning zone: $e')),
                    );
                  }
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Manage: ${widget.admin['full_name']}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Info Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.blue.withOpacity(0.1),
                      child: const Icon(
                        Icons.person,
                        size: 32,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.admin['full_name'] ?? 'Unknown Name',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      widget.admin['email'] ?? 'No Email',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Super Admin Toggle
            SwitchListTile(
              title: const Text('Super Admin Status'),
              subtitle: Text(
                _isCurrentUser() && _isSuperAdmin
                    ? 'คุณไม่สามารถปิด Super Admin ของตัวเองได้'
                    : 'Super Admins have full access to all zones and features',
              ),
              value: _isSuperAdmin,
              onChanged: (_isCurrentUser() && _isSuperAdmin)
                  ? null // Disable toggle for current user if they are Super Admin
                  : _toggleSuperAdmin,
              secondary: const Icon(Icons.security),
            ),

            const Divider(height: 32),

            // Zone Management
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Assigned Zones',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (!_isSuperAdmin)
                  ElevatedButton.icon(
                    onPressed: _showAddZoneDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Zone'),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            if (_isSuperAdmin)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.purple.withOpacity(0.2)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.purple),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Super Admins automatically have access to ALL zones. Zone assignment is not needed.',
                        style: TextStyle(color: Colors.purple),
                      ),
                    ),
                  ],
                ),
              )
            else if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_assignedZones.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.location_off_outlined,
                      size: 48,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No zones assigned',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _showAddZoneDialog,
                      child: const Text('Assign a Zone'),
                    ),
                  ],
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _assignedZones.length,
                itemBuilder: (context, index) {
                  final zone = _assignedZones[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(
                        Icons.location_on,
                        color: Colors.blue,
                      ),
                      title: Text('${zone.name} (${zone.code})'),
                      subtitle: Text(zone.province),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _removeZone(zone),
                        tooltip: 'Remove access',
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
