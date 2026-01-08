import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../widgets/pagination_widget.dart';

class JobWorkerWithdrawalsScreen extends StatefulWidget {
  const JobWorkerWithdrawalsScreen({super.key});

  @override
  State<JobWorkerWithdrawalsScreen> createState() =>
      _JobWorkerWithdrawalsScreenState();
}

class _JobWorkerWithdrawalsScreenState
    extends State<JobWorkerWithdrawalsScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _withdrawals = [];
  List<Map<String, dynamic>> _allWithdrawals = [];
  bool _isLoading = true;
  String _selectedStatus = 'all';
  String _searchQuery = '';

  // Pagination variables
  int _currentPage = 1;
  int _itemsPerPage = 10;
  int _totalItems = 0;
  final List<int> _itemsPerPageOptions =
      PaginationService.defaultItemsPerPageOptions;

  @override
  void initState() {
    super.initState();
    _loadWithdrawals();
  }

  Future<void> _loadWithdrawals() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final withdrawals = await _supabaseService.getJobWorkerWithdrawals();
      final totalCount = await _supabaseService.getJobWorkerWithdrawalsCount();

      setState(() {
        _allWithdrawals = withdrawals;
        _totalItems = totalCount;
        _isLoading = false;
      });

      _applyFilters();
    } catch (e) {
      print('Error loading job worker withdrawals: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    final filtered = _allWithdrawals.where((withdrawal) {
      final matchesStatus =
          _selectedStatus == 'all' ||
          (withdrawal['status']?.toString() == _selectedStatus);
      final matchesSearch =
          _searchQuery.isEmpty ||
          (withdrawal.toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ));
      return matchesStatus && matchesSearch;
    }).toList();

    final totalFilteredItems = filtered.length;
    final totalPages = PaginationService.calculateTotalPages(
      totalFilteredItems,
      _itemsPerPage,
    );

    if (_currentPage > totalPages && totalPages > 0) {
      _currentPage = totalPages;
    }

    final startIndex = (_currentPage - 1) * _itemsPerPage;
    final endIndex = startIndex + _itemsPerPage;

    setState(() {
      _totalItems = totalFilteredItems;
      _withdrawals = filtered.sublist(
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
      _currentPage = 1;
    });
    _applyFilters();
  }

  Future<void> _updateWithdrawalStatus(
    String withdrawalId,
    String newStatus,
  ) async {
    try {
      await _supabaseService.updateJobWorkerWithdrawal(withdrawalId, {
        'status': newStatus,
      });
      _loadWithdrawals();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('อัปเดตสถานะการถอนเงินเรียบร้อยแล้ว'),
            backgroundColor: _primaryColor,
          ),
        );
      }
    } catch (e) {
      print('Error updating withdrawal status: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('เกิดข้อผิดพลาดในการอัปเดตสถานะ'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  void _showStatusEditDialog(Map<String, dynamic> withdrawal) {
    // กำหนดค่าที่อนุญาต
    const validStatuses = [
      'pending',
      'processing',
      'approved',
      'rejected',
      'failed',
    ];
    String currentStatus = withdrawal['status']?.toString() ?? 'pending';

    // ตรวจสอบว่า status อยู่ในรายการที่อนุญาตหรือไม่
    String selectedStatus = validStatuses.contains(currentStatus)
        ? currentStatus
        : 'pending';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Row(
                children: [
                  Icon(Icons.edit_note_rounded, color: _primaryColor, size: 24),
                  const SizedBox(width: 8),
                  const Text('แก้ไขสถานะการถอนเงิน'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'การถอนเงิน #${withdrawal['id'] ?? 'ไม่ระบุ'}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: _primaryColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'สถานะปัจจุบัน: ${_getStatusText(currentStatus)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedStatus,
                    decoration: const InputDecoration(
                      labelText: 'เลือกสถานะใหม่',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'pending',
                        child: Text('รอดำเนินการ'),
                      ),
                      DropdownMenuItem(
                        value: 'processing',
                        child: Text('กำลังดำเนินการ'),
                      ),
                      DropdownMenuItem(
                        value: 'approved',
                        child: Text('อนุมัติแล้ว'),
                      ),
                      DropdownMenuItem(
                        value: 'rejected',
                        child: Text('ปฏิเสธ'),
                      ),
                      DropdownMenuItem(value: 'failed', child: Text('ล้มเหลว')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedStatus = value;
                        });
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('ยกเลิก'),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    await _updateWithdrawalStatus(
                      withdrawal['id'].toString(),
                      selectedStatus,
                    );
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('บันทึก'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Theme.of(context).colorScheme.surface,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'รอดำเนินการ';
      case 'processing':
        return 'กำลังดำเนินการ';
      case 'approved':
        return 'อนุมัติแล้ว';
      case 'rejected':
        return 'ปฏิเสธ';
      case 'failed':
        return 'ล้มเหลว';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'approved':
        return const Color(0xFF4CAF50);
      case 'rejected':
      case 'failed':
        return const Color(0xFFF44336);
      case 'processing':
        return const Color(0xFF2196F3);
      case 'pending':
        return const Color(0xFFFF9800);
      default:
        return _primaryColor;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'approved':
        return Icons.check_circle_rounded;
      case 'rejected':
      case 'failed':
        return Icons.cancel_rounded;
      case 'processing':
        return Icons.hourglass_empty_rounded;
      case 'pending':
        return Icons.pending_rounded;
      default:
        return Icons.info_rounded;
    }
  }

  Future<String?> _getUserIdFromWorkerId(String workerId) async {
    try {
      final response = await _supabaseService.client
          .from('job_workers')
          .select('user_id')
          .eq('id', workerId)
          .single();
      return response['user_id']?.toString();
    } catch (e) {
      print('Error fetching user_id from worker_id: $e');
      return null;
    }
  }

  Future<void> _showUserProfileDialog(String userId) async {
    try {
      setState(() {
        _isLoading = true;
      });

      final userData = await _supabaseService.getUserData(userId);

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (userData == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('ไม่พบข้อมูลผู้ใช้'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        return;
      }

      showDialog(
        context: context,
        builder: (BuildContext context) {
          final avatarUrl =
              userData['google_picture'] ?? userData['avatar_url'] ?? '';
          final createdAt = userData['created_at'] != null
              ? DateTime.parse(userData['created_at'])
              : DateTime.now();

          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.person_rounded, color: _primaryColor, size: 24),
                const SizedBox(width: 8),
                const Text('ข้อมูลโปรไฟล์ผู้ใช้'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar and Name
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _primaryColor, width: 2),
                            image: avatarUrl.isNotEmpty
                                ? DecorationImage(
                                    image: NetworkImage(avatarUrl),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                            color: avatarUrl.isEmpty
                                ? _primaryColor.withValues(alpha: 0.1)
                                : null,
                          ),
                          child: avatarUrl.isEmpty
                              ? Icon(
                                  Icons.person_rounded,
                                  size: 40,
                                  color: _primaryColor,
                                )
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          userData['full_name'] ?? 'ไม่ระบุชื่อ',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // User Info
                  _buildInfoRow(
                    context,
                    'อีเมล',
                    userData['email'] ?? 'ไม่ระบุ',
                    Icons.email_outlined,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    context,
                    'เบอร์โทรศัพท์',
                    userData['phone'] ?? 'ไม่ระบุ',
                    Icons.phone_outlined,
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    context,
                    'Line ID',
                    userData['line_id'] ?? 'ไม่ระบุ',
                    Icons.chat_bubble_outline_rounded,
                  ),
                  const SizedBox(height: 12),
                  if (userData['address'] != null &&
                      userData['address'].toString().isNotEmpty) ...[
                    _buildInfoRow(
                      context,
                      'ที่อยู่',
                      userData['address'],
                      Icons.location_on_outlined,
                    ),
                    const SizedBox(height: 12),
                  ],
                  _buildInfoRow(
                    context,
                    'บทบาท',
                    userData['role'] ?? 'ไม่ระบุ',
                    Icons.badge_outlined,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 20,
                        color: (userData['is_active'] ?? false)
                            ? const Color(0xFF4CAF50)
                            : Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'สถานะ: ',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        (userData['is_active'] ?? false)
                            ? 'ใช้งาน'
                            : 'ไม่ใช้งาน',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: (userData['is_active'] ?? false)
                              ? const Color(0xFF4CAF50)
                              : Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    context,
                    'วันที่สมัครสมาชิก',
                    '${createdAt.add(const Duration(hours: 7)).day}/${createdAt.add(const Duration(hours: 7)).month}/${createdAt.add(const Duration(hours: 7)).year} ${createdAt.add(const Duration(hours: 7)).hour.toString().padLeft(2, '0')}:${createdAt.add(const Duration(hours: 7)).minute.toString().padLeft(2, '0')}',
                    Icons.calendar_today_outlined,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('ปิด'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      print('Error loading user profile: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('เกิดข้อผิดพลาดในการโหลดข้อมูล'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: _primaryColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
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
                  _buildHeader(),
                  const SizedBox(height: 32),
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
              'จัดการการถอนเงินพนักงาน',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'จัดการข้อมูลการถอนเงินพนักงานทั้งหมดในระบบ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              onPressed: _loadWithdrawals,
              icon: Icon(Icons.refresh_rounded, color: _primaryColor),
              tooltip: 'รีเฟรชข้อมูล',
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
            _buildSearchAndFilter(),
            const SizedBox(height: 24),
            _buildWithdrawalsList(),
            if (!_isLoading && _withdrawals.isNotEmpty)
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
              hintText: 'ค้นหาการถอนเงิน...',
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
        ),
        const SizedBox(height: 16),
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
              DropdownMenuItem(value: 'all', child: Text('ทั้งหมด')),
              DropdownMenuItem(value: 'pending', child: Text('รอดำเนินการ')),
              DropdownMenuItem(
                value: 'processing',
                child: Text('กำลังดำเนินการ'),
              ),
              DropdownMenuItem(value: 'approved', child: Text('อนุมัติแล้ว')),
              DropdownMenuItem(value: 'rejected', child: Text('ปฏิเสธ')),
              DropdownMenuItem(value: 'failed', child: Text('ล้มเหลว')),
            ],
            onChanged: (value) {
              setState(() {
                _selectedStatus = value!;
                _currentPage = 1;
              });
              _applyFilters();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWithdrawalsList() {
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

    if (_withdrawals.isEmpty) {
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
                Icons.account_balance_wallet_outlined,
                size: 32,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'ไม่พบข้อมูลการถอนเงิน',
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
      itemCount: _withdrawals.length,
      itemBuilder: (context, index) {
        return _buildWithdrawalItem(context, _withdrawals[index]);
      },
    );
  }

  Widget _buildWithdrawalItem(
    BuildContext context,
    Map<String, dynamic> withdrawal,
  ) {
    final createdAt = withdrawal['created_at'] != null
        ? DateTime.parse(withdrawal['created_at'])
        : DateTime.now();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 8,
            offset: const Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          'การถอนเงิน #${withdrawal['id'] ?? 'ไม่ระบุ'}',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
            fontSize: 18,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            if (withdrawal['amount'] != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.account_balance_wallet_rounded,
                      size: 16,
                      color: const Color(0xFF4CAF50),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'จำนวนเงิน: ${withdrawal['amount']} บาท',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF4CAF50),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (withdrawal['status'] != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _getStatusColor(
                    withdrawal['status'],
                  ).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getStatusIcon(withdrawal['status']),
                      size: 16,
                      color: _getStatusColor(withdrawal['status']),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _getStatusText(withdrawal['status']),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: _getStatusColor(withdrawal['status']),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (withdrawal['worker_id'] != null) ...[
              InkWell(
                onTap: () async {
                  final userId = await _getUserIdFromWorkerId(
                    withdrawal['worker_id'].toString(),
                  );
                  if (userId != null) {
                    _showUserProfileDialog(userId);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('ไม่พบข้อมูลผู้ใช้'),
                        backgroundColor: Theme.of(context).colorScheme.error,
                      ),
                    );
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.person_rounded,
                        size: 16,
                        color: _primaryColor,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'ดูโปรไฟล์ผู้ใช้',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: _primaryColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'วันที่สร้าง: ${createdAt.add(const Duration(hours: 7)).day}/${createdAt.add(const Duration(hours: 7)).month}/${createdAt.add(const Duration(hours: 7)).year}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (withdrawal['status'] == 'approved')
              ? null
              : (value) async {
                  await _updateWithdrawalStatus(
                    withdrawal['id'].toString(),
                    value,
                  );
                },
          enabled: withdrawal['status'] != 'approved',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _getStatusColor(
                withdrawal['status']?.toString() ?? '',
              ).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _getStatusColor(
                  withdrawal['status']?.toString() ?? '',
                ).withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _getStatusIcon(withdrawal['status']?.toString() ?? ''),
                  size: 16,
                  color: _getStatusColor(
                    withdrawal['status']?.toString() ?? '',
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _getStatusText(withdrawal['status']?.toString() ?? ''),
                  style: TextStyle(
                    color: _getStatusColor(
                      withdrawal['status']?.toString() ?? '',
                    ),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 18,
                  color: _getStatusColor(
                    withdrawal['status']?.toString() ?? '',
                  ),
                ),
              ],
            ),
          ),
          tooltip: (withdrawal['status'] == 'approved')
              ? 'ไม่สามารถแก้ไขสถานะที่อนุมัติแล้วได้'
              : 'เปลี่ยนสถานะ',
          itemBuilder: (BuildContext context) => [
            PopupMenuItem<String>(
              value: 'pending',
              enabled: withdrawal['status'] != 'approved',
              child: Row(
                children: [
                  Icon(Icons.pending_rounded, size: 18, color: _primaryColor),
                  const SizedBox(width: 12),
                  const Text('รอดำเนินการ'),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'processing',
              enabled: withdrawal['status'] != 'approved',
              child: Row(
                children: [
                  Icon(
                    Icons.hourglass_empty_rounded,
                    size: 18,
                    color: _primaryColor,
                  ),
                  const SizedBox(width: 12),
                  const Text('กำลังดำเนินการ'),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'approved',
              enabled: withdrawal['status'] != 'approved',
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: const Color(0xFF4CAF50),
                  ),
                  const SizedBox(width: 12),
                  const Text('อนุมัติแล้ว'),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'rejected',
              enabled: withdrawal['status'] != 'approved',
              child: Row(
                children: [
                  Icon(
                    Icons.cancel_rounded,
                    size: 18,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 12),
                  const Text('ปฏิเสธ'),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'failed',
              enabled: withdrawal['status'] != 'approved',
              child: Row(
                children: [
                  Icon(
                    Icons.error_rounded,
                    size: 18,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 12),
                  const Text('ล้มเหลว'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
