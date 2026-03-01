import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../services/zone_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/pagination_widget.dart';
import 'store_detail_screen.dart';
import 'store_edit_screen.dart';

class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key});

  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _stores = [];
  List<Map<String, dynamic>> _allStores = [];
  bool _isLoading = true;
  String _selectedOpenStatus = 'open';
  String _searchQuery = '';
  String? _selectedZoneId; // null = All Zones for Super Admin

  // Pagination variables
  int _currentPage = 1;
  int _itemsPerPage = 10;
  int _totalItems = 0;
  final List<int> _itemsPerPageOptions =
      PaginationService.defaultItemsPerPageOptions;

  @override
  void initState() {
    super.initState();
    _loadStores();

    // Listen to zone changes
    ZoneService.selectedZoneNotifier.addListener(_onZoneChanged);
  }

  void _onZoneChanged() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedZoneId = prefs.getString('selected_zone_id');

    setState(() {
      _currentPage = 1; // Reset to first page when zone changes
    });
    _loadStores();
  }

  @override
  void dispose() {
    ZoneService.selectedZoneNotifier.removeListener(_onZoneChanged);
    super.dispose();
  }

  Future<void> _loadStores() async {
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

      final stores = await _supabaseService.getStores(zoneId: _selectedZoneId);
      final totalCount = await _supabaseService.getStoresCount();

      setState(() {
        _allStores = stores;
        _totalItems = totalCount;
        _isLoading = false;
      });

      _applyFilters();
    } catch (e) {
      print('Error loading stores: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    final filtered = _allStores.where((store) {
      final matchesOpenStatus =
          _selectedOpenStatus == 'all' ||
          (_selectedOpenStatus == 'open' && (store['is_open'] ?? false)) ||
          (_selectedOpenStatus == 'closed' && !(store['is_open'] ?? false));
      final matchesSearch =
          _searchQuery.isEmpty ||
          (store['name'] ?? '').toString().contains(_searchQuery) ||
          (store['address'] ?? '').toString().contains(_searchQuery);
      return matchesOpenStatus && matchesSearch;
    }).toList();

    final totalFilteredItems = filtered.length;
    final totalPages = PaginationService.calculateTotalPages(
      totalFilteredItems,
      _itemsPerPage,
    );

    // ปรับหน้าปัจจุบันถ้าอยู่นอกขอบเขต
    if (_currentPage > totalPages && totalPages > 0) {
      _currentPage = totalPages;
    }

    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;

    setState(() {
      _totalItems = totalFilteredItems;
      _stores = filtered.sublist(
        startIndex,
        endIndex > totalFilteredItems ? totalFilteredItems : endIndex,
      );
    });
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
    _applyFilters();
  }

  void _onItemsPerPageChanged(int itemsPerPage) {
    setState(() {
      _itemsPerPage = itemsPerPage;
      _currentPage = 1; // กลับไปหน้าแรกเมื่อเปลี่ยนจำนวนรายการต่อหน้า
    });
    _applyFilters();
  }

  Future<void> _toggleStoreOpenStatus(Map<String, dynamic> store) async {
    try {
      final currentStatus = store['is_open'] ?? false;
      final newStatus = !currentStatus;

      await _supabaseService.updateStoreStatus(store['id'], {
        'is_open': newStatus,
      });

      // อัปเดตข้อมูลในรายการ
      store['is_open'] = newStatus;

      // รีเฟรชข้อมูล
      _applyFilters();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newStatus
                  ? 'เปิดร้านค้าเรียบร้อยแล้ว'
                  : 'ปิดร้านค้าเรียบร้อยแล้ว',
            ),
            backgroundColor: _primaryColor,
          ),
        );
      }
    } catch (e) {
      print('Error toggling store open status: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการเปลี่ยนสถานะร้านค้า'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'active':
        return 'เปิด';
      case 'inactive':
        return 'ปิด';
      case 'suspended':
        return 'ระงับ';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active':
        return _primaryColor;
      case 'inactive':
        return Theme.of(context).colorScheme.onSurfaceVariant;
      case 'suspended':
        return Theme.of(context).colorScheme.error;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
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
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Section
                  _buildHeader(),
                  const SizedBox(height: 32),

                  // Content
                  _buildContent(),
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
              'จัดการร้านค้า',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'จัดการข้อมูลร้านค้าทั้งหมดในระบบ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            // Zone Selector
            // Zone Selector Removed
            const SizedBox(width: 12),
            const SizedBox(width: 12),
            IconButton(
              onPressed: _loadStores,
              icon: Icon(Icons.refresh_rounded, color: _primaryColor),
              tooltip: 'รีเฟรชข้อมูล',
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Add new store
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('เพิ่มร้านค้า'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Theme.of(context).colorScheme.surface,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContent() {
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
          children: [
            // Search and Filter
            _buildSearchAndFilter(),
            const SizedBox(height: 24),

            // Stores List
            _buildStoresList(),

            // Pagination Widget
            if (!_isLoading && _stores.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: PaginationWidget(
                  currentPage: _currentPage,
                  totalPages: PaginationService.calculateTotalPages(
                    _totalItems,
                    _itemsPerPage,
                  ),
                  totalItems: _totalItems,
                  itemsPerPage: _itemsPerPage,
                  itemsPerPageOptions: _itemsPerPageOptions,
                  onPageChanged: _onPageChanged,
                  onItemsPerPageChanged: _onItemsPerPageChanged,
                  isLoading: _isLoading,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Column(
      children: [
        // Search Bar
        Container(
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
          ),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'ค้นหาร้านค้า...',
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
                _currentPage = 1; // กลับไปหน้าแรกเมื่อค้นหา
              });
              _applyFilters();
            },
          ),
        ),
        const SizedBox(height: 16),
        // Filter Row
        Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
              ),
              child: DropdownButton<String>(
                value: _selectedOpenStatus,
                underline: Container(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                items: const [
                  DropdownMenuItem(
                    value: 'all',
                    child: Text('ร้านเปิด/ปิดทั้งหมด'),
                  ),
                  DropdownMenuItem(value: 'open', child: Text('ร้านเปิด')),
                  DropdownMenuItem(value: 'closed', child: Text('ร้านปิด')),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedOpenStatus = value!;
                    _currentPage = 1; // กลับไปหน้าแรกเมื่อเปลี่ยนสถานะ
                  });
                  _applyFilters();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStoresList() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('กำลังโหลดข้อมูล...'),
          ],
        ),
      );
    }

    if (_stores.isEmpty) {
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
              child: Icon(Icons.store_outlined, size: 32, color: _primaryColor),
            ),
            const SizedBox(height: 16),
            Text(
              'ไม่พบร้านค้า',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ลองเปลี่ยนเงื่อนไขการค้นหาหรือเพิ่มร้านค้าใหม่',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _stores.length,
      itemBuilder: (context, index) {
        return _buildStoreItem(context, _stores[index]);
      },
    );
  }

  Widget _buildStoreItem(BuildContext context, Map<String, dynamic> store) {
    final storeId = store['id'] ?? '';
    final storeName = store['name'] ?? 'ไม่ระบุชื่อ';
    final address = store['address'] ?? 'ไม่ระบุที่อยู่';
    final logoUrl = store['logo_url'];
    final createdAt = store['created_at'] != null
        ? DateTime.parse(store['created_at'])
        : DateTime.now();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: _primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: logoUrl != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    logoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.store_rounded,
                        color: _primaryColor,
                        size: 24,
                      );
                    },
                  ),
                )
              : Icon(Icons.store_rounded, color: _primaryColor, size: 24),
        ),
        title: Text(
          storeName,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              address,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (store['phone_number'] != null) ...[
              const SizedBox(height: 4),
              Text(
                'เบอร์โทร: ${store['phone_number']}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
            if (store['users'] != null) ...[
              const SizedBox(height: 4),
              Text(
                'เจ้าของ: ${store['users']['full_name'] ?? 'ไม่ระบุชื่อ'}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'วันที่สมัคร: ${createdAt.add(const Duration(hours: 7)).day}/${createdAt.add(const Duration(hours: 7)).month}/${createdAt.add(const Duration(hours: 7)).year}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Edit Button
            IconButton(
              onPressed: () async {
                final result = await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => StoreEditScreen(store: store),
                  ),
                );

                // ถ้าบันทึกสำเร็จ ให้รีเฟรชข้อมูล
                if (result == true) {
                  _loadStores();
                }
              },
              icon: Icon(Icons.edit_rounded, color: _primaryColor),
              tooltip: 'แก้ไขข้อมูลร้านค้า',
            ),
            const SizedBox(width: 8),
            // Store Open/Close Switch
            Switch(
              value: store['is_open'] ?? false,
              onChanged: (value) async {
                await _toggleStoreOpenStatus(store);
              },
              activeColor: _primaryColor,
              activeTrackColor: _primaryColor.withValues(alpha: 0.3),
              inactiveThumbColor: Theme.of(
                context,
              ).colorScheme.onSurfaceVariant,
              inactiveTrackColor: Theme.of(
                context,
              ).colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
            ),
          ],
        ),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => StoreDetailScreen(store: store),
            ),
          );
          // รีเฟรชข้อมูลหลังจากกลับมาจากหน้าจอรายละเอียด
          _loadStores();
        },
      ),
    );
  }
}
