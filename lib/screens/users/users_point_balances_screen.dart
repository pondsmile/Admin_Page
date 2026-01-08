import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../widgets/pagination_widget.dart';

class UsersPointBalancesScreen extends StatefulWidget {
  const UsersPointBalancesScreen({super.key});

  @override
  State<UsersPointBalancesScreen> createState() =>
      _UsersPointBalancesScreenState();
}

enum SortOption {
  availablePointsDesc,
  availablePointsAsc,
  totalPointsDesc,
  totalPointsAsc,
  lastActivityDesc,
  lastActivityAsc,
  nameAsc,
  nameDesc,
}

class _UsersPointBalancesScreenState extends State<UsersPointBalancesScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _pointBalances = [];
  List<Map<String, dynamic>> _allPointBalances = [];
  bool _isLoading = true;
  String _searchQuery = '';
  SortOption _sortOption = SortOption.availablePointsDesc;

  // Pagination variables
  int _currentPage = 1;
  int _itemsPerPage = 10;
  int _totalItems = 0;
  final List<int> _itemsPerPageOptions =
      PaginationService.defaultItemsPerPageOptions;

  @override
  void initState() {
    super.initState();
    _loadPointBalances();
  }

  Future<void> _loadPointBalances() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // ดึงข้อมูลทั้งหมดจาก VIEW โดยใช้ pagination เพื่อให้ได้ข้อมูลครบ
      List<Map<String, dynamic>> allData = [];
      int page = 0;
      int pageSize = 1000;
      bool hasMore = true;

      while (hasMore) {
        final response = await _supabaseService.client
            .from('users_point_balances')
            .select('*')
            .range(page * pageSize, (page + 1) * pageSize - 1);

        final pageData = List<Map<String, dynamic>>.from(response);
        allData.addAll(pageData);

        // ถ้าได้ข้อมูลน้อยกว่า pageSize แสดงว่าเป็นหน้าสุดท้าย
        if (pageData.length < pageSize) {
          hasMore = false;
        } else {
          page++;
        }
      }

      // Debug: แสดงจำนวนข้อมูลที่ได้
      print('Loaded ${allData.length} point balances from view');

      setState(() {
        _allPointBalances = allData;
        _totalItems = allData.length;
        _isLoading = false;
      });

      _applyFilters();
    } catch (e, stackTrace) {
      print('Error loading point balances: $e');
      print('Stack trace: $stackTrace');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _applyFilters() {
    var filtered = _allPointBalances.where((balance) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          (balance['full_name'] ?? '').toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );
      return matchesSearch;
    }).toList();

    // เรียงข้อมูลตามที่เลือก
    filtered = _sortData(filtered);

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
      _pointBalances = filtered.sublist(
        startIndex,
        endIndex > totalFilteredItems ? totalFilteredItems : endIndex,
      );
    });
  }

  int _parseToInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    final parsed = int.tryParse(value.toString()) ?? 0;
    return parsed;
  }

  List<Map<String, dynamic>> _sortData(List<Map<String, dynamic>> data) {
    final sorted = List<Map<String, dynamic>>.from(data);

    switch (_sortOption) {
      case SortOption.availablePointsDesc:
        sorted.sort((a, b) {
          final aPoints = _parseToInt(a['available_points']);
          final bPoints = _parseToInt(b['available_points']);
          if (aPoints != bPoints) {
            return bPoints.compareTo(aPoints);
          }
          // ถ้าแต้มเท่ากัน ให้เรียงตามชื่อ
          final aName = (a['full_name'] ?? '').toString();
          final bName = (b['full_name'] ?? '').toString();
          return aName.compareTo(bName);
        });
        break;
      case SortOption.availablePointsAsc:
        sorted.sort((a, b) {
          final aPoints = _parseToInt(a['available_points']);
          final bPoints = _parseToInt(b['available_points']);
          if (aPoints != bPoints) {
            return aPoints.compareTo(bPoints);
          }
          // ถ้าแต้มเท่ากัน ให้เรียงตามชื่อ
          final aName = (a['full_name'] ?? '').toString();
          final bName = (b['full_name'] ?? '').toString();
          return aName.compareTo(bName);
        });
        break;
      case SortOption.totalPointsDesc:
        sorted.sort((a, b) {
          final aPoints = _parseToInt(a['total_points_all_time']);
          final bPoints = _parseToInt(b['total_points_all_time']);
          if (aPoints != bPoints) {
            return bPoints.compareTo(aPoints);
          }
          // ถ้าแต้มเท่ากัน ให้เรียงตามชื่อ
          final aName = (a['full_name'] ?? '').toString();
          final bName = (b['full_name'] ?? '').toString();
          return aName.compareTo(bName);
        });
        break;
      case SortOption.totalPointsAsc:
        sorted.sort((a, b) {
          final aPoints = _parseToInt(a['total_points_all_time']);
          final bPoints = _parseToInt(b['total_points_all_time']);
          if (aPoints != bPoints) {
            return aPoints.compareTo(bPoints);
          }
          // ถ้าแต้มเท่ากัน ให้เรียงตามชื่อ
          final aName = (a['full_name'] ?? '').toString();
          final bName = (b['full_name'] ?? '').toString();
          return aName.compareTo(bName);
        });
        break;
      case SortOption.lastActivityDesc:
        sorted.sort((a, b) {
          final aDate = a['last_activity_at'];
          final bDate = b['last_activity_at'];
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          try {
            final aDateTime = aDate is DateTime
                ? aDate
                : DateTime.parse(aDate.toString());
            final bDateTime = bDate is DateTime
                ? bDate
                : DateTime.parse(bDate.toString());
            return bDateTime.compareTo(aDateTime);
          } catch (_) {
            return 0;
          }
        });
        break;
      case SortOption.lastActivityAsc:
        sorted.sort((a, b) {
          final aDate = a['last_activity_at'];
          final bDate = b['last_activity_at'];
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          try {
            final aDateTime = aDate is DateTime
                ? aDate
                : DateTime.parse(aDate.toString());
            final bDateTime = bDate is DateTime
                ? bDate
                : DateTime.parse(bDate.toString());
            return aDateTime.compareTo(bDateTime);
          } catch (_) {
            return 0;
          }
        });
        break;
      case SortOption.nameAsc:
        sorted.sort((a, b) {
          final aName = (a['full_name'] ?? '').toString();
          final bName = (b['full_name'] ?? '').toString();
          return aName.compareTo(bName);
        });
        break;
      case SortOption.nameDesc:
        sorted.sort((a, b) {
          final aName = (a['full_name'] ?? '').toString();
          final bName = (b['full_name'] ?? '').toString();
          return bName.compareTo(aName);
        });
        break;
    }

    return sorted;
  }

  String _getSortOptionLabel(SortOption option) {
    switch (option) {
      case SortOption.availablePointsDesc:
        return 'แต้มพร้อมใช้: มาก → น้อย';
      case SortOption.availablePointsAsc:
        return 'แต้มพร้อมใช้: น้อย → มาก';
      case SortOption.totalPointsDesc:
        return 'แต้มทั้งหมด: มาก → น้อย';
      case SortOption.totalPointsAsc:
        return 'แต้มทั้งหมด: น้อย → มาก';
      case SortOption.lastActivityDesc:
        return 'อัปเดตล่าสุด: ใหม่ → เก่า';
      case SortOption.lastActivityAsc:
        return 'อัปเดตล่าสุด: เก่า → ใหม่';
      case SortOption.nameAsc:
        return 'ชื่อ: ก → ฮ';
      case SortOption.nameDesc:
        return 'ชื่อ: ฮ → ก';
    }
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
      _currentPage = 1;
    });
    _applyFilters();
  }

  String _formatDate(dynamic value) {
    if (value == null) return '-';
    try {
      final date = value is DateTime ? value : DateTime.parse(value.toString());
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '-';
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
              'จำนวนสะสมแต้มผู้ใช้',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'ตรวจสอบจำนวนสะสมแต้มของผู้ใช้ทั้งหมดในระบบ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        IconButton(
          onPressed: _loadPointBalances,
          icon: Icon(Icons.refresh_rounded, color: _primaryColor),
          tooltip: 'รีเฟรชข้อมูล',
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
            // Search Bar and Sort
            Row(
              children: [
                Expanded(child: _buildSearchBar()),
                const SizedBox(width: 16),
                _buildSortDropdown(),
              ],
            ),
            const SizedBox(height: 24),

            // Point Balances List
            _buildPointBalancesList(),

            // Pagination Widget
            if (!_isLoading && _pointBalances.isNotEmpty)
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

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'ค้นหาชื่อผู้ใช้...',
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
            _currentPage = 1;
          });
          _applyFilters();
        },
      ),
    );
  }

  Widget _buildSortDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
      ),
      child: DropdownButton<SortOption>(
        value: _sortOption,
        underline: Container(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        icon: Icon(Icons.sort_rounded, color: _primaryColor),
        items: SortOption.values.map((option) {
          return DropdownMenuItem<SortOption>(
            value: option,
            child: Text(
              _getSortOptionLabel(option),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            setState(() {
              _sortOption = value;
              _currentPage = 1;
            });
            _applyFilters();
          }
        },
      ),
    );
  }

  Widget _buildPointBalancesList() {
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

    if (_pointBalances.isEmpty) {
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
              child: Icon(Icons.stars_outlined, size: 32, color: _primaryColor),
            ),
            const SizedBox(height: 16),
            Text(
              'ไม่พบข้อมูลแต้ม',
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

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _pointBalances.length,
      itemBuilder: (context, index) {
        return _buildPointBalanceItem(context, _pointBalances[index]);
      },
    );
  }

  Widget _buildPointBalanceItem(
    BuildContext context,
    Map<String, dynamic> balance,
  ) {
    final userName = balance['full_name'] ?? 'ไม่ระบุชื่อ';
    final availablePoints = _parseToInt(balance['available_points']);
    final totalPoints = _parseToInt(balance['total_points_all_time']);
    final lastActivity = balance['last_activity_at'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.stars_rounded, color: _primaryColor, size: 24),
            ),
            const SizedBox(width: 16),
            // User Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userName,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _primaryColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.stars_rounded,
                              size: 14,
                              color: _primaryColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'แต้มพร้อมใช้: ${availablePoints.toString()}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: _primaryColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.blue.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          'แต้มทั้งหมด: ${totalPoints.toString()}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Colors.blue,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ),
                    ],
                  ),
                  if (lastActivity != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'อัปเดตล่าสุด: ${_formatDate(lastActivity)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
