/// Where the user's identity check stands.
enum VerifyStatus { none, pending, verified, rejected }

/// The user's NID check. Photos stay on the phone until the backend takes
/// them; staff compare the selfie with the card.
class Verification {
  const Verification({
    this.status = VerifyStatus.none,
    this.nidNumber = '',
    this.frontPhoto = '',
    this.backPhoto = '',
    this.selfie = '',
    this.submittedAt,
    this.note = '',
  });

  final VerifyStatus status;
  final String nidNumber;
  final String frontPhoto;
  final String backPhoto;
  final String selfie;
  final DateTime? submittedAt;

  /// Why it was rejected, from staff.
  final String note;

  /// "১২৩•••••৮৯০", never the whole number on screen.
  String get maskedNid => nidNumber.length < 6
      ? nidNumber
      : '${nidNumber.substring(0, 3)}${'•' * (nidNumber.length - 6)}'
            '${nidNumber.substring(nidNumber.length - 3)}';

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'nidNumber': nidNumber,
    'frontPhoto': frontPhoto,
    'backPhoto': backPhoto,
    'selfie': selfie,
    'submittedAt': submittedAt?.toIso8601String(),
    'note': note,
  };

  factory Verification.fromJson(Map<String, dynamic> j) => Verification(
    status:
        VerifyStatus.values.where((s) => s.name == j['status']).firstOrNull ??
        VerifyStatus.none,
    nidNumber: j['nidNumber'] as String? ?? '',
    frontPhoto: j['frontPhoto'] as String? ?? '',
    backPhoto: j['backPhoto'] as String? ?? '',
    selfie: j['selfie'] as String? ?? '',
    submittedAt: j['submittedAt'] == null
        ? null
        : DateTime.parse(j['submittedAt'] as String),
    note: j['note'] as String? ?? '',
  );
}

/// A complaint about a product, person or business, read by staff.
class Report {
  const Report({
    required this.targetType,
    required this.targetId,
    required this.targetName,
    required this.reason,
    required this.createdAt,
    this.details = '',
  });

  /// 'product', 'person', 'business' or 'booking'.
  final String targetType;
  final String targetId;
  final String targetName;
  final String reason;
  final String details;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'targetType': targetType,
    'targetId': targetId,
    'targetName': targetName,
    'reason': reason,
    'details': details,
    'createdAt': createdAt.toIso8601String(),
  };
}
