import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../widgets/pagination_widget.dart';

class JobCompletionApprovalsScreen extends StatefulWidget {
  const JobCompletionApprovalsScreen({super.key});

  @override
  State<JobCompletionApprovalsScreen> createState() =>
      _JobCompletionApprovalsScreenState();
}

class _JobCompletionApprovalsScreenState
    extends State<JobCompletionApprovalsScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _approvals = [];
  List<Map<String, dynamic>> _allApprovals = [];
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
    _loadApprovals();
  }

  Future<void> _loadApprovals() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final approvals = await _supabaseService.getJobCompletionApprovals();
      final totalCount = await _supabaseService
          .getJobCompletionApprovalsCount();

      setState(() {
        _allApprovals = approvals;
        _totalItems = totalCount;
        _isLoading = false;
      });

      _applyFilters();
    } catch (e) {
      print('Error loading job completion approvals: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    final filtered = _allApprovals.where((approval) {
      final matchesStatus =
          _selectedStatus == 'all' ||
          (approval['approval_status']?.toString() == _selectedStatus);
      final matchesSearch =
          _searchQuery.isEmpty ||
          ((approval['job_number']?.toString() ?? '').toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ||
              (approval['job_title']?.toString() ?? '').toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ||
              (approval['id']?.toString() ?? '').toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ||
              (approval['job_price']?.toString() ?? '').contains(
                _searchQuery,
              ) ||
              (approval['platform_fee_amount']?.toString() ?? '').contains(
                _searchQuery,
              ) ||
              (approval['credit_amount']?.toString() ?? '').contains(
                _searchQuery,
              ) ||
              (approval['worker_id']?.toString() ?? '').toLowerCase().contains(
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
      _approvals = filtered.sublist(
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

  Future<void> _updateApprovalStatus(
    String approvalId,
    String newStatus,
  ) async {
    try {
      await _supabaseService.updateJobCompletionApproval(approvalId, {
        'approval_status': newStatus,
      });
      _loadApprovals();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('อัปเดตสถานะการอนุมัติเรียบร้อยแล้ว'),
            backgroundColor: _primaryColor,
          ),
        );
      }
    } catch (e) {
      print('Error updating approval status: $e');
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

  String _getStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'รอดำเนินการ';
      case 'approved':
        return 'อนุมัติแล้ว';
      case 'rejected':
        return 'ปฏิเสธ';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'approved':
        return const Color(0xFF4CAF50);
      case 'rejected':
        return const Color(0xFFF44336);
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
        return Icons.cancel_rounded;
      case 'pending':
        return Icons.pending_rounded;
      default:
        return Icons.info_rounded;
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
              'จัดการอนุมัติงาน',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'จัดการข้อมูลการอนุมัติงานทั้งหมดในระบบ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              onPressed: _loadApprovals,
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
            _buildApprovalsList(),
            if (!_isLoading && _approvals.isNotEmpty)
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
              hintText: 'ค้นหาการอนุมัติงาน...',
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
              DropdownMenuItem(value: 'approved', child: Text('อนุมัติแล้ว')),
              DropdownMenuItem(value: 'rejected', child: Text('ปฏิเสธ')),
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

  Widget _buildApprovalsList() {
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

    if (_approvals.isEmpty) {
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
                Icons.check_circle_outline_rounded,
                size: 32,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'ไม่พบข้อมูลการอนุมัติงาน',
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
      itemCount: _approvals.length,
      itemBuilder: (context, index) {
        return _buildApprovalItem(context, _approvals[index]);
      },
    );
  }

  Widget _buildApprovalItem(
    BuildContext context,
    Map<String, dynamic> approval,
  ) {
    final createdAt = approval['created_at'] != null
        ? DateTime.parse(approval['created_at'])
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
          approval['job_title'] != null &&
                  approval['job_title'].toString().isNotEmpty
              ? '${approval['job_title']}'
              : 'การอนุมัติงาน #${approval['id'] ?? 'ไม่ระบุ'}',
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
            if (approval['job_number'] != null)
              Text(
                'เลขที่งาน: ${approval['job_number']}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            if (approval['credit_amount'] != null) ...[
              const SizedBox(height: 12),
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
                      'จำนวนเครดิต: ${double.parse(approval['credit_amount'].toString()).toStringAsFixed(2)} บาท',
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
            if (approval['approval_status'] != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _getStatusColor(
                    approval['approval_status'],
                  ).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getStatusIcon(approval['approval_status']),
                      size: 16,
                      color: _getStatusColor(approval['approval_status']),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _getStatusText(approval['approval_status']),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: _getStatusColor(approval['approval_status']),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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
          onSelected: (approval['approval_status'] == 'approved')
              ? null
              : (value) async {
                  await _updateApprovalStatus(approval['id'].toString(), value);
                },
          enabled: approval['approval_status'] != 'approved',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _getStatusColor(
                approval['approval_status']?.toString() ?? '',
              ).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _getStatusColor(
                  approval['approval_status']?.toString() ?? '',
                ).withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _getStatusIcon(approval['approval_status']?.toString() ?? ''),
                  size: 16,
                  color: _getStatusColor(
                    approval['approval_status']?.toString() ?? '',
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _getStatusText(approval['approval_status']?.toString() ?? ''),
                  style: TextStyle(
                    color: _getStatusColor(
                      approval['approval_status']?.toString() ?? '',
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
                    approval['approval_status']?.toString() ?? '',
                  ),
                ),
              ],
            ),
          ),
          tooltip: (approval['approval_status'] == 'approved')
              ? 'ไม่สามารถแก้ไขสถานะที่อนุมัติแล้วได้'
              : 'เปลี่ยนสถานะ',
          itemBuilder: (BuildContext context) => [
            PopupMenuItem<String>(
              value: 'pending',
              enabled: approval['approval_status'] != 'approved',
              child: Row(
                children: [
                  Icon(Icons.pending_rounded, size: 18, color: _primaryColor),
                  const SizedBox(width: 12),
                  const Text('รอดำเนินการ'),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'approved',
              enabled: approval['approval_status'] != 'approved',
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
              enabled: approval['approval_status'] != 'approved',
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
          ],
        ),
      ),
    );
  }
}
