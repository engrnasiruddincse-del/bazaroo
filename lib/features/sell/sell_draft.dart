/// Serializable snapshot of the sell form (for "খসড়া সংরক্ষণ").
class SellDraft {
  const SellDraft({
    this.name = '',
    this.categoryId,
    this.subcategory,
    this.description = '',
    this.price = '',
    this.quantity = '',
    this.unit = 'কেজি',
    this.customUnit = '',
    this.images = const [],
    this.division,
    this.district,
    this.upazila,
    this.union,
    this.area = '',
    this.phone = '',
    this.latitude,
    this.longitude,
    this.gpsLocation = false,
    this.savedAt,
  });

  final String name;
  final String? categoryId;
  final String? subcategory;
  final String description;
  final String price;
  final String quantity;
  final String unit;
  final String customUnit;
  final List<String> images;
  final String? division;
  final String? district;
  final String? upazila;
  final String? union;
  final String area;
  final String phone;
  final double? latitude;
  final double? longitude;
  final bool gpsLocation;
  final DateTime? savedAt;

  bool get isEmpty =>
      name.isEmpty && description.isEmpty && price.isEmpty && images.isEmpty;

  Map<String, dynamic> toJson() => {
        'name': name,
        'categoryId': categoryId,
        'subcategory': subcategory,
        'description': description,
        'price': price,
        'quantity': quantity,
        'unit': unit,
        'customUnit': customUnit,
        'images': images,
        'division': division,
        'district': district,
        'upazila': upazila,
        'union': union,
        'area': area,
        'phone': phone,
        'latitude': latitude,
        'longitude': longitude,
        'gpsLocation': gpsLocation,
        'savedAt': DateTime.now().toIso8601String(),
      };

  factory SellDraft.fromJson(Map<String, dynamic> j) => SellDraft(
        name: j['name'] as String? ?? '',
        categoryId: j['categoryId'] as String?,
        subcategory: j['subcategory'] as String?,
        description: j['description'] as String? ?? '',
        price: j['price'] as String? ?? '',
        quantity: j['quantity'] as String? ?? '',
        unit: j['unit'] as String? ?? 'কেজি',
        customUnit: j['customUnit'] as String? ?? '',
        images: (j['images'] as List?)?.cast<String>() ?? const [],
        division: j['division'] as String?,
        district: j['district'] as String?,
        upazila: j['upazila'] as String?,
        union: j['union'] as String?,
        area: j['area'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        gpsLocation: j['gpsLocation'] as bool? ?? false,
        savedAt: DateTime.tryParse(j['savedAt'] as String? ?? ''),
      );
}
