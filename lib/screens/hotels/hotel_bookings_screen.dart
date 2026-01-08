import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import '../../services/pagination_service.dart';
import '../../widgets/pagination_widget.dart';
import 'hotel_booking_form_screen.dart';

class HotelBookingsScreen extends StatefulWidget {
  final String? hotelId;
  final String? hotelName;

  const HotelBookingsScreen({super.key, this.hotelId, this.hotelName});

  // Factory constructor สำหรับแสดงการจองทั้งหมด
  const HotelBookingsScreen.all({super.key}) : hotelId = null, hotelName = null;

  @override
  State<HotelBookingsScreen> createState() => _HotelBookingsScreenState();
}

class _HotelBookingsScreenState extends State<HotelBookingsScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final Color _primaryColor = const Color(0xFF0BC514);
  List<Map<String, dynamic>> _bookings = [];
  List<Map<String, dynamic>> _allBookings = [];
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
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final bookings = await _supabaseService.getHotelBookings(
        hotelId: widget.hotelId,
      );
      final totalCount = await _supabaseService.getHotelBookingsCount(
        hotelId: widget.hotelId,
      );

      setState(() {
        _allBookings = bookings;
        _totalItems = totalCount;
        _isLoading = false;
      });

      _applyFilters();
    } catch (e) {
      print('Error loading bookings: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    final filtered = _allBookings.where((booking) {
      final matchesStatus =
          _selectedStatus == 'all' ||
          booking['booking_status'] == _selectedStatus;
      final matchesSearch =
          _searchQuery.isEmpty ||
          (booking['booking_number'] ?? '').toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ) ||
          (booking['customer_name'] ?? '').toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          ) ||
          (booking['customer_email'] ?? '').toString().toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );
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
      _bookings = filtered.sublist(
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

  Future<void> _updateBookingStatus(String bookingId, String newStatus) async {
    try {
      await _supabaseService.updateHotelBooking(bookingId, {
        'booking_status': newStatus,
      });

      _loadBookings();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('อัปเดตสถานะการจองเรียบร้อยแล้ว'),
            backgroundColor: _primaryColor,
          ),
        );
      }
    } catch (e) {
      print('Error updating booking status: $e');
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

  Color _getStatusColor(String status) {
    switch (status) {
      case 'confirmed':
        return _primaryColor;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Theme.of(context).colorScheme.error;
      case 'completed':
        return Colors.green;
      case 'no_show':
        return Colors.grey;
      default:
        return Theme.of(context).colorScheme.onSurfaceVariant;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'confirmed':
        return 'ยืนยันแล้ว';
      case 'pending':
        return 'รอการยืนยัน';
      case 'cancelled':
        return 'ยกเลิก';
      case 'completed':
        return 'เสร็จสิ้น';
      case 'no_show':
        return 'ไม่มา';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          widget.hotelName != null
              ? 'การจอง - ${widget.hotelName}'
              : 'จัดการการจองโรงแรม',
        ),
        actions: [
          IconButton(
            onPressed: _loadBookings,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'รีเฟรชข้อมูล',
          ),
        ],
      ),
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
                  const SizedBox(height: 24),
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
              'จัดการการจองโรงแรม',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'จัดการข้อมูลการจองทั้งหมดในระบบ',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        ElevatedButton.icon(
          onPressed: () async {
            final result = await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) =>
                    HotelBookingFormScreen(hotelId: widget.hotelId),
              ),
            );

            if (result == true) {
              _loadBookings();
            }
          },
          icon: const Icon(Icons.add_rounded),
          label: const Text('เพิ่มการจอง'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryColor,
            foregroundColor: AppConstants.surfaceColor,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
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
            _buildBookingsList(),
            if (!_isLoading && _bookings.isNotEmpty)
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
              hintText: 'ค้นหาการจอง...',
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
              DropdownMenuItem(value: 'pending', child: Text('รอการยืนยัน')),
              DropdownMenuItem(value: 'confirmed', child: Text('ยืนยันแล้ว')),
              DropdownMenuItem(value: 'completed', child: Text('เสร็จสิ้น')),
              DropdownMenuItem(value: 'cancelled', child: Text('ยกเลิก')),
              DropdownMenuItem(value: 'no_show', child: Text('ไม่มา')),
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

  Widget _buildBookingsList() {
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

    if (_bookings.isEmpty) {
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
              child: Icon(Icons.book_outlined, size: 32, color: _primaryColor),
            ),
            const SizedBox(height: 16),
            Text(
              'ไม่พบการจอง',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ลองเปลี่ยนเงื่อนไขการค้นหาหรือเพิ่มการจองใหม่',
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
      itemCount: _bookings.length,
      itemBuilder: (context, index) {
        return _buildBookingItem(context, _bookings[index]);
      },
    );
  }

  Widget _buildBookingItem(BuildContext context, Map<String, dynamic> booking) {
    final bookingNumber = booking['booking_number'] ?? 'ไม่ระบุ';
    final customerName = booking['customer_name'] ?? 'ไม่ระบุ';
    final customerEmail = booking['customer_email'] ?? 'ไม่ระบุ';
    final customerPhone = booking['customer_phone'] ?? 'ไม่ระบุ';
    final bookingStatus = booking['booking_status'] ?? 'pending';
    final totalAmount = booking['total_amount'] ?? 0.0;
    final checkInDate = booking['check_in_date'] != null
        ? DateTime.parse(booking['check_in_date'])
        : null;
    final checkOutDate = booking['check_out_date'] != null
        ? DateTime.parse(booking['check_out_date'])
        : null;
    final createdAt = booking['created_at'] != null
        ? DateTime.parse(booking['created_at'])
        : DateTime.now();

    // ดึงชื่อโรงแรม
    String hotelName = 'ไม่ระบุ';
    if (booking['hotel_properties'] != null &&
        booking['hotel_properties'] is Map) {
      hotelName = booking['hotel_properties']['hotel_name'] ?? 'ไม่ระบุ';
    } else if (widget.hotelName != null) {
      hotelName = widget.hotelName!;
    }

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
          bookingNumber,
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
            Text(
              'โรงแรม: $hotelName',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  size: 14,
                  color: _primaryColor,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    customerName,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.email_outlined, size: 14, color: _primaryColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    customerEmail,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.phone_outlined, size: 14, color: _primaryColor),
                const SizedBox(width: 4),
                Text(
                  customerPhone,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            if (checkInDate != null || checkOutDate != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  if (checkInDate != null) ...[
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: _primaryColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Check-in: ${DateFormat('dd/MM/yyyy').format(checkInDate)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  if (checkOutDate != null && checkInDate != null)
                    const SizedBox(width: 12),
                  if (checkOutDate != null) ...[
                    Icon(Icons.event_outlined, size: 14, color: _primaryColor),
                    const SizedBox(width: 4),
                    Text(
                      'Check-out: ${DateFormat('dd/MM/yyyy').format(checkOutDate)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(
                      bookingStatus,
                    ).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _getStatusColor(
                        bookingStatus,
                      ).withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: DropdownButton<String>(
                    value: bookingStatus,
                    underline: Container(),
                    icon: Icon(
                      Icons.arrow_drop_down_rounded,
                      color: _getStatusColor(bookingStatus),
                      size: 20,
                    ),
                    iconSize: 20,
                    isDense: true,
                    style: TextStyle(
                      color: _getStatusColor(bookingStatus),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'pending',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.pending_rounded, size: 16),
                            SizedBox(width: 6),
                            Text('รอการยืนยัน'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'confirmed',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_rounded, size: 16),
                            SizedBox(width: 6),
                            Text('ยืนยันแล้ว'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'completed',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.done_all_rounded, size: 16),
                            SizedBox(width: 6),
                            Text('เสร็จสิ้น'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'cancelled',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.cancel_rounded, size: 16),
                            SizedBox(width: 6),
                            Text('ยกเลิก'),
                          ],
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'no_show',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.person_off_rounded, size: 16),
                            SizedBox(width: 6),
                            Text('ไม่มา'),
                          ],
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null && value != bookingStatus) {
                        _updateBookingStatus(booking['id'], value);
                      }
                    },
                    selectedItemBuilder: (context) {
                      return [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getStatusIcon(bookingStatus),
                              size: 16,
                              color: _getStatusColor(bookingStatus),
                            ),
                            const SizedBox(width: 6),
                            Text(_getStatusText(bookingStatus)),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getStatusIcon(bookingStatus),
                              size: 16,
                              color: _getStatusColor(bookingStatus),
                            ),
                            const SizedBox(width: 6),
                            Text(_getStatusText(bookingStatus)),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getStatusIcon(bookingStatus),
                              size: 16,
                              color: _getStatusColor(bookingStatus),
                            ),
                            const SizedBox(width: 6),
                            Text(_getStatusText(bookingStatus)),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getStatusIcon(bookingStatus),
                              size: 16,
                              color: _getStatusColor(bookingStatus),
                            ),
                            const SizedBox(width: 6),
                            Text(_getStatusText(bookingStatus)),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getStatusIcon(bookingStatus),
                              size: 16,
                              color: _getStatusColor(bookingStatus),
                            ),
                            const SizedBox(width: 6),
                            Text(_getStatusText(bookingStatus)),
                          ],
                        ),
                      ];
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.attach_money_rounded,
                        size: 16,
                        color: const Color(0xFF4CAF50),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${totalAmount.toStringAsFixed(2)} บาท',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF4CAF50),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
        trailing: IconButton(
          onPressed: () async {
            final result = await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => HotelBookingFormScreen(
                  booking: booking,
                  hotelId: widget.hotelId,
                ),
              ),
            );

            if (result == true) {
              _loadBookings();
            }
          },
          icon: Icon(Icons.edit_rounded, color: _primaryColor),
          tooltip: 'แก้ไขการจอง',
        ),
      ),
    );
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'confirmed':
        return Icons.check_circle_rounded;
      case 'pending':
        return Icons.pending_rounded;
      case 'cancelled':
        return Icons.cancel_rounded;
      case 'completed':
        return Icons.done_all_rounded;
      case 'no_show':
        return Icons.person_off_rounded;
      default:
        return Icons.info_rounded;
    }
  }
}
