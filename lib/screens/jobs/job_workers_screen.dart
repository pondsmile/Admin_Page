import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../widgets/pagination_widget.dart';

class JobWorkersScreen extends StatefulWidget {
  const JobWorkersScreen({super.key});

  @override
  State<JobWorkersScreen> createState() => _JobWorkersScreenState();
}

class _JobWorkersScreenState extends State<JobWorkersScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _workers = [];
  List<Map<String, dynamic>> _allWorkers = [];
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
    _loadWorkers();
  }

  Future<void> _loadWorkers() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final workers = await _supabaseService.getJobWorkers();
      final totalCount = await _supabaseService.getJobWorkersCount();

      setState(() {
        _allWorkers = workers;
        _totalItems = totalCount;
        _isLoading = false;
      });

      _applyFilters();
    } catch (e) {
      print('Error loading job workers: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    final filtered = _allWorkers.where((worker) {
      final matchesStatus =
          _selectedStatus == 'all' ||
          (_selectedStatus == 'approved' &&
              (worker['is_available'] ?? false)) ||
          (_selectedStatus == 'not_approved' &&
              !(worker['is_available'] ?? false));
      final matchesSearch =
          _searchQuery.isEmpty ||
          (worker.toString().toLowerCase().contains(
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
      _workers = filtered.sublist(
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

  String _formatCurrency(dynamic amount) {
    if (amount == null) return '0.00';
    final numValue = amount is num
        ? amount
        : (double.tryParse(amount.toString()) ?? 0.0);
    return numValue.toStringAsFixed(2);
  }

  Future<void> _toggleIsAvailable(Map<String, dynamic> worker) async {
    try {
      final currentStatus = worker['is_available'] ?? false;
      final newStatus = !currentStatus;

      await _supabaseService.updateJobWorker(worker['id'], {
        'is_available': newStatus,
      });

      worker['is_available'] = newStatus;
      _applyFilters();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newStatus ? 'อนุมัติแล้ว' : 'ไม่อนุมัติแล้ว'),
            backgroundColor: _primaryColor,
          ),
        );
      }
    } catch (e) {
      print('Error toggling is_available: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('เกิดข้อผิดพลาดในการเปลี่ยนสถานะ'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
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

  void _showEditDialog(Map<String, dynamic> worker) {
    final bioController = TextEditingController(
      text: worker['bio']?.toString() ?? '',
    );
    final skillsController = TextEditingController(
      text: worker['skills'] is List
          ? (worker['skills'] as List).join(', ')
          : worker['skills']?.toString() ?? '',
    );

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.edit_rounded, color: _primaryColor, size: 24),
              const SizedBox(width: 8),
              const Text('แก้ไขข้อมูลพนักงาน'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'พนักงานงาน #${worker['id'] ?? 'ไม่ระบุ'}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: _primaryColor,
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: bioController,
                  decoration: InputDecoration(
                    labelText: 'Bio',
                    hintText: 'กรอกข้อมูลเกี่ยวกับพนักงาน',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.withOpacity(0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: _primaryColor, width: 2),
                    ),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: skillsController,
                  decoration: InputDecoration(
                    labelText: 'Skills',
                    hintText: 'กรอก skills คั่นด้วยเครื่องหมายจุลภาค (,)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.withOpacity(0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: _primaryColor, width: 2),
                    ),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                bioController.dispose();
                skillsController.dispose();
                Navigator.of(context).pop();
              },
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final bio = bioController.text.trim();
                final skillsText = skillsController.text.trim();

                // แปลง skills จาก string เป็น List
                List<String> skills = [];
                if (skillsText.isNotEmpty) {
                  skills = skillsText
                      .split(',')
                      .map((s) => s.trim())
                      .where((s) => s.isNotEmpty)
                      .toList();
                }

                try {
                  await _supabaseService.updateJobWorker(worker['id'], {
                    'bio': bio.isEmpty ? null : bio,
                    'skills': skills.isEmpty ? null : skills,
                  });

                  if (mounted) {
                    Navigator.of(context).pop();
                    _loadWorkers();

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('อัปเดตข้อมูลเรียบร้อยแล้ว'),
                        backgroundColor: _primaryColor,
                      ),
                    );
                  }
                } catch (e) {
                  print('Error updating worker: $e');
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('เกิดข้อผิดพลาดในการอัปเดต'),
                        backgroundColor: Theme.of(context).colorScheme.error,
                      ),
                    );
                  }
                } finally {
                  bioController.dispose();
                  skillsController.dispose();
                }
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
              'จัดการพนักงานงาน',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'จัดการข้อมูลพนักงานงานทั้งหมดในระบบ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              onPressed: _loadWorkers,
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
            _buildWorkersList(),
            if (!_isLoading && _workers.isNotEmpty)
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
              hintText: 'ค้นหาพนักงานงาน...',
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
              DropdownMenuItem(value: 'approved', child: Text('อนุมัติ')),
              DropdownMenuItem(
                value: 'not_approved',
                child: Text('ไม่อนุมัติ'),
              ),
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

  Widget _buildWorkersList() {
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

    if (_workers.isEmpty) {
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
                Icons.work_outline_rounded,
                size: 32,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'ไม่พบพนักงานงาน',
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
      itemCount: _workers.length,
      itemBuilder: (context, index) {
        return _buildWorkerItem(context, _workers[index]);
      },
    );
  }

  Widget _buildWorkerItem(BuildContext context, Map<String, dynamic> worker) {
    final createdAt = worker['created_at'] != null
        ? DateTime.parse(worker['created_at'])
        : DateTime.now();
    final bio = worker['bio'] ?? '';
    final skills = worker['skills'];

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
          bio.isNotEmpty ? bio : 'พนักงานงาน #${worker['id'] ?? 'ไม่ระบุ'}',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
            fontSize: 18,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            if (skills != null) ...[
              if (skills is List && skills.isNotEmpty) ...[
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: skills
                      .take(5)
                      .map(
                        (skill) => Chip(
                          label: Text(
                            skill.toString(),
                            style: const TextStyle(fontSize: 11),
                          ),
                          padding: EdgeInsets.zero,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          side: BorderSide(color: Color(0xFF0BC514), width: 1),
                          labelStyle: TextStyle(
                            color: _primaryColor,
                            fontSize: 11,
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 4),
              ] else if (skills is String && skills.isNotEmpty) ...[
                Chip(
                  label: Text(skills, style: const TextStyle(fontSize: 11)),
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  backgroundColor: _primaryColor.withValues(alpha: 0.1),
                  side: BorderSide(color: Colors.grey.shade100, width: 1),
                  labelStyle: TextStyle(color: _primaryColor, fontSize: 11),
                ),
                const SizedBox(height: 4),
              ],
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),

              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    (worker['is_available'] ?? false)
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    size: 16,
                    color: (worker['is_available'] ?? false)
                        ? const Color(0xFF4CAF50)
                        : Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    (worker['is_available'] ?? false)
                        ? 'อนุมัติ'
                        : 'ไม่อนุมัติ',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: (worker['is_available'] ?? false)
                          ? const Color(0xFF4CAF50)
                          : Theme.of(context).colorScheme.error,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (worker['total_jobs'] != null ||
                worker['total_earnings'] != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (worker['total_jobs'] != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.work_outline_rounded,
                            size: 14,
                            color: _primaryColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'งานทั้งหมด: ${worker['total_jobs']}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: _primaryColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (worker['total_earnings'] != null)
                      const SizedBox(width: 12),
                  ],
                  if (worker['total_earnings'] != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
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
                            'เครดิตรวม: ${_formatCurrency(worker['total_earnings'])}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: const Color(0xFF4CAF50),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'วันที่สร้าง: ${createdAt.add(const Duration(hours: 7)).day}/${createdAt.add(const Duration(hours: 7)).month}/${createdAt.add(const Duration(hours: 7)).year}',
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
            if (worker['user_id'] != null)
              Container(
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: _primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _primaryColor.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: IconButton(
                  onPressed: () => _showUserProfileDialog(worker['user_id']),
                  icon: Icon(
                    Icons.person_rounded,
                    color: _primaryColor,
                    size: 20,
                  ),
                  tooltip: 'ดูโปรไฟล์ผู้ใช้',
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                  iconSize: 20,
                ),
              ),
            IconButton(
              onPressed: () => _showEditDialog(worker),
              icon: Icon(Icons.edit_rounded, color: _primaryColor),
              tooltip: 'แก้ไขข้อมูล',
            ),
            Switch(
              value: worker['is_available'] ?? false,
              onChanged: (value) async {
                await _toggleIsAvailable(worker);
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
      ),
    );
  }
}
