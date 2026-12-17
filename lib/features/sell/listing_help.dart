import '../../data/models/product.dart';
import 'spoken_product.dart';

/// What other sellers ask for the same thing, per unit.
class PriceHint {
  const PriceHint(this.low, this.middle, this.high, this.count);
  final double low;
  final double middle;
  final double high;
  final int count;
}

/// Asking prices of [others] for a product like [name], converted to [unit].
/// Null when nobody sells something comparable. These are asking prices
/// inside the app, not official market prices.
PriceHint? priceHint(List<Product> others,
    {required String name, required String unit, required String? categoryId}) {
  final words = productWords(name);
  if (words.isEmpty || categoryId == null) return null;
  final comparable = <(Set<String>, double)>[
    for (final p in others)
      if (p.categoryId == categoryId)
        if (convertUnitPrice(p.price, p.unit, unit) case final price?)
          (productWords(p.name), price),
  ];
  List<double> matching(Set<String> wanted) => [
        for (final (have, price) in comparable)
          if (have.containsAll(wanted)) price,
      ];
  // "দেশি টমেটো" first, then any "টমেটো".
  var prices = matching(words);
  if (prices.isEmpty) {
    if (productKeyword(name) case final k?) prices = matching({k});
  }
  if (prices.isEmpty) return null;
  prices.sort();
  final n = prices.length;
  final middle =
      n.isOdd ? prices[n ~/ 2] : (prices[n ~/ 2 - 1] + prices[n ~/ 2]) / 2;
  double tidy(double v) => v >= 10 ? v.roundToDouble() : (v * 2).round() / 2;
  return PriceHint(tidy(prices.first), tidy(middle), tidy(prices.last), n);
}

const _food = {
  'veg', 'fruit', 'fish', 'poultry', 'livestock', 'dairy', 'homefood',
  'grain', 'grocery', 'agri', //
};

/// Facts only the seller knows. They tap the true ones; the app never
/// claims them by itself.
List<String> traitsFor(String? categoryId) => categoryId == null
    ? const []
    : categoryId == 'homefood'
    ? const ['বাড়িতে তৈরি', 'আজকের তাজা', 'অর্ডার দিলে বানিয়ে দিই',
        'কম মিষ্টি', 'কৃত্রিম রং ছাড়া']
    : _food.contains(categoryId)
        ? const ['আজকের তাজা', 'নিজের খামার বা বাগানের', 'রাসায়নিক ছাড়া',
            'বাড়িতে তৈরি']
        : const ['একদম নতুন', 'ব্যবহার করা, ভালো আছে', 'হাতে তৈরি'];

/// A short description made only from what the seller already gave.
String suggestDescription({
  required String name,
  required String unit,
  required String place,
  List<String> traits = const [],
}) {
  if (name.trim().isEmpty) return '';
  return [
    '${name.trim()} বিক্রি করছি।',
    if (traits.isNotEmpty) '${traits.join(', ')}।',
    'দাম প্রতি $unit হিসেবে।',
    if (place.isNotEmpty) 'পণ্যটি আছে $place এলাকায়।',
    'দেখতে বা দরদাম করতে মেসেজ দিন অথবা কল করুন।',
  ].join(' ');
}
