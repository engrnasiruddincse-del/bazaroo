import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin typed wrapper around SharedPreferences used by mock repositories
/// and preference controllers.
class LocalStorage {
  LocalStorage(this._prefs);

  final SharedPreferences _prefs;

  static const kOnboardingDone = 'onboarding_done';
  static const kLocationPromptSeen = 'location_prompt_seen';
  static const kSelectedLocation = 'selected_location';
  static const kDistanceFilter = 'distance_filter_km';
  static const kFavorites = 'favorites';
  static const kDemoAccounts = 'demo_accounts';
  static const kUserProfile = 'user_profile';
  static const kMyProducts = 'my_products';
  static const kOrders = 'orders';
  static const kStock = 'stock_left';
  static const kRecentSearches = 'recent_searches';
  static const kSellDraft = 'sell_draft';

  /// True while the camera or gallery is open for a product photo.
  static const kSellPhotoPending = 'sell_photo_pending';
  static const kNotifications = 'notifications';
  static const kChats = 'chats';
  static const kNotificationsEnabled = 'notifications_enabled';
  static const kMyBusinesses = 'my_businesses';
  static const kBookings = 'service_bookings';
  static const kPosts = 'community_posts';
  static const kFollowedAuthors = 'followed_authors';
  static const kJobs = 'jobs';
  static const kWorkerProfile = 'worker_profile';
  static const kSavedPlaces = 'saved_places';
  static const kCommissionPaid = 'commission_paid';
  static const kSellerMode = 'seller_mode';
  static const kReadOrders = 'read_orders_aloud';
  static const kAnnouncedOrders = 'announced_orders';
  static const kFamilyHelpers = 'family_helpers';
  static const kCoverPhoto = 'cover_photo';
  static const kCart = 'cart';
  static const kBlockedPeople = 'blocked_people';
  static const kGuest = 'browsing_as_guest';
  static const kHiddenPosts = 'hidden_posts';
  static const kHomeLayoutGrid = 'listing_grid';
  static const kVerification = 'verification';
  static const kReports = 'reports';

  bool getBool(String key, {bool fallback = false}) =>
      _prefs.getBool(key) ?? fallback;
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  String? getString(String key) => _prefs.getString(key);
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  double? getDouble(String key) => _prefs.getDouble(key);
  Future<void> setDouble(String key, double value) =>
      _prefs.setDouble(key, value);

  List<String> getStringList(String key) => _prefs.getStringList(key) ?? [];
  Future<void> setStringList(String key, List<String> value) =>
      _prefs.setStringList(key, value);

  bool has(String key) => _prefs.containsKey(key);

  dynamic getJson(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> setJson(String key, Object? value) =>
      _prefs.setString(key, jsonEncode(value));

  Future<void> remove(String key) => _prefs.remove(key);

  /// Removes everything saved except [keep].
  Future<void> wipe({required Set<String> keep}) async {
    for (final k in _prefs.getKeys().difference(keep)) {
      await _prefs.remove(k);
    }
  }
}
