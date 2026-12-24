import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_storage.dart';
import '../../../core/storage/session_store.dart';
import '../../models/app_user.dart';
import '../interfaces/auth_repository.dart';

/// ⚠️ DEMO AUTHENTICATION – LOCAL ONLY.
///
/// * OTP is always [AppConfig.demoOtp] (123456); no SMS is sent.
/// * Accounts live on this device only. Passwords are kept in encrypted
///   secure storage, never in plain SharedPreferences.
/// * A ready demo account exists: 01700000000 / 123456.
///
/// Replace with an API-backed AuthRepository for production.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository(this._storage, this._session,
      [FlutterSecureStorage? secure])
      : _secure = secure ?? const FlutterSecureStorage();

  final LocalStorage _storage;
  final SessionStore _session;
  final FlutterSecureStorage _secure;

  static const _kAccounts = LocalStorage.kDemoAccounts;
  static const demoPhone = '01700000000';
  static const demoPassword = '123456';

  final Set<String> _verifiedPhones = {};

  Future<void> _delay() => Future.delayed(const Duration(milliseconds: 600));

  Map<String, dynamic> get _accounts {
    final raw = _storage.getJson(_kAccounts);
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  bool _exists(String phone) =>
      phone == demoPhone || _accounts.containsKey(phone);

  Future<String?> _readPassword(String phone) async {
    try {
      return await _secure.read(key: 'pwd_$phone');
    } catch (_) {
      return null;
    }
  }

  Future<void> _writePassword(String phone, String password) async {
    try {
      await _secure.write(key: 'pwd_$phone', value: password);
    } catch (_) {
      throw const AppFailure('পাসওয়ার্ড সংরক্ষণ করা যায়নি। আবার চেষ্টা করুন।');
    }
  }

  @override
  AppUser? get currentUser {
    final raw = _storage.getJson(LocalStorage.kUserProfile);
    if (raw is! Map) return null;
    return AppUser.fromJson(Map<String, dynamic>.from(raw));
  }

  @override
  Future<void> requestOtp(String phone, OtpPurpose purpose) async {
    await _delay();
    if (purpose == OtpPurpose.register && _exists(phone)) {
      throw const AppFailure(
          'এই নম্বরে আগেই অ্যাকাউন্ট আছে। পাসওয়ার্ড দিয়ে প্রবেশ করুন।');
    }
    if (purpose == OtpPurpose.resetPassword && !_exists(phone)) {
      throw const AppFailure('এই নম্বরে কোনো অ্যাকাউন্ট পাওয়া যায়নি।');
    }
    // Demo: no SMS. The OTP is always AppConfig.demoOtp.
  }

  @override
  Future<void> verifyOtp(String phone, String otp) async {
    await _delay();
    if (otp != AppConfig.demoOtp) {
      throw const AppFailure('OTP সঠিক নয়। আবার চেষ্টা করুন।');
    }
    _verifiedPhones.add(phone);
  }

  @override
  Future<AppUser> register({
    required String phone,
    required String name,
    required String password,
  }) async {
    await _delay();
    if (!_verifiedPhones.contains(phone)) {
      throw const AppFailure('আগে মোবাইল নম্বর যাচাই করুন।');
    }
    await _writePassword(phone, password);
    final user = AppUser(
      id: AppConstants.currentUserId,
      name: name,
      phone: phone,
      joinedAt: DateTime.now(),
    );
    final accounts = _accounts..[phone] = user.toJson();
    await _storage.setJson(_kAccounts, accounts);
    await _startSession(user);
    return user;
  }

  @override
  Future<AppUser> login(String phone, String password) async {
    await _delay();
    if (!_exists(phone)) {
      throw const AppFailure(
          'এই নম্বরে কোনো অ্যাকাউন্ট নেই। নতুন অ্যাকাউন্ট তৈরি করুন।');
    }
    final stored = await _readPassword(phone) ??
        (phone == demoPhone ? demoPassword : null);
    if (stored == null || stored != password) {
      throw const AppFailure('পাসওয়ার্ড সঠিক নয়।');
    }
    final raw = _accounts[phone];
    final user = raw is Map
        ? AppUser.fromJson(Map<String, dynamic>.from(raw))
        : AppUser(
            id: AppConstants.currentUserId,
            name: 'রাশেদ আহমেদ',
            phone: demoPhone,
            address: 'বাড়ি ১২, রোড ৪, মিরপুর-১০, ঢাকা',
            joinedAt: DateTime.now().subtract(const Duration(days: 220)),
          );
    await _startSession(user);
    return user;
  }

  @override
  Future<void> resetPassword(String phone, String newPassword) async {
    await _delay();
    if (!_verifiedPhones.contains(phone)) {
      throw const AppFailure('আগে মোবাইল নম্বর যাচাই করুন।');
    }
    await _writePassword(phone, newPassword);
  }

  /// The signed-in user, once [password] proves it is them.
  Future<AppUser> _confirm(String password) async {
    final user = currentUser;
    if (user == null) throw const AppFailure('আগে প্রবেশ করুন।');
    final stored = await _readPassword(user.phone) ??
        (user.phone == demoPhone ? demoPassword : null);
    if (stored == null || stored != password) {
      throw const AppFailure('পাসওয়ার্ড সঠিক নয়।');
    }
    return user;
  }

  @override
  Future<void> changePassword(String current, String newPassword) async {
    await _delay();
    final user = await _confirm(current);
    await _writePassword(user.phone, newPassword);
  }

  @override
  Future<AppUser> updateProfile(AppUser user) async {
    await Future.delayed(const Duration(milliseconds: 400));
    await _storage.setJson(LocalStorage.kUserProfile, user.toJson());
    final accounts = _accounts..[user.phone] = user.toJson();
    await _storage.setJson(_kAccounts, accounts);
    return user;
  }

  @override
  Future<void> logout() async {
    await _storage.remove(LocalStorage.kUserProfile);
    await _session.clear();
    _verifiedPhones.clear();
  }

  @override
  Future<void> deleteAccount(String password) async {
    await _delay();
    final user = await _confirm(password);
    try {
      await _secure.delete(key: 'pwd_${user.phone}');
      // The NID check goes with the account (see MockVerificationRepository).
      await _secure.delete(key: 'nid_number');
    } catch (_) {
      throw const AppFailure('অ্যাকাউন্ট মুছে ফেলা যায়নি। আবার চেষ্টা করুন।');
    }
    await _storage.setJson(_kAccounts, _accounts..remove(user.phone));
    await _storage.wipe(keep: {_kAccounts, LocalStorage.kOnboardingDone});
    await _session.clear();
    _verifiedPhones.clear();
  }

  Future<void> _startSession(AppUser user) async {
    await _storage.setJson(LocalStorage.kUserProfile, user.toJson());
    await _session.writeToken(
        'demo-${user.phone}-${DateTime.now().millisecondsSinceEpoch}');
  }
}
