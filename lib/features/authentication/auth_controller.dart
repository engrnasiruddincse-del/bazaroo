import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/image_picker_service.dart';
import '../../core/utils/bn_format.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/interfaces/auth_repository.dart';
import '../../data/repositories/repository_providers.dart';

/// Holds the signed-in user (null = signed out).
class AuthController extends Notifier<AppUser?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  AppUser? build() => _repo.currentUser;

  Future<void> requestOtp(String phone, OtpPurpose purpose) =>
      _repo.requestOtp(phone, purpose);

  Future<void> verifyOtp(String phone, String otp) =>
      _repo.verifyOtp(phone, Bn.toLatinDigits(otp.trim()));

  Future<void> register(String phone, String name, String password) async {
    state = await _repo.register(
        phone: phone, name: name.trim(), password: Bn.toLatinDigits(password));
  }

  Future<void> login(String phone, String password) async {
    state = await _repo.login(phone, Bn.toLatinDigits(password));
  }

  Future<void> resetPassword(String phone, String password) =>
      _repo.resetPassword(phone, Bn.toLatinDigits(password));

  Future<void> changePassword(String current, String password) =>
      _repo.changePassword(
          Bn.toLatinDigits(current), Bn.toLatinDigits(password));

  Future<void> updateProfile(AppUser user) async {
    state = await _repo.updateProfile(user);
  }

  /// The caller restarts the app afterwards (AppRoot.restart).
  Future<void> deleteAccount(String password) async {
    await _repo.deleteAccount(Bn.toLatinDigits(password));
    await ImagePickerService.deleteAll();
  }

  Future<void> logout() async {
    await _repo.logout();
    state = null;
  }
}

/// False while someone browses without an account.
final signedInProvider =
    Provider<bool>((ref) => ref.watch(authControllerProvider) != null);

final authControllerProvider =
    NotifierProvider<AuthController, AppUser?>(AuthController.new);
