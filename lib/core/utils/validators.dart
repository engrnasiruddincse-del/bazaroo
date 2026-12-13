import 'bn_format.dart';

/// Bangla form validators.
class Validators {
  Validators._();

  static String? required(String? v, [String field = 'এই তথ্য']) {
    if (v == null || v.trim().isEmpty) return '$field দিন';
    return null;
  }

  /// Bangladeshi mobile number: 01XXXXXXXXX (11 digits).
  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'মোবাইল নম্বর দিন';
    final normalized = normalizePhone(v);
    if (!RegExp(r'^01[3-9]\d{8}$').hasMatch(normalized)) {
      return 'সঠিক মোবাইল নম্বর দিন (যেমন: ০১৭১২৩৪৫৬৭৮)';
    }
    return null;
  }

  static String normalizePhone(String v) {
    var s = Bn.toLatinDigits(v).replaceAll(RegExp(r'[\s-]'), '');
    if (s.startsWith('+88')) s = s.substring(3);
    if (s.startsWith('88') && s.length == 13) s = s.substring(2);
    return s;
  }

  static String? positiveNumber(String? v, String field) {
    if (v == null || v.trim().isEmpty) return '$field দিন';
    final n = Bn.parseNumber(v);
    if (n == null) return 'সঠিক সংখ্যা লিখুন';
    if (n <= 0) return '$field শূন্যের বেশি হতে হবে';
    return null;
  }
}
