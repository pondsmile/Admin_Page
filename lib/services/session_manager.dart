import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;

/// Service to manage user session and track login dates
/// Automatically logs out users when a new day starts
class SessionManager {
  static const String _lastLoginDateKey = 'last_login_date';

  /// Save the current date as the last login date
  Future<void> saveLoginDate() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _getTodayString();
    await prefs.setString(_lastLoginDateKey, today);
    developer.log('Saved login date: $today', name: 'SessionManager');
  }

  /// Check if it's a new day since the last login
  /// Returns true if it's a new day, false if it's the same day
  /// Returns true if no login date is stored (to trigger logout for old sessions)
  Future<bool> isNewDay() async {
    final prefs = await SharedPreferences.getInstance();
    final lastLoginDate = prefs.getString(_lastLoginDateKey);

    // If no login date stored but user has session, consider it a new day
    // This handles cases where the feature was just added
    if (lastLoginDate == null) {
      developer.log(
        'No login date stored, treating as new day',
        name: 'SessionManager',
      );
      return true;
    }

    final today = _getTodayString();
    final isNew = lastLoginDate != today;
    developer.log(
      'Comparing dates - Last: $lastLoginDate, Today: $today, IsNew: $isNew',
      name: 'SessionManager',
    );
    return isNew;
  }

  /// Clear the stored login date (called on logout)
  Future<void> clearLoginDate() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastLoginDateKey);
    developer.log('Cleared login date', name: 'SessionManager');
  }

  /// Get the last login date string
  Future<String?> getLastLoginDate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastLoginDateKey);
  }

  /// Get today's date as a string in yyyy-MM-dd format
  String _getTodayString() {
    final now = DateTime.now();
    return DateFormat('yyyy-MM-dd').format(now);
  }
}
