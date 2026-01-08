import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../constants/app_constants.dart';
import '../../services/pagination_service.dart';
import '../../services/supabase_service.dart';
import '../../widgets/pagination_widget.dart';
import '../../services/pdf_invoice_service.dart';

class PreordersScreen extends StatefulWidget {
  const PreordersScreen({super.key});

  @override
  State<PreordersScreen> createState() => _PreordersScreenState();
}

class _PreordersScreenState extends State<PreordersScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);

  final ValueNotifier<List<Map<String, dynamic>>> _preordersNotifier =
      ValueNotifier<List<Map<String, dynamic>>>([]);
  final ValueNotifier<bool> _isLoadingNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<int> _totalItemsNotifier = ValueNotifier<int>(0);

  final TextEditingController _searchController = TextEditingController();

  String _selectedStatus = 'all';
  String _searchQuery = '';
  int _currentPage = 1;
  int _itemsPerPage = 10;
  final List<int> _itemsPerPageOptions =
      PaginationService.defaultItemsPerPageOptions;

  Timer? _searchDebounceTimer;

  @override
  void initState() {
    super.initState();
    _loadPreorders();
  }

  Future<void> _openStoreLocation(Map<String, dynamic> store) async {
    final latitude = double.tryParse(store['latitude']?.toString() ?? '');
    final longitude = double.tryParse(store['longitude']?.toString() ?? '');
    if (latitude == null || longitude == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('ไม่พบพิกัดร้านค้า'),
          backgroundColor: AppConstants.warningColor,
        ),
      );
      return;
    }

    final url =
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('ไม่สามารถเปิดแผนที่ร้านได้'),
          backgroundColor: AppConstants.errorColor,
        ),
      );
    }
  }

  Future<void> _showStatusEditDialog(Map<String, dynamic> preorder) async {
    final currentStatus = preorder['status']?.toString() ?? 'pending_deposit';
    String selectedStatus = currentStatus;

    final statuses = <Map<String, String>>[
      {'value': 'pending_deposit', 'label': 'รอชำระมัดจำ'},
      {'value': 'verifying_deposit', 'label': 'ตรวจสอบมัดจำ'},
      {'value': 'deposit_confirmed', 'label': 'ยืนยันมัดจำแล้ว'},
      {'value': 'preparing', 'label': 'กำลังรวบรวมสินค้า'},
      {'value': 'items_ready', 'label': 'สินค้าพร้อมส่ง'},
      {'value': 'pending_balance', 'label': 'รอชำระยอดที่เหลือ'},
      {'value': 'ready_for_delivery', 'label': 'พร้อมจัดส่ง'},
      {'value': 'delivering', 'label': 'กำลังจัดส่ง'},
      {'value': 'delivered', 'label': 'จัดส่งแล้ว'},
      {'value': 'cancelled', 'label': 'ยกเลิก'},
    ];

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('แก้ไขสถานะพรีออเดอร์'),
          content: StatefulBuilder(
            builder: (context, setState) {
              return DropdownButtonFormField<String>(
                value: selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'เลือกสถานะใหม่',
                  border: OutlineInputBorder(),
                ),
                items: statuses
                    .map(
                      (item) => DropdownMenuItem(
                        value: item['value'],
                        child: Text(item['label'] ?? item['value']!),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selectedStatus = value);
                  }
                },
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('ยกเลิก'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await _supabaseService.updatePreorderStatus(
                    preorder['id'].toString(),
                    selectedStatus,
                  );
                  if (mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('อัปเดตสถานะพรีออเดอร์สำเร็จ'),
                        backgroundColor: AppConstants.successColor,
                      ),
                    );
                    _loadPreorders();
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('เกิดข้อผิดพลาดในการอัปเดตสถานะ: $e'),
                        backgroundColor: AppConstants.errorColor,
                      ),
                    );
                  }
                }
              },
              child: const Text('บันทึก'),
            ),
          ],
        );
      },
    );
  }

  List<Map<String, dynamic>> _extractItems(Map<String, dynamic> preorder) {
    final rawItems = preorder['items'] as List<dynamic>?;
    if (rawItems == null) return [];
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> _downloadInvoice(Map<String, dynamic> preorder) async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('กำลังสร้างบิล PDF...'),
        duration: const Duration(seconds: 2),
        backgroundColor: AppConstants.infoColor,
      ),
    );

    try {
      await PdfInvoiceService.generatePreorderInvoice(preorder: preorder);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('ดาวน์โหลดบิลเรียบร้อย'),
          backgroundColor: AppConstants.successColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ไม่สามารถสร้างบิลได้: $e'),
          backgroundColor: AppConstants.errorColor,
        ),
      );
    }
  }

  Widget _buildItemsPreview(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(
            context,
          ).colorScheme.surfaceVariant.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
        ),
        child: Row(
          children: [
            Icon(Icons.shopping_bag_outlined, color: _primaryColor, size: 18),
            const SizedBox(width: 8),
            Text(
              'ยังไม่มีรายการสินค้า',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    final storeGroups = _groupItemsByStore(items);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shopping_bag_rounded, color: _primaryColor, size: 18),
              const SizedBox(width: 8),
              Text(
                'รายการที่สั่ง (${items.length})',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...storeGroups.asMap().entries.map((entry) {
            final group = entry.value;
            final store = group['store'] as Map<String, dynamic>;
            final storeName = store['name']?.toString() ?? 'ไม่ระบุร้าน';
            final groupItems = List<Map<String, dynamic>>.from(group['items']);
            final previewItems = groupItems.take(2).toList();
            final hasMore = groupItems.length > previewItems.length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStoreHeader(store, compact: true),
                const SizedBox(height: 4),
                ...previewItems.map(
                  (item) => _buildItemRow(item, storeName: storeName),
                ),
                if (hasMore)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '+${groupItems.length - previewItems.length} รายการจากร้านนี้ (ดูทั้งหมดในรายละเอียด)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                if (entry.key != storeGroups.length - 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Divider(
                      height: 1,
                      color: Theme.of(
                        context,
                      ).colorScheme.outline.withOpacity(0.2),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildItemsList(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(
            context,
          ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.shopping_bag_outlined, color: _primaryColor),
            const SizedBox(width: 8),
            Text(
              'ไม่มีรายการสินค้า',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    final storeGroups = _groupItemsByStore(items);

    return Column(
      children: storeGroups.map((group) {
        final store = group['store'] as Map<String, dynamic>;
        final storeName = store['name']?.toString() ?? 'ไม่ระบุร้าน';
        final storeItems = List<Map<String, dynamic>>.from(group['items']);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surfaceVariant.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStoreHeader(store),
              const SizedBox(height: 8),
              ...storeItems.asMap().entries.map((entry) {
                final item = entry.value;
                final isLast = entry.key == storeItems.length - 1;
                return Column(
                  children: [
                    _buildItemRow(item, storeName: storeName),
                    if (!isLast)
                      Divider(
                        height: 1,
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.withOpacity(0.15),
                      ),
                  ],
                );
              }),
            ],
          ),
        );
      }).toList(),
    );
  }

  List<Map<String, dynamic>> _groupItemsByStore(
    List<Map<String, dynamic>> items,
  ) {
    final Map<String, Map<String, dynamic>> grouped = {};

    for (final item in items) {
      final store = (item['store'] as Map<String, dynamic>?) ?? {};
      final fallbackStoreName =
          item['store_name_snapshot']?.toString() ?? 'ไม่ระบุร้าน';
      final storeId =
          store['id']?.toString() ??
          item['store_id']?.toString() ??
          fallbackStoreName;

      final group = grouped.putIfAbsent(storeId, () {
        final mergedStore = Map<String, dynamic>.from(store);
        mergedStore['id'] ??= storeId;
        mergedStore['name'] ??= fallbackStoreName;
        mergedStore['address'] ??= store['address'] ?? '';
        mergedStore['latitude'] ??= store['latitude'];
        mergedStore['longitude'] ??= store['longitude'];

        return {'store': mergedStore, 'items': <Map<String, dynamic>>[]};
      });

      (group['items'] as List<Map<String, dynamic>>).add(item);
    }

    return grouped.values.toList();
  }

  Widget _buildStoreHeader(Map<String, dynamic> store, {bool compact = false}) {
    final storeName = store['name']?.toString() ?? 'ไม่ระบุร้าน';
    final latitude = double.tryParse(store['latitude']?.toString() ?? '');
    final longitude = double.tryParse(store['longitude']?.toString() ?? '');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.storefront_rounded,
          color: _primaryColor,
          size: compact ? 18 : 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                storeName,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        if (latitude != null && longitude != null)
          TextButton.icon(
            onPressed: () => _openStoreLocation(store),
            icon: Icon(Icons.map_outlined, size: compact ? 16 : 18),
            label: Text(
              'แผนที่ร้าน',
              style: TextStyle(fontSize: compact ? 12 : 14),
            ),
          ),
      ],
    );
  }

  Widget _buildItemRow(Map<String, dynamic> item, {String? storeName}) {
    final qty = item['qty'] ?? 0;
    final unit = item['unit'] ?? 'ชิ้น';
    final subtotal = double.tryParse(item['subtotal']?.toString() ?? '0') ?? 0;
    final productName = item['product_name_snapshot']?.toString() ?? '-';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                productName,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                'จำนวน: $qty $unit',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (storeName != null && storeName.isNotEmpty)
                Text(
                  'ร้าน: $storeName',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              if ((item['notes'] ?? '').toString().isNotEmpty)
                Text(
                  'หมายเหตุ: ${item['notes']}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppConstants.infoColor,
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '฿${subtotal.toStringAsFixed(2)}',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppConstants.successColor,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _searchController.dispose();
    _preordersNotifier.dispose();
    _isLoadingNotifier.dispose();
    _totalItemsNotifier.dispose();
    super.dispose();
  }

  Future<void> _loadPreorders() async {
    try {
      _isLoadingNotifier.value = true;

      final preorders = await _supabaseService.getPreorders(
        page: _currentPage,
        itemsPerPage: _itemsPerPage,
        status: _selectedStatus,
        searchQuery: _searchQuery,
      );

      final totalCount = await _supabaseService.getPreordersCount(
        status: _selectedStatus,
        searchQuery: _searchQuery,
      );

      _preordersNotifier.value = preorders;
      _totalItemsNotifier.value = totalCount;
      _isLoadingNotifier.value = false;
    } catch (e) {
      print('Error loading preorders: $e');
      _isLoadingNotifier.value = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เกิดข้อผิดพลาดในการโหลดพรีออเดอร์: $e'),
          backgroundColor: AppConstants.errorColor,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _applyFilters() {
    _loadPreorders();
  }

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
    _loadPreorders();
  }

  void _onItemsPerPageChanged(int itemsPerPage) {
    setState(() {
      _itemsPerPage = itemsPerPage;
      _currentPage = 1;
    });
    _loadPreorders();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: ValueListenableBuilder<bool>(
        valueListenable: _isLoadingNotifier,
        builder: (context, isLoading, child) {
          if (isLoading && _preordersNotifier.value.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('กำลังโหลดข้อมูลพรีออเดอร์...'),
                ],
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 32),
                _buildContent(),
              ],
            ),
          );
        },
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
              'จัดการพรีออเดอร์',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'ติดตามสถานะ ชำระมัดจำ และกำหนดการจัดส่งในรอบพรุ่งนี้',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        IconButton(
          onPressed: _loadPreorders,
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
            _buildSearchAndFilter(),
            const SizedBox(height: 24),
            ValueListenableBuilder<List<Map<String, dynamic>>>(
              valueListenable: _preordersNotifier,
              builder: (context, preorders, child) {
                return Column(
                  children: [
                    _buildPreordersList(_isLoadingNotifier.value, preorders),
                    if (!_isLoadingNotifier.value && preorders.isNotEmpty)
                      ValueListenableBuilder<int>(
                        valueListenable: _totalItemsNotifier,
                        builder: (context, totalItems, child) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 24),
                            child: PaginationWidget(
                              currentPage: _currentPage,
                              totalPages: PaginationService.calculateTotalPages(
                                totalItems,
                                _itemsPerPage,
                              ),
                              totalItems: totalItems,
                              itemsPerPage: _itemsPerPage,
                              itemsPerPageOptions: _itemsPerPageOptions,
                              onPageChanged: _onPageChanged,
                              onItemsPerPageChanged: _onItemsPerPageChanged,
                              isLoading: _isLoadingNotifier.value,
                            ),
                          );
                        },
                      ),
                  ],
                );
              },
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
            controller: _searchController,
            decoration: InputDecoration(
              hintText:
                  'ค้นหาเลขพรีออเดอร์ ลูกค้า ร้านค้า หรือที่อยู่จัดส่ง...',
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
              _searchQuery = value;
              _currentPage = 1;
              _searchDebounceTimer?.cancel();
              _searchDebounceTimer = Timer(
                const Duration(milliseconds: 500),
                _applyFilters,
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _primaryColor.withValues(alpha: 0.2),
                  ),
                ),
                child: DropdownButton<String>(
                  value: _selectedStatus,
                  isExpanded: true,
                  underline: Container(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('สถานะทั้งหมด')),
                    DropdownMenuItem(
                      value: 'pending_deposit',
                      child: Text('รอชำระมัดจำ'),
                    ),
                    DropdownMenuItem(
                      value: 'verifying_deposit',
                      child: Text('ตรวจสอบมัดจำ'),
                    ),
                    DropdownMenuItem(
                      value: 'deposit_confirmed',
                      child: Text('ยืนยันมัดจำแล้ว'),
                    ),
                    DropdownMenuItem(
                      value: 'preparing',
                      child: Text('กำลังรวบรวมสินค้า'),
                    ),
                    DropdownMenuItem(
                      value: 'items_ready',
                      child: Text('สินค้าพร้อมส่ง'),
                    ),
                    DropdownMenuItem(
                      value: 'pending_balance',
                      child: Text('รอชำระยอดที่เหลือ'),
                    ),
                    DropdownMenuItem(
                      value: 'ready_for_delivery',
                      child: Text('พร้อมจัดส่ง'),
                    ),
                    DropdownMenuItem(
                      value: 'delivering',
                      child: Text('กำลังจัดส่ง'),
                    ),
                    DropdownMenuItem(
                      value: 'delivered',
                      child: Text('จัดส่งแล้ว'),
                    ),
                    DropdownMenuItem(value: 'cancelled', child: Text('ยกเลิก')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedStatus = value ?? 'all';
                      _currentPage = 1;
                    });
                    _applyFilters();
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPreordersList(
    bool isLoading,
    List<Map<String, dynamic>> preorders,
  ) {
    if (isLoading && preorders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (preorders.isEmpty) {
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
                Icons.receipt_long_rounded,
                color: _primaryColor,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'ยังไม่มีพรีออเดอร์',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ระบบจะรวบรวมพรีออเดอร์ที่ลูกค้าสั่งล่วงหน้ามาแสดงที่นี่',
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
      itemCount: preorders.length,
      itemBuilder: (context, index) {
        return _buildPreorderItem(preorders[index]);
      },
    );
  }

  Widget _buildPreorderItem(Map<String, dynamic> preorder) {
    final String preorderNumber = preorder['preorder_number'] ?? '-';
    final Map<String, dynamic>? customer = preorder['customer'];
    final Map<String, dynamic>? deliveryWindow = preorder['delivery_window'];
    final Map<String, dynamic>? baseOrder = preorder['base_order'];
    final List<Map<String, dynamic>> items = _extractItems(preorder);

    final double totalAmount =
        double.tryParse(preorder['total_amount']?.toString() ?? '0') ?? 0;
    final double requiredDeposit =
        double.tryParse(preorder['required_deposit']?.toString() ?? '0') ?? 0;
    final double deliveryFee =
        double.tryParse(preorder['delivery_fee']?.toString() ?? '0') ?? 0;
    final double balanceFee =
        double.tryParse(preorder['balance_fee']?.toString() ?? '0') ?? 0;
    final double distanceKm =
        double.tryParse(preorder['distance_km']?.toString() ?? '0') ?? 0;
    final double? latitude = double.tryParse(
      preorder['delivery_latitude']?.toString() ?? '',
    );
    final double? longitude = double.tryParse(
      preorder['delivery_longitude']?.toString() ?? '',
    );

    final scheduledDate = preorder['scheduled_delivery_date'] != null
        ? DateTime.tryParse(preorder['scheduled_delivery_date'].toString())
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.receipt_long_rounded, color: _primaryColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#$preorderNumber',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    if (baseOrder != null && baseOrder.isNotEmpty)
                      Text(
                        'ฐานจากออเดอร์ #${baseOrder['order_number'] ?? baseOrder['id']}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildStatusChip(
                    label: _getStatusText(
                      preorder['status'] ?? 'pending_deposit',
                    ),
                    color: _getStatusColor(
                      preorder['status'] ?? 'pending_deposit',
                    ),
                  ),
                  _buildStatusChip(
                    label: _getDepositStatusText(
                      preorder['deposit_status'] ?? 'pending',
                    ),
                    color: _getDepositStatusColor(
                      preorder['deposit_status'] ?? 'pending',
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabelValue(
                      icon: Icons.person_rounded,
                      label: 'ลูกค้า',
                      value: customer?['full_name'] ?? 'ไม่ระบุ',
                    ),
                    const SizedBox(height: 8),
                    _buildLabelValue(
                      icon: Icons.call_rounded,
                      label: 'ติดต่อ',
                      value: customer?['phone'] ?? '-',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabelValue(
                      icon: Icons.calendar_month_rounded,
                      label: 'จัดส่งวันที่',
                      value: scheduledDate != null
                          ? '${scheduledDate.day.toString().padLeft(2, '0')}/${scheduledDate.month.toString().padLeft(2, '0')}/${scheduledDate.year}'
                          : '-',
                    ),
                    const SizedBox(height: 8),
                    _buildLabelValue(
                      icon: Icons.schedule_rounded,
                      label: 'รอบจัดส่ง',
                      value: deliveryWindow?['name'] ?? 'ไม่เลือก',
                    ),
                    const SizedBox(height: 8),
                    _buildLabelValue(
                      icon: Icons.social_distance_rounded,
                      label: 'ระยะทางโดยประมาณ',
                      value: distanceKm > 0
                          ? '${distanceKm.toStringAsFixed(1)} กม.'
                          : 'ไม่ระบุ',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabelValue(
                      icon: Icons.payments_rounded,
                      label: 'ยอดรวม',
                      value: '฿${totalAmount.toStringAsFixed(2)}',
                      valueColor: AppConstants.successColor,
                    ),
                    const SizedBox(height: 8),
                    _buildLabelValue(
                      icon: Icons.savings_rounded,
                      label: 'มัดจำที่ต้องชำระ',
                      value: '฿${requiredDeposit.toStringAsFixed(2)}',
                      valueColor: AppConstants.warningColor,
                    ),
                    const SizedBox(height: 8),
                    _buildLabelValue(
                      icon: Icons.delivery_dining_rounded,
                      label: 'ค่าส่ง',
                      value: deliveryFee > 0
                          ? '฿${deliveryFee.toStringAsFixed(2)}'
                          : '-',
                      valueColor: AppConstants.infoColor,
                    ),
                    if (balanceFee > 0) ...[
                      const SizedBox(height: 8),
                      _buildLabelValue(
                        icon: Icons.request_page_rounded,
                        label: 'ค่าธรรมเนียมปลายทาง',
                        value: '฿${balanceFee.toStringAsFixed(2)}',
                        valueColor: AppConstants.infoColor,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildItemsPreview(items),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _buildLabelValue(
                  icon: Icons.location_on_rounded,
                  label: 'ที่อยู่จัดส่ง',
                  value: preorder['delivery_address'] ?? '-',
                ),
              ),
              const SizedBox(width: 12),
              if (latitude != null && longitude != null)
                TextButton.icon(
                  onPressed: () => _openDeliveryLocation(preorder),
                  icon: const Icon(Icons.map_rounded, size: 18),
                  label: const Text('เปิดแผนที่'),
                ),
              if (latitude != null && longitude != null)
                const SizedBox(width: 12),
              TextButton.icon(
                onPressed: () => _downloadInvoice(preorder),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text('ออกบิล'),
              ),
              const SizedBox(width: 12),
              TextButton.icon(
                onPressed: () => _showStatusEditDialog(preorder),
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: const Text('การดำเนินงาน'),
              ),
              const SizedBox(width: 12),
              TextButton.icon(
                onPressed: () => _showPreorderDetails(preorder),
                icon: const Icon(Icons.visibility_rounded, size: 18),
                label: const Text('ดูรายละเอียด'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildLabelValue({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: _primaryColor),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showPreorderDetails(Map<String, dynamic> preorder) {
    final Map<String, dynamic>? customer = preorder['customer'];
    final Map<String, dynamic>? deliveryWindow = preorder['delivery_window'];
    final Map<String, dynamic>? baseOrder = preorder['base_order'];
    final double? latitude = double.tryParse(
      preorder['delivery_latitude']?.toString() ?? '',
    );
    final double? longitude = double.tryParse(
      preorder['delivery_longitude']?.toString() ?? '',
    );
    final List<Map<String, dynamic>> items = _extractItems(preorder);
    final double subtotalAmount =
        double.tryParse(preorder['subtotal']?.toString() ?? '0') ?? 0;
    final double deliveryFee =
        double.tryParse(preorder['delivery_fee']?.toString() ?? '0') ?? 0;
    final double balanceFee =
        double.tryParse(preorder['balance_fee']?.toString() ?? '0') ?? 0;
    final double distanceKm =
        double.tryParse(preorder['distance_km']?.toString() ?? '0') ?? 0;

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(Icons.receipt_long_rounded, color: _primaryColor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'รายละเอียดพรีออเดอร์ #${preorder['preorder_number'] ?? preorder['id']}',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: _primaryColor,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildDetailRow('ลูกค้า', customer?['full_name'] ?? '-'),
                _buildDetailRow('เบอร์โทรลูกค้า', customer?['phone'] ?? '-'),
                _buildDetailRow('อีเมลลูกค้า', customer?['email'] ?? '-'),
                _buildDetailRow(
                  'สถานะ',
                  _getStatusText(preorder['status'] ?? 'pending_deposit'),
                ),
                _buildDetailRow(
                  'สถานะมัดจำ',
                  _getDepositStatusText(
                    preorder['deposit_status'] ?? 'pending',
                  ),
                ),
                _buildDetailRow(
                  'ยอดรวม',
                  '฿${(double.tryParse(preorder['total_amount']?.toString() ?? '0') ?? 0).toStringAsFixed(2)}',
                ),
                _buildDetailRow(
                  'ยอดสินค้าก่อนค่าส่ง',
                  '฿${subtotalAmount.toStringAsFixed(2)}',
                ),
                _buildDetailRow(
                  'ค่าส่ง',
                  deliveryFee > 0
                      ? '฿${deliveryFee.toStringAsFixed(2)}'
                      : 'ไม่คิดค่าส่ง',
                ),
                if (balanceFee > 0)
                  _buildDetailRow(
                    'ค่าธรรมเนียมเก็บเงินปลายทาง',
                    '฿${balanceFee.toStringAsFixed(2)}',
                  ),
                _buildDetailRow(
                  'มัดจำที่ต้องชำระ',
                  '฿${(double.tryParse(preorder['required_deposit']?.toString() ?? '0') ?? 0).toStringAsFixed(2)}',
                ),
                _buildDetailRow(
                  'ที่อยู่จัดส่ง',
                  preorder['delivery_address'] ?? '-',
                ),
                _buildDetailRow('รอบจัดส่ง', deliveryWindow?['name'] ?? '-'),
                if (baseOrder != null && baseOrder.isNotEmpty)
                  _buildDetailRow(
                    'เชื่อมกับออเดอร์',
                    '#${baseOrder['order_number'] ?? baseOrder['id']}',
                  ),
                if (distanceKm > 0)
                  _buildDetailRow(
                    'ระยะทางโดยประมาณ',
                    '${distanceKm.toStringAsFixed(1)} กม.',
                  ),
                const SizedBox(height: 16),
                _buildItemsList(items),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _downloadInvoice(preorder),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('ออกบิล'),
                    ),
                  ],
                ),
                if (latitude != null && longitude != null) ...[
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _openDeliveryLocation(preorder),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('เปิดตำแหน่งใน Google Maps'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.infoColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openDeliveryLocation(Map<String, dynamic> preorder) async {
    final double? latitude = double.tryParse(
      preorder['delivery_latitude']?.toString() ?? '',
    );
    final double? longitude = double.tryParse(
      preorder['delivery_longitude']?.toString() ?? '',
    );
    if (latitude == null || longitude == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('ไม่พบพิกัดการจัดส่ง'),
          backgroundColor: AppConstants.warningColor,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    final url =
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('ไม่สามารถเปิด Google Maps ได้'),
          backgroundColor: AppConstants.errorColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildDetailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending_deposit':
        return 'รอชำระมัดจำ';
      case 'verifying_deposit':
        return 'ตรวจสอบมัดจำ';
      case 'deposit_confirmed':
        return 'ยืนยันมัดจำแล้ว';
      case 'preparing':
        return 'กำลังรวบรวมสินค้า';
      case 'items_ready':
        return 'สินค้าพร้อมส่ง';
      case 'pending_balance':
        return 'รอชำระยอดที่เหลือ';
      case 'ready_for_delivery':
        return 'พร้อมจัดส่ง';
      case 'delivering':
        return 'กำลังจัดส่ง';
      case 'delivered':
        return 'จัดส่งแล้ว';
      case 'cancelled':
        return 'ยกเลิก';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending_deposit':
      case 'verifying_deposit':
        return AppConstants.warningColor;
      case 'deposit_confirmed':
      case 'preparing':
      case 'items_ready':
      case 'ready_for_delivery':
        return _primaryColor;
      case 'pending_balance':
        return AppConstants.infoColor;
      case 'delivering':
      case 'delivered':
        return AppConstants.successColor;
      case 'cancelled':
        return AppConstants.errorColor;
      default:
        return AppConstants.textSecondary;
    }
  }

  String _getDepositStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'รอชำระมัดจำ';
      case 'paid':
        return 'ชำระมัดจำแล้ว';
      case 'forfeited':
        return 'ริบเงินมัดจำ';
      case 'refunded':
        return 'คืนเงินมัดจำ';
      default:
        return status;
    }
  }

  Color _getDepositStatusColor(String status) {
    switch (status) {
      case 'pending':
        return AppConstants.warningColor;
      case 'paid':
        return AppConstants.successColor;
      case 'refunded':
        return AppConstants.infoColor;
      case 'forfeited':
        return AppConstants.errorColor;
      default:
        return AppConstants.textSecondary;
    }
  }
}
