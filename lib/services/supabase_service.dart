import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

import 'package:postgrest/postgrest.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

enum UserOrderFilterType { string, number, date }

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  late final SupabaseClient _client;

  Future<void> initialize() async {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
    _client = Supabase.instance.client;
  }

  SupabaseClient get client => _client;

  // Auth methods
  Future<AuthResponse> signInWithEmail(String email, String password) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  // ตรวจสอบ session ปัจจุบัน
  Future<bool> isAuthenticated() async {
    try {
      final session = _client.auth.currentSession;
      return session != null;
    } catch (e) {
      return false;
    }
  }

  // Database methods
  Future<List<Map<String, dynamic>>> getUsers({
    int? page,
    int? itemsPerPage,
  }) async {
    var query = _client
        .from('users')
        .select()
        .order('created_at', ascending: false);

    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      query = query.range(offset, offset + itemsPerPage - 1);
    }

    final response = await query;
    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> getPreorders({
    int? page,
    int? itemsPerPage,
    String? status,
    String? searchQuery,
  }) async {
    PostgrestFilterBuilder query = _client.from('preorder_orders').select('''
          id,
          preorder_number,
          customer_id,
          scheduled_delivery_date,
          delivery_window_id,
          delivery_address,
          delivery_latitude,
          delivery_longitude,
          distance_km,
          subtotal,
          delivery_fee,
          balance_fee,
          total_amount,
          required_deposit,
          deposit_status,
          status,
          notes,
          base_order_id,
          created_at,
          updated_at,
          customer:users!preorder_orders_customer_id_fkey(
            id,
            full_name,
            phone,
            email,
            line_id
          ),
          delivery_window:delivery_windows!preorder_orders_delivery_window_id_fkey(
            id,
            name,
            start_time,
            end_time
          ),
          base_order:orders!preorder_orders_base_order_id_fkey(
            id,
            order_number,
            status
          ),
          items:preorder_items!preorder_items_preorder_order_id_fkey(
            id,
            store_id,
            product_name_snapshot,
            store_name_snapshot,
            qty,
            unit,
            custom_price,
            subtotal,
            notes,
            store:stores!preorder_items_store_id_fkey(
              id,
              name,
              address,
              latitude,
              longitude
            )
          )
        ''');

    if (status != null && status != 'all') {
      query = query.eq('status', status);
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      query = query.or(
        'preorder_number.ilike.%$searchQuery%,delivery_address.ilike.%$searchQuery%,notes.ilike.%$searchQuery%',
      );
    }

    PostgrestTransformBuilder orderedQuery = query
        .order('scheduled_delivery_date', ascending: false)
        .order('created_at', ascending: false);

    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      orderedQuery = orderedQuery.range(offset, offset + itemsPerPage - 1);
    }

    final response = await orderedQuery;
    final preorders = List<Map<String, dynamic>>.from(response);

    if (searchQuery != null && searchQuery.isNotEmpty) {
      final searchLower = searchQuery.toLowerCase();
      return preorders.where((order) {
        final customer = order['customer'] ?? {};
        final baseOrder = order['base_order'] ?? {};
        return order['id'].toString().toLowerCase().contains(searchLower) ||
            (order['preorder_number'] ?? '').toString().toLowerCase().contains(
              searchLower,
            ) ||
            (order['delivery_address'] ?? '').toString().toLowerCase().contains(
              searchLower,
            ) ||
            (order['notes'] ?? '').toString().toLowerCase().contains(
              searchLower,
            ) ||
            (customer['full_name'] ?? '').toString().toLowerCase().contains(
              searchLower,
            ) ||
            (customer['email'] ?? '').toString().toLowerCase().contains(
              searchLower,
            ) ||
            (customer['phone'] ?? '').toString().toLowerCase().contains(
              searchLower,
            ) ||
            (baseOrder['order_number'] ?? '').toString().toLowerCase().contains(
              searchLower,
            );
      }).toList();
    }

    return preorders;
  }

  Future<int> getPreordersCount({String? status, String? searchQuery}) async {
    try {
      PostgrestFilterBuilder query = _client
          .from('preorder_orders')
          .select('id');

      if (status != null && status != 'all') {
        query = query.eq('status', status);
      }

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.or(
          'preorder_number.ilike.%$searchQuery%,delivery_address.ilike.%$searchQuery%,notes.ilike.%$searchQuery%',
        );
      }

      final response = await query.count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting preorder orders: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getStores({
    int? page,
    int? itemsPerPage,
    String? zoneId,
  }) async {
    dynamic query = _client.from('stores').select('''
          *,
          users!stores_owner_id_fkey(
            id,
            full_name,
            email,
            phone,
            line_id
          ),
          zones!stores_zone_id_fkey(
            id,
            name,
            code
          )
        ''');

    // กรองตามโซน (สำหรับ zone-based admin)
    if (zoneId != null) {
      query = query.eq('zone_id', zoneId);
    }

    query = query.order('created_at', ascending: false);

    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      query = query.range(offset, offset + itemsPerPage - 1);
    }

    final response = await query;
    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> searchStores({
    String? searchQuery,
    int limit = 20,
  }) async {
    try {
      dynamic query = _client.from('stores').select('id, name, address, phone');

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.ilike('name', '%$searchQuery%');
      }

      query = query.order('name', ascending: true);
      query = query.limit(limit);

      final response = await query;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error searching stores: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getStoreById(String storeId) async {
    try {
      final response = await _client
          .from('stores')
          .select('id, name, address, phone')
          .eq('id', storeId)
          .maybeSingle();

      return response;
    } catch (e) {
      print('Error fetching store by ID: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getOrders({
    int? page,
    int? itemsPerPage,
    String? status,
    String? searchQuery,
    String? zoneId,
  }) async {
    // Construct the select string dynamically to handle !inner join
    String storeSelect;

    if (zoneId != null) {
      // Use !inner to ensure we filter by the store's zone (inner join)
      storeSelect = '''
          stores!orders_store_id_fkey!inner(
            id,
            name,
            phone,
            email,
            zone_id
          )
      ''';
    } else {
      // Use standard join (left join) when not filtering by zone
      storeSelect = '''
          stores!orders_store_id_fkey(
            id,
            name,
            phone,
            email,
            zone_id
          )
      ''';
    }

    String selectString =
        '''
          *,
          users!orders_customer_id_fkey(
            full_name,
            phone,
            email,
            line_id
          ),
          $storeSelect,
          rider_profile_view!orders_rider_id_fkey(
            rider_id,
            full_name,
            phone,
            email,
            license_plate,
            vehicle_type
          ),
          discount_codes!orders_discount_code_id_fkey(
            id,
            code,
            name,
            description,
            discount_type,
            discount_value,
            minimum_order_amount,
            maximum_discount_amount,
            usage_limit,
            used_count,
            is_active,
            valid_from,
            valid_until
          )
    ''';

    PostgrestFilterBuilder query = _client.from('orders').select(selectString);

    // กรองตามโซน (สำหรับ zone-based admin)
    if (zoneId != null) {
      query = query.eq('stores.zone_id', zoneId);
    }

    // กรองตามสถานะ
    if (status != null && status != 'all') {
      query = query.eq('status', status);
    }

    // กรองตาม search query
    if (searchQuery != null && searchQuery.isNotEmpty) {
      // ใช้ textSearch หรือ filter หลายคอลัมน์
      // เนื่องจาก Supabase PostgREST ไม่รองรับการค้นหาใน nested relations โดยตรง
      // และ id เป็น uuid type ไม่สามารถใช้ ilike ได้
      // ค้นหาเฉพาะ order_number และ special_instructions
      query = query.or(
        'order_number.ilike.%$searchQuery%,special_instructions.ilike.%$searchQuery%',
      );
    }

    // เรียงลำดับ
    PostgrestTransformBuilder orderedQuery = query.order(
      'created_at',
      ascending: false,
    );

    // ทำ pagination
    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      orderedQuery = orderedQuery.range(offset, offset + itemsPerPage - 1);
    }

    try {
      final response = await orderedQuery;

      final orders = List<Map<String, dynamic>>.from(response);

      // กรองข้อมูลที่ join มาในฝั่ง client สำหรับ search query
      // เพราะ Supabase ไม่สามารถค้นหาใน nested relations ได้โดยตรง
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final filteredOrders = orders.where((order) {
          final searchLower = searchQuery.toLowerCase();
          return order['id'].toString().toLowerCase().contains(searchLower) ||
              order['order_number'].toString().toLowerCase().contains(
                searchLower,
              ) ||
              (order['users']?['full_name'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(searchLower) ||
              (order['users']?['email'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(searchLower) ||
              (order['stores']?['name'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(searchLower) ||
              (order['rider_profile_view']?['full_name'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(searchLower) ||
              (order['special_instructions'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(searchLower) ||
              (order['discount_codes']?['code'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(searchLower) ||
              (order['discount_codes']?['description'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(searchLower);
        }).toList();

        return filteredOrders;
      }

      return orders;
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getRiders({
    int? page,
    int? itemsPerPage,
    String? zoneId,
  }) async {
    dynamic query = _client.from('rider_profile_view').select();

    // กรองตามโซน (สำหรับ zone-based admin)
    // Note: rider_profile_view should include zone_id from riders table
    if (zoneId != null) {
      query = query.eq('zone_id', zoneId);
    }

    query = query.order('created_at', ascending: false);

    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      query = query.range(offset, offset + itemsPerPage - 1);
    }

    final response = await query;
    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> getAvailableRiders({
    int? page,
    int? itemsPerPage,
  }) async {
    try {
      // ดึงข้อมูลจาก available_riders view
      var query = _client
          .from('available_riders')
          .select()
          .order('rating', ascending: false);

      if (page != null && itemsPerPage != null) {
        final offset = (page - 1) * itemsPerPage;
        query = query.range(offset, offset + itemsPerPage - 1);
      }

      final response = await query;
      final availableRiders = List<Map<String, dynamic>>.from(response);

      // เพิ่มข้อมูลรูปภาพจาก rider_profile_view
      for (int i = 0; i < availableRiders.length; i++) {
        final riderId = availableRiders[i]['rider_id'];
        if (riderId != null) {
          try {
            final riderResponse = await _client
                .from('rider_profile_view')
                .select('google_picture, avatar_url')
                .eq('rider_id', riderId)
                .single();

            availableRiders[i]['google_picture'] =
                riderResponse['google_picture'] ??
                riderResponse['avatar_url'] ??
                '';
          } catch (e) {
            print('Error fetching rider picture for $riderId: $e');
            availableRiders[i]['google_picture'] = '';
          }
        }
      }

      return availableRiders;
    } catch (e) {
      print('Error fetching available riders: $e');
      return [];
    }
  }

  Future<int> getOrdersCount({
    String? status,
    String? searchQuery,
    String? zoneId,
  }) async {
    try {
      String selectQuery = 'id';
      if (zoneId != null) {
        // use inner join to filter by store zone
        selectQuery = 'id, stores!inner(zone_id)';
      }

      PostgrestFilterBuilder query = _client.from('orders').select(selectQuery);

      // กรองตามโซน
      if (zoneId != null) {
        query = query.eq('stores.zone_id', zoneId);
      }

      // กรองตามสถานะ
      if (status != null && status != 'all') {
        query = query.eq('status', status);
      }

      // กรองตาม search query (เฉพาะคอลัมน์ใน orders table)
      if (searchQuery != null && searchQuery.isNotEmpty) {
        // id เป็น uuid type ไม่สามารถใช้ ilike ได้
        // ค้นหาเฉพาะ order_number และ special_instructions
        query = query.or(
          'order_number.ilike.%$searchQuery%,special_instructions.ilike.%$searchQuery%',
        );
      }

      final response = await query.count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting orders: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getStoreReviewStatistics({
    int? page,
    int? itemsPerPage,
    String? searchQuery,
  }) async {
    try {
      var query = _client.from('store_review_statistics').select('''
            store_id,
            store_name,
            store_image_url,
            average_rating,
            total_reviews,
            positive_review_percentage
          ''');

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.ilike('store_name', '%$searchQuery%');
      }

      // เรียงลำดับตามคะแนนเฉลี่ยและจำนวนรีวิว
      var orderedQuery = query
          .order('average_rating', ascending: false)
          .order('total_reviews', ascending: false);

      if (page != null && itemsPerPage != null) {
        final offset = (page - 1) * itemsPerPage;
        orderedQuery = orderedQuery.range(offset, offset + itemsPerPage - 1);
      }

      final response = await orderedQuery;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching store review statistics: $e');
      return [];
    }
  }

  Future<int> getStoreReviewStatisticsCount({String? searchQuery}) async {
    try {
      var query = _client.from('store_review_statistics').select('store_id');

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.ilike('store_name', '%$searchQuery%');
      }

      final response = await query.count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting store review statistics: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getRiderReviewStatistics({
    int? page,
    int? itemsPerPage,
    String? searchQuery,
  }) async {
    try {
      var query = _client.from('rider_review_stats').select('''
            rider_id,
            rider_name,
            average_rating,
            total_reviews
          ''');

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.ilike('rider_name', '%$searchQuery%');
      }

      // เรียงลำดับตามคะแนนเฉลี่ยและจำนวนรีวิว
      var orderedQuery = query
          .order('average_rating', ascending: false)
          .order('total_reviews', ascending: false);

      if (page != null && itemsPerPage != null) {
        final offset = (page - 1) * itemsPerPage;
        orderedQuery = orderedQuery.range(offset, offset + itemsPerPage - 1);
      }

      final response = await orderedQuery;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching rider review statistics: $e');
      return [];
    }
  }

  Future<int> getRiderReviewStatisticsCount({String? searchQuery}) async {
    try {
      var query = _client.from('rider_review_stats').select('rider_id');

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.ilike('rider_name', '%$searchQuery%');
      }

      final response = await query.count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting rider review statistics: $e');
      return 0;
    }
  }

  Future<Map<String, dynamic>> getUserOrderSummaryPage({
    int page = 1,
    int itemsPerPage = 10,
    String? filterColumn,
    String? filterValue,
    UserOrderFilterType filterType = UserOrderFilterType.string,
  }) async {
    final sanitizedPage = page < 1 ? 1 : page;
    final sanitizedItemsPerPage = itemsPerPage < 1 ? 10 : itemsPerPage;
    final start = (sanitizedPage - 1) * sanitizedItemsPerPage;
    final end = start + sanitizedItemsPerPage - 1;

    final trimmedValue = filterValue?.trim();
    final hasFilter =
        filterColumn != null && trimmedValue != null && trimmedValue.isNotEmpty;

    PostgrestTransformBuilder<PostgrestList> listQuery = _client
        .from('user_order_summary')
        .select(
          'user_id, user_name, user_email, total_orders, successful_orders, '
          'cancelled_orders, total_order_amount, total_completed_amount, '
          'max_completed_order_amount, min_completed_order_amount, last_order_at',
        );

    if (hasFilter) {
      listQuery = _applyUserOrderSummaryFilter(
        listQuery,
        filterColumn!,
        trimmedValue!,
        filterType,
      );
    }

    listQuery = listQuery.order('total_order_amount', ascending: false);

    final listResponse = await listQuery
        .range(start, end)
        .count(CountOption.exact);
    final data = listResponse.data
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
    final totalCount = listResponse.count;

    PostgrestTransformBuilder<PostgrestList> totalsQueryBuilder = _client
        .from('user_order_summary')
        .select(
          'total_orders,total_order_amount,total_completed_amount,successful_orders,cancelled_orders,max_completed_order_amount,min_completed_order_amount',
        );

    if (hasFilter) {
      totalsQueryBuilder = _applyUserOrderSummaryFilter(
        totalsQueryBuilder,
        filterColumn!,
        trimmedValue!,
        filterType,
      );
    }

    final PostgrestList totalsQuery = await totalsQueryBuilder;

    num totalOrders = 0;
    num successfulOrders = 0;
    num cancelledOrders = 0;
    num totalAmount = 0;
    num totalCompletedAmount = 0;
    num maxCompletedAmount = 0;
    num minCompletedAmount = 0;
    bool hasMin = false;

    for (final row in totalsQuery) {
      totalOrders += _toNum(row['total_orders']);
      successfulOrders += _toNum(row['successful_orders']);
      cancelledOrders += _toNum(row['cancelled_orders']);
      totalAmount += _toNum(row['total_order_amount']);
      totalCompletedAmount += _toNum(row['total_completed_amount']);

      final maxCandidate = _toNum(row['max_completed_order_amount']);
      if (maxCandidate > maxCompletedAmount) {
        maxCompletedAmount = maxCandidate;
      }

      final minCandidate = _toNum(row['min_completed_order_amount']);
      if (!hasMin || minCandidate < minCompletedAmount) {
        minCompletedAmount = minCandidate;
        hasMin = true;
      }
    }

    if (!hasMin) {
      minCompletedAmount = 0;
    }

    Map<String, num> aggregates = {
      'totalOrders': totalOrders,
      'successfulOrders': successfulOrders,
      'cancelledOrders': cancelledOrders,
      'totalAmount': totalAmount,
      'totalCompletedAmount': totalCompletedAmount,
      'maxCompletedAmount': maxCompletedAmount,
      'minCompletedAmount': minCompletedAmount,
    };

    return {'data': data, 'totalCount': totalCount, 'aggregates': aggregates};
  }

  PostgrestTransformBuilder<PostgrestList> _applyUserOrderSummaryFilter(
    PostgrestTransformBuilder<PostgrestList> query,
    String column,
    String value,
    UserOrderFilterType type,
  ) {
    if (query is! PostgrestFilterBuilder<PostgrestList>) {
      return query;
    }

    final filterBuilder = query;

    switch (type) {
      case UserOrderFilterType.string:
        final escaped = value.replaceAll('%', r'\%').replaceAll('_', r'\_');
        return filterBuilder.ilike(column, '%$escaped%');
      case UserOrderFilterType.number:
        final numericValue = num.tryParse(value);
        if (numericValue == null) {
          return filterBuilder;
        }
        return filterBuilder.eq(column, numericValue);
      case UserOrderFilterType.date:
        DateTime? parsedDate;
        try {
          parsedDate = DateTime.parse(value);
        } catch (_) {
          parsedDate = null;
        }

        if (parsedDate == null) {
          return filterBuilder;
        }

        final start = DateTime(
          parsedDate.year,
          parsedDate.month,
          parsedDate.day,
        );
        final end = start.add(const Duration(days: 1));
        filterBuilder.gte(column, start.toIso8601String());
        return filterBuilder.lt(column, end.toIso8601String());
    }
  }

  Future<List<Map<String, dynamic>>> getCurrentRiderAssignments({
    int? page,
    int? itemsPerPage,
  }) async {
    try {
      // ดึงข้อมูลจาก current_rider_assignments view
      var query = _client
          .from('current_rider_assignments')
          .select()
          .order('assigned_at', ascending: false);

      if (page != null && itemsPerPage != null) {
        final offset = (page - 1) * itemsPerPage;
        query = query.range(offset, offset + itemsPerPage - 1);
      }

      final response = await query;
      final assignments = List<Map<String, dynamic>>.from(response);

      // เพิ่มข้อมูลไรเดอร์จาก rider_profile_view
      for (int i = 0; i < assignments.length; i++) {
        final riderId = assignments[i]['rider_id'];
        if (riderId != null) {
          try {
            final riderResponse = await _client
                .from('rider_profile_view')
                .select()
                .eq('rider_id', riderId)
                .single();

            assignments[i]['rider_name'] =
                riderResponse['full_name'] ?? 'ไม่ระบุชื่อ';
            assignments[i]['rider_phone'] = riderResponse['phone'] ?? '';
            assignments[i]['rider_email'] = riderResponse['email'] ?? '';
            assignments[i]['rider_line_id'] = riderResponse['line_id'] ?? '';
            assignments[i]['vehicle_type'] =
                riderResponse['vehicle_type'] ?? '';
            assignments[i]['license_plate'] =
                riderResponse['license_plate'] ?? '';
            assignments[i]['rider_google_picture'] =
                riderResponse['google_picture'] ??
                riderResponse['avatar_url'] ??
                '';
          } catch (e) {
            print('Error fetching rider info for $riderId: $e');
            assignments[i]['rider_name'] = 'ไม่ระบุชื่อ';
            assignments[i]['rider_google_picture'] = '';
          }
        }
      }

      return assignments;
    } catch (e) {
      print('Error fetching current rider assignments: $e');
      return [];
    }
  }

  Future<int> getAvailableRidersCount() async {
    try {
      final response = await _client
          .from('available_riders')
          .select('rider_id');
      return response.length;
    } catch (e) {
      print('Error counting available riders: $e');
      return 0;
    }
  }

  Future<int> getCurrentRiderAssignmentsCount() async {
    try {
      final response = await _client
          .from('current_rider_assignments')
          .select('assignment_id');
      return response.length;
    } catch (e) {
      print('Error counting current rider assignments: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getNotifications() async {
    final response = await _client
        .from('notifications')
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  // Update methods
  Future<void> updateOrderStatus(String orderId, String status) async {
    try {
      // Get old status first
      final oldData = await _client
          .from('orders')
          .select('status, order_number')
          .eq('id', orderId)
          .maybeSingle();

      final oldStatus = oldData?['status'];
      final orderNumber = oldData?['order_number'] ?? orderId;

      // Update status
      await _client
          .from('orders')
          .update({
            'status': status,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', orderId);

      // Log activity
      await _logActivity(
        actionType: 'order',
        actionSubtype: 'update_status',
        targetTable: 'orders',
        targetId: orderId,
        targetName: orderNumber,
        oldValues: {'status': oldStatus},
        newValues: {'status': status},
        actionDetails:
            'Updated order $orderNumber status from $oldStatus to $status',
      );
    } catch (e) {
      await _logActivity(
        actionType: 'order',
        actionSubtype: 'update_status',
        targetTable: 'orders',
        targetId: orderId,
        actionDetails: 'Failed to update order status',
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updatePreorderStatus(String preorderId, String status) async {
    try {
      // Get old status first
      final oldData = await _client
          .from('preorder_orders')
          .select('status, preorder_number')
          .eq('id', preorderId)
          .maybeSingle();

      final oldStatus = oldData?['status'];
      final preorderNumber = oldData?['preorder_number'] ?? preorderId;

      // Update status
      await _client
          .from('preorder_orders')
          .update({
            'status': status,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', preorderId);

      // Log activity
      await _logActivity(
        actionType: 'preorder',
        actionSubtype: 'update_status',
        targetTable: 'preorder_orders',
        targetId: preorderId,
        targetName: preorderNumber,
        oldValues: {'status': oldStatus},
        newValues: {'status': status},
        actionDetails:
            'Updated preorder $preorderNumber status from $oldStatus to $status',
      );
    } catch (e) {
      await _logActivity(
        actionType: 'preorder',
        actionSubtype: 'update_status',
        targetTable: 'preorder_orders',
        targetId: preorderId,
        actionDetails: 'Failed to update preorder status',
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateOrderTotal(String orderId, double total) async {
    await _client
        .from('orders')
        .update({
          'total_amount': total.toString(),
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', orderId);
  }

  Future<void> updateOrderSpecialInstructions(
    String orderId,
    String specialInstructions,
  ) async {
    await _client
        .from('orders')
        .update({
          'special_instructions': specialInstructions,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', orderId);
  }

  Future<void> deleteOrder(String orderId) async {
    try {
      // Get order info before deleting
      final orderData = await _client
          .from('orders')
          .select('order_number, status')
          .eq('id', orderId)
          .maybeSingle();

      final orderNumber = orderData?['order_number'] ?? orderId;

      // Delete order
      await _client.from('orders').delete().eq('id', orderId);

      // Log activity
      await _logActivity(
        actionType: 'order',
        actionSubtype: 'delete',
        targetTable: 'orders',
        targetId: orderId,
        targetName: orderNumber,
        oldValues: orderData,
        actionDetails: 'Deleted order $orderNumber',
      );
    } catch (e) {
      await _logActivity(
        actionType: 'order',
        actionSubtype: 'delete',
        targetTable: 'orders',
        targetId: orderId,
        actionDetails: 'Failed to delete order',
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateStoreStatus(
    String storeId,
    Map<String, dynamic> updates,
  ) async {
    try {
      // Get old data first
      final oldData = await _client
          .from('stores')
          .select('name, is_active, is_suspended, is_open')
          .eq('id', storeId)
          .maybeSingle();

      final storeName = oldData?['name'] ?? storeId;

      // Update store
      await _client
          .from('stores')
          .update({...updates, 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', storeId);

      // Determine action subtype
      String actionSubtype = 'update_status';
      if (updates.containsKey('is_suspended') &&
          updates['is_suspended'] == true) {
        actionSubtype = 'suspend';
      } else if (updates.containsKey('is_suspended') &&
          updates['is_suspended'] == false) {
        actionSubtype = 'activate';
      }

      // Log activity
      await _logActivity(
        actionType: 'store',
        actionSubtype: actionSubtype,
        targetTable: 'stores',
        targetId: storeId,
        targetName: storeName,
        oldValues: oldData,
        newValues: updates,
        actionDetails: 'Updated store $storeName: ${updates.keys.join(", ")}',
      );
    } catch (e) {
      await _logActivity(
        actionType: 'store',
        actionSubtype: 'update_status',
        targetTable: 'stores',
        targetId: storeId,
        actionDetails: 'Failed to update store status',
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateRiderStatus(
    String riderId,
    Map<String, dynamic> updates,
  ) async {
    try {
      // Get old data and rider name
      final oldData = await _client
          .from('rider_profile_view')
          .select('full_name, is_active, is_available')
          .eq('rider_id', riderId)
          .maybeSingle();

      final riderName = oldData?['full_name'] ?? riderId;

      // Update rider
      await _client
          .from('riders')
          .update({...updates, 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', riderId);

      // Log activity
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'update_status',
        targetTable: 'riders',
        targetId: riderId,
        targetName: riderName,
        oldValues: oldData,
        newValues: updates,
        actionDetails: 'Updated rider $riderName: ${updates.keys.join(", ")}',
      );
    } catch (e) {
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'update_status',
        targetTable: 'riders',
        targetId: riderId,
        actionDetails: 'Failed to update rider status',
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  // เพิ่มเมธอดสำหรับอัปเดตสถานะยืนยันเอกสาร
  Future<void> updateRiderDocumentVerification(
    String riderId,
    bool isVerified,
  ) async {
    try {
      // Get rider name
      final riderData = await _client
          .from('rider_profile_view')
          .select('full_name, documents_verified')
          .eq('rider_id', riderId)
          .maybeSingle();

      final riderName = riderData?['full_name'] ?? riderId;
      final oldVerified = riderData?['documents_verified'];

      // Update verification status
      await _client
          .from('riders')
          .update({
            'documents_verified': isVerified,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', riderId);

      // Log activity
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'verify_documents',
        targetTable: 'riders',
        targetId: riderId,
        targetName: riderName,
        oldValues: {'documents_verified': oldVerified},
        newValues: {'documents_verified': isVerified},
        actionDetails: isVerified
            ? 'Verified documents for rider $riderName'
            : 'Unverified documents for rider $riderName',
      );
    } catch (e) {
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'verify_documents',
        targetTable: 'riders',
        targetId: riderId,
        actionDetails: 'Failed to update rider document verification',
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  // เพิ่มเมธอดสำหรับอัปเดตสถานะเปิดรับงาน
  Future<void> updateRiderAvailability(String riderId, bool isAvailable) async {
    try {
      // Get rider name
      final riderData = await _client
          .from('rider_profile_view')
          .select('full_name, is_available')
          .eq('rider_id', riderId)
          .maybeSingle();

      final riderName = riderData?['full_name'] ?? riderId;
      final oldAvailable = riderData?['is_available'];

      // Update availability
      await _client
          .from('riders')
          .update({
            'is_available': isAvailable,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', riderId);

      // Log activity
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'update_availability',
        targetTable: 'riders',
        targetId: riderId,
        targetName: riderName,
        oldValues: {'is_available': oldAvailable},
        newValues: {'is_available': isAvailable},
        actionDetails: isAvailable
            ? 'Set rider $riderName as available'
            : 'Set rider $riderName as unavailable',
      );
    } catch (e) {
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'update_availability',
        targetTable: 'riders',
        targetId: riderId,
        actionDetails: 'Failed to update rider availability',
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  // Rider Zone Management Methods

  /// Get all zones assigned to a specific rider
  Future<List<Map<String, dynamic>>> getRiderZones(String riderId) async {
    try {
      final response = await _client
          .from('rider_zones')
          .select('''
            id,
            rider_id,
            zone_id,
            is_primary,
            created_at,
            zones!rider_zones_zone_id_fkey(
              id,
              name,
              code,
              province,
              district,
              is_active
            )
          ''')
          .eq('rider_id', riderId)
          .order('is_primary', ascending: false)
          .order('created_at', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching rider zones: $e');
      return [];
    }
  }

  /// Assign a zone to a rider
  Future<void> assignZoneToRider(
    String riderId,
    String zoneId, {
    bool isPrimary = false,
  }) async {
    try {
      // Check if assignment already exists
      final existing = await _client
          .from('rider_zones')
          .select()
          .eq('rider_id', riderId)
          .eq('zone_id', zoneId)
          .maybeSingle();

      if (existing != null) {
        // If already exists, just update is_primary if needed
        if (isPrimary && !existing['is_primary']) {
          await updateRiderPrimaryZone(riderId, zoneId);
        }
        return;
      }

      // If setting as primary, unset other primary zones first
      if (isPrimary) {
        await _client
            .from('rider_zones')
            .update({'is_primary': false})
            .eq('rider_id', riderId);
      }

      // Insert new zone assignment
      await _client.from('rider_zones').insert({
        'rider_id': riderId,
        'zone_id': zoneId,
        'is_primary': isPrimary,
      });

      // IMPORTANT: Also update the legacy zone_id column in riders table
      // This ensures backward compatibility with existing queries that use riders.zone_id
      if (isPrimary) {
        await _client
            .from('riders')
            .update({
              'zone_id': zoneId,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', riderId);
      }

      // Get rider and zone names for logging
      final riderData = await _client
          .from('rider_profile_view')
          .select('full_name')
          .eq('rider_id', riderId)
          .maybeSingle();

      final zoneData = await _client
          .from('zones')
          .select('name')
          .eq('id', zoneId)
          .maybeSingle();

      final riderName = riderData?['full_name'] ?? riderId;
      final zoneName = zoneData?['name'] ?? zoneId;

      // Log activity
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'assign_zone',
        targetTable: 'rider_zones',
        targetId: riderId,
        targetName: riderName,
        newValues: {'zone_id': zoneId, 'is_primary': isPrimary},
        actionDetails:
            'Assigned zone $zoneName to rider $riderName${isPrimary ? ' (primary)' : ''}',
      );
    } catch (e) {
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'assign_zone',
        targetTable: 'rider_zones',
        targetId: riderId,
        actionDetails: 'Failed to assign zone to rider',
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  /// Remove a zone from a rider
  Future<void> removeZoneFromRider(String riderId, String zoneId) async {
    try {
      // Get zone info before deletion for logging
      final zoneData = await _client
          .from('zones')
          .select('name')
          .eq('id', zoneId)
          .maybeSingle();

      final riderData = await _client
          .from('rider_profile_view')
          .select('full_name')
          .eq('rider_id', riderId)
          .maybeSingle();

      final zoneName = zoneData?['name'] ?? zoneId;
      final riderName = riderData?['full_name'] ?? riderId;

      // Delete the zone assignment
      await _client
          .from('rider_zones')
          .delete()
          .eq('rider_id', riderId)
          .eq('zone_id', zoneId);

      // IMPORTANT: Also update the legacy zone_id column in riders table
      // Check if there are any remaining zones for this rider
      final remainingZones = await _client
          .from('rider_zones')
          .select('zone_id, is_primary')
          .eq('rider_id', riderId)
          .order('is_primary', ascending: false)
          .limit(1);

      if (remainingZones.isEmpty) {
        // No zones left, set zone_id to null
        await _client
            .from('riders')
            .update({
              'zone_id': null,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', riderId);
      } else {
        // Set zone_id to the first remaining zone (preferably primary)
        await _client
            .from('riders')
            .update({
              'zone_id': remainingZones.first['zone_id'],
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', riderId);
      }

      // Log activity
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'remove_zone',
        targetTable: 'rider_zones',
        targetId: riderId,
        targetName: riderName,
        oldValues: {'zone_id': zoneId},
        actionDetails: 'Removed zone $zoneName from rider $riderName',
      );
    } catch (e) {
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'remove_zone',
        targetTable: 'rider_zones',
        targetId: riderId,
        actionDetails: 'Failed to remove zone from rider',
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  /// Update which zone is primary for a rider
  Future<void> updateRiderPrimaryZone(String riderId, String zoneId) async {
    try {
      // First, unset all primary zones for this rider
      await _client
          .from('rider_zones')
          .update({'is_primary': false})
          .eq('rider_id', riderId);

      // Then set the specified zone as primary
      await _client
          .from('rider_zones')
          .update({'is_primary': true})
          .eq('rider_id', riderId)
          .eq('zone_id', zoneId);

      // IMPORTANT: Also update the legacy zone_id column in riders table
      await _client
          .from('riders')
          .update({
            'zone_id': zoneId,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', riderId);

      // Get names for logging
      final riderData = await _client
          .from('rider_profile_view')
          .select('full_name')
          .eq('rider_id', riderId)
          .maybeSingle();

      final zoneData = await _client
          .from('zones')
          .select('name')
          .eq('id', zoneId)
          .maybeSingle();

      final riderName = riderData?['full_name'] ?? riderId;
      final zoneName = zoneData?['name'] ?? zoneId;

      // Log activity
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'update_primary_zone',
        targetTable: 'rider_zones',
        targetId: riderId,
        targetName: riderName,
        newValues: {'primary_zone_id': zoneId},
        actionDetails: 'Set $zoneName as primary zone for rider $riderName',
      );
    } catch (e) {
      await _logActivity(
        actionType: 'rider',
        actionSubtype: 'update_primary_zone',
        targetTable: 'rider_zones',
        targetId: riderId,
        actionDetails: 'Failed to update primary zone for rider',
        success: false,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  // Logging methods

  /// Central logging method for admin activities
  /// รองรับ schema ของ admin_activity_logs ครบถ้วน
  Future<void> _logActivity({
    required String actionType,
    String? actionSubtype,
    String? targetTable,
    String? targetId,
    String? targetName,
    Map<String, dynamic>? oldValues,
    Map<String, dynamic>? newValues,
    required String actionDetails,
    bool success = true,
    String? errorMessage,
    int? executionTimeMs,
    int? affectedRows,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final ipAddress = await _getClientIpAddress();
      final now = DateTime.now().toIso8601String();

      // ดึง session_id จาก Supabase Auth
      final session = _client.auth.currentSession;
      final sessionId = session?.accessToken.substring(
        0,
        32,
      ); // ใช้ส่วนแรกของ access token เป็น session ID

      await _client.from('admin_activity_logs').insert({
        'admin_id': currentUser?.id,
        'action_type': actionType,
        'action_subtype': actionSubtype,
        'target_table': targetTable,
        'target_id': targetId,
        'target_name': targetName,
        'old_values': oldValues,
        'new_values': newValues,
        'action_details': actionDetails,
        'ip_address': ipAddress,
        'user_agent': 'Flutter Web',
        'session_id': sessionId,
        'success': success,
        'error_message': errorMessage,
        'execution_time_ms': executionTimeMs,
        'affected_rows': affectedRows,
        'additional_data': additionalData,
        'created_at': now,
      });
    } catch (e) {
      print('Warning: Failed to log activity: $e');
    }
  }

  /// Legacy method for backward compatibility
  /// ใช้สำหรับ code เก่าที่เรียกใช้ logActivity แบบเดิม
  Future<void> logActivity(
    String action,
    String entityType,
    String entityId,
    Map<String, dynamic>? details,
  ) async {
    await _logActivity(
      actionType: entityType,
      actionSubtype: action,
      targetTable: entityType,
      targetId: entityId,
      actionDetails: '$action on $entityType',
      additionalData: details,
    );
  }

  // ดึง IP address ของ client
  Future<String?> _getClientIpAddress() async {
    try {
      final response = await http
          .get(Uri.parse('https://api.ipify.org?format=text'))
          .timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        return response.body.trim();
      }
      return null;
    } catch (e) {
      print('Warning: Failed to get IP address: $e');
      return null;
    }
  }

  Future<void> logLogin() async {
    try {
      // ดึง IP address
      final ipAddress = await _getClientIpAddress();
      final now = DateTime.now().toIso8601String();

      // ดึง session_id จาก Supabase Auth
      final session = _client.auth.currentSession;
      final sessionId = session?.accessToken.substring(
        0,
        32,
      ); // ใช้ส่วนแรกของ access token เป็น session ID

      // บันทึก login log
      await _client.from('admin_login_logs').insert({
        'admin_id': currentUser?.id,
        'login_method': 'Email Password',
        'login_at': now,
        'ip_address': ipAddress,
        'user_agent': 'Flutter Web',
        'session_id': sessionId,
        'login_success': true,
      });

      // บันทึก activity log
      await _client.from('admin_activity_logs').insert({
        'admin_id': currentUser?.id,
        'action_type': 'authentication',
        'action_subtype': 'login',
        'action_details': 'Admin logged in successfully via Email Password',
        'ip_address': ipAddress,
        'user_agent': 'Flutter Web',
        'session_id': sessionId,
        'success': true,
        'created_at': now,
      });
    } catch (e) {
      // ถ้าเกิดข้อผิดพลาด ให้ข้ามไป
      print('Warning: Failed to log admin login: $e');
    }
  }

  Future<void> logLoginFailure(String email, String failureReason) async {
    try {
      // ดึง IP address
      final ipAddress = await _getClientIpAddress();
      final now = DateTime.now().toIso8601String();

      // บันทึก failed login log
      await _client.from('admin_login_logs').insert({
        'admin_id': null, // ไม่มี admin_id เพราะ login ไม่สำเร็จ
        'login_method': 'Email Password',
        'login_at': now,
        'ip_address': ipAddress,
        'user_agent': 'Flutter Web',
        'login_success': false,
        'failure_reason': failureReason,
      });

      // บันทึก activity log
      await _client.from('admin_activity_logs').insert({
        'admin_id': null,
        'action_type': 'authentication',
        'action_subtype': 'login_failed',
        'action_details':
            'Failed login attempt for email: $email - $failureReason',
        'ip_address': ipAddress,
        'user_agent': 'Flutter Web',
        'success': false,
        'error_message': failureReason,
        'created_at': now,
        'additional_data': {'email': email},
      });
    } catch (e) {
      print('Warning: Failed to log login failure: $e');
    }
  }

  Future<void> logLogout() async {
    try {
      final now = DateTime.now();

      // ดึง session_id จาก Supabase Auth
      final session = _client.auth.currentSession;
      final sessionId = session?.accessToken.substring(0, 32);

      // อัปเดต logout_at และ session_duration_minutes ในตาราง admin_login_logs
      if (sessionId != null) {
        // หา login record ล่าสุดของ admin คนนี้ที่มี session_id ตรงกัน
        final loginRecord = await _client
            .from('admin_login_logs')
            .select('id, login_at')
            .eq('admin_id', currentUser?.id ?? '')
            .eq('session_id', sessionId)
            .isFilter('logout_at', null)
            .order('login_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (loginRecord != null) {
          // คำนวณระยะเวลา session
          final loginAt = DateTime.parse(loginRecord['login_at']);
          final durationMinutes = now.difference(loginAt).inMinutes;

          // อัปเดต logout_at และ session_duration_minutes
          await _client
              .from('admin_login_logs')
              .update({
                'logout_at': now.toIso8601String(),
                'session_duration_minutes': durationMinutes,
              })
              .eq('id', loginRecord['id']);
        }
      }

      // บันทึก activity log
      await _logActivity(
        actionType: 'authentication',
        actionSubtype: 'logout',
        actionDetails: 'Admin logged out successfully',
      );
    } catch (e) {
      print('Warning: Failed to log admin logout: $e');
    }
  }

  Future<void> logView(String viewType, String? entityId) async {
    await _client.from('admin_view_logs').insert({
      'admin_id': currentUser?.id,
      'view_type': viewType,
      'entity_id': entityId,
      'viewed_at': DateTime.now().toIso8601String(),
    });
  }

  // User count methods for pagination
  Future<int> getUsersCount() async {
    try {
      final response = await _client
          .from('users')
          .select('id')
          .count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting users: $e');
      return 0;
    }
  }

  Future<int> getStoresCount() async {
    try {
      final response = await _client
          .from('stores')
          .select('id')
          .count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting stores: $e');
      return 0;
    }
  }

  // --- Admin Management Methods ---

  /// Fetch all users with admin role
  Future<List<Map<String, dynamic>>> getAdmins() async {
    try {
      final response = await _client
          .from('users')
          .select()
          .eq('role', 'admin')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching admins: $e');
      return [];
    }
  }

  /// Toggle Super Admin status
  Future<void> updateAdminSuperStatus(String userId, bool isSuperAdmin) async {
    try {
      await _client
          .from('users')
          .update({'is_super_admin': isSuperAdmin})
          .eq('id', userId);
    } catch (e) {
      print('Error updating admin status: $e');
      rethrow;
    }
  }

  Future<int> getRidersCount() async {
    try {
      final response = await _client
          .from('rider_profile_view')
          .select('rider_id')
          .count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting riders: $e');
      return 0;
    }
  }

  num _toNum(dynamic value) {
    if (value is num) {
      return value;
    }
    if (value is String) {
      return num.tryParse(value) ?? 0;
    }
    return 0;
  }

  // Dashboard Statistics methods with period support
  Future<Map<String, dynamic>> getDashboardStats({
    String? period,
    DateTime? startDate,
    DateTime? endDate,
    String? zoneId,
  }) async {
    try {
      // 1. Sales Summary (using RPC for zone support)
      final summaryResponse = await _client.rpc(
        'get_dashboard_summary_v2',
        params: {'filter_zone_id': zoneId},
      );
      final salesSummary = summaryResponse as Map<String, dynamic>;

      // 2. Daily Sales (using RPC)
      final dailySalesResponse = await _client.rpc(
        'get_daily_sales_stats_v2',
        params: {'filter_zone_id': zoneId},
      );
      final dailySales = List<Map<String, dynamic>>.from(dailySalesResponse);

      // 3. Monthly Sales (using RPC)
      final monthlySalesResponse = await _client.rpc(
        'get_monthly_sales_stats_v2',
        params: {'filter_zone_id': zoneId},
      );
      final monthlySales = List<Map<String, dynamic>>.from(
        monthlySalesResponse,
      );

      // 4. Yearly Sales (using RPC)
      final yearlySalesResponse = await _client.rpc(
        'get_yearly_sales_stats_v2',
        params: {'filter_zone_id': zoneId},
      );
      final yearlySales = List<Map<String, dynamic>>.from(yearlySalesResponse);

      // 5. Today Stats (using View)
      var todayStatsQuery = _client
          .from('order_status_statistics_today_zone')
          .select();

      if (zoneId != null) {
        todayStatsQuery = todayStatsQuery.eq('zone_id', zoneId);
      }

      final todayStatsResponse = await todayStatsQuery;
      final todayStats = List<Map<String, dynamic>>.from(todayStatsResponse);

      return {
        'salesSummary': salesSummary,
        'dailySales': dailySales,
        'monthlySales': monthlySales, // New field for chart
        'yearlySales': yearlySales,
        'todayStats': todayStats,
        'weeklySales': [], // Can derive or add RPC later
      };
    } catch (e) {
      print('Error getting dashboard stats: $e');
      return {
        'salesSummary': {},
        'todayStats': [],
        'dailyStats': [],
        'weeklySales': [],
        'monthlySales': [],
        'yearlySales': [],
        'dailySales': [],
        'topProducts': [],
      };
    }
  }

  // Get recent orders for dashboard
  Future<List<Map<String, dynamic>>> getRecentOrders({int limit = 5}) async {
    try {
      final response = await _client
          .from('orders')
          .select('*, stores(name), users(name)')
          .order('created_at', ascending: false)
          .limit(limit);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching recent orders: $e');
      return [];
    }
  }

  // Get orders by status
  Future<Map<String, int>> getOrdersByStatus() async {
    try {
      final response = await _client.from('orders').select('status');

      final orders = List<Map<String, dynamic>>.from(response);
      final statusCounts = <String, int>{};

      for (final order in orders) {
        final status = order['status'] ?? 'unknown';
        statusCounts[status] = (statusCounts[status] ?? 0) + 1;
      }

      return statusCounts;
    } catch (e) {
      print('Error fetching orders by status: $e');
      return {};
    }
  }

  // Get monthly sales report for a specific store
  Future<List<Map<String, dynamic>>> getMonthlySalesReportForStore(
    String storeId, {
    int months = 12,
  }) async {
    try {
      // คำนวณวันที่เริ่มต้น (เดือนปัจจุบัน - จำนวนเดือนที่ต้องการ)
      final endDate = DateTime.now();
      final startDate = DateTime(endDate.year, endDate.month - months, 1);

      // เรียกใช้ฟังก์ชัน get_monthly_sales_report
      final response = await _client.rpc(
        'get_monthly_sales_report',
        params: {
          'store_uuid': storeId,
          'start_month': startDate.toIso8601String().split('T')[0],
          'end_month': endDate.toIso8601String().split('T')[0],
        },
      );

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching monthly sales report: $e');
      return [];
    }
  }

  // Get monthly sales report from view directly
  Future<List<Map<String, dynamic>>> getMonthlySalesReportFromView(
    String storeId, {
    int months = 12,
  }) async {
    try {
      // คำนวณวันที่เริ่มต้น
      final endDate = DateTime.now();
      final startDate = DateTime(endDate.year, endDate.month - months, 1);

      final response = await _client
          .from('monthly_sales_report')
          .select('*')
          .eq('store_id', storeId)
          .gte('month_start', startDate.toIso8601String().split('T')[0])
          .lte('month_start', endDate.toIso8601String().split('T')[0])
          .order('month_start', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching monthly sales report from view: $e');
      return [];
    }
  }

  // Image upload methods
  Future<String?> uploadStoreImage(
    String storeId,
    String imageType, // 'logo' or 'banner'
    File imageFile,
  ) async {
    try {
      // เรียกใช้ฟังก์ชัน upload_store_image ในฐานข้อมูล
      final response = await _client.rpc(
        'upload_store_image',
        params: {
          'store_id_param': storeId,
          'image_type': imageType,
          'original_file_name': imageFile.path.split('/').last,
          'file_size': await imageFile.length(),
          'mime_type': 'image/${imageFile.path.split('.').last.toLowerCase()}',
        },
      );

      if (response['success'] == true) {
        final filePath = response['file_path'] as String;

        // อัปโหลดไฟล์ไปยัง Supabase Storage
        final bucket = 'store-images';
        await _client.storage
            .from(bucket)
            .upload(
              filePath,
              imageFile,
              fileOptions: const FileOptions(
                cacheControl: '3600',
                upsert: false,
              ),
            );

        // สร้าง URL สำหรับรูปภาพ
        final imageUrl = _client.storage.from(bucket).getPublicUrl(filePath);
        return imageUrl;
      }

      return null;
    } catch (e) {
      print('Error uploading store image: $e');
      return null;
    }
  }

  Future<String?> uploadStoreImageBytes(
    String storeId,
    String imageType, // 'logo' or 'banner'
    Uint8List imageBytes,
  ) async {
    try {
      // สร้างชื่อไฟล์
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${imageType}_${storeId}_$timestamp.jpg';
      final filePath = '$storeId/$imageType/$fileName';

      // อัปโหลดไฟล์ไปยัง Supabase Storage
      final bucket = 'store-images';
      await _client.storage
          .from(bucket)
          .uploadBinary(
            filePath,
            imageBytes,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
          );

      // สร้าง URL สำหรับรูปภาพ
      final imageUrl = _client.storage.from(bucket).getPublicUrl(filePath);
      return imageUrl;
    } catch (e) {
      print('Error uploading store image bytes: $e');
      return null;
    }
  }

  Future<String?> uploadUserAvatar(File imageFile) async {
    try {
      // เรียกใช้ฟังก์ชัน upload_user_avatar ในฐานข้อมูล
      final response = await _client.rpc(
        'upload_user_avatar',
        params: {
          'original_file_name': imageFile.path.split('/').last,
          'file_size': await imageFile.length(),
          'mime_type': 'image/${imageFile.path.split('.').last.toLowerCase()}',
        },
      );

      if (response['success'] == true) {
        final filePath = response['file_path'] as String;

        // อัปโหลดไฟล์ไปยัง Supabase Storage
        final bucket = 'user-avatars';
        await _client.storage
            .from(bucket)
            .upload(
              filePath,
              imageFile,
              fileOptions: const FileOptions(
                cacheControl: '3600',
                upsert: false,
              ),
            );

        // สร้าง URL สำหรับรูปภาพ
        final imageUrl = _client.storage.from(bucket).getPublicUrl(filePath);
        return imageUrl;
      }

      return null;
    } catch (e) {
      print('Error uploading user avatar: $e');
      return null;
    }
  }

  /// อัปโหลดรูปโปรไฟล์และบันทึกลงในคอลัมน์ google_picture ของตาราง users
  Future<String?> uploadUserProfilePicture(
    File imageFile,
    String userId,
  ) async {
    try {
      // สร้างชื่อไฟล์และ path
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'profile_${userId}_$timestamp.jpg';
      final filePath = '$userId/profile/$fileName';

      // อัปโหลดไฟล์ไปยัง Supabase Storage
      final bucket = 'user-avatars';
      await _client.storage
          .from(bucket)
          .upload(
            filePath,
            imageFile,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
          );

      // สร้าง URL สำหรับรูปภาพ
      final imageUrl = _client.storage.from(bucket).getPublicUrl(filePath);

      // อัปเดตคอลัมน์ google_picture ในตาราง users
      await _client
          .from('users')
          .update({
            'google_picture': imageUrl,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);

      return imageUrl;
    } catch (e) {
      print('Error uploading user profile picture: $e');
      return null;
    }
  }

  /// ดึงข้อมูลผู้ใช้จากตาราง users
  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      final response = await _client
          .from('users')
          .select(
            'full_name, google_picture, avatar_url, email, role, phone, line_id, address, is_active, created_at',
          )
          .eq('id', userId)
          .single();
      return response;
    } catch (e) {
      print('Error fetching user data: $e');
      return null;
    }
  }

  // Delete image methods
  Future<bool> deleteStoreImage(String storeId, String imageType) async {
    try {
      // ดึงข้อมูลร้านค้าเพื่อดู URL รูปภาพปัจจุบัน
      final storeResponse = await _client
          .from('stores')
          .select(imageType == 'logo' ? 'logo_url' : 'banner_url')
          .eq('id', storeId)
          .single();

      final currentImageUrl =
          storeResponse[imageType == 'logo' ? 'logo_url' : 'banner_url'];

      if (currentImageUrl != null) {
        // ลบไฟล์จาก Storage
        final bucket = 'store-images';
        await _client.storage.from(bucket).remove([currentImageUrl]);

        // อัปเดตฐานข้อมูล
        await _client
            .from('stores')
            .update({
              imageType == 'logo' ? 'logo_url' : 'banner_url': null,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', storeId);
      }

      return true;
    } catch (e) {
      print('Error deleting store image: $e');
      return false;
    }
  }

  // Delivery Fee Settings methods
  Future<List<Map<String, dynamic>>> getDeliveryFeeSettings() async {
    try {
      final response = await _client
          .from('delivery_fee_settings')
          .select()
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching delivery fee settings: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getDeliveryFeeSetting(String id) async {
    try {
      final response = await _client
          .from('delivery_fee_settings')
          .select()
          .eq('id', id)
          .single();
      return response;
    } catch (e) {
      print('Error getting delivery fee setting: $e');
      return null;
    }
  }

  Future<bool> createDeliveryFeeSetting(Map<String, dynamic> data) async {
    try {
      await _client.from('delivery_fee_settings').insert(data);
      return true;
    } catch (e) {
      print('Error creating delivery fee setting: $e');
      return false;
    }
  }

  Future<bool> updateDeliveryFeeSetting(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      await _client.from('delivery_fee_settings').update(data).eq('id', id);
      return true;
    } catch (e) {
      print('Error updating delivery fee setting: $e');
      return false;
    }
  }

  Future<bool> deleteDeliveryFeeSetting(String id) async {
    try {
      await _client.from('delivery_fee_settings').delete().eq('id', id);
      return true;
    } catch (e) {
      print('Error deleting delivery fee setting: $e');
      return false;
    }
  }

  Future<bool> toggleDeliveryFeeSettingStatus(String id, bool isActive) async {
    try {
      await _client
          .from('delivery_fee_settings')
          .update({'is_active': isActive})
          .eq('id', id);
      return true;
    } catch (e) {
      print('Error toggling delivery fee setting status: $e');
      return false;
    }
  }

  // Delivery Fee Config V2 methods
  Future<List<Map<String, dynamic>>> getDeliveryFeeConfigsV2() async {
    try {
      final response = await _client
          .from('delivery_fee_config_v2')
          .select()
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching delivery fee configs v2: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getDeliveryFeeConfigV2(String id) async {
    try {
      final response = await _client
          .from('delivery_fee_config_v2')
          .select()
          .eq('id', id)
          .single();
      return response;
    } catch (e) {
      print('Error getting delivery fee config v2: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getDeliveryFeeConfigV2WithTiers(
    String id,
  ) async {
    try {
      final response = await _client
          .from('delivery_fee_config_v2')
          .select('''
            *,
            delivery_fee_tiers(
              id,
              config_id,
              min_distance,
              max_distance,
              fee,
              sort_order,
              created_at,
              updated_at
            )
          ''')
          .eq('id', id)
          .single();
      return response;
    } catch (e) {
      print('Error getting delivery fee config v2 with tiers: $e');
      return null;
    }
  }

  Future<String?> createDeliveryFeeConfigV2(Map<String, dynamic> data) async {
    try {
      final response = await _client
          .from('delivery_fee_config_v2')
          .insert(data)
          .select('id')
          .single();
      return response['id'] as String?;
    } catch (e) {
      print('Error creating delivery fee config v2: $e');
      return null;
    }
  }

  Future<bool> updateDeliveryFeeConfigV2(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      await _client.from('delivery_fee_config_v2').update(data).eq('id', id);
      return true;
    } catch (e) {
      print('Error updating delivery fee config v2: $e');
      return false;
    }
  }

  Future<bool> deleteDeliveryFeeConfigV2(String id) async {
    try {
      await _client.from('delivery_fee_config_v2').delete().eq('id', id);
      return true;
    } catch (e) {
      print('Error deleting delivery fee config v2: $e');
      return false;
    }
  }

  Future<bool> toggleDeliveryFeeConfigV2Status(String id, bool isActive) async {
    try {
      await _client
          .from('delivery_fee_config_v2')
          .update({'is_active': isActive})
          .eq('id', id);
      return true;
    } catch (e) {
      print('Error toggling delivery fee config v2 status: $e');
      return false;
    }
  }

  Future<bool> setDeliveryFeeConfigV2AsDefault(String id) async {
    try {
      // ตั้งค่า is_default = false สำหรับทุก config
      await _client.from('delivery_fee_config_v2').update({
        'is_default': false,
      });

      // ตั้งค่า is_default = true สำหรับ config ที่เลือก
      await _client
          .from('delivery_fee_config_v2')
          .update({'is_default': true})
          .eq('id', id);
      return true;
    } catch (e) {
      print('Error setting delivery fee config v2 as default: $e');
      return false;
    }
  }

  // Delivery Fee Tiers methods
  Future<List<Map<String, dynamic>>> getDeliveryFeeTiers(
    String configId,
  ) async {
    try {
      final response = await _client
          .from('delivery_fee_tiers')
          .select()
          .eq('config_id', configId)
          .order('sort_order', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching delivery fee tiers: $e');
      rethrow;
    }
  }

  Future<bool> upsertDeliveryFeeTiers(
    String configId,
    List<Map<String, dynamic>> tiers,
  ) async {
    try {
      // ลบ tiers เดิมทั้งหมด
      await _client
          .from('delivery_fee_tiers')
          .delete()
          .eq('config_id', configId);

      // เพิ่ม tiers ใหม่
      if (tiers.isNotEmpty) {
        await _client.from('delivery_fee_tiers').insert(tiers);
      }
      return true;
    } catch (e) {
      print('Error upserting delivery fee tiers: $e');
      return false;
    }
  }

  Future<bool> deleteDeliveryFeeTier(String tierId) async {
    try {
      await _client.from('delivery_fee_tiers').delete().eq('id', tierId);
      return true;
    } catch (e) {
      print('Error deleting delivery fee tier: $e');
      return false;
    }
  }

  // Job Fee Settings methods
  Future<List<Map<String, dynamic>>> getJobFeeSettings() async {
    try {
      final response = await _client
          .from('job_fee_settings')
          .select()
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching job fee settings: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getJobFeeSetting(String id) async {
    try {
      final response = await _client
          .from('job_fee_settings')
          .select()
          .eq('id', id)
          .single();
      return response;
    } catch (e) {
      print('Error getting job fee setting: $e');
      return null;
    }
  }

  Future<bool> createJobFeeSetting(Map<String, dynamic> data) async {
    try {
      await _client.from('job_fee_settings').insert(data);
      return true;
    } catch (e) {
      print('Error creating job fee setting: $e');
      return false;
    }
  }

  Future<bool> updateJobFeeSetting(String id, Map<String, dynamic> data) async {
    try {
      await _client.from('job_fee_settings').update(data).eq('id', id);
      return true;
    } catch (e) {
      print('Error updating job fee setting: $e');
      return false;
    }
  }

  Future<bool> deleteJobFeeSetting(String id) async {
    try {
      await _client.from('job_fee_settings').delete().eq('id', id);
      return true;
    } catch (e) {
      print('Error deleting job fee setting: $e');
      return false;
    }
  }

  Future<bool> toggleJobFeeSettingStatus(String id, bool isActive) async {
    try {
      await _client
          .from('job_fee_settings')
          .update({'is_active': isActive})
          .eq('id', id);
      return true;
    } catch (e) {
      print('Error toggling job fee setting status: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getOrderItems(String orderId) async {
    try {
      final response = await _client
          .from('order_items')
          .select('''
            *,
            order_item_options(
              id,
              option_name,
              selected_value_name,
              price_adjustment
            )
          ''')
          .eq('order_id', orderId)
          .order('created_at', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching order items: $e');
      return [];
    }
  }

  // Report methods with pagination
  Future<Map<String, dynamic>> getDailySalesReport({String? zoneId}) async {
    try {
      // ใช้ view ที่มี zone_id
      dynamic query = _client.from('daily_sales_report_with_zone').select('*');

      // Filter by zone if specified
      if (zoneId != null) {
        query = query.eq('zone_id', zoneId);
      }

      final allData = await query.order('sale_date', ascending: false);

      return {
        'data': List<Map<String, dynamic>>.from(allData),
        'total': allData.length,
      };
    } catch (e) {
      print('Error fetching daily sales report: $e');
      return {'data': [], 'total': 0};
    }
  }

  Future<Map<String, dynamic>> getWeeklySalesReport({
    int? page,
    int? itemsPerPage,
    String? zoneId,
  }) async {
    try {
      // ดึงข้อมูลทั้งหมดก่อนเพื่อนับจำนวน - ใช้ view ที่มี zone_id
      dynamic query = _client.from('weekly_sales_report_with_zone').select('*');

      // Filter by zone if specified
      if (zoneId != null) {
        query = query.eq('zone_id', zoneId);
      }

      final allData = await query.order('week_start', ascending: false);
      final total = allData.length;

      // ถ้ามี pagination ให้ดึงเฉพาะส่วนที่ต้องการ
      List<Map<String, dynamic>> data;
      if (page != null && itemsPerPage != null) {
        final startIndex = (page - 1) * itemsPerPage;
        final endIndex = startIndex + itemsPerPage;
        data = allData.sublist(startIndex, endIndex > total ? total : endIndex);
      } else {
        data = allData;
      }

      return {'data': data, 'total': total};
    } catch (e) {
      print('Error fetching weekly sales report: $e');
      return {'data': [], 'total': 0};
    }
  }

  // ดึงรายการสัปดาห์ที่มีข้อมูลสำหรับให้ผู้ใช้เลือก
  Future<List<Map<String, dynamic>>> getAvailableWeeks() async {
    try {
      // ดึงข้อมูลสัปดาห์ที่ไม่ซ้ำกันจาก weekly_sales_report
      final response = await _client
          .from('weekly_sales_report')
          .select('week_start, week_end, year, week_number')
          .order('week_start', ascending: false);

      // กรองข้อมูลที่ไม่ซ้ำกัน
      final uniqueWeeks = <String, Map<String, dynamic>>{};
      for (final week in response) {
        final weekKey = '${week['week_start']}_${week['week_end']}';
        if (!uniqueWeeks.containsKey(weekKey)) {
          uniqueWeeks[weekKey] = week;
        }
      }

      // แปลงเป็น List และเรียงตาม week_start
      final weeksList = uniqueWeeks.values.toList();
      weeksList.sort((a, b) {
        final dateA =
            DateTime.tryParse(a['week_start']?.toString() ?? '') ??
            DateTime(1900);
        final dateB =
            DateTime.tryParse(b['week_start']?.toString() ?? '') ??
            DateTime(1900);
        return dateB.compareTo(dateA); // ใหม่ก่อน
      });

      print('Available weeks count: ${weeksList.length}');
      return weeksList;
    } catch (e) {
      print('Error fetching available weeks: $e');
      return [];
    }
  }

  // ดึงรายการเดือนที่มีข้อมูลสำหรับให้ผู้ใช้เลือก
  Future<List<Map<String, dynamic>>> getAvailableMonths() async {
    try {
      // ดึงข้อมูลเดือนที่ไม่ซ้ำกันจาก monthly_sales_report
      final response = await _client
          .from('monthly_sales_report')
          .select('month_start, month_end, year, month_number, month_name')
          .order('month_start', ascending: false);

      // กรองข้อมูลที่ไม่ซ้ำกัน
      final uniqueMonths = <String, Map<String, dynamic>>{};
      for (final month in response) {
        final monthKey = '${month['month_start']}_${month['month_end']}';
        if (!uniqueMonths.containsKey(monthKey)) {
          uniqueMonths[monthKey] = month;
        }
      }

      // แปลงเป็น List และเรียงตาม month_start
      final monthsList = uniqueMonths.values.toList();
      monthsList.sort((a, b) {
        final dateA =
            DateTime.tryParse(a['month_start']?.toString() ?? '') ??
            DateTime(1900);
        final dateB =
            DateTime.tryParse(b['month_start']?.toString() ?? '') ??
            DateTime(1900);
        return dateB.compareTo(dateA); // ใหม่ก่อน
      });

      print('Available months count: ${monthsList.length}');
      return monthsList;
    } catch (e) {
      print('Error fetching available months: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> getMonthlySalesReport({
    int? page,
    int? itemsPerPage,
    String? zoneId,
  }) async {
    try {
      // ดึงข้อมูลทั้งหมดก่อนเพื่อนับจำนวน - ใช้ view ที่มี zone_id
      dynamic query = _client
          .from('monthly_sales_report_with_zone')
          .select('*');

      // Filter by zone if specified
      if (zoneId != null) {
        query = query.eq('zone_id', zoneId);
      }

      final allData = await query.order('month_start', ascending: false);
      final total = allData.length;

      // ถ้ามี pagination ให้ดึงเฉพาะส่วนที่ต้องการ
      List<Map<String, dynamic>> data;
      if (page != null && itemsPerPage != null) {
        final startIndex = (page - 1) * itemsPerPage;
        final endIndex = startIndex + itemsPerPage;
        data = allData.sublist(startIndex, endIndex > total ? total : endIndex);
      } else {
        data = allData;
      }

      return {'data': data, 'total': total};
    } catch (e) {
      print('Error fetching monthly sales report: $e');
      return {'data': [], 'total': 0};
    }
  }

  Future<Map<String, dynamic>> getYearlySalesReport({
    int? page,
    int? itemsPerPage,
    String? zoneId,
  }) async {
    try {
      // ดึงข้อมูลทั้งหมดก่อนเพื่อนับจำนวน - ใช้ view ที่มี zone_id
      dynamic query = _client.from('yearly_sales_report_with_zone').select('*');

      // Filter by zone if specified
      if (zoneId != null) {
        query = query.eq('zone_id', zoneId);
      }

      final allData = await query.order('year', ascending: false);
      final total = allData.length;

      // ถ้ามี pagination ให้ดึงเฉพาะส่วนที่ต้องการ
      List<Map<String, dynamic>> data;
      if (page != null && itemsPerPage != null) {
        final startIndex = (page - 1) * itemsPerPage;
        final endIndex = startIndex + itemsPerPage;
        data = allData.sublist(startIndex, endIndex > total ? total : endIndex);
      } else {
        data = allData;
      }

      return {'data': data, 'total': total};
    } catch (e) {
      print('Error fetching yearly sales report: $e');
      return {'data': [], 'total': 0};
    }
  }

  Future<Map<String, dynamic>> getTopProductsReport({
    int? page,
    int? itemsPerPage,
    String? date,
    String? zoneId,
  }) async {
    try {
      // ดึงข้อมูลทั้งหมดก่อนเพื่อนับจำนวน - ใช้ view ที่มี zone_id
      dynamic allDataQuery = _client
          .from('top_products_report_with_zone')
          .select('*');

      if (date != null) {
        allDataQuery = allDataQuery.eq('sale_date', date);
      }

      // Filter by zone if specified
      if (zoneId != null) {
        allDataQuery = allDataQuery.eq('zone_id', zoneId);
      }

      final allData = await allDataQuery.order(
        'total_revenue',
        ascending: false,
      );
      final total = allData.length;

      // ถ้ามี pagination ให้ดึงเฉพาะส่วนที่ต้องการ
      List<Map<String, dynamic>> data;
      if (page != null && itemsPerPage != null) {
        final startIndex = (page - 1) * itemsPerPage;
        final endIndex = startIndex + itemsPerPage;
        data = allData.sublist(startIndex, endIndex > total ? total : endIndex);
      } else {
        data = allData;
      }

      return {'data': data, 'total': total};
    } catch (e) {
      print('Error fetching top products report: $e');
      return {'data': [], 'total': 0};
    }
  }

  // Rider Reports Methods
  Future<List<Map<String, dynamic>>> getRiderWorkHistory(String riderId) async {
    try {
      print('Debug: getRiderWorkHistory called with riderId = "$riderId"');
      // ตรวจสอบว่า riderId ไม่ว่างเปล่า
      if (riderId.isEmpty) {
        print('Error: riderId is empty');
        return [];
      }

      final response = await _client
          .from('rider_work_history')
          .select('*')
          .eq('rider_id', riderId)
          .order('assigned_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching rider work history: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getRiderMonthlyStats(
    String riderId,
  ) async {
    try {
      // ตรวจสอบว่า riderId ไม่ว่างเปล่า
      if (riderId.isEmpty) {
        print('Error: riderId is empty');
        return [];
      }

      final response = await _client
          .from('rider_monthly_stats')
          .select('*')
          .eq('rider_id', riderId)
          .order('work_month', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching rider monthly stats: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getRiderDailyStats(String riderId) async {
    try {
      // ตรวจสอบว่า riderId ไม่ว่างเปล่า
      if (riderId.isEmpty) {
        print('Error: riderId is empty');
        return [];
      }

      final response = await _client
          .from('rider_daily_stats')
          .select('*')
          .eq('rider_id', riderId)
          .order('work_date', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching rider daily stats: $e');
      return [];
    }
  }

  // =====================================================
  // Discount Code Management Methods
  // =====================================================

  // ดึงรายการโค้ดส่วนลดทั้งหมด
  Future<List<Map<String, dynamic>>> getDiscountCodes({
    int? limit,
    int? offset,
    String? search,
    bool? isActive,
  }) async {
    try {
      dynamic query = _client
          .from('discount_codes')
          .select(
            'id, code, name, description, discount_type, discount_value, '
            'minimum_order_amount, maximum_discount_amount, usage_limit, '
            'used_count, is_active, valid_from, valid_until, applicable_stores, '
            'applicable_products, created_by, created_at, updated_at',
          );

      if (search != null && search.isNotEmpty) {
        query = query.or('code.ilike.%$search%,name.ilike.%$search%');
      }

      if (isActive != null) {
        query = query.eq('is_active', isActive);
      }

      query = query.order('created_at', ascending: false);

      if (limit != null) {
        query = query.limit(limit);
      }

      if (offset != null) {
        query = query.range(offset, offset + (limit ?? 50) - 1);
      }

      final response = await query;
      print(
        'Supabase query executed successfully, returned ${response.length} records',
      );
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching discount codes: $e');
      print('Error type: ${e.runtimeType}');
      if (e is PostgrestException) {
        print('Postgrest error details: ${e.message}');
      }
      return [];
    }
  }

  // ดึงโค้ดส่วนลดตาม ID
  Future<Map<String, dynamic>?> getDiscountCodeById(String id) async {
    try {
      final response = await _client
          .from('discount_codes')
          .select(
            'id, code, name, description, discount_type, discount_value, '
            'minimum_order_amount, maximum_discount_amount, usage_limit, '
            'used_count, is_active, valid_from, valid_until, applicable_stores, '
            'applicable_products, created_by, created_at, updated_at',
          )
          .eq('id', id)
          .single();

      return response;
    } catch (e) {
      print('Error fetching discount code by ID: $e');
      return null;
    }
  }

  // สร้างโค้ดส่วนลดใหม่
  Future<Map<String, dynamic>?> createDiscountCode(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _client
          .from('discount_codes')
          .insert(data)
          .select()
          .single();

      return response;
    } catch (e) {
      print('Error creating discount code: $e');
      return null;
    }
  }

  // อัปเดตโค้ดส่วนลด
  Future<Map<String, dynamic>?> updateDiscountCode(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _client
          .from('discount_codes')
          .update(data)
          .eq('id', id)
          .select()
          .single();

      return response;
    } catch (e) {
      print('Error updating discount code: $e');
      return null;
    }
  }

  // ลบโค้ดส่วนลด
  Future<bool> deleteDiscountCode(String id) async {
    try {
      print('Attempting to delete discount code with ID: $id');

      // ตรวจสอบว่ามีโค้ดส่วนลดนี้อยู่หรือไม่ก่อนลบ
      final existingCode = await _client
          .from('discount_codes')
          .select('id, code, name')
          .eq('id', id)
          .maybeSingle();

      if (existingCode == null) {
        print('No discount code found with ID: $id');
        return false;
      }

      print(
        'Found discount code to delete: ${existingCode['code']} - ${existingCode['name']}',
      );

      // ลบโค้ดส่วนลด
      final response = await _client
          .from('discount_codes')
          .delete()
          .eq('id', id)
          .select();

      // ตรวจสอบว่ามีข้อมูลถูกลบหรือไม่
      if (response.isEmpty) {
        print('Delete operation returned empty response - possible RLS issue');
        return false;
      }

      print('Successfully deleted discount code: ${response.first['code']}');
      return true;
    } catch (e) {
      print('Error deleting discount code: $e');
      print('Error type: ${e.runtimeType}');
      if (e is PostgrestException) {
        print('Postgrest error details: ${e.message}');
        print('Error code: ${e.code}');
      }
      return false;
    }
  }

  // ตรวจสอบโค้ดส่วนลด
  Future<Map<String, dynamic>?> validateDiscountCode({
    required String code,
    required String storeId,
    required double subtotal,
  }) async {
    try {
      final response = await _client.rpc(
        'validate_discount_code',
        params: {'p_code': code, 'p_store_id': storeId, 'p_subtotal': subtotal},
      );

      return response;
    } catch (e) {
      print('Error validating discount code: $e');
      return null;
    }
  }

  // ============================================
  // Ads Management Methods
  // ============================================

  // ดึงรายการโฆษณาทั้งหมด
  Future<List<Map<String, dynamic>>> getAds({
    int? limit,
    int? offset,
    String? search,
    bool? isActive,
    String? storeId,
  }) async {
    try {
      dynamic query = _client
          .from('ads')
          .select(
            'id, name, content, image_url, store_id, product_id, target_url, '
            'start_date, end_date, is_active, priority, click_count, view_count, '
            'created_at, updated_at',
          );

      if (search != null && search.isNotEmpty) {
        query = query.or('name.ilike.%$search%,content.ilike.%$search%');
      }

      if (isActive != null) {
        query = query.eq('is_active', isActive);
      }

      if (storeId != null) {
        query = query.eq('store_id', storeId);
      }

      query = query.order('priority', ascending: false);
      query = query.order('created_at', ascending: false);

      if (limit != null) {
        query = query.limit(limit);
      }

      if (offset != null) {
        query = query.range(offset, offset + (limit ?? 50) - 1);
      }

      final response = await query;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching ads: $e');
      return [];
    }
  }

  // ดึงโฆษณาตาม ID
  Future<Map<String, dynamic>?> getAdById(String id) async {
    try {
      final response = await _client
          .from('ads')
          .select(
            'id, name, content, image_url, store_id, product_id, target_url, '
            'start_date, end_date, is_active, priority, click_count, view_count, '
            'created_at, updated_at',
          )
          .eq('id', id)
          .single();

      return response;
    } catch (e) {
      print('Error fetching ad by ID: $e');
      return null;
    }
  }

  // สร้างโฆษณาใหม่
  Future<Map<String, dynamic>?> createAd(Map<String, dynamic> data) async {
    try {
      final response = await _client.from('ads').insert(data).select().single();
      return response;
    } catch (e) {
      print('Error creating ad: $e');
      return null;
    }
  }

  // อัปเดตโฆษณา
  Future<Map<String, dynamic>?> updateAd(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _client
          .from('ads')
          .update(data)
          .eq('id', id)
          .select();

      if (response.isNotEmpty) {
        return response.first;
      }
      return null;
    } catch (e) {
      print('Error updating ad: $e');
      return null;
    }
  }

  // ลบโฆษณา
  Future<bool> deleteAd(String id) async {
    try {
      await _client.from('ads').delete().eq('id', id);
      return true;
    } catch (e) {
      print('Error deleting ad: $e');
      return false;
    }
  }

  // อัปโหลดรูปภาพโฆษณา (ใช้ File)
  Future<String?> uploadAdsImage(String adsId, File imageFile) async {
    try {
      // เรียกใช้ฟังก์ชัน upload_ads_image ในฐานข้อมูล
      final response = await _client.rpc(
        'upload_ads_image',
        params: {
          'ads_id_param': adsId,
          'original_file_name': imageFile.path.split('/').last,
          'file_size': await imageFile.length(),
          'mime_type': 'image/${imageFile.path.split('.').last.toLowerCase()}',
        },
      );

      if (response['success'] == true) {
        final filePath = response['file_path'] as String;

        // อัปโหลดไฟล์ไปยัง Supabase Storage
        final bucket = 'ads-images';
        await _client.storage
            .from(bucket)
            .upload(
              filePath,
              imageFile,
              fileOptions: const FileOptions(
                cacheControl: '3600',
                upsert: false,
              ),
            );

        // สร้าง URL สำหรับรูปภาพ
        final imageUrl = _client.storage.from(bucket).getPublicUrl(filePath);

        // อัปเดต image_url ในฐานข้อมูล
        await _client
            .from('ads')
            .update({'image_url': imageUrl})
            .eq('id', adsId);

        return imageUrl;
      }

      return null;
    } catch (e) {
      print('Error uploading ads image: $e');
      return null;
    }
  }

  // อัปโหลดรูปภาพโฆษณา (ใช้ Bytes สำหรับ Web)
  Future<String?> uploadAdsImageBytes(
    String adsId,
    Uint8List imageBytes,
    String fileName,
  ) async {
    try {
      // ตรวจสอบ fileName
      final safeFileName = fileName.isNotEmpty ? fileName : 'ads_image.jpg';

      // ดึง mime type จาก fileName
      final fileExtension = safeFileName.split('.').last.toLowerCase();
      final mimeType = fileExtension.isNotEmpty
          ? 'image/$fileExtension'
          : 'image/jpeg';

      // เรียกใช้ฟังก์ชัน upload_ads_image ในฐานข้อมูล
      final response = await _client.rpc(
        'upload_ads_image',
        params: {
          'ads_id_param': adsId,
          'original_file_name': safeFileName,
          'file_size': imageBytes.length,
          'mime_type': mimeType,
        },
      );

      // ตรวจสอบว่า response เป็น Map และมี success == true
      if (response is Map && response['success'] == true) {
        final filePath = response['file_path'] as String?;

        if (filePath == null || filePath.isEmpty) {
          print('Error: file_path is null or empty');
          return null;
        }

        // อัปโหลดไฟล์ไปยัง Supabase Storage
        final bucket = 'ads-images';
        await _client.storage
            .from(bucket)
            .uploadBinary(
              filePath,
              imageBytes,
              fileOptions: const FileOptions(
                cacheControl: '3600',
                upsert: false,
              ),
            );

        // สร้าง URL สำหรับรูปภาพ
        final imageUrl = _client.storage.from(bucket).getPublicUrl(filePath);

        // อัปเดต image_url ในฐานข้อมูล
        await _client
            .from('ads')
            .update({'image_url': imageUrl})
            .eq('id', adsId);

        return imageUrl;
      }

      print('Error: Upload failed, response: $response');
      return null;
    } catch (e, stackTrace) {
      print('Error uploading ads image bytes: $e');
      print('Stack trace: $stackTrace');
      return null;
    }
  }

  // ============================================
  // Store Categories Management Methods
  // ============================================

  // ดึงรายการหมวดหมู่ร้านอาหารทั้งหมด
  Future<List<Map<String, dynamic>>> getStoreCategories({
    String? search,
    bool? isActive,
  }) async {
    try {
      dynamic query = _client
          .from('store_categories')
          .select(
            'id, name, description, icon_url, is_active, display_order, created_at, updated_at',
          );

      if (search != null && search.isNotEmpty) {
        query = query.or('name.ilike.%$search%,description.ilike.%$search%');
      }

      if (isActive != null) {
        query = query.eq('is_active', isActive);
      }

      query = query.order('display_order', ascending: true);
      query = query.order('created_at', ascending: false);

      final response = await query;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching store categories: $e');
      return [];
    }
  }

  // ดึงหมวดหมู่ร้านอาหารตาม ID
  Future<Map<String, dynamic>?> getStoreCategoryById(String id) async {
    try {
      final response = await _client
          .from('store_categories')
          .select(
            'id, name, description, icon_url, is_active, display_order, created_at, updated_at',
          )
          .eq('id', id)
          .single();

      return response;
    } catch (e) {
      print('Error fetching store category by ID: $e');
      return null;
    }
  }

  // สร้างหมวดหมู่ร้านอาหารใหม่
  Future<Map<String, dynamic>?> createStoreCategory(
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _client
          .from('store_categories')
          .insert(data)
          .select()
          .single();

      return response;
    } catch (e) {
      print('Error creating store category: $e');
      return null;
    }
  }

  // อัปเดตหมวดหมู่ร้านอาหาร
  Future<Map<String, dynamic>?> updateStoreCategory(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _client
          .from('store_categories')
          .update(data)
          .eq('id', id)
          .select()
          .single();

      return response;
    } catch (e) {
      print('Error updating store category: $e');
      return null;
    }
  }

  // ลบหมวดหมู่ร้านอาหาร
  Future<bool> deleteStoreCategory(String id) async {
    try {
      await _client.from('store_categories').delete().eq('id', id);
      return true;
    } catch (e) {
      print('Error deleting store category: $e');
      return false;
    }
  }

  // อัปโหลดไอคอนหมวดหมู่ร้านอาหาร (ใช้ File)
  Future<String?> uploadStoreCategoryImage(
    String categoryId,
    File imageFile,
  ) async {
    try {
      // เรียกใช้ฟังก์ชัน upload_store_category_image ในฐานข้อมูล
      final response = await _client.rpc(
        'upload_store_category_image',
        params: {
          'category_id_param': categoryId,
          'original_file_name': imageFile.path.split('/').last,
          'file_size': await imageFile.length(),
          'mime_type': 'image/${imageFile.path.split('.').last.toLowerCase()}',
        },
      );

      if (response['success'] == true) {
        final filePath = response['file_path'] as String;

        // อัปโหลดไฟล์ไปยัง Supabase Storage
        final bucket = 'store-categories-images';
        await _client.storage
            .from(bucket)
            .upload(
              filePath,
              imageFile,
              fileOptions: const FileOptions(
                cacheControl: '3600',
                upsert: false,
              ),
            );

        // สร้าง URL สำหรับรูปภาพ
        final imageUrl = _client.storage.from(bucket).getPublicUrl(filePath);

        // อัปเดต icon_url ในฐานข้อมูล
        await _client
            .from('store_categories')
            .update({'icon_url': imageUrl})
            .eq('id', categoryId);

        return imageUrl;
      }

      return null;
    } catch (e) {
      print('Error uploading store category image: $e');
      return null;
    }
  }

  // อัปโหลดไอคอนหมวดหมู่ร้านอาหาร (ใช้ Bytes สำหรับ Web)
  Future<String?> uploadStoreCategoryImageBytes(
    String categoryId,
    Uint8List imageBytes,
    String fileName,
  ) async {
    try {
      // ตรวจสอบ fileName
      final safeFileName = fileName.isNotEmpty ? fileName : 'category_icon.jpg';

      // ดึง mime type จาก fileName
      final fileExtension = safeFileName.split('.').last.toLowerCase();
      final mimeType = fileExtension.isNotEmpty
          ? 'image/$fileExtension'
          : 'image/jpeg';

      // เรียกใช้ฟังก์ชัน upload_store_category_image ในฐานข้อมูล
      final response = await _client.rpc(
        'upload_store_category_image',
        params: {
          'category_id_param': categoryId,
          'original_file_name': safeFileName,
          'file_size': imageBytes.length,
          'mime_type': mimeType,
        },
      );

      // ตรวจสอบว่า response เป็น Map และมี success == true
      if (response is Map && response['success'] == true) {
        final filePath = response['file_path'] as String?;

        if (filePath == null || filePath.isEmpty) {
          print('Error: file_path is null or empty');
          return null;
        }

        // อัปโหลดไฟล์ไปยัง Supabase Storage
        final bucket = 'store-categories-images';
        await _client.storage
            .from(bucket)
            .uploadBinary(
              filePath,
              imageBytes,
              fileOptions: const FileOptions(
                cacheControl: '3600',
                upsert: false,
              ),
            );

        // สร้าง URL สำหรับรูปภาพ
        final imageUrl = _client.storage.from(bucket).getPublicUrl(filePath);

        // อัปเดต icon_url ในฐานข้อมูล
        await _client
            .from('store_categories')
            .update({'icon_url': imageUrl})
            .eq('id', categoryId);

        return imageUrl;
      }

      print('Error: Upload failed, response: $response');
      return null;
    } catch (e, stackTrace) {
      print('Error uploading store category image bytes: $e');
      print('Stack trace: $stackTrace');
      return null;
    }
  }

  // ใช้โค้ดส่วนลด
  Future<bool> applyDiscountCode({
    required String orderId,
    required String discountCodeId,
    required double discountAmount,
  }) async {
    try {
      final response = await _client.rpc(
        'apply_discount_code',
        params: {
          'p_order_id': orderId,
          'p_discount_code_id': discountCodeId,
          'p_discount_amount': discountAmount,
        },
      );

      return response == true;
    } catch (e) {
      print('Error applying discount code: $e');
      return false;
    }
  }

  // ดึงประวัติการใช้งานโค้ดส่วนลด
  Future<List<Map<String, dynamic>>> getDiscountCodeUsage({
    String? discountCodeId,
    String? userId,
    int? limit,
    int? offset,
  }) async {
    try {
      dynamic query = _client.from('discount_code_usage').select('''
            *,
            discount_codes!inner(code, name),
            orders!inner(order_number, total_amount),
            users!inner(email)
          ''');

      if (discountCodeId != null) {
        query = query.eq('discount_code_id', discountCodeId);
      }

      if (userId != null) {
        query = query.eq('user_id', userId);
      }

      query = query.order('used_at', ascending: false);

      if (limit != null) {
        query = query.limit(limit);
      }

      if (offset != null) {
        query = query.range(offset, offset + (limit ?? 50) - 1);
      }

      final response = await query;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching discount code usage: $e');
      return [];
    }
  }

  // ดึงสรุปการใช้งานโค้ดส่วนลด
  Future<List<Map<String, dynamic>>> getDiscountUsageSummary() async {
    try {
      final response = await _client
          .from('discount_usage_summary')
          .select('*')
          .order('total_discount_given', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching discount usage summary: $e');
      return [];
    }
  }

  // ดึงรายงานการใช้งานโค้ดส่วนลดตามผู้ใช้
  Future<List<Map<String, dynamic>>> getUserDiscountUsage() async {
    try {
      final response = await _client
          .from('user_discount_usage')
          .select('*')
          .order('applied_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching user discount usage: $e');
      return [];
    }
  }

  // ดึงรายการร้านค้าสำหรับเลือกใช้ในโค้ดส่วนลด
  Future<List<Map<String, dynamic>>> getStoresForDiscount() async {
    try {
      final response = await _client
          .from('stores')
          .select('id, name, address')
          .eq('is_active', true)
          .order('name');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('Error fetching stores for discount: $e');
      return [];
    }
  }

  // ฟังก์ชันทดสอบการลบ (สำหรับ debug)
  Future<void> testDeleteDiscountCode(String id) async {
    try {
      print('=== Testing Delete Operation ===');
      print('Target ID: $id');
      print('Current user: ${_client.auth.currentUser?.id}');
      print('Current user email: ${_client.auth.currentUser?.email}');

      // ตรวจสอบว่ามีโค้ดส่วนลดนี้อยู่หรือไม่
      final existingCode = await _client
          .from('discount_codes')
          .select('id, code, name')
          .eq('id', id)
          .maybeSingle();

      if (existingCode == null) {
        print('ERROR: No discount code found with ID: $id');
        return;
      }

      print(
        'Found existing code: ${existingCode['code']} - ${existingCode['name']}',
      );

      // ลบโค้ดส่วนลด
      final deleteResponse = await _client
          .from('discount_codes')
          .delete()
          .eq('id', id)
          .select();

      print('Delete response: $deleteResponse');

      if (deleteResponse.isEmpty) {
        print('WARNING: Delete operation returned empty response');
        print('This might be due to RLS policies or permissions');
      } else {
        print(
          'SUCCESS: Delete operation returned data: ${deleteResponse.first}',
        );
      }

      // ตรวจสอบอีกครั้งว่าถูกลบแล้วหรือไม่
      try {
        final checkResponse = await _client
            .from('discount_codes')
            .select('id, code, name')
            .eq('id', id)
            .single();
        print('ERROR: Code still exists after delete: $checkResponse');
      } catch (e) {
        print('SUCCESS: Code no longer exists (as expected)');
      }
    } catch (e) {
      print('Test delete error: $e');
      print('Error type: ${e.runtimeType}');
      if (e is PostgrestException) {
        print('Postgrest error details: ${e.message}');
        print('Error code: ${e.code}');
      }
    }
  }

  // ฟังก์ชันทดสอบการเชื่อมต่อและสิทธิ์
  Future<void> testDatabaseConnection() async {
    try {
      print('=== Testing Database Connection ===');
      print('Current user: ${_client.auth.currentUser?.id}');
      print('Current user email: ${_client.auth.currentUser?.email}');

      // ทดสอบการอ่านข้อมูล
      final allCodes = await _client
          .from('discount_codes')
          .select('id, code, name, created_by')
          .limit(5);

      print('Successfully read ${allCodes.length} discount codes');
      for (var code in allCodes) {
        print(
          '  - ${code['code']}: ${code['name']} (created_by: ${code['created_by']})',
        );
      }

      // ทดสอบการสร้างข้อมูลทดสอบ
      final testData = {
        'code': 'TEST_DEBUG_${DateTime.now().millisecondsSinceEpoch}',
        'name': 'Test Debug Code',
        'description': 'Test code for debugging permissions',
        'discount_type': 'percentage',
        'discount_value': 10.0,
        'minimum_order_amount': 100.0,
        'is_active': true,
        'valid_from': DateTime.now().toIso8601String(),
        'valid_until': DateTime.now().add(Duration(days: 1)).toIso8601String(),
      };

      final createdCode = await _client
          .from('discount_codes')
          .insert(testData)
          .select()
          .single();

      print(
        'Successfully created test code: ${createdCode['code']} with ID: ${createdCode['id']}',
      );

      // ทดสอบการลบข้อมูลทดสอบ
      final deleteResponse = await _client
          .from('discount_codes')
          .delete()
          .eq('id', createdCode['id'])
          .select();

      if (deleteResponse.isEmpty) {
        print('WARNING: Could not delete test code - possible RLS issue');
      } else {
        print('SUCCESS: Successfully deleted test code');
      }
    } catch (e) {
      print('Database connection test error: $e');
      print('Error type: ${e.runtimeType}');
      if (e is PostgrestException) {
        print('Postgrest error details: ${e.message}');
        print('Error code: ${e.code}');
      }
    }
  }

  // Hotel Properties Methods
  Future<List<Map<String, dynamic>>> getHotelProperties({
    int? page,
    int? itemsPerPage,
  }) async {
    var query = _client
        .from('hotel_properties')
        .select(
          'id, owner_id, owner_name, owner_email, owner_phone, hotel_name, '
          'description, address, hotel_phone, hotel_email, website, '
          'latitude, longitude, star_rating, price_range, hotel_size, '
          'max_rooms, total_rooms, amenities, images, policies, '
          'verification_documents, is_active, is_verified, '
          'verification_status, created_at, updated_at',
        )
        .order('created_at', ascending: false);

    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      query = query.range(offset, offset + itemsPerPage - 1);
    }

    final response = await query;
    return List<Map<String, dynamic>>.from(response);
  }

  Future<int> getHotelPropertiesCount() async {
    try {
      final response = await _client
          .from('hotel_properties')
          .select('id')
          .count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting hotel properties: $e');
      return 0;
    }
  }

  Future<Map<String, dynamic>> createHotelProperty(
    Map<String, dynamic> hotelData,
  ) async {
    final response = await _client
        .from('hotel_properties')
        .insert(hotelData)
        .select()
        .single();
    return Map<String, dynamic>.from(response);
  }

  Future<void> updateHotelProperty(
    String hotelId,
    Map<String, dynamic> updates,
  ) async {
    await _client
        .from('hotel_properties')
        .update({...updates, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', hotelId);
  }

  Future<void> deleteHotelProperty(String hotelId) async {
    await _client.from('hotel_properties').delete().eq('id', hotelId);
  }

  // Hotel Bookings Methods
  Future<List<Map<String, dynamic>>> getHotelBookings({
    int? page,
    int? itemsPerPage,
    String? hotelId,
  }) async {
    PostgrestFilterBuilder<PostgrestList> query = _client
        .from('hotel_bookings')
        .select('''
          id, booking_number, customer_name, customer_email, customer_phone, 
          customer_line_id, hotel_id, room_id, check_in_date, check_out_date, 
          total_nights, check_in_time, check_out_time, total_hours, 
          booking_type, guests_count, total_amount, deposit_amount, 
          payment_method, payment_status, booking_status, guests, extras, 
          notes, payment_info, special_requests, cancellation_reason, 
          cancelled_at, created_at, updated_at,
          hotel_properties!hotel_bookings_hotel_id_fkey(
            id,
            hotel_name,
            address,
            hotel_phone
          )
        ''');

    if (hotelId != null) {
      query = query.eq('hotel_id', hotelId);
    }

    PostgrestTransformBuilder<PostgrestList> orderedQuery = query.order(
      'created_at',
      ascending: false,
    );

    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      orderedQuery = orderedQuery.range(offset, offset + itemsPerPage - 1);
    }

    final response = await orderedQuery;
    return List<Map<String, dynamic>>.from(response);
  }

  Future<int> getHotelBookingsCount({String? hotelId}) async {
    try {
      var query = _client.from('hotel_bookings').select('id');
      if (hotelId != null) {
        query = query.eq('hotel_id', hotelId);
      }
      final response = await query.count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting hotel bookings: $e');
      return 0;
    }
  }

  Future<Map<String, dynamic>> createHotelBooking(
    Map<String, dynamic> bookingData,
  ) async {
    final response = await _client
        .from('hotel_bookings')
        .insert(bookingData)
        .select()
        .single();
    return Map<String, dynamic>.from(response);
  }

  Future<void> updateHotelBooking(
    String bookingId,
    Map<String, dynamic> updates,
  ) async {
    await _client
        .from('hotel_bookings')
        .update({...updates, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', bookingId);
  }

  Future<void> deleteHotelBooking(String bookingId) async {
    await _client.from('hotel_bookings').delete().eq('id', bookingId);
  }

  // Job Completion Approvals Methods
  Future<List<Map<String, dynamic>>> getJobCompletionApprovals({
    int? page,
    int? itemsPerPage,
  }) async {
    var query = _client
        .from('job_completion_approvals')
        .select()
        .order('created_at', ascending: false);

    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      query = query.range(offset, offset + itemsPerPage - 1);
    }

    final response = await query;
    return List<Map<String, dynamic>>.from(response);
  }

  Future<int> getJobCompletionApprovalsCount() async {
    try {
      final response = await _client
          .from('job_completion_approvals')
          .select('id')
          .count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting job completion approvals: $e');
      return 0;
    }
  }

  Future<void> updateJobCompletionApproval(
    String approvalId,
    Map<String, dynamic> updates,
  ) async {
    await _client
        .from('job_completion_approvals')
        .update({...updates, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', approvalId);
  }

  // Job Workers Methods
  Future<List<Map<String, dynamic>>> getJobWorkers({
    int? page,
    int? itemsPerPage,
  }) async {
    var query = _client
        .from('job_workers')
        .select()
        .order('created_at', ascending: false);

    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      query = query.range(offset, offset + itemsPerPage - 1);
    }

    final response = await query;
    return List<Map<String, dynamic>>.from(response);
  }

  Future<int> getJobWorkersCount() async {
    try {
      final response = await _client
          .from('job_workers')
          .select('id')
          .count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting job workers: $e');
      return 0;
    }
  }

  Future<Map<String, dynamic>> createJobWorker(
    Map<String, dynamic> workerData,
  ) async {
    final response = await _client
        .from('job_workers')
        .insert(workerData)
        .select()
        .single();
    return Map<String, dynamic>.from(response);
  }

  Future<void> updateJobWorker(
    String workerId,
    Map<String, dynamic> updates,
  ) async {
    await _client
        .from('job_workers')
        .update({...updates, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', workerId);
  }

  Future<void> deleteJobWorker(String workerId) async {
    await _client.from('job_workers').delete().eq('id', workerId);
  }

  // Job Worker Withdrawals Methods
  Future<List<Map<String, dynamic>>> getJobWorkerWithdrawals({
    int? page,
    int? itemsPerPage,
  }) async {
    var query = _client
        .from('job_worker_withdrawals')
        .select()
        .order('created_at', ascending: false);

    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      query = query.range(offset, offset + itemsPerPage - 1);
    }

    final response = await query;
    return List<Map<String, dynamic>>.from(response);
  }

  Future<int> getJobWorkerWithdrawalsCount() async {
    try {
      final response = await _client
          .from('job_worker_withdrawals')
          .select('id')
          .count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting job worker withdrawals: $e');
      return 0;
    }
  }

  Future<int> getAvailableJobsCount() async {
    try {
      final response = await _client
          .from('available_jobs_count')
          .select('total_count')
          .maybeSingle();
      if (response != null && response['total_count'] != null) {
        return (response['total_count'] as num).toInt();
      }
      return 0;
    } catch (e) {
      print('Error getting available jobs count: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getAvailableJobsForWorkers({
    int? page,
    int? itemsPerPage,
  }) async {
    var query = _client
        .from('available_jobs_for_workers')
        .select()
        .order('created_at', ascending: false);

    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      query = query.range(offset, offset + itemsPerPage - 1);
    }

    final response = await query;
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> updateJobWorkerWithdrawal(
    String withdrawalId,
    Map<String, dynamic> updates,
  ) async {
    await _client
        .from('job_worker_withdrawals')
        .update({...updates, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', withdrawalId);
  }

  // Job Assignments Methods
  Future<List<Map<String, dynamic>>> getJobAssignments({
    int? page,
    int? itemsPerPage,
  }) async {
    try {
      var query = _client
          .from('worker_job_assignments')
          .select()
          .order('created_at', ascending: false);

      if (page != null && itemsPerPage != null) {
        final offset = (page - 1) * itemsPerPage;
        query = query.range(offset, offset + itemsPerPage - 1);
      }

      final response = await query;
      final assignments = List<Map<String, dynamic>>.from(response);

      // เพิ่มข้อมูล worker จาก users table
      for (int i = 0; i < assignments.length; i++) {
        final workerId = assignments[i]['worker_id'];
        if (workerId != null) {
          try {
            final workerResponse = await _client
                .from('users')
                .select()
                .eq('id', workerId)
                .maybeSingle();

            if (workerResponse != null) {
              assignments[i]['worker_name'] =
                  workerResponse['full_name'] ?? 'ไม่ระบุชื่อ';
              assignments[i]['worker_phone'] = workerResponse['phone'] ?? '';
              assignments[i]['worker_email'] = workerResponse['email'] ?? '';
              assignments[i]['worker_line_id'] =
                  workerResponse['line_id'] ?? '';
            } else {
              assignments[i]['worker_name'] = 'ไม่ระบุชื่อ';
              assignments[i]['worker_phone'] = '';
              assignments[i]['worker_email'] = '';
              assignments[i]['worker_line_id'] = '';
            }
          } catch (e) {
            print('Error fetching worker info for $workerId: $e');
            assignments[i]['worker_name'] = 'ไม่ระบุชื่อ';
            assignments[i]['worker_phone'] = '';
            assignments[i]['worker_email'] = '';
            assignments[i]['worker_line_id'] = '';
          }
        }
      }

      return assignments;
    } catch (e) {
      print('Error loading job assignments: $e');
      return [];
    }
  }

  Future<int> getJobAssignmentsCount() async {
    try {
      final response = await _client
          .from('worker_job_assignments')
          .select('assignment_id')
          .count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting job assignments: $e');
      return 0;
    }
  }

  // Review methods
  Future<List<Map<String, dynamic>>> getAnonymousOrderReviews({
    int? page,
    int? itemsPerPage,
  }) async {
    var query = _client
        .from('anonymous_order_reviews')
        .select()
        .order('created_at', ascending: false);

    if (page != null && itemsPerPage != null) {
      final offset = (page - 1) * itemsPerPage;
      query = query.range(offset, offset + itemsPerPage - 1);
    }

    final response = await query;
    return List<Map<String, dynamic>>.from(response);
  }

  Future<int> getAnonymousOrderReviewsCount() async {
    try {
      final response = await _client
          .from('anonymous_order_reviews')
          .select('id')
          .count(CountOption.exact);
      return response.count;
    } catch (e) {
      print('Error counting anonymous order reviews: $e');
      return 0;
    }
  }

  // Server Monitoring methods
  Future<Map<String, dynamic>> getDatabaseOverview() async {
    try {
      final response = await _client.rpc('get_database_overview');
      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      print('Error getting database overview: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getActiveConnections({
    String? state,
    String? searchQuery,
  }) async {
    try {
      final response = await _client.rpc('get_active_connections');
      var connections = List<Map<String, dynamic>>.from(response as List);

      // Filter by state if provided
      if (state != null && state.isNotEmpty && state != 'all') {
        connections = connections
            .where((conn) => conn['state'] == state)
            .toList();
      }

      // Filter by search query if provided
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final searchLower = searchQuery.toLowerCase();
        connections = connections.where((conn) {
          final usename = (conn['usename'] ?? '').toString().toLowerCase();
          final appName = (conn['application_name'] ?? '')
              .toString()
              .toLowerCase();
          final query = (conn['query'] ?? '').toString().toLowerCase();
          return usename.contains(searchLower) ||
              appName.contains(searchLower) ||
              query.contains(searchLower);
        }).toList();
      }

      return connections;
    } catch (e) {
      print('Error getting active connections: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getTableStatistics() async {
    try {
      final response = await _client.rpc('get_table_statistics');
      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      print('Error getting table statistics: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getPerformanceMetrics() async {
    try {
      final response = await _client.rpc('get_performance_metrics');
      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      print('Error getting performance metrics: $e');
      rethrow;
    }
  }
}
