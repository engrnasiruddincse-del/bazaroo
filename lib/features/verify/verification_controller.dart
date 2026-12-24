import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../core/utils/bn_format.dart';
import '../../data/models/verification.dart';
import '../../data/repositories/repository_providers.dart';

class VerificationController extends AsyncNotifier<Verification> {
  @override
  Future<Verification> build() =>
      ref.watch(verificationRepositoryProvider).fetch();

  Future<void> submit({
    required String nidNumber,
    required String? frontPhoto,
    required String? backPhoto,
    required String? selfie,
  }) async {
    final nid = cleanNid(nidNumber);
    if (nidError(nid) case final e?) throw AppFailure(e);
    if (frontPhoto == null || backPhoto == null) {
      throw const AppFailure('কার্ডের দুই পাশের ছবি দিন');
    }
    if (selfie == null) throw const AppFailure('আপনার নিজের একটি ছবি তুলুন');
    state = AsyncData(
      await ref
          .read(verificationRepositoryProvider)
          .submit(
            nidNumber: nid,
            frontPhoto: frontPhoto,
            backPhoto: backPhoto,
            selfie: selfie,
          ),
    );
  }
}

final verificationControllerProvider =
    AsyncNotifierProvider<VerificationController, Verification>(
      VerificationController.new,
    );

/// Latin digits only, spaces and dashes dropped.
String cleanNid(String input) =>
    Bn.toLatinDigits(input).replaceAll(RegExp(r'[^0-9]'), '');

/// Old cards have 13 or 17 digits, smart cards 10.
String? nidError(String nid) {
  if (nid.isEmpty) return 'জাতীয় পরিচয়পত্রের নম্বর লিখুন';
  return const {10, 13, 17}.contains(nid.length)
      ? null
      : 'নম্বরটি ১০, ১৩ বা ১৭ সংখ্যার হয়';
}
