import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/product.dart';
import '../../data/models/service.dart';
import '../products/products_controller.dart';
import '../services/services_controller.dart';

/// One seller's price for an everyday item.
class PriceQuote {
  const PriceQuote(this.seller, this.item, this.price, this.route);
  final String seller;
  final String item;
  final double price;
  final String route;
}

class MarketPrice {
  const MarketPrice(this.emoji, this.name, this.unit, this.quotes);
  final String emoji;
  final String name;
  final String unit;

  /// Cheapest first, never empty.
  final List<PriceQuote> quotes;

  double get low => quotes.first.price;
  double get high => quotes.last.price;
}

/// Everyday items: emoji, name, unit, and the words that must all be in a
/// listing's name.
const _items = <(String, String, String, List<String>)>[
  ('🍚', 'চাল', 'কেজি', ['চাল']),
  ('🥣', 'ডাল', 'কেজি', ['ডাল']),
  ('🥔', 'আলু', 'কেজি', ['আলু']),
  ('🧅', 'পেঁয়াজ', 'কেজি', ['পেঁয়াজ']),
  ('🍅', 'টমেটো', 'কেজি', ['টমেটো']),
  ('🌶️', 'কাঁচা মরিচ', 'কেজি', ['কাঁচা', 'মরিচ']),
  ('🎃', 'মিষ্টি কুমড়া', 'কেজি', ['কুমড়া']),
  ('🥚', 'ডিম', 'ডজন', ['ডিম']),
  ('🐓', 'দেশি মুরগি', 'পিস', ['দেশি', 'মুরগি']),
  ('🥩', 'গরুর মাংস', 'কেজি', ['গরুর', 'মাংস']),
  ('🐟', 'ইলিশ', 'কেজি', ['ইলিশ']),
  ('🐠', 'রুই', 'কেজি', ['রুই']),
  ('🦐', 'চিংড়ি', 'কেজি', ['চিংড়ি']),
  ('🛢️', 'সয়াবিন তেল', 'লিটার', ['সয়াবিন', 'তেল']),
  ('🌼', 'সরিষার তেল', 'লিটার', ['সরিষার', 'তেল']),
  ('🍞', 'আটা', 'কেজি', ['আটা']),
  ('🍬', 'চিনি', 'কেজি', ['চিনি']),
  ('🧂', 'লবণ', 'কেজি', ['লবণ']),
  ('🥛', 'দুধ', 'লিটার', ['দুধ']),
];

const _foodCategories = {
  'veg', 'fish', 'poultry', 'livestock', 'grain', 'dairy', 'grocery',
};
const _foodShops = {'mudi', 'fresh'};

/// Prices asked by sellers and shops inside the app. There is no outside
/// price source, so the screen must not call these official prices.
List<MarketPrice> buildMarketPrices(
    List<Product> products, List<Business> businesses) {
  bool matches(String name, List<String> words) {
    final have = name.split(RegExp(r'[\s(),\-–/]+')).toSet();
    return words.every(have.contains);
  }

  return [
    for (final (emoji, name, unit, words) in _items)
      if ([
        for (final p in products)
          if (_foodCategories.contains(p.categoryId) &&
              p.unit == unit &&
              matches(p.name, words))
            PriceQuote(p.sellerName, p.name, p.price, '/product/${p.id}'),
        for (final b in businesses)
          if (b.isOpen && _foodShops.contains(b.categoryId))
            for (final o in b.offerings)
              if (o.unit == unit && matches(o.name, words))
                PriceQuote(b.name, o.name, o.price, '/business/${b.id}'),
      ]
          case final quotes when quotes.isNotEmpty)
        MarketPrice(emoji, name, unit,
            quotes..sort((a, b) => a.price.compareTo(b.price))),
  ];
}

final marketPricesProvider = Provider<List<MarketPrice>>((ref) =>
    buildMarketPrices(
      ref.watch(activeProductsProvider).asData?.value ?? const [],
      ref.watch(businessesControllerProvider).asData?.value ?? const [],
    ));
