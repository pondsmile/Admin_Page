import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../services/zone_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/pagination_widget.dart';
import 'available_riders_screen.dart';
import 'current_rider_assignments_screen.dart';
import 'rider_reports_screen.dart';
import 'rider_review_stats_screen.dart';

class RidersScreen extends StatefulWidget {
  const RidersScreen({super.key});

  @override
  State<RidersScreen> createState() => _RidersScreenState();
}

class _RidersScreenState extends State<RidersScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _riders = [];
  List<Map<String, dynamic>> _allRiders = [];
  bool _isLoading = true;
  String _selectedStatus = 'all';
  String _selectedVerification = 'all';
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
    _loadRiders();

    // Listen to zone changes
    ZoneService.selectedZoneNotifier.addListener(_onZoneChanged);
  }

  void _onZoneChanged() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedZoneId = prefs.getString('selected_zone_id');

    setState(() {
      _currentPage = 1; // Reset to first page when zone changes
    });
    _loadRiders();
  }

  @override
  void dispose() {
    ZoneService.selectedZoneNotifier.removeListener(_onZoneChanged);
    super.dispose();
  }

  Future<void> _loadRiders() async {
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

      final riders = await _supabaseService.getRiders(zoneId: _selectedZoneId);
      final totalCount = await _supabaseService.getRidersCount();

      setState(() {
        _allRiders = riders;
        _totalItems = totalCount;
        _isLoading = false;
      });

      _applyFilters();
    } catch (e) {
      print('Error loading riders: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    final filtered = _allRiders.where((rider) {
      final isActive = rider['is_active'] ?? true;
      final matchesStatus =
          _selectedStatus == 'all' ||
          (_selectedStatus == 'active' && isActive) ||
          (_selectedStatus == 'inactive' && !isActive);
      final matchesVerification =
          _selectedVerification == 'all' ||
          (_selectedVerification == 'verified' &&
              (rider['documents_verified'] ?? false)) ||
          (_selectedVerification == 'unverified' &&
              !(rider['documents_verified'] ?? false));
      final matchesSearch =
          _searchQuery.isEmpty ||
          (rider['full_name'] ?? rider['name'] ?? '')
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          (rider['phone'] ?? '').toString().contains(_searchQuery) ||
          (rider['email'] ?? '').toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ) ||
          (rider['line_id'] ?? '').toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ) ||
          (rider['license_plate'] ?? '').toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );
      return matchesStatus && matchesVerification && matchesSearch;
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
      _riders = filtered.sublist(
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

  // เพิ่มฟังก์ชันอัปเดตสถานะยืนยันเอกสาร
  Future<void> _updateDocumentVerification(
    String riderId,
    bool isVerified,
  ) async {
    try {
      await _supabaseService.updateRiderDocumentVerification(
        riderId,
        isVerified,
      );
      // รีเฟรชข้อมูลหลังจากอัปเดต
      await _loadRiders();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isVerified
                ? 'ยืนยันเอกสารเรียบร้อยแล้ว'
                : 'ยกเลิกการยืนยันเอกสารแล้ว',
          ),
          backgroundColor: isVerified ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      print('Error updating document verification: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาดในการอัปเดต: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // เพิ่มฟังก์ชันอัปเดตสถานะเปิดรับงาน
  Future<void> _updateAvailability(String riderId, bool isAvailable) async {
    try {
      await _supabaseService.updateRiderAvailability(riderId, isAvailable);
      // รีเฟรชข้อมูลหลังจากอัปเดต
      await _loadRiders();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAvailable ? 'เปิดรับงานเรียบร้อยแล้ว' : 'ปิดรับงานเรียบร้อยแล้ว',
          ),
          backgroundColor: isAvailable ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      print('Error updating availability: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาดในการอัปเดต: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _getStatusText(bool isActive) {
    return isActive ? 'เปิดใช้งาน' : 'ปิดใช้งาน';
  }

  Color _getStatusColor(bool isActive) {
    return isActive ? _primaryColor : Colors.red;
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
                  const SizedBox(height: 24),

                  // Summary Cards
                  _buildSummaryCards(),
                  const SizedBox(height: 24),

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
              'จัดการไรเดอร์',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'จัดการข้อมูลไรเดอร์ทั้งหมดในระบบ (พบ $_totalItems คน)',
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
              onPressed: _loadRiders,
              icon: Icon(Icons.refresh_rounded, color: _primaryColor),
              tooltip: 'รีเฟรชข้อมูล',
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AvailableRidersScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.person_search_rounded),
              label: const Text('ดูไรเดอร์ว่าง'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Theme.of(context).colorScheme.surface,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CurrentRiderAssignmentsScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.work_rounded),
              label: const Text('ไรเดอร์กำหลังทำงาน'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Theme.of(context).colorScheme.surface,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RiderReviewStatsScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.analytics_rounded),
              label: const Text('รายงานไรเดอร์'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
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

  Widget _buildSummaryCards() {
    final totalRiders = _allRiders.length;
    final activeRiders = _allRiders
        .where((rider) => rider['is_active'] ?? true)
        .length;
    final verifiedRiders = _allRiders
        .where((rider) => rider['documents_verified'] == true)
        .length;
    final availableRiders = _allRiders
        .where(
          (rider) =>
              (rider['is_active'] ?? true) &&
              (rider['documents_verified'] == true) &&
              (rider['is_available'] ?? false),
        )
        .length;
    final totalEarnings = _allRiders.fold<double>(
      0,
      (sum, rider) => sum + (rider['total_earnings'] ?? 0.0),
    );

    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            'ไรเดอร์ทั้งหมด',
            totalRiders.toString(),
            Icons.people,
            _primaryColor,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildSummaryCard(
            'ไรเดอร์เปิดใช้งาน',
            activeRiders.toString(),
            Icons.check_circle,
            Colors.green,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildSummaryCard(
            'ยืนยันแล้ว',
            verifiedRiders.toString(),
            Icons.verified,
            Colors.blue,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildSummaryCard(
            'ไรเดอร์ว่าง',
            availableRiders.toString(),
            Icons.person_search_rounded,
            Colors.green,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildSummaryCard(
            'รายได้รวม',
            '฿${totalEarnings.toStringAsFixed(2)}',
            Icons.attach_money,
            Colors.orange,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.05),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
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

            // Riders List
            _buildRidersList(),

            // Pagination Widget
            if (!_isLoading && _riders.isNotEmpty)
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
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
          ),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'ค้นหาไรเดอร์...',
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
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
              ),
              child: DropdownButton<String>(
                value: _selectedStatus,
                underline: Container(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('สถานะทั้งหมด')),
                  DropdownMenuItem(value: 'active', child: Text('เปิดใช้งาน')),
                  DropdownMenuItem(value: 'inactive', child: Text('ปิดใช้งาน')),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedStatus = value!;
                    _currentPage = 1; // กลับไปหน้าแรกเมื่อเปลี่ยนสถานะ
                  });
                  _applyFilters();
                },
              ),
            ),
            const SizedBox(width: 12),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
              ),
              child: DropdownButton<String>(
                value: _selectedVerification,
                underline: Container(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                items: const [
                  DropdownMenuItem(
                    value: 'all',
                    child: Text('การยืนยันทั้งหมด'),
                  ),
                  DropdownMenuItem(
                    value: 'verified',
                    child: Text('ยืนยันแล้ว'),
                  ),
                  DropdownMenuItem(
                    value: 'unverified',
                    child: Text('ยังไม่ยืนยัน'),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedVerification = value!;
                    _currentPage = 1; // กลับไปหน้าแรกเมื่อเปลี่ยนสถานะ
                  });
                  _applyFilters();
                },
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _selectedStatus = 'all';
                  _selectedVerification = 'all';
                  _searchQuery = '';
                  _currentPage = 1;
                });
                _applyFilters();
              },
              icon: Icon(Icons.clear_all, color: _primaryColor),
              label: Text(
                'รีเซ็ตฟิลเตอร์',
                style: TextStyle(color: _primaryColor),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRidersList() {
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

    if (_riders.isEmpty) {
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
              'ลองเปลี่ยนเงื่อนไขการค้นหาหรือเพิ่มไรเดอร์ใหม่',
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
      itemCount: _riders.length,
      itemBuilder: (context, index) {
        return _buildRiderItem(context, _riders[index]);
      },
    );
  }

  Widget _buildRiderItem(BuildContext context, Map<String, dynamic> rider) {
    final riderId = rider['rider_id'] ?? '';
    print('Debug: riderId = "$riderId"'); // Debug line
    print('Debug: rider data keys = ${rider.keys.toList()}'); // Debug line
    final riderName = rider['full_name'] ?? rider['name'] ?? 'ไม่ระบุชื่อ';
    final phone = rider['phone'] ?? 'ไม่ระบุเบอร์โทร';
    final email = rider['email'] ?? '';
    final lineId = rider['line_id'] ?? '';
    final vehicle = rider['vehicle_type'] ?? 'มอเตอร์ไซค์';
    final vehicleBrand = rider['vehicle_brand'] ?? '';
    final vehicleModel = rider['vehicle_model'] ?? '';
    final vehicleColor = rider['vehicle_color'] ?? '';
    final licensePlate = rider['license_plate'] ?? '';
    final isActive = rider['is_active'] ?? true;
    final isVerified = rider['documents_verified'] ?? false;
    final totalOrders = rider['total_orders'] ?? 0;
    final totalEarnings = rider['total_earnings'] ?? 0.0;
    final rating = rider['average_rating'] ?? 0.0;
    final createdAt = rider['created_at'] != null
        ? DateTime.parse(rider['created_at'])
        : DateTime.now();
    final avatarUrl = rider['google_picture'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Stack(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: avatarUrl.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        avatarUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            padding: const EdgeInsets.all(12),
                            child: Icon(
                              Icons.delivery_dining_rounded,
                              color: _primaryColor,
                              size: 24,
                            ),
                          );
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            padding: const EdgeInsets.all(12),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _primaryColor,
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.all(12),
                      child: Icon(
                        Icons.delivery_dining_rounded,
                        color: _primaryColor,
                        size: 24,
                      ),
                    ),
            ),
            if (isVerified)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.verified,
                    color: Theme.of(context).colorScheme.surface,
                    size: 12,
                  ),
                ),
              )
            else
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.pending,
                    color: Theme.of(context).colorScheme.surface,
                    size: 12,
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          riderName,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            // ข้อมูลติดต่อ
            Row(
              children: [
                Icon(
                  Icons.phone,
                  size: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  phone,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(width: 16),
                  Icon(
                    Icons.email,
                    size: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    email,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
            if (lineId.isNotEmpty) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(
                    Icons.chat,
                    size: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Line: $lineId',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            // ข้อมูลรถ
            Row(
              children: [
                Icon(
                  Icons.motorcycle,
                  size: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  '$vehicle${vehicleBrand.isNotEmpty ? ' • $vehicleBrand' : ''}${vehicleModel.isNotEmpty ? ' $vehicleModel' : ''}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (licensePlate.isNotEmpty) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(
                    Icons.confirmation_number,
                    size: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'ทะเบียน: $licensePlate',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (vehicleColor.isNotEmpty) ...[
                    const SizedBox(width: 16),
                    Icon(
                      Icons.palette,
                      size: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'สี: $vehicleColor',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 4),
            // สถิติการทำงาน
            Row(
              children: [
                Icon(
                  Icons.local_shipping,
                  size: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  'ออเดอร์: $totalOrders',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.attach_money,
                  size: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  'รายได้: ฿${totalEarnings.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (rating > 0) ...[
                  const SizedBox(width: 16),
                  Icon(Icons.star, size: 12, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text(
                    rating.toStringAsFixed(1),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.amber),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            // วันที่สมัคร
            Text(
              'วันที่สมัคร: ${createdAt.add(const Duration(hours: 7)).day}/${createdAt.add(const Duration(hours: 7)).month}/${createdAt.add(const Duration(hours: 7)).year}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            // สถานะและยืนยันตัวตน
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(isActive).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _getStatusColor(isActive).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    _getStatusText(isActive),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _getStatusColor(isActive),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (isVerified) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified, size: 12, color: Colors.green),
                        const SizedBox(width: 4),
                        Text(
                          'ยืนยันแล้ว',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Colors.green,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.pending, size: 12, color: Colors.orange),
                        const SizedBox(width: 4),
                        Text(
                          'ยังไม่ยืนยัน',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Colors.orange,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (totalOrders > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$totalOrders ออเดอร์',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _primaryColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 16),
            ],
            // สวิตช์ยืนยันเอกสาร
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ยืนยันเอกสาร',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 4),
                Switch(
                  value: isVerified,
                  onChanged: (value) {
                    _updateDocumentVerification(riderId, value);
                  },
                  activeColor: Colors.green,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),
            const SizedBox(width: 16),
            // สวิตช์เปิดรับงาน
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'เปิดรับงาน',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 4),
                Switch(
                  value: rider['is_available'] ?? false,
                  onChanged: (value) {
                    _updateAvailability(riderId, value);
                  },
                  activeColor: _primaryColor,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),
          ],
        ),
        onTap: () {
          // ตรวจสอบว่า riderId ไม่ว่างเปล่า
          if (riderId.isNotEmpty) {
            // นำทางไปยังหน้าแสดงรายงานไรเดอร์
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    RiderReportsScreen(riderId: riderId, riderName: riderName),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'ไม่สามารถดูรายงานได้ เนื่องจากไม่พบข้อมูลไรเดอร์',
                ),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
      ),
    );
  }
}
