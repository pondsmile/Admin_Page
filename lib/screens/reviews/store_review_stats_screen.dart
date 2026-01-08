import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../widgets/pagination_widget.dart';

class StoreReviewStatsScreen extends StatefulWidget {
  const StoreReviewStatsScreen({super.key});

  @override
  State<StoreReviewStatsScreen> createState() => _StoreReviewStatsScreenState();
}

class _StoreReviewStatsScreenState extends State<StoreReviewStatsScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _stats = [];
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
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final stats = await _supabaseService.getStoreReviewStatistics(
        page: _currentPage,
        itemsPerPage: _itemsPerPage,
        searchQuery: _searchQuery,
      );
      final totalCount = await _supabaseService.getStoreReviewStatisticsCount(
        searchQuery: _searchQuery,
      );

      setState(() {
        _stats = stats;
        _totalItems = totalCount;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading stats: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
    _loadStats();
  }

  void _onItemsPerPageChanged(int itemsPerPage) {
    setState(() {
      _itemsPerPage = itemsPerPage;
      _currentPage = 1;
    });
    _loadStats();
  }

  Widget _buildStarRating(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star, color: Colors.amber, size: 20),
        const SizedBox(width: 4),
        Text(
          rating.toStringAsFixed(1),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.amber[800],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: _isLoading && _stats.isEmpty
          ? const Center(child: CircularProgressIndicator())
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
              'สถิติรีวิวร้านค้า',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'แสดงคะแนนและจำนวนรีวิวของแต่ละร้านค้า',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        IconButton(
          onPressed: _loadStats,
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
            _buildSearch(),
            const SizedBox(height: 24),
            _buildStatsList(),
            if (!_isLoading && _stats.isNotEmpty)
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

  Widget _buildSearch() {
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
            _currentPage = 1;
          });
          _loadStats();
        },
      ),
    );
  }

  Widget _buildStatsList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_stats.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            children: [
              Icon(
                Icons.store_mall_directory_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'ไม่พบข้อมูลร้านค้า',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _stats.length,
      itemBuilder: (context, index) {
        final stat = _stats[index];
        return _buildStatItem(stat);
      },
    );
  }

  Widget _buildStatItem(Map<String, dynamic> stat) {
    final storeName = stat['store_name'] ?? 'ไม่ระบุชื่อ';
    final storeImageUrl = stat['store_image_url'];
    final averageRating = stat['average_rating'] != null
        ? (stat['average_rating'] is num
              ? (stat['average_rating'] as num).toDouble()
              : double.tryParse(stat['average_rating'].toString()) ?? 0.0)
        : 0.0;
    final totalReviews = stat['total_reviews'] ?? 0;
    final positivePercentage = stat['positive_review_percentage'] != null
        ? (stat['positive_review_percentage'] is num
              ? (stat['positive_review_percentage'] as num).toDouble()
              : double.tryParse(
                      stat['positive_review_percentage'].toString(),
                    ) ??
                    0.0)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          // Store Image
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: _primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: storeImageUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      storeImageUrl,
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
          const SizedBox(width: 16),
          // Store Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  storeName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildStarRating(averageRating),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.rate_review_outlined,
                      size: 16,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$totalReviews รีวิว',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.thumb_up_outlined,
                      size: 16,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${positivePercentage.toStringAsFixed(0)}% พอใจ',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
