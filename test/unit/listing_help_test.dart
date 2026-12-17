import 'package:bazaroo/data/models/product.dart';
import 'package:bazaroo/features/sell/listing_help.dart';
import 'package:bazaroo/features/sell/sell_draft.dart';
import 'package:bazaroo/features/sell/spoken_product.dart';
import 'package:flutter_test/flutter_test.dart';

Product _p(String name, double price, String unit, [String cat = 'veg']) =>
    Product(
      id: name, name: name, description: '', price: price, unit: unit,
      categoryId: cat, images: const [], sellerId: 's', sellerName: 's',
      quantity: 1, division: '', district: '', upazila: '', area: '',
      createdAt: DateTime(2026), //
    );

void main() {
  test('price hint prefers the same variety, then the same product', () {
    final list = [
      _p('দেশি টমেটো', 60, 'কেজি'),
      _p('হাইব্রিড টমেটো', 40, 'কেজি'),
      _p('আলু', 25, 'কেজি'),
    ];
    final same =
        priceHint(list, name: 'দেশি টমেটো', unit: 'কেজি', categoryId: 'veg')!;
    expect((same.low, same.high, same.count), (60, 60, 1));
    final any =
        priceHint(list, name: 'লাল টমেটো', unit: 'কেজি', categoryId: 'veg')!;
    expect((any.low, any.middle, any.high, any.count), (40, 50, 60, 2));
  });

  test('price hint converts units and never mixes kg with pieces', () {
    final list = [_p('মুরগির ডিম', 144, 'ডজন', 'poultry')];
    expect(
        priceHint(list, name: 'ডিম', unit: 'পিস', categoryId: 'poultry')!.middle,
        12);
    expect(
        priceHint(list, name: 'ডিম', unit: 'হালি', categoryId: 'poultry')!
            .middle,
        48);
    expect(priceHint(list, name: 'ডিম', unit: 'কেজি', categoryId: 'poultry'),
        isNull);
  });

  test('no hint for group words, unknown things or an empty name', () {
    final list = [_p('ইলিশ মাছ', 1200, 'কেজি', 'fish')];
    expect(productKeyword('রুই মাছ'), 'রুই');
    for (final name in ['রুই মাছ', 'টেংরা মাছ', '']) {
      expect(priceHint(list, name: name, unit: 'কেজি', categoryId: 'fish'),
          isNull);
    }
  });

  test('description says only what the seller gave', () {
    expect(suggestDescription(name: ' ', unit: 'কেজি', place: 'ঢাকা'), '');
    final text =
        suggestDescription(name: 'দেশি টমেটো', unit: 'কেজি', place: 'সাভার, ঢাকা');
    expect(text, startsWith('দেশি টমেটো বিক্রি করছি।'));
    expect(text, contains('সাভার, ঢাকা'));
    expect(text, isNot(contains('তাজা')));
    expect(
        suggestDescription(
            name: 'টমেটো', unit: 'কেজি', place: '', traits: ['আজকের তাজা']),
        contains('আজকের তাজা।'));
  });

  test('a draft from the older form still opens', () {
    final d = SellDraft.fromJson({
      'name': 'আলু', 'description': '', 'unit': 'মণ',
      'images': ['/a.jpg'], 'division': 'ঢাকা', //
    });
    expect((d.name, d.unit, d.description, d.images.length),
        ('আলু', 'মণ', null, 1));
    expect(d.withImages(['/a.jpg', '/b.jpg']).images, hasLength(2));
  });
}
