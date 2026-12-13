import '../../../core/storage/local_storage.dart';
import '../../mock_data/mock_activity.dart';
import '../../models/app_notification.dart';
import '../interfaces/favorites_repository.dart';
import '../interfaces/notification_repository.dart';

class LocalFavoritesRepository implements FavoritesRepository {
  LocalFavoritesRepository(this._storage);
  final LocalStorage _storage;

  @override
  Set<String> load() => _storage.getStringList(LocalStorage.kFavorites).toSet();

  @override
  Future<void> save(Set<String> ids) =>
      _storage.setStringList(LocalStorage.kFavorites, ids.toList());
}

class MockNotificationRepository implements NotificationRepository {
  MockNotificationRepository(this._storage);
  final LocalStorage _storage;

  List<AppNotification> _load() {
    final raw = _storage.getJson(LocalStorage.kNotifications);
    if (raw is List) {
      return raw
          .map((e) =>
              AppNotification.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    final seed = seedNotifications();
    _save(seed);
    return seed;
  }

  Future<void> _save(List<AppNotification> list) => _storage.setJson(
      LocalStorage.kNotifications, list.map((n) => n.toJson()).toList());

  @override
  Future<List<AppNotification>> fetchNotifications() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return _load()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> add(AppNotification n) => _save([n, ..._load()]);

  @override
  Future<void> markRead(String id) =>
      _save(_load().map((n) => n.id == id ? n.copyWith(isRead: true) : n).toList());

  @override
  Future<void> markAllRead() =>
      _save(_load().map((n) => n.copyWith(isRead: true)).toList());
}
