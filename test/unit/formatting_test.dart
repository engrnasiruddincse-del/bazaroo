import 'package:bazaroo/core/utils/bn_format.dart';
import 'package:bazaroo/core/utils/distance_utils.dart';
import 'package:bazaroo/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Bn formatting', () {
    test('converts digits both ways', () {
      expect(Bn.digits('2025'), '২০২৫');
      expect(Bn.toLatinDigits('০১৭১২৩৪৫৬৭৮'), '01712345678');
      expect(Bn.parseNumber('১,২৫০.৫'), 1250.5);
    });

    test('currency uses ৳ and Bangladeshi grouping', () {
      expect(Bn.currency(60), '৳৬০');
      expect(Bn.currency(185000), '৳১,৮৫,০০০');
    });

    test('distance strings match the spec', () {
      expect(Bn.distance(0.5), '৫০০ মিটার দূরে');
      expect(Bn.distance(1.2), '১.২ কিলোমিটার দূরে');
      expect(Bn.distance(3.0), '৩ কিলোমিটার দূরে');
      expect(Bn.distance(42.4), '৪২ কিলোমিটার দূরে');
      expect(Bn.distance(2, approximate: true), startsWith('প্রায় '));
    });

    test('relative time', () {
      final now = DateTime(2026, 1, 1, 12);
      expect(Bn.relative(now.subtract(const Duration(hours: 3)), now: now),
          '৩ ঘণ্টা আগে');
    });
  });

  test('haversine Dhaka → Chattogram is roughly 215 km', () {
    final km = DistanceUtils.haversineKm(23.81, 90.41, 22.36, 91.78);
    expect(km, inInclusiveRange(200, 230));
  });

  group('phone validator', () {
    test('accepts Bangladeshi mobiles in Latin or Bangla digits', () {
      expect(Validators.phone('01712345678'), isNull);
      expect(Validators.phone('০১৭১২৩৪৫৬৭৮'), isNull);
      expect(Validators.phone('+8801812345678'), isNull);
    });
    test('rejects invalid numbers', () {
      expect(Validators.phone('0171234'), isNotNull);
      expect(Validators.phone('02123456789'), isNotNull);
      expect(Validators.phone(''), isNotNull);
    });
  });
}
