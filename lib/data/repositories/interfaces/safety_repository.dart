import '../../models/verification.dart';

/// The current user's NID check.
abstract class VerificationRepository {
  Future<Verification> fetch();

  /// Sends the card and selfie; the answer comes later from staff.
  Future<Verification> submit({
    required String nidNumber,
    required String frontPhoto,
    required String backPhoto,
    required String selfie,
  });
}

/// Complaints go to staff, who may hide or block what they are about.
abstract class ReportRepository {
  Future<void> send(Report report);
}
