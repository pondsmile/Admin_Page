import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'dart:developer' as developer;

/// Model class representing a zone
class Zone {
  final String id;
  final String name;
  final String code;
  final String province;
  final String? district;
  final bool isActive;

  Zone({
    required this.id,
    required this.name,
    required this.code,
    required this.province,
    this.district,
    required this.isActive,
  });

  factory Zone.fromJson(Map<String, dynamic> json) {
    return Zone(
      id: json['id'] as String,
      name: json['name'] as String,
      code: json['code'] as String,
      province: json['province'] as String,
      district: json['district'] as String?,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'province': province,
      'district': district,
      'is_active': isActive,
    };
  }

  @override
  String toString() => '$name ($code)';
}

/// Model class representing admin zone permissions
class AdminZonePermission {
  final String adminId;
  final String zoneId;
  final bool canView;
  final bool canEdit;
  final bool canManageStores;
  final bool canManageRiders;
  final bool canManageOrders;

  AdminZonePermission({
    required this.adminId,
    required this.zoneId,
    this.canView = true,
    this.canEdit = true,
    this.canManageStores = true,
    this.canManageRiders = true,
    this.canManageOrders = true,
  });

  factory AdminZonePermission.fromJson(Map<String, dynamic> json) {
    return AdminZonePermission(
      adminId: json['admin_id'] as String,
      zoneId: json['zone_id'] as String,
      canView: json['can_view'] as bool? ?? true,
      canEdit: json['can_edit'] as bool? ?? true,
      canManageStores: json['can_manage_stores'] as bool? ?? true,
      canManageRiders: json['can_manage_riders'] as bool? ?? true,
      canManageOrders: json['can_manage_orders'] as bool? ?? true,
    );
  }
}

/// Service class for managing zone-related operations
class ZoneService {
  final SupabaseClient _client = Supabase.instance.client;

  // Cache for zones and permissions
  List<Zone>? _cachedZones;
  Map<String, List<AdminZonePermission>>? _cachedPermissions;
  bool? _isSuperAdminCache;
  String? _cachedAdminId;

  // ValueNotifier to broadcast zone changes to all listeners
  static final ValueNotifier<String?> selectedZoneNotifier =
      ValueNotifier<String?>(null);

  /// Check if the current user is a Super Admin
  Future<bool> isSuperAdmin() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return false;

      // Return cached value if available for same user
      if (_cachedAdminId == user.id && _isSuperAdminCache != null) {
        return _isSuperAdminCache!;
      }

      // Check users table for is_super_admin flag
      final userData = await _client
          .from('users')
          .select('is_super_admin')
          .eq('id', user.id)
          .maybeSingle();

      if (userData != null && userData['is_super_admin'] == true) {
        _isSuperAdminCache = true;
        _cachedAdminId = user.id;
        developer.log('User is Super Admin (flag)', name: 'ZoneService');
        return true;
      }

      // Check if admin has no zone assignments (alternative Super Admin detection)
      final adminZones = await _client
          .from('admin_zones')
          .select('id')
          .eq('admin_id', user.id)
          .limit(1);

      final isSuperAdmin = adminZones.isEmpty;
      _isSuperAdminCache = isSuperAdmin;
      _cachedAdminId = user.id;

      developer.log(
        'User is ${isSuperAdmin ? 'Super Admin (no zones)' : 'Regular Admin'}',
        name: 'ZoneService',
      );

      return isSuperAdmin;
    } catch (e) {
      developer.log(
        'Error checking Super Admin status: $e',
        name: 'ZoneService',
      );
      return false;
    }
  }

  /// Get all zones (for Super Admin)
  Future<List<Zone>> getAllZones() async {
    try {
      // Return cached zones if available
      if (_cachedZones != null) {
        return _cachedZones!;
      }

      final response = await _client
          .from('zones')
          .select()
          .eq('is_active', true)
          .order('name');

      final zones = (response as List)
          .map((json) => Zone.fromJson(json as Map<String, dynamic>))
          .toList();

      _cachedZones = zones;
      developer.log('Fetched ${zones.length} zones', name: 'ZoneService');

      return zones;
    } catch (e) {
      developer.log('Error fetching all zones: $e', name: 'ZoneService');
      return [];
    }
  }

  /// Get zones assigned to the current admin
  Future<List<Zone>> getAdminZones() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        developer.log('No authenticated user', name: 'ZoneService');
        return [];
      }

      // If Super Admin, return all zones
      if (await isSuperAdmin()) {
        return await getAllZones();
      }

      // Fetch zones assigned to this admin
      final response = await _client
          .from('admin_zones')
          .select('zone_id, zones!inner(*)')
          .eq('admin_id', user.id)
          .eq('zones.is_active', true);

      final zones = (response as List).map((item) {
        final zoneData = item['zones'] as Map<String, dynamic>;
        return Zone.fromJson(zoneData);
      }).toList();

      developer.log(
        'Fetched ${zones.length} zones for admin ${user.id}',
        name: 'ZoneService',
      );

      return zones;
    } catch (e) {
      developer.log('Error fetching admin zones: $e', name: 'ZoneService');
      return [];
    }
  }

  /// Get admin's permissions for a specific zone
  Future<AdminZonePermission?> getAdminZonePermissions(String zoneId) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return null;

      // If Super Admin, return full permissions
      if (await isSuperAdmin()) {
        return AdminZonePermission(
          adminId: user.id,
          zoneId: zoneId,
          canView: true,
          canEdit: true,
          canManageStores: true,
          canManageRiders: true,
          canManageOrders: true,
        );
      }

      // Check cache
      if (_cachedPermissions != null &&
          _cachedPermissions!.containsKey(user.id)) {
        final permissions = _cachedPermissions![user.id]!
            .where((p) => p.zoneId == zoneId)
            .firstOrNull;
        if (permissions != null) return permissions;
      }

      // Fetch from database
      final response = await _client
          .from('admin_zones')
          .select()
          .eq('admin_id', user.id)
          .eq('zone_id', zoneId)
          .maybeSingle();

      if (response == null) return null;

      return AdminZonePermission.fromJson(response);
    } catch (e) {
      developer.log('Error fetching zone permissions: $e', name: 'ZoneService');
      return null;
    }
  }

  /// Check if admin has access to a specific zone
  Future<bool> hasAccessToZone(String zoneId) async {
    try {
      // Super Admin has access to all zones
      if (await isSuperAdmin()) {
        return true;
      }

      final permissions = await getAdminZonePermissions(zoneId);
      return permissions?.canView ?? false;
    } catch (e) {
      developer.log('Error checking zone access: $e', name: 'ZoneService');
      return false;
    }
  }

  /// Get zone by ID
  Future<Zone?> getZoneById(String zoneId) async {
    try {
      final response = await _client
          .from('zones')
          .select()
          .eq('id', zoneId)
          .maybeSingle();

      if (response == null) return null;

      return Zone.fromJson(response);
    } catch (e) {
      developer.log('Error fetching zone by ID: $e', name: 'ZoneService');
      return null;
    }
  }

  /// Clear cached data (call on logout or when zones are updated)
  void clearCache() {
    _cachedZones = null;
    _cachedPermissions = null;
    _isSuperAdminCache = null;
    _cachedAdminId = null;
    developer.log('Zone cache cleared', name: 'ZoneService');
  }
  // --- Admin Management Methods ---

  /// Assign a zone to an admin
  Future<void> assignZoneToAdmin(String adminId, String zoneId) async {
    try {
      // Check if assignment already exists
      final existing = await _client
          .from('admin_zones')
          .select()
          .eq('admin_id', adminId)
          .eq('zone_id', zoneId)
          .maybeSingle();

      if (existing != null) {
        return; // Already assigned
      }

      await _client.from('admin_zones').insert({
        'admin_id': adminId,
        'zone_id': zoneId,
        'can_view': true,
        'can_edit': true,
        'can_manage_stores': true,
        'can_manage_riders': true,
        'can_manage_orders': true,
      });

      // Clear cache for this admin
      _cachedPermissions?.remove(adminId);
    } catch (e) {
      developer.log('Error assigning zone to admin: $e', name: 'ZoneService');
      rethrow;
    }
  }

  /// Remove a zone from an admin
  Future<void> removeZoneFromAdmin(String adminId, String zoneId) async {
    try {
      await _client
          .from('admin_zones')
          .delete()
          .eq('admin_id', adminId)
          .eq('zone_id', zoneId);

      // Clear cache for this admin
      _cachedPermissions?.remove(adminId);
    } catch (e) {
      developer.log('Error removing zone from admin: $e', name: 'ZoneService');
      rethrow;
    }
  }

  /// Get all zones assigned to a specific admin (for management UI)
  Future<List<Zone>> getZonesForAdmin(String adminId) async {
    try {
      final response = await _client
          .from('admin_zones')
          .select('zone_id, zones(*)')
          .eq('admin_id', adminId);

      final zones = <Zone>[];
      for (final item in response) {
        if (item['zones'] != null) {
          zones.add(Zone.fromJson(item['zones']));
        }
      }
      return zones;
    } catch (e) {
      developer.log('Error fetching zones for admin: $e', name: 'ZoneService');
      return [];
    }
  }

  // --- Zone CRUD Methods ---

  /// Create a new zone
  Future<void> createZone(Map<String, dynamic> zoneData) async {
    try {
      await _client.from('zones').insert(zoneData);

      // Clear cache to force reload
      clearCache();

      developer.log('Zone created successfully', name: 'ZoneService');
    } catch (e) {
      developer.log('Error creating zone: $e', name: 'ZoneService');
      rethrow;
    }
  }

  /// Update an existing zone
  Future<void> updateZone(String zoneId, Map<String, dynamic> zoneData) async {
    try {
      await _client.from('zones').update(zoneData).eq('id', zoneId);

      // Clear cache to force reload
      clearCache();

      developer.log('Zone updated successfully', name: 'ZoneService');
    } catch (e) {
      developer.log('Error updating zone: $e', name: 'ZoneService');
      rethrow;
    }
  }

  /// Delete a zone
  Future<void> deleteZone(String zoneId) async {
    try {
      await _client.from('zones').delete().eq('id', zoneId);

      // Clear cache to force reload
      clearCache();

      developer.log('Zone deleted successfully', name: 'ZoneService');
    } catch (e) {
      developer.log('Error deleting zone: $e', name: 'ZoneService');
      rethrow;
    }
  }
}
