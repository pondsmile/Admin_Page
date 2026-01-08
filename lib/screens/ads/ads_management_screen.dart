import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/supabase_service.dart';

class AdsManagementScreen extends StatefulWidget {
  const AdsManagementScreen({super.key});

  @override
  State<AdsManagementScreen> createState() => _AdsManagementScreenState();
}

class _AdsManagementScreenState extends State<AdsManagementScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);

  List<Map<String, dynamic>> _ads = [];
  bool _isLoading = true;
  String _searchQuery = '';
  bool? _filterActive;
  Map<String, dynamic>? _selectedShop;
  int _currentPage = 0;
  final int _pageSize = 20;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadAds();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent * 0.9 &&
        !_isLoading &&
        _hasMore) {
      setState(() {
        _currentPage++;
      });
      _loadAds();
    }
  }

  Future<void> _loadAds({bool refresh = false}) async {
    try {
      if (refresh) {
        setState(() {
          _currentPage = 0;
          _hasMore = true;
          _ads.clear();
        });
      }

      setState(() {
        _isLoading = true;
      });

      final offset = _currentPage * _pageSize;
      final newAds = await _supabaseService.getAds(
        limit: _pageSize,
        offset: offset,
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
        isActive: _filterActive,
        storeId: _selectedShop?['id'],
      );

      setState(() {
        if (refresh) {
          _ads = newAds;
          _currentPage = 0;
        } else {
          _ads.addAll(newAds);
        }
        _hasMore = newAds.length == _pageSize;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('เกิดข้อผิดพลาดในการโหลดข้อมูล: $e');
    }
  }

  Future<void> _refresh() async {
    await _loadAds(refresh: true);
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  Future<void> _deleteAd(String id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการลบ'),
        content: Text('คุณต้องการลบโฆษณา "$name" หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _supabaseService.deleteAd(id);

      if (success) {
        _showSuccessSnackBar('ลบโฆษณาเรียบร้อยแล้ว');
        _refresh();
      } else {
        _showErrorSnackBar('เกิดข้อผิดพลาดในการลบโฆษณา');
      }
    }
  }

  Future<void> _toggleAdStatus(String id, bool currentStatus) async {
    final success = await _supabaseService.updateAd(id, {
      'is_active': !currentStatus,
    });

    if (success != null) {
      _showSuccessSnackBar(
        !currentStatus
            ? 'เปิดใช้งานโฆษณาเรียบร้อยแล้ว'
            : 'ปิดใช้งานโฆษณาเรียบร้อยแล้ว',
      );
      _refresh();
    } else {
      _showErrorSnackBar('เกิดข้อผิดพลาดในการอัปเดตสถานะ');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'จัดการโฆษณา',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh, color: Colors.black87),
            tooltip: 'รีเฟรช',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[200]!),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'ค้นหาโฆษณา...',
                      hintStyle: TextStyle(color: Colors.grey[500]),
                      prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                      Future.delayed(const Duration(milliseconds: 500), () {
                        if (_searchQuery == value) {
                          _refresh();
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(height: 16),
                // Shop Filter
                if (_selectedShop != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.store, color: Colors.blue[700], size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'กรองตามร้าน:',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.blue[700],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                _selectedShop!['name'],
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.blue[900],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close, color: Colors.blue[700]),
                          iconSize: 20,
                          onPressed: () {
                            setState(() {
                              _selectedShop = null;
                            });
                            _refresh();
                          },
                        ),
                      ],
                    ),
                  ),
                // Filter Chips and Add Button
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildFilterChip(
                            'ทั้งหมด',
                            _filterActive == null,
                            () {
                              setState(() {
                                _filterActive = null;
                              });
                              _refresh();
                            },
                          ),
                          _buildFilterChip('ใช้งาน', _filterActive == true, () {
                            setState(() {
                              _filterActive = true;
                            });
                            _refresh();
                          }),
                          _buildFilterChip(
                            'ไม่ใช้งาน',
                            _filterActive == false,
                            () {
                              setState(() {
                                _filterActive = false;
                              });
                              _refresh();
                            },
                          ),
                          _buildFilterChip(
                            'เลือกร้าน',
                            _selectedShop != null,
                            () {
                              _showShopSelectionDialog();
                            },
                            icon: Icons.store,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.push('/ads/form').then((_) => _refresh());
                      },
                      icon: const Icon(Icons.add, size: 20),
                      label: const Text('เพิ่มโฆษณา'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black87,
                        elevation: 2,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey[300]!),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Ads List
          Expanded(
            child: _isLoading && _ads.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.grey[600]!,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'กำลังโหลดข้อมูล...',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : _ads.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.campaign_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'ไม่พบโฆษณา',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'กดปุ่ม + เพื่อเพิ่มโฆษณาใหม่',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _refresh,
                    color: _primaryColor,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final itemWidth =
                            (width - 36) / 2; // 12*2 (padding) + 12 (spacing)

                        return ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(12),
                          itemCount:
                              (_ads.length / 2).ceil() + (_hasMore ? 1 : 0),
                          itemBuilder: (context, rowIndex) {
                            final totalRows = (_ads.length / 2).ceil();

                            // Show loading indicator at the end
                            if (rowIndex >= totalRows) {
                              return _hasMore
                                  ? const Padding(
                                      padding: EdgeInsets.all(20),
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.grey,
                                              ),
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink();
                            }

                            final firstIndex = rowIndex * 2;
                            final secondIndex = firstIndex + 1;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: itemWidth,
                                    child: firstIndex < _ads.length
                                        ? AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 300,
                                            ),
                                            curve: Curves.easeInOut,
                                            child: _buildAdCard(
                                              _ads[firstIndex],
                                            ),
                                          )
                                        : const SizedBox(),
                                  ),
                                  const SizedBox(width: 12),
                                  SizedBox(
                                    width: itemWidth,
                                    child: secondIndex < _ads.length
                                        ? AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 300,
                                            ),
                                            curve: Curves.easeInOut,
                                            child: _buildAdCard(
                                              _ads[secondIndex],
                                            ),
                                          )
                                        : const SizedBox(),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdCard(Map<String, dynamic> ad) {
    final id = ad['id'] as String;
    final name = ad['name'] as String;
    final content = ad['content'] as String?;
    final imageUrl = ad['image_url'] as String?;
    final targetUrl = ad['target_url'] as String?;
    final isActive = ad['is_active'] as bool;
    final priority = (ad['priority'] as num?)?.toInt() ?? 0;
    final clickCount = (ad['click_count'] as num?)?.toInt() ?? 0;
    final viewCount = (ad['view_count'] as num?)?.toInt() ?? 0;
    final startDate = ad['start_date'] != null
        ? DateTime.parse(ad['start_date'] as String)
        : null;
    final endDate = ad['end_date'] != null
        ? DateTime.parse(ad['end_date'] as String)
        : null;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.white, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image Section
            if (imageUrl != null)
              Container(
                height: 100,
                width: double.infinity,
                decoration: BoxDecoration(color: Colors.grey[200]),
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: Colors.grey[200],
                      child: const Icon(
                        Icons.image_not_supported,
                        size: 32,
                        color: Colors.grey,
                      ),
                    );
                  },
                ),
              ),
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(color: Colors.white),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[800],
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (priority > 0) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'ลำดับ: $priority',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey[700],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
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
                          color: isActive ? Colors.green : Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isActive ? Icons.check_circle : Icons.cancel,
                              color: Colors.white,
                              size: 12,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              isActive ? 'เปิด' : 'ปิด',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (content != null && content.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Text(
                        content,
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                  if (targetUrl != null && targetUrl.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.link, size: 12, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            targetUrl,
                            style: TextStyle(
                              color: Colors.blue[600],
                              fontSize: 10,
                              decoration: TextDecoration.underline,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            // Content Section
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoItem(
                          'คลิก',
                          '$clickCount',
                          Icons.touch_app,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildInfoItem(
                          'ดู',
                          '$viewCount',
                          Icons.visibility,
                        ),
                      ),
                    ],
                  ),
                  if (startDate != null || endDate != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (startDate != null)
                          Expanded(
                            child: _buildInfoItem(
                              'เริ่ม',
                              '${startDate.day}/${startDate.month}',
                              Icons.calendar_today,
                            ),
                          ),
                        if (startDate != null && endDate != null)
                          const SizedBox(width: 8),
                        if (endDate != null)
                          Expanded(
                            child: _buildInfoItem(
                              'สิ้นสุด',
                              '${endDate.day}/${endDate.month}',
                              Icons.event,
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  // Action Buttons - Stack vertically
                  Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            context
                                .push('/ads/form', extra: ad)
                                .then((_) => _refresh());
                          },
                          icon: const Icon(Icons.edit, size: 14),
                          label: const Text(
                            'แก้ไข',
                            style: TextStyle(fontSize: 12),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black87,
                            elevation: 1,
                            side: BorderSide(color: Colors.grey[300]!),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _toggleAdStatus(id, isActive),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: isActive
                                    ? Colors.orange
                                    : Colors.green,
                                side: BorderSide(
                                  color: isActive
                                      ? Colors.orange
                                      : Colors.green,
                                  width: 1.5,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Icon(
                                isActive
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                size: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _deleteAd(id, name),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(
                                  color: Colors.red,
                                  width: 1.5,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Icon(Icons.delete, size: 14),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    bool selected,
    VoidCallback onTap, {
    IconData? icon,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16),
              const SizedBox(width: 4),
            ],
            Text(label),
          ],
        ),
        selected: selected,
        onSelected: (_) => onTap(),
        backgroundColor: Colors.white,
        selectedColor: Colors.grey[200],
        checkmarkColor: Colors.grey[700],
        labelStyle: TextStyle(
          color: selected ? Colors.grey[900] : Colors.grey[700],
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
        side: BorderSide(
          color: selected ? Colors.grey[400]! : Colors.grey[300]!,
          width: selected ? 2 : 1,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: selected ? 1 : 0,
        shadowColor: Colors.grey.withOpacity(0.2),
      ),
    );
  }

  Future<void> _showShopSelectionDialog() async {
    String searchQuery = '';
    List<Map<String, dynamic>> shops = [];
    bool isSearching = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> searchShops(String query) async {
            setDialogState(() {
              isSearching = true;
            });

            final results = await _supabaseService.searchStores(
              searchQuery: query.isNotEmpty ? query : null,
              limit: 20,
            );

            setDialogState(() {
              shops = results;
              isSearching = false;
            });
          }

          return AlertDialog(
            title: const Text('เลือกร้าน'),
            content: SizedBox(
              width: 400,
              height: 500,
              child: Column(
                children: [
                  // Search Field
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'ค้นหาร้าน...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (value) {
                      searchQuery = value;
                      searchShops(value);
                    },
                    autofocus: true,
                  ),
                  const SizedBox(height: 16),
                  // Shop List
                  Expanded(
                    child: isSearching
                        ? const Center(child: CircularProgressIndicator())
                        : shops.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.store_outlined,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  searchQuery.isEmpty
                                      ? 'พิมพ์เพื่อค้นหาร้าน'
                                      : 'ไม่พบร้านที่ค้นหา',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: shops.length,
                            itemBuilder: (context, index) {
                              final shop = shops[index];
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.blue[100],
                                  child: Icon(
                                    Icons.store,
                                    color: Colors.blue[700],
                                  ),
                                ),
                                title: Text(
                                  shop['name'] ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  shop['address'] ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () {
                                  Navigator.of(context).pop();
                                  setState(() {
                                    _selectedShop = shop;
                                  });
                                  _refresh();
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('ยกเลิก'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(4),
            ),
            child: Icon(icon, size: 12, color: Colors.grey[700]),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 9,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
