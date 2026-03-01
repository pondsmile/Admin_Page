class AppRoutes {
  // Auth Routes
  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';

  // Main Routes
  static const String dashboard = '/dashboard';
  static const String stores = '/stores';
  static const String orders = '/orders';
  static const String preorders = '/preorders';
  static const String riders = '/riders';
  static const String users = '/users';
  static const String userOrderSummary = '/users/order-summary';
  static const String notifications = '/notifications';
  static const String settings = '/settings';

  // Store Routes
  static const String storeDetail = '/stores/detail';
  static const String storeEdit = '/stores/edit';
  static const String storeCreate = '/stores/create';

  // Order Routes
  static const String orderDetail = '/orders/detail';
  static const String orderEdit = '/orders/edit';

  // Rider Routes
  static const String riderDetail = '/riders/detail';
  static const String riderEdit = '/riders/edit';
  static const String riderCreate = '/riders/create';
  static const String riderLocations = '/riders/locations';
  static const String riderZoneManagement = '/riders/zone-management';

  // User Routes
  static const String userDetail = '/users/detail';
  static const String userEdit = '/users/edit';
  static const String usersPointBalances = '/users/point-balances';

  // Notification Routes
  static const String notificationDetail = '/notifications/detail';
  static const String notificationCreate = '/notifications/create';

  // Settings Routes
  static const String profile = '/settings/profile';
  static const String profileSettings = '/settings/profile';
  static const String systemSettings = '/settings/system';
  static const String securitySettings = '/settings/security';

  // Admin Routes
  static const String addAdmin = '/admin/add';
  static const String adminManagement = '/admin/management';
  static const String adminList = '/admin/list';

  // Zone Routes
  static const String zoneManagement = '/zones';
  static const String zoneForm = '/zones/form';

  // Delivery Fee Routes
  static const String deliveryFees = '/delivery-fees';
  static const String deliveryFeeEdit = '/delivery-fees/edit';

  // Delivery Fee Config V2 Routes
  static const String deliveryFeeConfigV2 = '/delivery-fees-v2';
  static const String deliveryFeeConfigV2Create = '/delivery-fees-v2/create';
  static const String deliveryFeeConfigV2Edit = '/delivery-fees-v2/edit';

  // Discount Routes
  static const String discountManagement = '/discount';
  static const String discountForm = '/discount/form';

  // Ads Routes
  static const String adsManagement = '/ads';
  static const String adsForm = '/ads/form';

  // Store Categories Routes
  static const String storeCategoriesManagement = '/store-categories';
  static const String storeCategoryForm = '/store-categories/form';

  // Report Routes
  static const String reports = '/reports';
  static const String reportsDaily = '/reports/daily';
  static const String reportsMonthly = '/reports/monthly';
  static const String reportsStores = '/reports/stores';
  static const String weeklySalesReport = '/reports/weekly-sales';
  static const String monthlySalesReport = '/reports/monthly-sales';
  static const String yearlySalesReport = '/reports/yearly-sales';
  static const String dailySalesReport = '/reports/daily-sales';
  static const String topProductsReport = '/reports/top-products';

  // Hotel Routes
  static const String hotels = '/hotels';
  static const String hotelForm = '/hotels/form';

  // Hotel Booking Routes
  static const String hotelBookings = '/hotel-bookings';
  static const String hotelBookingForm = '/hotel-bookings/form';

  // Job Routes
  static const String jobCompletionApprovals = '/jobs/completion-approvals';
  static const String jobWorkers = '/jobs/workers';
  static const String jobWorkerWithdrawals = '/jobs/worker-withdrawals';
  static const String jobFeeSettings = '/jobs/fee-settings';
  static const String jobFeeSettingEdit = '/jobs/fee-settings/edit';
  static const String availableJobsForWorkers =
      '/jobs/available-jobs-for-workers';
  static const String jobAssignments = '/jobs/assignments';

  // Logging Routes
  static const String activityLogs = '/logs/activity';
  static const String loginLogs = '/logs/login';
  static const String exportLogs = '/logs/export';
  static const String systemLogs = '/logs/system';
  static const String viewLogs = '/logs/view';

  // Review Routes
  static const String reviews = '/reviews';
  static const String storeReviewStats = '/store-review-stats';
  static const String riderReviewStats = '/rider-review-stats';

  // Monitoring Routes
  static const String serverMonitor = '/server-monitor';
}
