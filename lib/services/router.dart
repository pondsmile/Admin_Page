import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../constants/routes.dart';
import 'auth_bloc.dart';
import 'supabase_service.dart';
import 'zone_service.dart';
import 'theme_cubit.dart';
import '../screens/auth/login_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/stores/stores_screen.dart';
import '../screens/stores/store_edit_screen.dart';
import '../screens/orders/orders_screen.dart';
import '../screens/orders/preorders_screen.dart';
import '../screens/riders/riders_screen.dart';
import '../screens/riders/rider_locations_screen.dart';
import '../screens/riders/rider_zone_management_screen.dart';

import '../screens/users/users_screen.dart';
import '../screens/users/user_order_summary_screen.dart';
import '../screens/users/users_point_balances_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/settings/profile_settings_screen.dart';
import '../screens/admin/add_admin_screen.dart';
import '../screens/admin/admin_management_screen.dart';
import '../widgets/zone_selector_widget.dart';
import '../screens/delivery_fees/delivery_fees_screen.dart';
import '../screens/delivery_fees/delivery_fee_edit_screen.dart';
import '../models/delivery_fee_setting.dart';
import '../screens/delivery_fees_v2/delivery_fee_config_v2_screen.dart';
import '../screens/delivery_fees_v2/delivery_fee_config_v2_edit_screen.dart';
import '../models/delivery_fee_config_v2.dart';
import '../screens/reports/weekly_sales_report_screen.dart';
import '../screens/reports/monthly_sales_report_screen.dart';
import '../screens/reports/yearly_sales_report_screen.dart';
import '../screens/reports/daily_sales_report_screen.dart';
import '../screens/reports/top_products_report_screen.dart';
import '../screens/discount/discount_management_screen.dart';
import '../screens/discount/discount_form_screen.dart';
import '../screens/hotels/hotels_screen.dart';
import '../screens/hotels/hotel_form_screen.dart';
import '../screens/hotels/hotel_bookings_screen.dart';
import '../screens/hotels/hotel_booking_form_screen.dart';
import '../screens/jobs/job_completion_approvals_screen.dart';
import '../screens/jobs/job_workers_screen.dart';
import '../screens/jobs/available_jobs_for_workers_screen.dart';
import '../screens/jobs/job_worker_withdrawals_screen.dart';
import '../screens/jobs/job_assignments_screen.dart';
import '../screens/jobs/job_fee_settings_screen.dart';
import '../screens/jobs/job_fee_setting_edit_screen.dart';
import '../models/job_fee_setting.dart';
import '../screens/ads/ads_management_screen.dart';
import '../screens/ads/ads_form_screen.dart';
import '../screens/store_categories/store_categories_management_screen.dart';
import '../screens/store_categories/store_category_form_screen.dart';
import '../screens/reviews/reviews_screen.dart';
import '../screens/reviews/store_review_stats_screen.dart';
import '../screens/riders/rider_review_stats_screen.dart';
import '../screens/monitoring/server_monitor_screen.dart';
import '../screens/zones/zone_management_screen.dart';
import '../screens/zones/zone_form_screen.dart';

class AppRouter {
  static GoRouter getRouter(BuildContext context) {
    return GoRouter(
      initialLocation: AppRoutes.login,
      redirect: (context, state) async {
        final authState = context.read<AuthBloc>().state;
        final isLoggedIn = authState is AuthAuthenticated;
        final isLoggingIn = state.matchedLocation == AppRoutes.login;

        // ถ้าไม่ได้ login และไม่ได้อยู่ที่หน้า login ให้ไปหน้า login
        if (!isLoggedIn && !isLoggingIn) {
          return AppRoutes.login;
        }

        // ถ้า login แล้วและอยู่ที่หน้า login ให้ไปหน้า dashboard
        if (isLoggedIn && isLoggingIn) {
          return AppRoutes.dashboard;
        }

        // ถ้าไม่ได้ login และอยู่ที่หน้า login ให้อยู่ที่เดิม
        if (!isLoggedIn && isLoggingIn) {
          return null;
        }

        // ถ้า login แล้วและไม่ได้อยู่ที่หน้า login ให้อยู่ที่เดิม
        return null;
      },
      routes: [
        // Auth routes
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const LoginScreen(),
        ),

        // Main layout with navigation
        ShellRoute(
          builder: (context, state, child) {
            return ScaffoldWithNavigation(child: child);
          },
          routes: [
            // Dashboard
            GoRoute(
              path: AppRoutes.dashboard,
              builder: (context, state) => const DashboardScreen(),
            ),

            // Stores
            GoRoute(
              path: AppRoutes.stores,
              builder: (context, state) => const StoresScreen(),
            ),

            // Store Edit
            GoRoute(
              path: AppRoutes.storeEdit,
              builder: (context, state) {
                final store = state.extra as Map<String, dynamic>;
                return StoreEditScreen(store: store);
              },
            ),

            // Orders
            GoRoute(
              path: AppRoutes.orders,
              builder: (context, state) => const OrdersScreen(),
            ),
            GoRoute(
              path: AppRoutes.preorders,
              builder: (context, state) => const PreordersScreen(),
            ),

            // Riders
            GoRoute(
              path: AppRoutes.riders,
              builder: (context, state) => const RidersScreen(),
            ),
            GoRoute(
              path: AppRoutes.riderLocations,
              builder: (context, state) => const RiderLocationsScreen(),
            ),
            GoRoute(
              path: AppRoutes.riderZoneManagement,
              builder: (context, state) => const RiderZoneManagementScreen(),
            ),

            // Users
            GoRoute(
              path: AppRoutes.users,
              builder: (context, state) => const UsersScreen(),
            ),
            GoRoute(
              path: AppRoutes.userOrderSummary,
              builder: (context, state) => const UserOrderSummaryScreen(),
            ),
            GoRoute(
              path: AppRoutes.usersPointBalances,
              builder: (context, state) => const UsersPointBalancesScreen(),
            ),

            // Notifications
            GoRoute(
              path: AppRoutes.notifications,
              builder: (context, state) => const NotificationsScreen(),
            ),

            // Settings
            GoRoute(
              path: AppRoutes.settings,
              builder: (context, state) => const SettingsScreen(),
            ),

            // Profile Settings
            GoRoute(
              path: AppRoutes.profile,
              builder: (context, state) => const ProfileSettingsScreen(),
            ),

            // Admin
            GoRoute(
              path: AppRoutes.addAdmin,
              builder: (context, state) => const AddAdminScreen(),
            ),
            GoRoute(
              path: '/admin/management',
              builder: (context, state) => const AdminManagementScreen(),
            ),

            // Delivery Fees
            GoRoute(
              path: AppRoutes.deliveryFees,
              builder: (context, state) => const DeliveryFeesScreen(),
            ),

            // ไม่มี route สำหรับสร้างใหม่
            GoRoute(
              path: AppRoutes.deliveryFeeEdit,
              builder: (context, state) {
                final deliveryFeeSetting = state.extra as DeliveryFeeSetting;
                return DeliveryFeeEditScreen(
                  deliveryFeeSetting: deliveryFeeSetting,
                );
              },
            ),

            // Delivery Fee Config V2 Routes
            GoRoute(
              path: AppRoutes.deliveryFeeConfigV2,
              builder: (context, state) => const DeliveryFeeConfigV2Screen(),
            ),
            GoRoute(
              path: AppRoutes.deliveryFeeConfigV2Create,
              builder: (context, state) =>
                  const DeliveryFeeConfigV2EditScreen(),
            ),
            GoRoute(
              path: AppRoutes.deliveryFeeConfigV2Edit,
              builder: (context, state) {
                final config = state.extra as DeliveryFeeConfigV2?;
                return DeliveryFeeConfigV2EditScreen(config: config);
              },
            ),

            // Report Routes
            GoRoute(
              path: AppRoutes.weeklySalesReport,
              builder: (context, state) => const WeeklySalesReportScreen(),
            ),
            GoRoute(
              path: AppRoutes.monthlySalesReport,
              builder: (context, state) => const MonthlySalesReportScreen(),
            ),
            GoRoute(
              path: AppRoutes.yearlySalesReport,
              builder: (context, state) => const YearlySalesReportScreen(),
            ),
            GoRoute(
              path: AppRoutes.dailySalesReport,
              builder: (context, state) => const DailySalesReportScreen(),
            ),
            GoRoute(
              path: AppRoutes.topProductsReport,
              builder: (context, state) => const TopProductsReportScreen(),
            ),

            // Discount Management Routes
            GoRoute(
              path: AppRoutes.discountManagement,
              builder: (context, state) => const DiscountManagementScreen(),
            ),
            GoRoute(
              path: AppRoutes.discountForm,
              builder: (context, state) {
                final discountCode = state.extra as Map<String, dynamic>?;
                return DiscountFormScreen(discountCode: discountCode);
              },
            ),

            // Hotel Routes
            GoRoute(
              path: AppRoutes.hotels,
              builder: (context, state) => const HotelsScreen(),
            ),
            GoRoute(
              path: AppRoutes.hotelForm,
              builder: (context, state) {
                final hotel = state.extra as Map<String, dynamic>?;
                return HotelFormScreen(hotel: hotel);
              },
            ),
            GoRoute(
              path: AppRoutes.hotelBookings,
              builder: (context, state) {
                final hotelId = state.uri.queryParameters['hotelId'];
                final hotelName = state.uri.queryParameters['hotelName'];
                if (hotelId != null && hotelName != null) {
                  return HotelBookingsScreen(
                    hotelId: hotelId,
                    hotelName: hotelName,
                  );
                }
                // แสดงการจองทั้งหมด
                return const HotelBookingsScreen.all();
              },
            ),
            GoRoute(
              path: AppRoutes.hotelBookingForm,
              builder: (context, state) {
                final booking = state.extra as Map<String, dynamic>?;
                final hotelId = state.uri.queryParameters['hotelId'];
                return HotelBookingFormScreen(
                  booking: booking,
                  hotelId: hotelId,
                );
              },
            ),

            // Job Routes
            GoRoute(
              path: AppRoutes.jobCompletionApprovals,
              builder: (context, state) => const JobCompletionApprovalsScreen(),
            ),
            GoRoute(
              path: AppRoutes.jobWorkers,
              builder: (context, state) => const JobWorkersScreen(),
            ),
            GoRoute(
              path: AppRoutes.availableJobsForWorkers,
              builder: (context, state) =>
                  const AvailableJobsForWorkersScreen(),
            ),
            GoRoute(
              path: AppRoutes.jobAssignments,
              builder: (context, state) => const JobAssignmentsScreen(),
            ),
            GoRoute(
              path: AppRoutes.jobWorkerWithdrawals,
              builder: (context, state) => const JobWorkerWithdrawalsScreen(),
            ),
            GoRoute(
              path: AppRoutes.jobFeeSettings,
              builder: (context, state) => const JobFeeSettingsScreen(),
            ),
            GoRoute(
              path: AppRoutes.jobFeeSettingEdit,
              builder: (context, state) {
                final jobFeeSetting = state.extra as JobFeeSetting;
                return JobFeeSettingEditScreen(jobFeeSetting: jobFeeSetting);
              },
            ),

            // Ads Routes
            GoRoute(
              path: AppRoutes.adsManagement,
              builder: (context, state) => const AdsManagementScreen(),
            ),
            GoRoute(
              path: AppRoutes.adsForm,
              builder: (context, state) {
                final ad = state.extra as Map<String, dynamic>?;
                return AdsFormScreen(ad: ad);
              },
            ),

            // Store Categories Routes
            GoRoute(
              path: AppRoutes.storeCategoriesManagement,
              builder: (context, state) =>
                  const StoreCategoriesManagementScreen(),
            ),
            GoRoute(
              path: AppRoutes.storeCategoryForm,
              builder: (context, state) {
                final category = state.extra as Map<String, dynamic>?;
                return StoreCategoryFormScreen(category: category);
              },
            ),

            // Reviews Routes
            GoRoute(
              path: AppRoutes.reviews,
              builder: (context, state) => const ReviewsScreen(),
            ),
            GoRoute(
              path: AppRoutes.storeReviewStats,
              builder: (context, state) => const StoreReviewStatsScreen(),
            ),
            GoRoute(
              path: AppRoutes.riderReviewStats,
              builder: (context, state) => const RiderReviewStatsScreen(),
            ),

            // Monitoring Routes
            GoRoute(
              path: AppRoutes.serverMonitor,
              builder: (context, state) => const ServerMonitorScreen(),
            ),

            // Zone Routes
            GoRoute(
              path: AppRoutes.zoneManagement,
              builder: (context, state) => const ZoneManagementScreen(),
            ),
            GoRoute(
              path: AppRoutes.zoneForm,
              builder: (context, state) {
                final zone = state.extra as Map<String, dynamic>?;
                return ZoneFormScreen(zone: zone);
              },
            ),
          ],
        ),
      ],
    );
  }
}

class ScaffoldWithNavigation extends StatefulWidget {
  final Widget child;

  const ScaffoldWithNavigation({super.key, required this.child});

  @override
  State<ScaffoldWithNavigation> createState() => _ScaffoldWithNavigationState();
}

class _ScaffoldWithNavigationState extends State<ScaffoldWithNavigation>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isExtended = false;
  String? _cachedUserId;
  Future<String?>? _avatarFuture;
  bool _isSuperAdmin = false;
  String? _selectedZoneId;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
    _loadSuperAdminStatus();
  }

  Future<void> _loadSuperAdminStatus() async {
    try {
      final isSuperAdmin = await ZoneService().isSuperAdmin();
      if (mounted) {
        setState(() {
          _isSuperAdmin = isSuperAdmin;
        });
      }
    } catch (e) {
      // If error, default to false (not Super Admin)
      if (mounted) {
        setState(() {
          _isSuperAdmin = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// ล้าง cache เมื่อเปลี่ยน user
  void _clearAvatarCache() {
    _cachedUserId = null;
    _avatarFuture = null;
  }

  /// ตรวจสอบว่า user เปลี่ยนหรือไม่
  bool _isUserChanged(String? userId) {
    return _cachedUserId != userId;
  }

  /// ดึง Future สำหรับ avatar ที่ cached
  Future<String?> _getAvatarFuture(String? userId) {
    if (userId == null) return Future.value(null);

    // ใช้ Future ที่ cached ถ้ามี
    if (!_isUserChanged(userId) && _avatarFuture != null) {
      return _avatarFuture!;
    }

    // สร้าง Future ใหม่
    _avatarFuture = _loadAvatarFromDatabase(userId);
    return _avatarFuture!;
  }

  /// โหลดรูปจาก database
  Future<String?> _loadAvatarFromDatabase(String userId) async {
    try {
      final supabase = SupabaseService();
      final userData = await supabase.getUserData(userId);
      final avatarUrl = userData?['google_picture'];

      // บันทึก cache
      _cachedUserId = userId;

      return avatarUrl;
    } catch (e) {
      print('Error loading user avatar: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    _isExtended = screenWidth > 800;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Row(
          children: [
            // Enhanced Sidebar Navigation
            _buildEnhancedSidebar(),

            // Main content
            Expanded(
              child: Column(
                children: [
                  // Enhanced Header
                  _buildEnhancedHeader(),
                  // Content
                  Expanded(child: widget.child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedSidebar() {
    final selectedIndex = _getSelectedIndex(context);

    return Container(
      width: _isExtended ? 280 : 80,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // Logo Section
          _buildLogoSection(),

          // Zone Display Section (Selector for Super Admin, Text for others)
          _buildZoneSelectorSection(),

          // Navigation Items
          Expanded(child: _buildNavigationItems(selectedIndex)),

          // User Profile Section
          _buildUserProfileSection(),
        ],
      ),
    );
  }

  Widget _buildLogoSection() {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        String userName = 'ขายง่ายง่าย';
        String userRole = 'Admin Panel';

        if (state is AuthAuthenticated) {
          final user = state.user;

          // ใช้ชื่อจาก metadata ถ้ามี
          if (user.userMetadata != null &&
              user.userMetadata!['full_name'] != null) {
            userName = user.userMetadata!['full_name'];
          } else {
            // ใช้ส่วนแรกของ email เป็นชื่อ
            final userEmail = user.email ?? 'admin@example.com';
            final emailParts = userEmail.split('@');
            if (emailParts.isNotEmpty) {
              userName = emailParts[0];
            }
          }

          // ตรวจสอบ role จาก metadata
          if (user.userMetadata != null && user.userMetadata!['role'] != null) {
            userRole = user.userMetadata!['role'];
          }

          return Container(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0BC514).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: FutureBuilder<String?>(
                    future: _getAvatarFuture(user.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF0BC514),
                              ),
                            ),
                          ),
                        );
                      }

                      final avatarUrl = snapshot.data;
                      if (avatarUrl != null) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.delivery_dining,
                                color: Color(0xFF0BC514),
                                size: 24,
                              );
                            },
                          ),
                        );
                      }

                      return const Icon(
                        Icons.delivery_dining,
                        color: Color(0xFF0BC514),
                        size: 24,
                      );
                    },
                  ),
                ),
                if (_isExtended) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          userRole,
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        // ถ้าไม่ได้ login
        return Container(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF0BC514).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.delivery_dining,
                  color: Color(0xFF0BC514),
                  size: 24,
                ),
              ),
              if (_isExtended) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        userRole,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildZoneSelectorSection() {
    if (!_isExtended) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: ZoneSelectorWidget(
        initialZoneId: _selectedZoneId,
        onZoneChanged: (zoneId) {
          setState(() {
            _selectedZoneId = zoneId;
          });
          // Note: Screens now listen to ZoneService.selectedZoneNotifier
          // and automatically reload data when zone changes
        },
      ),
    );
  }

  Widget _buildNavigationItems(int selectedIndex) {
    final navigationCategories = [
      {
        'title': 'แดชบอร์ด',
        'items': [
          {
            'icon': Icons.dashboard_rounded,
            'label': 'แดชบอร์ด',
            'route': AppRoutes.dashboard,
            'index': 0,
          },
        ],
      },
      {
        'title': 'ตำแหน่ง',
        'items': [
          {
            'icon': Icons.location_on_rounded,
            'label': 'ตำแหน่งไรเดอร์',
            'route': AppRoutes.riderLocations,
            'index': 24,
          },
        ],
      },
      {
        'title': 'การจัดการธุรกิจ',
        'items': [
          {
            'icon': Icons.store_rounded,
            'label': 'ร้านค้า',
            'route': AppRoutes.stores,
            'index': 1,
          },
          {
            'icon': Icons.local_offer_rounded,
            'label': 'จัดการส่วนลด',
            'route': AppRoutes.discountManagement,
            'index': 2,
          },
          {
            'icon': Icons.campaign_rounded,
            'label': 'จัดการโฆษณา',
            'route': AppRoutes.adsManagement,
            'index': 3,
          },
          {
            'icon': Icons.category_rounded,
            'label': 'หมวดหมู่ร้านอาหาร',
            'route': AppRoutes.storeCategoriesManagement,
            'index': 21,
          },
          {
            'icon': Icons.local_shipping_rounded,
            'label': 'จัดการค่าส่ง',
            'route': AppRoutes.deliveryFees,
            'index': 10,
          },
          {
            'icon': Icons.local_shipping_outlined,
            'label': 'จัดการค่าส่งแบบใหม่',
            'route': AppRoutes.deliveryFeeConfigV2,
            'index': 19,
          },
        ],
      },
      {
        'title': 'คำสั่งซื้อและการส่ง',
        'items': [
          {
            'icon': Icons.shopping_cart_rounded,
            'label': 'ออเดอร์',
            'route': AppRoutes.orders,
            'index': 4,
          },
          {
            'icon': Icons.receipt_long_rounded,
            'label': 'พรีออเดอร์',
            'route': AppRoutes.preorders,
            'index': 27,
          },
          {
            'icon': Icons.delivery_dining_rounded,
            'label': 'ไรเดอร์',
            'route': AppRoutes.riders,
            'index': 5,
          },
          {
            'icon': Icons.rate_review_rounded,
            'label': 'รีวิวออเดอร์',
            'route': AppRoutes.reviews,
            'index': 22,
          },
          {
            'icon': Icons.bar_chart_rounded,
            'label': 'สถิติรีวิวร้านค้า',
            'route': AppRoutes.storeReviewStats,
            'index': 23,
          },
          {
            'icon': Icons.analytics_rounded,
            'label': 'สถิติรีวิวไรเดอร์',
            'route': AppRoutes.riderReviewStats,
            'index': 25,
          },
          {
            'icon': Icons.map_outlined,
            'label': 'จัดการโซนไรเดอร์',
            'route': AppRoutes.riderZoneManagement,
            'index': 30,
            'superAdminOnly': true,
          },
        ],
      },
      {
        'title': 'โรงแรม',
        'items': [
          {
            'icon': Icons.hotel_rounded,
            'label': 'จัดการโรงแรม',
            'route': AppRoutes.hotels,
            'index': 11,
          },
          {
            'icon': Icons.book_rounded,
            'label': 'การจองโรงแรม',
            'route': AppRoutes.hotelBookings,
            'index': 12,
          },
        ],
      },
      {
        'title': 'งาน',
        'items': [
          {
            'icon': Icons.check_circle_outline_rounded,
            'label': 'คำขออนุมัติเครดิต',
            'route': AppRoutes.jobCompletionApprovals,
            'index': 13,
          },
          {
            'icon': Icons.work_outline_rounded,
            'label': 'คนรับงาน',
            'route': AppRoutes.jobWorkers,
            'index': 14,
          },
          {
            'icon': Icons.assignment_outlined,
            'label': 'งานที่มีให้รับ',
            'route': AppRoutes.availableJobsForWorkers,
            'index': 15,
            'badgeCount': true,
          },
          {
            'icon': Icons.assignment_turned_in_rounded,
            'label': 'งานที่มีคนรับ',
            'route': AppRoutes.jobAssignments,
            'index': 18,
          },
          {
            'icon': Icons.account_balance_wallet_outlined,
            'label': 'คำขอถอนเงินคนรับงาน',
            'route': AppRoutes.jobWorkerWithdrawals,
            'index': 16,
          },
          {
            'icon': Icons.monetization_on_rounded,
            'label': 'จัดการค่าธรรมเนียมงาน',
            'route': AppRoutes.jobFeeSettings,
            'index': 17,
          },
        ],
      },
      {
        'title': 'ผู้ใช้',
        'items': [
          {
            'icon': Icons.people_rounded,
            'label': 'ผู้ใช้',
            'route': AppRoutes.users,
            'index': 6,
            'superAdminOnly': true,
          },
          {
            'icon': Icons.insights_rounded,
            'label': 'สรุปยอดผู้ใช้',
            'route': AppRoutes.userOrderSummary,
            'index': 7,
            'superAdminOnly': true,
          },
          {
            'icon': Icons.stars_rounded,
            'label': 'จำนวนสะสมแต้ม',
            'route': AppRoutes.usersPointBalances,
            'index': 8,
            'superAdminOnly': true,
          },
        ],
      },
      {
        'title': 'ระบบ',
        'items': [
          {
            'icon': Icons.monitor_heart_rounded,
            'label': 'Server Monitor',
            'route': AppRoutes.serverMonitor,
            'index': 28,
            'superAdminOnly': true,
          },
          {
            'icon': Icons.notifications_rounded,
            'label': 'การแจ้งเตือน',
            'route': AppRoutes.notifications,
            'index': 26,
          },
          {
            'icon': Icons.admin_panel_settings_rounded,
            'label': 'เพิ่มแอดมิน',
            'route': AppRoutes.addAdmin,
            'index': 9,
          },
          {
            'icon': Icons.manage_accounts_rounded,
            'label': 'จัดการแอดมิน',
            'route': AppRoutes.adminManagement,
            'index': 29,
            'superAdminOnly': true,
          },
          {
            'icon': Icons.map_rounded,
            'label': 'จัดการโซน',
            'route': AppRoutes.zoneManagement,
            'index': 31,
            'superAdminOnly': true,
          },
          {
            'icon': Icons.settings_rounded,
            'label': 'ตั้งค่า',
            'route': AppRoutes.settings,
            'index': 20,
          },
        ],
      },
    ];

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: navigationCategories.length,
      itemBuilder: (context, categoryIndex) {
        final category = navigationCategories[categoryIndex];
        final categoryTitle = category['title'] as String;
        final items = category['items'] as List<Map<String, dynamic>>;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category Header and Divider
            if (categoryIndex > 0) ...[
              // Divider before category (except first) - shows in both modes
              Container(
                margin: EdgeInsets.only(
                  top: _isExtended ? 20 : 12,
                  bottom: _isExtended ? 12 : 8,
                  left: _isExtended ? 16 : 8,
                  right: _isExtended ? 16 : 8,
                ),
                height: 1,
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.outline.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(0.5),
                ),
              ),
            ],
            if (_isExtended)
              Padding(
                padding: const EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 4,
                  bottom: 8,
                ),
                child: Text(
                  categoryTitle,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurfaceVariant.withOpacity(0.7),
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            // Category Items
            ...items
                .where((item) {
                  // Filter out Super Admin only items if user is not Super Admin
                  final superAdminOnly = item['superAdminOnly'] == true;
                  if (!superAdminOnly) return true;

                  // Check if user is Super Admin (loaded in initState)
                  return _isSuperAdmin;
                })
                .map((item) {
                  final itemIndex = item['index'] as int;
                  final isSelected = selectedIndex == itemIndex;
                  final hasBadge = item['badgeCount'] == true;

                  return _buildNavigationItem(
                    icon: item['icon'] as IconData,
                    label: item['label'] as String,
                    isSelected: isSelected,
                    onTap: () => _navigateToDestination(context, itemIndex),
                    badgeCount: hasBadge
                        ? _getAvailableJobsCountFuture()
                        : null,
                  );
                })
                .toList(),
          ],
        );
      },
    );
  }

  Future<int>? _getAvailableJobsCountFuture() {
    try {
      final supabase = SupabaseService();
      return supabase.getAvailableJobsCount();
    } catch (e) {
      return Future.value(0);
    }
  }

  Widget _buildNavigationItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    Future<int>? badgeCount,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF0BC514).withOpacity(0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: isSelected
                  ? Border.all(
                      color: const Color(0xFF0BC514).withOpacity(0.3),
                      width: 1,
                    )
                  : null,
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF0BC514)
                        : const Color(0xFF0BC514).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: isSelected ? Colors.white : const Color(0xFF0BC514),
                    size: 20,
                  ),
                ),
                if (_isExtended) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 14,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (badgeCount != null)
                    FutureBuilder<int>(
                      future: badgeCount,
                      builder: (context, snapshot) {
                        final count = snapshot.data ?? 0;
                        if (count == 0) {
                          return const SizedBox.shrink();
                        }
                        return Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0BC514),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            count > 99 ? '99+' : count.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserProfileSection() {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        String userName = 'ผู้ดูแลระบบ';
        String userEmail = 'admin@example.com';

        if (state is AuthAuthenticated) {
          final user = state.user;
          userEmail = user.email ?? 'admin@example.com';

          // ใช้ชื่อจาก metadata หรือ email
          if (user.userMetadata != null &&
              user.userMetadata!['full_name'] != null) {
            userName = user.userMetadata!['full_name'];
          } else {
            // ใช้ส่วนแรกของ email เป็นชื่อ
            final emailParts = userEmail.split('@');
            if (emailParts.isNotEmpty) {
              userName = emailParts[0];
            }
          }

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(
                context,
              ).colorScheme.surfaceVariant.withOpacity(0.3),
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0BC514).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: FutureBuilder<String?>(
                    future: _getAvatarFuture(user.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF0BC514),
                              ),
                            ),
                          ),
                        );
                      }

                      final avatarUrl = snapshot.data;
                      if (avatarUrl != null) {
                        return ClipOval(
                          child: Image.network(
                            avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.person,
                                color: Color(0xFF0BC514),
                                size: 20,
                              );
                            },
                          ),
                        );
                      }

                      return const Icon(
                        Icons.person,
                        color: Color(0xFF0BC514),
                        size: 20,
                      );
                    },
                  ),
                ),
                if (_isExtended) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          userEmail,
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      _clearAvatarCache(); // ล้าง cache ก่อน logout
                      context.read<AuthBloc>().add(AuthLogoutRequested());
                      // รอสักครู่แล้ว refresh router
                      await Future.delayed(const Duration(milliseconds: 300));
                      if (context.mounted) {
                        context.go(AppRoutes.login);
                      }
                    },
                    icon: Icon(
                      Icons.logout_rounded,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      size: 20,
                    ),
                    tooltip: 'ออกจากระบบ',
                  ),
                ],
              ],
            ),
          );
        }

        // ถ้าไม่ได้ login
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surfaceVariant.withOpacity(0.3),
            border: Border(
              top: BorderSide(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF0BC514).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.person,
                  color: Color(0xFF0BC514),
                  size: 20,
                ),
              ),
              if (_isExtended) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        userEmail,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildEnhancedHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0BC514).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.dashboard_rounded,
                  color: const Color(0xFF0BC514),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _getCurrentPageTitle(),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          Row(
            children: [
              // Server Monitor Button (Super Admin Only)
              if (_isSuperAdmin) ...[
                Tooltip(
                  message: 'ตรวจสอบเซิร์ฟเวอร์',
                  child: InkWell(
                    onTap: () {
                      context.go(AppRoutes.serverMonitor);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceVariant.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.monitor_heart_rounded,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'ตรวจสอบเซิร์ฟเวอร์',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              // Theme Toggle Button
              BlocBuilder<ThemeCubit, ThemeMode>(
                builder: (context, themeMode) {
                  final isDark = themeMode == ThemeMode.dark;
                  return Tooltip(
                    message: 'ปรับธีม',
                    child: InkWell(
                      onTap: () {
                        context.read<ThemeCubit>().toggleTheme();
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceVariant.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isDark
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_rounded,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'ปรับธีม (${isDark ? 'มืด' : 'สว่าง'})',
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              // Logout Button
              ElevatedButton.icon(
                onPressed: () async {
                  _clearAvatarCache(); // ล้าง cache ก่อน logout
                  context.read<AuthBloc>().add(AuthLogoutRequested());
                  // รอสักครู่แล้ว refresh router
                  await Future.delayed(const Duration(milliseconds: 300));
                  if (context.mounted) {
                    context.go(AppRoutes.login);
                  }
                },
                icon: const Icon(Icons.logout_rounded, size: 16),
                label: const Text('ออกจากระบบ'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF44336),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getCurrentPageTitle() {
    final location = GoRouterState.of(context).matchedLocation;

    switch (location) {
      case AppRoutes.dashboard:
        return 'แดชบอร์ด';
      case AppRoutes.stores:
        return 'จัดการร้านค้า';
      case AppRoutes.orders:
        return 'จัดการออเดอร์';
      case AppRoutes.preorders:
        return 'จัดการพรีออเดอร์';
      case AppRoutes.riders:
        return 'จัดการไรเดอร์';
      case AppRoutes.riderZoneManagement:
        return 'จัดการโซนไรเดอร์';

      case AppRoutes.users:
        return 'จัดการผู้ใช้';
      case AppRoutes.userOrderSummary:
        return 'สรุปยอดผู้ใช้';
      case AppRoutes.usersPointBalances:
        return 'จำนวนสะสมแต้มผู้ใช้';
      case AppRoutes.notifications:
        return 'การแจ้งเตือน';
      case AppRoutes.settings:
        return 'ตั้งค่า';
      case AppRoutes.addAdmin:
        return 'เพิ่มแอดมิน';
      case AppRoutes.deliveryFees:
        return 'จัดการค่าส่ง';
      case AppRoutes.discountManagement:
        return 'จัดการโค้ดส่วนลด';
      case AppRoutes.adsManagement:
        return 'จัดการโฆษณา';
      case AppRoutes.storeCategoriesManagement:
        return 'จัดการหมวดหมู่ร้านอาหาร';
      case AppRoutes.hotels:
        return 'จัดการโรงแรม';
      case AppRoutes.hotelBookings:
        return 'จัดการการจองโรงแรม';
      case AppRoutes.jobCompletionApprovals:
        return 'จัดการอนุมัติงาน';
      case AppRoutes.jobWorkers:
        return 'จัดการพนักงานงาน';
      case AppRoutes.availableJobsForWorkers:
        return 'งานที่มีให้รับ';
      case AppRoutes.jobAssignments:
        return 'งานที่มีคนรับ';
      case AppRoutes.jobWorkerWithdrawals:
        return 'จัดการการถอนเงินพนักงาน';
      case AppRoutes.jobFeeSettings:
        return 'จัดการค่าธรรมเนียมงาน';
      case AppRoutes.deliveryFeeConfigV2:
      case AppRoutes.deliveryFeeConfigV2Create:
      case AppRoutes.deliveryFeeConfigV2Edit:
        return 'จัดการค่าส่งแบบใหม่';
      case AppRoutes.reviews:
        return 'รีวิวออเดอร์';
      default:
        return 'แดชบอร์ด';
    }
  }

  int _getSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;

    switch (location) {
      case AppRoutes.dashboard:
        return 0;
      case AppRoutes.stores:
        return 1;
      case AppRoutes.discountManagement:
        return 2;
      case AppRoutes.adsManagement:
        return 3;
      case AppRoutes.storeCategoriesManagement:
        return 21;
      case AppRoutes.orders:
        return 4;
      case AppRoutes.preorders:
        return 27;
      case AppRoutes.riders:
        return 5;
      case AppRoutes.riderLocations:
        return 24;
      case AppRoutes.reviews:
        return 22;
      case AppRoutes.users:
        return 6;
      case AppRoutes.userOrderSummary:
        return 7;
      case AppRoutes.usersPointBalances:
        return 8;
      case AppRoutes.storeReviewStats:
        return 23;
      case AppRoutes.riderReviewStats:
        return 25;
      case AppRoutes.riderZoneManagement:
        return 30;
      case AppRoutes.notifications:
        return 26;
      case AppRoutes.serverMonitor:
        return 28;
      case AppRoutes.addAdmin:
        return 9;
      case AppRoutes.deliveryFees:
        return 10;
      case AppRoutes.hotels:
        return 11;
      case AppRoutes.hotelBookings:
        return 12;
      case AppRoutes.jobCompletionApprovals:
        return 13;
      case AppRoutes.jobWorkers:
        return 14;
      case AppRoutes.availableJobsForWorkers:
        return 15;
      case AppRoutes.jobWorkerWithdrawals:
        return 16;
      case AppRoutes.jobFeeSettings:
        return 17;
      case AppRoutes.jobAssignments:
        return 18;
      case AppRoutes.deliveryFeeConfigV2:
      case AppRoutes.deliveryFeeConfigV2Create:
      case AppRoutes.deliveryFeeConfigV2Edit:
        return 19;
      case AppRoutes.settings:
        return 20;
      default:
        return 0;
    }
  }

  void _navigateToDestination(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(AppRoutes.dashboard);
        break;
      case 1:
        context.go(AppRoutes.stores);
        break;
      case 2:
        context.go(AppRoutes.discountManagement);
        break;
      case 3:
        context.go(AppRoutes.adsManagement);
        break;
      case 4:
        context.go(AppRoutes.orders);
        break;
      case 27:
        context.go(AppRoutes.preorders);
        break;
      case 5:
        context.go(AppRoutes.riders);
        break;
      case 6:
        context.go(AppRoutes.users);
        break;
      case 7:
        context.go(AppRoutes.userOrderSummary);
        break;
      case 8:
        context.go(AppRoutes.usersPointBalances);
        break;
      case 26:
        context.go(AppRoutes.notifications);
        break;
      case 28:
        context.go(AppRoutes.serverMonitor);
        break;
      case 9:
        context.go(AppRoutes.addAdmin);
        break;
      case 10:
        context.go(AppRoutes.deliveryFees);
        break;
      case 11:
        context.go(AppRoutes.hotels);
        break;
      case 12:
        context.go(AppRoutes.hotelBookings);
        break;
      case 13:
        context.go(AppRoutes.jobCompletionApprovals);
        break;
      case 14:
        context.go(AppRoutes.jobWorkers);
        break;
      case 15:
        context.go(AppRoutes.availableJobsForWorkers);
        break;
      case 16:
        context.go(AppRoutes.jobWorkerWithdrawals);
        break;
      case 17:
        context.go(AppRoutes.jobFeeSettings);
        break;
      case 18:
        context.go(AppRoutes.jobAssignments);
        break;
      case 19:
        context.go(AppRoutes.deliveryFeeConfigV2);
        break;
      case 20:
        context.go(AppRoutes.settings);
        break;
      case 21:
        context.go(AppRoutes.storeCategoriesManagement);
        break;
      case 22:
        context.go(AppRoutes.reviews);
        break;
      case 24:
        context.go(AppRoutes.riderLocations);
        break;
      case 23:
        context.go(AppRoutes.storeReviewStats);
        break;
      case 25:
        context.go(AppRoutes.riderReviewStats);
        break;
      case 29:
        context.go(AppRoutes.adminManagement);
        break;
      case 30:
        context.go(AppRoutes.riderZoneManagement);
        break;
      case 31:
        context.go(AppRoutes.zoneManagement);
        break;
    }
  }
}
