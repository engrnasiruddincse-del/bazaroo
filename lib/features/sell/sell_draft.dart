import '../../data/models/location_info.dart';

/// Unfinished product, saved by itself so nothing typed is lost.
class SellDraft {
  const SellDraft({
    this.name = '',
    this.categoryId,
    this.subcategory,
    this.description,
    this.traits = const [],
    this.price = '',
    this.quantity = '',
    this.unit = 'কেজি',
    this.customUnit = '',
    this.images = const [],
    this.phone = '',
    this.place,
  });

  final String name;

  /// Only when the seller chose it; a guessed one is guessed again.
  final String? categoryId;
  final String? subcategory;

  /// Null while the app still writes it.
  final String? description;
  final List<String> traits;
  final String price;
  final String quantity;
  final String unit;
  final String customUnit;
  final List<String> images;
  final String phone;

  /// Null means the seller's usual area.
  final LocationInfo? place;

  bool get isEmpty =>
      name.trim().isEmpty &&
      (description ?? '').trim().isEmpty &&
      price.trim().isEmpty &&
      quantity.trim().isEmpty &&
      images.isEmpty;

  SellDraft withImages(List<String> images) => SellDraft.fromJson(
      {...toJson(), 'images': images});

  Map<String, dynamic> toJson() => {
        'name': name,
        'categoryId': categoryId,
        'subcategory': subcategory,
        'description': description,
        'traits': traits,
        'price': price,
        'quantity': quantity,
        'unit': unit,
        'customUnit': customUnit,
        'images': images,
        'phone': phone,
        'place': place?.toJson(),
      };

  factory SellDraft.fromJson(Map<String, dynamic> j) {
    final description = (j['description'] as String? ?? '').trim();
    return SellDraft(
      name: j['name'] as String? ?? '',
      categoryId: j['categoryId'] as String?,
      subcategory: j['subcategory'] as String?,
      description: description.isEmpty ? null : description,
      traits: (j['traits'] as List?)?.cast<String>() ?? const [],
      price: j['price'] as String? ?? '',
      quantity: j['quantity'] as String? ?? '',
      unit: j['unit'] as String? ?? 'কেজি',
      customUnit: j['customUnit'] as String? ?? '',
      images: (j['images'] as List?)?.cast<String>() ?? const [],
      phone: j['phone'] as String? ?? '',
      place: j['place'] is Map
          ? LocationInfo.fromJson(Map<String, dynamic>.from(j['place'] as Map))
          : null,
    );
  }
}
