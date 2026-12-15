import 'package:bazaroo/features/sell/spoken_product.dart';
import 'package:bazaroo/features/weather/weather.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void check(String said, String name, double? qty, String? unit, double? price) {
    test(said, () {
      final p = parseSpokenProduct(said);
      expect((p.name, p.quantity, p.unit, p.price), (name, qty, unit, price));
    });
  }

  check('আমার ২০টি ডিম আছে, প্রতিটি ১২ টাকা', 'ডিম', 20, 'পিস', 12);
  check('আমার 20 টা ডিম আছে প্রতিটা 12 টাকা', 'ডিম', 20, 'পিস', 12);
  check('বিশটি ডিম প্রতিটি বারো টাকা', 'ডিম', 20, 'পিস', 12);
  check('১০ কেজি আলু ৩০ টাকা কেজি', 'আলু', 10, 'কেজি', 30);
  check('আমার কাছে দশ কেজি দেশি টমেটো আছে প্রতি কেজি ষাট টাকা', 'দেশি টমেটো',
      10, 'কেজি', 60);
  check('আলু ৫ কেজি এক কেজি ৩০ টাকা', 'আলু', 5, 'কেজি', 30);
  check('২৪টি ডিম ডজন ১৪৫ টাকা', 'ডিম', 2, 'ডজন', 145);
  check('৫ কেজি মাছ মোট ১,৫০০ টাকা', 'মাছ', 5, 'কেজি', 300);
  check('একটা ছাগল এক হাজার দুইশ টাকা', 'ছাগল', 1, 'পিস', 1200);
  check('আড়াই কেজি ঘি একশ বিশ টাকা', 'ঘি', 2.5, 'কেজি', 120);
  check('দুই লিটার দুধ ৯০ টাকা লিটার', 'দুধ', 2, 'লিটার', 90);
  check('তিনটা মুরগি ৫ হাজার ২০০ টাকা', 'মুরগি', 3, 'পিস', 5200);
  check('লাল শাক', 'লাল শাক', null, null, null);
  check('আলু ৩০ টাকা', 'আলু', null, null, 30);
  check('', '', null, null, null);

  test('category from name', () {
    expect(guessCategory('হাঁসের ডিম'), 'poultry');
    expect(guessCategory('দেশি টমেটো'), 'veg');
    expect(guessCategory('পেয়ারা'), 'fruit');
    expect(guessCategory('কিছু একটা'), isNull);
  });

  test('weather: reads the service reply and warns about tomorrow', () {
    final w = Weather.fromJson({
      'current': {'temperature_2m': 20.8},
      'daily': {
        'time': ['2026-12-15', '2026-12-16'],
        'weather_code': [2, 95],
        'temperature_2m_max': [21.9, 21],
        'temperature_2m_min': [14.6, 12],
        'precipitation_probability_max': [0, null],
        'wind_gusts_10m_max': [19.8, 22],
      },
    });
    expect(w.now, 20.8);
    expect(w.days.first.warning, isNull);
    expect(w.alert!.$1, 'আগামীকাল');
    expect(w.alert!.$2, contains('বজ্র'));
  });
}
