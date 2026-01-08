import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../widgets/pagination_widget.dart';

class AvailableJobsForWorkersScreen extends StatefulWidget {
  const AvailableJobsForWorkersScreen({super.key});

  @override
  State<AvailableJobsForWorkersScreen> createState() =>
      _AvailableJobsForWorkersScreenState();
}

class _AvailableJobsForWorkersScreenState
    extends State<AvailableJobsForWorkersScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _jobs = [];
  List<Map<String, dynamic>> _allJobs = [];
  bool _isLoading = true;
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
    _loadJobs();
  }

  Future<void> _loadJobs() async {
    try {
      if (!mounted) return;
      setState(() {
        _isLoading = true;
      });

      final jobs = await _supabaseService.getAvailableJobsForWorkers();
      final totalCount = await _supabaseService.getAvailableJobsCount();

      if (!mounted) return;
      setState(() {
        _allJobs = jobs;
        _totalItems = totalCount;
        _isLoading = false;
      });

      _applyFilters();
    } catch (e) {
      print('Error loading available jobs: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    final filtered = _allJobs.where((job) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          (job.toString().toLowerCase().contains(_searchQuery.toLowerCase()));
      return matchesSearch;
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

    if (!mounted) return;
    setState(() {
      _totalItems = totalFilteredItems;
      _jobs = filtered.sublist(
        startIndex,
        endIndex > totalFilteredItems ? totalFilteredItems : endIndex,
      );
    });
  }

  void _onPageChanged(int page) {
    if (!mounted) return;
    setState(() {
      _currentPage = page;
    });
    _applyFilters();
  }

  void _onItemsPerPageChanged(int itemsPerPage) {
    if (!mounted) return;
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
              'งานที่มีให้รับ',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'แสดงงานที่พร้อมให้ผู้รับงานรับ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              onPressed: _loadJobs,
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
            _buildJobsList(),
            if (!_isLoading && _jobs.isNotEmpty)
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
          hintText: 'ค้นหางาน...',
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
          if (!mounted) return;
          setState(() {
            _searchQuery = value;
            _currentPage = 1;
          });
          _applyFilters();
        },
      ),
    );
  }

  Widget _buildJobsList() {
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

    if (_jobs.isEmpty) {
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
                Icons.assignment_outlined,
                size: 32,
                color: _primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'ไม่พบงานที่มีให้รับ',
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
      itemCount: _jobs.length,
      itemBuilder: (context, index) {
        return _buildJobItem(context, _jobs[index]);
      },
    );
  }

  Widget _buildJobItem(BuildContext context, Map<String, dynamic> job) {
    final createdAt = job['created_at'] != null
        ? DateTime.parse(job['created_at'])
        : DateTime.now();
    final title = job['title'] ?? 'ไม่มีชื่อ';
    final description = job['description'] ?? '';
    final jobNumber = job['job_number'] ?? 'N/A';
    final jobPrice = job['job_price'] ?? 0;
    final categoryName = job['category_name'] ?? 'ไม่ระบุหมวดหมู่';
    final employerName = job['employer_name'] ?? 'ไม่ระบุ';
    final employerPhone = job['employer_phone'] ?? '-';
    final employerAddress = job['employer_address'] ?? '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
      ),
      child: ExpansionTile(
        leading: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: _primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.work_rounded, color: _primaryColor, size: 24),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.category_rounded,
                  size: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  categoryName,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.attach_money_rounded,
                  size: 14,
                  color: const Color(0xFF4CAF50),
                ),
                const SizedBox(width: 4),
                Text(
                  '${_formatCurrency(jobPrice)} บาท',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF4CAF50),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'งาน #$jobNumber',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: _primaryColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (description.isNotEmpty) ...[
                  Text(
                    'รายละเอียด:',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _buildInfoRow(Icons.person_rounded, 'นายจ้าง: $employerName'),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.phone_rounded, 'เบอร์โทร: $employerPhone'),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.location_on_rounded,
                  'ที่อยู่: $employerAddress',
                ),
                if (job['distance_km'] != null) ...[
                  const SizedBox(height: 8),
                  _buildInfoRow(
                    Icons.straighten_rounded,
                    'ระยะทาง: ${job['distance_km']} กม.',
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  'วันที่สร้าง: ${createdAt.add(const Duration(hours: 7)).day}/${createdAt.add(const Duration(hours: 7)).month}/${createdAt.add(const Duration(hours: 7)).year} ${createdAt.add(const Duration(hours: 7)).hour.toString().padLeft(2, '0')}:${createdAt.add(const Duration(hours: 7)).minute.toString().padLeft(2, '0')}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 14,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}
