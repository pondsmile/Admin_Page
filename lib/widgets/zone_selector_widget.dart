import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/zone_service.dart';
import 'dart:developer' as developer;

typedef OnZoneChanged = void Function(String? zoneId);

class ZoneSelectorWidget extends StatefulWidget {
  final OnZoneChanged onZoneChanged;
  final String? initialZoneId;
  final bool showAllZonesOption;

  const ZoneSelectorWidget({
    super.key,
    required this.onZoneChanged,
    this.initialZoneId,
    this.showAllZonesOption = true,
  });

  @override
  State<ZoneSelectorWidget> createState() => _ZoneSelectorWidgetState();
}

class _ZoneSelectorWidgetState extends State<ZoneSelectorWidget> {
  final ZoneService _zoneService = ZoneService();
  List<Zone> _zones = [];
  String? _selectedZoneId;
  bool _isLoading = true;
  bool _isSuperAdmin = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    if (!_isInitialized) {
      _loadZones();
    }
  }

  Future<void> _loadZones() async {
    // Prevent multiple loads
    if (_isInitialized) return;

    try {
      setState(() {
        _isLoading = true;
      });

      // Check if user is Super Admin
      _isSuperAdmin = await _zoneService.isSuperAdmin();

      // Load zones
      final zones = await _zoneService.getAdminZones();

      // Load saved zone preference
      String? savedZoneId;
      if (widget.initialZoneId != null) {
        savedZoneId = widget.initialZoneId;
      } else {
        final prefs = await SharedPreferences.getInstance();
        savedZoneId = prefs.getString('selected_zone_id');
      }

      String? initialSelection;
      // Set initial selection
      if (_isSuperAdmin && widget.showAllZonesOption) {
        // Super Admin: default to "All Zones" (null)
        initialSelection = savedZoneId;
      } else if (zones.length == 1) {
        // Single zone: auto-select
        initialSelection = zones.first.id;
      } else if (savedZoneId != null && zones.any((z) => z.id == savedZoneId)) {
        // Restore saved selection if valid
        initialSelection = savedZoneId;
      } else if (zones.isNotEmpty) {
        // Default to first zone
        initialSelection = zones.first.id;
      }

      // IMPORTANT: For regular admin, save auto-selected zone to SharedPreferences immediately
      // This ensures other screens (Dashboard, Orders, etc.) can read the correct zone
      if (!_isSuperAdmin &&
          initialSelection != null &&
          initialSelection != savedZoneId) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('selected_zone_id', initialSelection);
        // Also notify global listeners
        ZoneService.selectedZoneNotifier.value = initialSelection;
        developer.log(
          'Auto-saved zone for regular admin: $initialSelection',
          name: 'ZoneSelectorWidget',
        );
      }

      if (mounted) {
        setState(() {
          _zones = zones;
          _selectedZoneId = initialSelection;
          _isLoading = false;
          _isInitialized = true;
        });
      }

      developer.log(
        'Loaded ${zones.length} zones, selected: $_selectedZoneId',
        name: 'ZoneSelectorWidget',
      );

      // Notify parent AFTER state is set (use addPostFrameCallback to avoid rebuild loop)
      // Only notify if the resolved selection differs from what was passed in
      if (_selectedZoneId != widget.initialZoneId) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            widget.onZoneChanged(_selectedZoneId);
          }
        });
      }
    } catch (e) {
      developer.log('Error loading zones: $e', name: 'ZoneSelectorWidget');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isInitialized = true;
        });
      }
    }
  }

  Future<void> _onZoneSelected(String? zoneId) async {
    setState(() {
      _selectedZoneId = zoneId;
    });

    // Save preference
    try {
      final prefs = await SharedPreferences.getInstance();
      if (zoneId != null) {
        await prefs.setString('selected_zone_id', zoneId);
      } else {
        await prefs.remove('selected_zone_id');
      }
    } catch (e) {
      developer.log(
        'Error saving zone preference: $e',
        name: 'ZoneSelectorWidget',
      );
    }

    // Notify all listeners about zone change
    ZoneService.selectedZoneNotifier.value = zoneId;

    // Notify parent
    widget.onZoneChanged(zoneId);

    developer.log('Zone changed to: $zoneId', name: 'ZoneSelectorWidget');
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(
        height: 48,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (_zones.isEmpty) {
      return const SizedBox(
        height: 48,
        child: Center(
          child: Text(
            'ไม่มีโซนที่กำหนด',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ),
      );
    }

    // If not super admin, show text only
    if (!_isSuperAdmin) {
      final zoneName = _zones.isNotEmpty
          ? _zones.map((z) => '${z.name} (${z.code})').join(', ')
          : 'ไม่มีโซนที่กำหนด';

      return Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            const Icon(Icons.location_on, size: 16, color: Color(0xFF0BC514)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                zoneName,
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: _selectedZoneId,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, size: 18),
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
          items: _buildDropdownItems(),
          onChanged: _onZoneSelected,
        ),
      ),
    );
  }

  List<DropdownMenuItem<String?>> _buildDropdownItems() {
    final items = <DropdownMenuItem<String?>>[];

    // Add "All Zones" option for Super Admin
    if (_isSuperAdmin && widget.showAllZonesOption) {
      items.add(
        const DropdownMenuItem<String?>(
          value: null,
          child: Row(
            children: [
              Icon(Icons.public, size: 16),
              SizedBox(width: 8),
              Text('ทุกโซน (All Zones)'),
            ],
          ),
        ),
      );
    }

    // Add individual zones
    for (final zone in _zones) {
      items.add(
        DropdownMenuItem<String?>(
          value: zone.id,
          child: Row(
            children: [
              Icon(Icons.location_on, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${zone.name} (${zone.code})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return items;
  }
}
