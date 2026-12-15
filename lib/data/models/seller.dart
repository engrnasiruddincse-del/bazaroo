class Seller {
  const Seller({
    required this.id,
    required this.name,
    required this.phone,
    required this.avatarUrl,
    required this.rating,
    required this.reviewCount,
    required this.division,
    required this.district,
    required this.upazila,
    required this.area,
    required this.joinedAt,
    this.latitude,
    this.longitude,
    this.isVerified = false,
    this.totalSales = 0,
    this.followers = 0,
    this.bio = '',
    this.businessType = '',
  });

  final String id;
  final String name;
  final String phone;
  final String avatarUrl;
  final double rating;
  final int reviewCount;
  final String division;
  final String district;
  final String upazila;
  final String area;

  /// DEMO coordinates for mock sellers – not anybody's real location.
  final double? latitude;
  final double? longitude;
  final DateTime joinedAt;
  final bool isVerified;
  final int totalSales;
  final int followers;
  final String bio;
  final String businessType;

  String get locationLabel => '$area, $district';
}
