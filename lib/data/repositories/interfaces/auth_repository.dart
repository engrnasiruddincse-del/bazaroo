import '../../models/app_user.dart';

enum OtpPurpose { register, resetPassword }

/// Phone + password authentication with OTP verification.
///
/// Demo implementation: DemoAuthRepository (local only, fixed OTP).
/// Production: replace with an API repository calling the Django
/// endpoints (e.g. /auth/otp/request, /auth/otp/verify, /auth/register,
/// /auth/login, /auth/password/reset, /me).
abstract class AuthRepository {
  AppUser? get currentUser;

  Future<void> requestOtp(String phone, OtpPurpose purpose);
  Future<void> verifyOtp(String phone, String otp);
  Future<AppUser> register({
    required String phone,
    required String name,
    required String password,
  });
  Future<AppUser> login(String phone, String password);
  Future<void> resetPassword(String phone, String newPassword);
  Future<void> changePassword(String current, String newPassword);
  Future<AppUser> updateProfile(AppUser user);
  Future<void> logout();

  /// Removes the signed-in account and everything that belongs to it.
  Future<void> deleteAccount(String password);
}
