import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Bangla formatting helpers: digits, currency (৳), distance and dates.
class Bn {
  Bn._();

  static const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  /// Converts Latin digits in [input] to Bangla digits.
  static String digits(Object? input) {
    final s = '$input';
    final buffer = StringBuffer();
    for (final unit in s.codeUnits) {
      if (unit >= 48 && unit <= 57) {
        buffer.write(_bnDigits[unit - 48]);
      } else {
        buffer.writeCharCode(unit);
      }
    }
    return buffer.toString();
  }

  /// Converts Bangla digits in [input] to Latin digits (for parsing input).
  static String toLatinDigits(String input) {
    var out = input;
    for (var i = 0; i < _bnDigits.length; i++) {
      out = out.replaceAll(_bnDigits[i], '$i');
    }
    return out;
  }

  /// ড়, ঢ় and য় can each be stored in two ways that look the same. Keyboards
  /// and map data differ, so bring text to one form before comparing.
  static String normalize(String s) => s
      .replaceAll('\u09A1\u09BC', '\u09DC')
      .replaceAll('\u09A2\u09BC', '\u09DD')
      .replaceAll('\u09AF\u09BC', '\u09DF');

  static double? parseNumber(String input) =>
      double.tryParse(toLatinDigits(input.trim()).replaceAll(',', ''));

  /// A number to put in a text box: Bangla digits, no commas.
  static String plain(num v) => digits(v % 1 == 0
      ? v.toInt()
      : v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), ''));

  static final _money = NumberFormat('#,##,##0', 'en_US');
  static final _moneyDecimal = NumberFormat('#,##,##0.##', 'en_US');

  /// ৳১,২৫০
  static String currency(num value) {
    final formatted =
        value % 1 == 0 ? _money.format(value) : _moneyDecimal.format(value);
    return '৳${digits(formatted)}';
  }

  /// Plain number, at most one decimal place.
  static String number(num value) {
    if (value % 1 == 0) return digits(_money.format(value));
    return digits(value.toStringAsFixed(1));
  }

  /// ৫০০ মিটার দূরে / ১.২ কিলোমিটার দূরে / ৩ কিলোমিটার দূরে
  static String distance(double km, {bool approximate = false}) {
    final prefix = approximate ? 'প্রায় ' : '';
    if (km < 1) {
      var meters = ((km * 1000) / 50).round() * 50;
      if (meters < 50) meters = 50;
      return '$prefix${digits(meters)} মিটার দূরে';
    }
    if (km < 10) {
      final text = km.toStringAsFixed(1).replaceAll('.0', '');
      return '$prefix${digits(text)} কিলোমিটার দূরে';
    }
    return '$prefix${digits(km.round())} কিলোমিটার দূরে';
  }

  static String distanceLabel(double? km) {
    if (km == null) return 'সারা বাংলাদেশ';
    return '${digits(km.round())} কিলোমিটার';
  }

  static const months = [
    'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
    'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
  ];

  static String date(DateTime d) =>
      '${digits(d.day)} ${months[d.month - 1]} ${digits(d.year)}';

  static String time(DateTime d) {
    final h = d.hour;
    final period = h < 5
        ? 'রাত'
        : h < 12
            ? 'সকাল'
            : h < 15
                ? 'দুপুর'
                : h < 18
                    ? 'বিকাল'
                    : h < 20
                        ? 'সন্ধ্যা'
                        : 'রাত';
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    return '$period ${digits(hour12)}:${digits(minute)}';
  }

  static String dateTime(DateTime d) => '${date(d)}, ${time(d)}';

  static String relative(DateTime d, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(d);
    if (diff.inMinutes < 1) return 'এইমাত্র';
    if (diff.inMinutes < 60) return '${digits(diff.inMinutes)} মিনিট আগে';
    if (diff.inHours < 24) return '${digits(diff.inHours)} ঘণ্টা আগে';
    if (diff.inDays < 7) return '${digits(diff.inDays)} দিন আগে';
    if (diff.inDays < 30) return '${digits(diff.inDays ~/ 7)} সপ্তাহ আগে';
    return date(d);
  }
}

/// Shows digits in Bangla as they are typed, whichever keyboard is used.
class BnDigitsFormatter extends TextInputFormatter {
  const BnDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(
          TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: Bn.digits(newValue.text));
}

/// "১২/৬০০" under a text box that has a limit.
Widget? bnCounter(BuildContext context,
        {required int currentLength,
        required int? maxLength,
        required bool isFocused}) =>
    maxLength == null
        ? null
        : Text('${Bn.digits(currentLength)}/${Bn.digits(maxLength)}',
            style: Theme.of(context).textTheme.bodySmall);
