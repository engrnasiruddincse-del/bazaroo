import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_storage.dart';
import '../../mock_data/mock_activity.dart';
import '../../models/app_notification.dart';
import '../../models/verification.dart';
import '../interfaces/favorites_repository.dart';
import '../interfaces/notification_repository.dart';
import '../interfaces/safety_repository.dart';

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

/// Keeps the request on the phone. Without staff to answer it stays pending.
/// The NID number goes to encrypted storage; the rest to the app's settings.
class MockVerificationRepository implements VerificationRepository {
  MockVerificationRepository(this._storage, [FlutterSecureStorage? secure])
      : _secure = secure ?? const FlutterSecureStorage();
  final LocalStorage _storage;
  final FlutterSecureStorage _secure;
  static const _kNid = 'nid_number';

  @override
  Future<Verification> fetch() async {
    final raw = _storage.getJson(LocalStorage.kVerification);
    if (raw is! Map) return const Verification();
    String? nid;
    try {
      nid = await _secure.read(key: _kNid);
    } catch (_) {}
    return Verification.fromJson(
        {...Map<String, dynamic>.from(raw), 'nidNumber': ?nid});
  }

  @override
  Future<Verification> submit({
    required String nidNumber,
    required String frontPhoto,
    required String backPhoto,
    required String selfie,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final v = Verification(
      status: VerifyStatus.pending,
      nidNumber: nidNumber,
      frontPhoto: frontPhoto,
      backPhoto: backPhoto,
      selfie: selfie,
      submittedAt: DateTime.now(),
    );
    try {
      await _secure.write(key: _kNid, value: nidNumber);
    } catch (_) {
      throw const AppFailure('এনআইডি নম্বর ফোনে রাখা যায়নি। আবার চেষ্টা করুন।');
    }
    await _storage.setJson(
        LocalStorage.kVerification, v.toJson()..remove('nidNumber'));
    return v;
  }
}

class MockReportRepository implements ReportRepository {
  MockReportRepository(this._storage);
  final LocalStorage _storage;

  @override
  Future<void> send(Report report) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final old = _storage.getJson(LocalStorage.kReports);
    await _storage.setJson(
        LocalStorage.kReports, [...?(old is List ? old : null), report.toJson()]);
  }
}
