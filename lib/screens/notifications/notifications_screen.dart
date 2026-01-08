import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  String _selectedStatus = 'all';
  String _searchQuery = '';
  int _currentPage = 1;
  int _itemsPerPage = 10;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final notifications = await _supabaseService.getNotifications();

      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading notifications: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredNotifications {
    return _notifications.where((notification) {
      final matchesStatus =
          _selectedStatus == 'all' ||
          (_selectedStatus == 'unread' && notification['is_read'] == false) ||
          (_selectedStatus == 'read' && notification['is_read'] == true);
      final matchesSearch =
          _searchQuery.isEmpty ||
          (notification['title'] ?? '').toString().contains(_searchQuery) ||
          (notification['message'] ?? '').toString().contains(_searchQuery);
      return matchesStatus && matchesSearch;
    }).toList();
  }

  List<Map<String, dynamic>> get _paginatedNotifications {
    final sortedNotifications =
        List<Map<String, dynamic>>.from(_filteredNotifications)..sort((a, b) {
          final dateA = DateTime.parse(
            a['created_at'] ?? DateTime.now().toIso8601String(),
          );
          final dateB = DateTime.parse(
            b['created_at'] ?? DateTime.now().toIso8601String(),
          );
          return dateB.compareTo(dateA); // เรียงจากใหม่ไปเก่า
        });

    return PaginationService.getPageItems(
      sortedNotifications,
      _currentPage,
      _itemsPerPage,
    );
  }

  Map<String, dynamic> get _paginationInfo {
    return PaginationService.getPaginationInfo(
      _filteredNotifications.length,
      _currentPage,
      _itemsPerPage,
    );
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'info':
        return Colors.blue;
      case 'warning':
        return Colors.orange;
      case 'error':
        return Colors.red;
      case 'success':
        return _primaryColor;
      default:
        return _primaryColor;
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
              'การแจ้งเตือน',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'จัดการการแจ้งเตือนทั้งหมดในระบบ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              onPressed: _loadNotifications,
              icon: Icon(Icons.refresh_rounded, color: _primaryColor),
              tooltip: 'รีเฟรชข้อมูล',
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Send notification
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('ส่งการแจ้งเตือน'),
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

            // Notifications List
            _buildNotificationsList(),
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
              hintText: 'ค้นหาการแจ้งเตือน...',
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
                value: _selectedStatus,
                underline: Container(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('สถานะทั้งหมด')),
                  DropdownMenuItem(value: 'unread', child: Text('ยังไม่อ่าน')),
                  DropdownMenuItem(value: 'read', child: Text('อ่านแล้ว')),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedStatus = value!;
                  });
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNotificationsList() {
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

    if (_filteredNotifications.isEmpty) {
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
                Icons.notifications_outlined,
                size: 32,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'ไม่พบการแจ้งเตือน',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ลองเปลี่ยนเงื่อนไขการค้นหาหรือส่งการแจ้งเตือนใหม่',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // แสดงข้อมูลการแบ่งหน้า
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'แสดง ${_paginationInfo['startIndex'] + 1}-${_paginationInfo['endIndex']} จาก ${_paginationInfo['totalItems']} รายการ',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                'หน้า ${_currentPage} จาก ${_paginationInfo['totalPages']}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // รายการการแจ้งเตือน
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _paginatedNotifications.length,
          itemBuilder: (context, index) {
            return _buildNotificationItem(
              context,
              _paginatedNotifications[index],
            );
          },
        ),

        // ปุ่มนำทางหน้า
        if (_paginationInfo['totalPages'] > 1) ...[
          const SizedBox(height: 16),
          _buildPaginationControls(),
        ],
      ],
    );
  }

  Widget _buildPaginationControls() {
    final totalPages = _paginationInfo['totalPages'] as int;
    final currentPage = _currentPage;

    // สร้างรายการหมายเลขหน้าที่จะแสดง
    List<int> pageNumbers = [];

    if (totalPages <= 7) {
      // ถ้ามีหน้าไม่เกิน 7 หน้า แสดงทั้งหมด
      pageNumbers = List.generate(totalPages, (index) => index + 1);
    } else {
      // ถ้ามีมากกว่า 7 หน้า แสดงเฉพาะหน้าที่สำคัญ
      if (currentPage <= 4) {
        // หน้าแรก
        pageNumbers = [1, 2, 3, 4, 5, -1, totalPages]; // -1 = ...
      } else if (currentPage >= totalPages - 3) {
        // หน้าสุดท้าย
        pageNumbers = [
          1,
          -1,
          totalPages - 4,
          totalPages - 3,
          totalPages - 2,
          totalPages - 1,
          totalPages,
        ];
      } else {
        // หน้ากลาง
        pageNumbers = [
          1,
          -1,
          currentPage - 1,
          currentPage,
          currentPage + 1,
          -1,
          totalPages,
        ];
      }
    }

    return Column(
      children: [
        // ปุ่มนำทางหลัก
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: _paginationInfo['hasPreviousPage']
                  ? () {
                      setState(() {
                        _currentPage--;
                      });
                    }
                  : null,
              icon: Icon(
                Icons.chevron_left_rounded,
                color: _paginationInfo['hasPreviousPage']
                    ? _primaryColor
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 8),

            // หมายเลขหน้า
            ...pageNumbers.map((pageNumber) {
              if (pageNumber == -1) {
                // แสดง ...
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '...',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              }

              final isCurrentPage = pageNumber == currentPage;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _currentPage = pageNumber;
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isCurrentPage ? _primaryColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isCurrentPage
                            ? _primaryColor
                            : _primaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      pageNumber.toString(),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isCurrentPage
                            ? Theme.of(context).colorScheme.surface
                            : _primaryColor,
                        fontWeight: isCurrentPage
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            }),

            const SizedBox(width: 8),
            IconButton(
              onPressed: _paginationInfo['hasNextPage']
                  ? () {
                      setState(() {
                        _currentPage++;
                      });
                    }
                  : null,
              icon: Icon(
                Icons.chevron_right_rounded,
                color: _paginationInfo['hasNextPage']
                    ? _primaryColor
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),

        // ตัวเลือกจำนวนรายการต่อหน้า (ถ้ามีหลายหน้า)
        if (totalPages > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'แสดง ',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _primaryColor.withValues(alpha: 0.2),
                  ),
                ),
                child: DropdownButton<int>(
                  value: _itemsPerPage,
                  underline: Container(),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  items: const [
                    DropdownMenuItem(value: 5, child: Text('5')),
                    DropdownMenuItem(value: 10, child: Text('10')),
                    DropdownMenuItem(value: 20, child: Text('20')),
                    DropdownMenuItem(value: 50, child: Text('50')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _itemsPerPage = value!;
                      _currentPage = 1; // กลับไปหน้าแรก
                    });
                  },
                ),
              ),
              Text(
                ' รายการต่อหน้า',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildNotificationItem(
    BuildContext context,
    Map<String, dynamic> notification,
  ) {
    final notificationId = notification['id'] ?? '';
    final title = notification['title'] ?? 'ไม่ระบุหัวข้อ';
    final message = notification['message'] ?? 'ไม่ระบุข้อความ';
    final type = notification['type'] ?? 'info';
    final isRead = notification['is_read'] ?? false;
    final createdAt = notification['created_at'] != null
        ? DateTime.parse(notification['created_at'])
        : DateTime.now();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isRead
            ? Theme.of(
                context,
              ).colorScheme.surfaceVariant.withValues(alpha: 0.3)
            : _getNotificationColor(type).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _getNotificationColor(type).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.notifications_rounded,
            color: _getNotificationColor(type),
            size: 24,
          ),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: isRead ? FontWeight.normal : FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'วันที่: ${createdAt.add(const Duration(hours: 7)).day}/${createdAt.add(const Duration(hours: 7)).month}/${createdAt.add(const Duration(hours: 7)).year} ${createdAt.add(const Duration(hours: 7)).hour}:${createdAt.add(const Duration(hours: 7)).minute.toString().padLeft(2, '0')}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
            if (!isRead) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  'ใหม่',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.orange,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
        trailing: IconButton(
          icon: Icon(Icons.delete_rounded, color: _primaryColor),
          onPressed: () {
            // TODO: Delete notification
          },
        ),
        onTap: () {
          // TODO: Mark as read and show detail
        },
      ),
    );
  }
}
