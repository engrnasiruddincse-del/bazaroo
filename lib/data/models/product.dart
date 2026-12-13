enum ProductStatus { active, paused, draft, soldOut }

extension ProductStatusX on ProductStatus {
  String get label => switch (this) {
        ProductStatus.active => 'সক্রিয়',
        ProductStatus.paused => 'সাময়িক বন্ধ',
        ProductStatus.draft => 'খসড়া',
        ProductStatus.soldOut => 'বিক্রি শেষ',
      };
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.unit,
    required this.categoryId,
    required this.images,
    required this.sellerId,
    required this.sellerName,
    required this.quantity,
    required this.division,
    required this.district,
    required this.upazila,
    required this.area,
    required this.createdAt,
    this.subcategory,
    this.union,
    this.sellerPhone,
    this.latitude,
    this.longitude,
    this.isApproximateLocation = false,
    this.status = ProductStatus.active,
    this.views = 0,
    this.favoriteCount = 0,
  });

  final String id;
  final String name;
  final String description;
  final double price;
  final String unit;
  final String categoryId;
  final String? subcategory;
  final List<String> images;
  final String sellerId;
  final String sellerName;
  final String? sellerPhone;
  final double quantity;

  /// Seller coordinates. For mock sellers these are clearly labelled demo
  /// coordinates (see mock_sellers.dart).
  final double? latitude;
  final double? longitude;
  final bool isApproximateLocation;
  final String division;
  final String district;
  final String upazila;
  final String? union;
  final String area;
  final DateTime createdAt;
  final ProductStatus status;
  final int views;
  final int favoriteCount;

  bool get hasCoordinates => latitude != null && longitude != null;
  bool get isActive => status == ProductStatus.active;
  String get primaryImage => images.isEmpty ? '' : images.first;
  String get locationLabel =>
      [area, upazila, district].where((s) => s.trim().isNotEmpty).take(2).join(', ');

  /// Popularity score for "জনপ্রিয়" sorting.
  int get popularity => views + favoriteCount * 5;

  Product copyWith({
    String? name,
    String? description,
    double? price,
    String? unit,
    String? categoryId,
    String? subcategory,
    List<String>? images,
    double? quantity,
    double? latitude,
    double? longitude,
    bool? isApproximateLocation,
    String? division,
    String? district,
    String? upazila,
    String? union,
    String? area,
    String? sellerPhone,
    String? sellerName,
    ProductStatus? status,
    int? views,
    int? favoriteCount,
  }) =>
      Product(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        price: price ?? this.price,
        unit: unit ?? this.unit,
        categoryId: categoryId ?? this.categoryId,
        subcategory: subcategory ?? this.subcategory,
        images: images ?? this.images,
        sellerId: sellerId,
        sellerName: sellerName ?? this.sellerName,
        sellerPhone: sellerPhone ?? this.sellerPhone,
        quantity: quantity ?? this.quantity,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        isApproximateLocation:
            isApproximateLocation ?? this.isApproximateLocation,
        division: division ?? this.division,
        district: district ?? this.district,
        upazila: upazila ?? this.upazila,
        union: union ?? this.union,
        area: area ?? this.area,
        createdAt: createdAt,
        status: status ?? this.status,
        views: views ?? this.views,
        favoriteCount: favoriteCount ?? this.favoriteCount,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'price': price,
        'unit': unit,
        'categoryId': categoryId,
        'subcategory': subcategory,
        'images': images,
        'sellerId': sellerId,
        'sellerName': sellerName,
        'sellerPhone': sellerPhone,
        'quantity': quantity,
        'latitude': latitude,
        'longitude': longitude,
        'isApproximateLocation': isApproximateLocation,
        'division': division,
        'district': district,
        'upazila': upazila,
        'union': union,
        'area': area,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        'views': views,
        'favoriteCount': favoriteCount,
      };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'] as String,
        name: j['name'] as String,
        description: j['description'] as String? ?? '',
        price: (j['price'] as num).toDouble(),
        unit: j['unit'] as String,
        categoryId: j['categoryId'] as String,
        subcategory: j['subcategory'] as String?,
        images: (j['images'] as List?)?.cast<String>() ?? const [],
        sellerId: j['sellerId'] as String,
        sellerName: j['sellerName'] as String,
        sellerPhone: j['sellerPhone'] as String?,
        quantity: (j['quantity'] as num?)?.toDouble() ?? 0,
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        isApproximateLocation: j['isApproximateLocation'] as bool? ?? false,
        division: j['division'] as String? ?? '',
        district: j['district'] as String? ?? '',
        upazila: j['upazila'] as String? ?? '',
        union: j['union'] as String?,
        area: j['area'] as String? ?? '',
        createdAt: DateTime.parse(j['createdAt'] as String),
        status: ProductStatus.values.firstWhere(
          (e) => e.name == j['status'],
          orElse: () => ProductStatus.active,
        ),
        views: j['views'] as int? ?? 0,
        favoriteCount: j['favoriteCount'] as int? ?? 0,
      );
}
