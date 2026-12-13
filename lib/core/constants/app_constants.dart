/// Static product constants shared across features.
class AppConstants {
  AppConstants._();

  static const appName = 'Bazaroo';
  static const appNameBn = 'বাজারু';
  static const taglineBn = 'আপনার পণ্য, সবার বাজার।';
  static const taglineEn = 'Buy Local. Sell Anywhere.';
  static const supportPhone = '09610000000';

  /// Current demo user id (buyer + seller).
  static const currentUserId = 'u_me';

  static const units = [
    'কেজি', 'গ্রাম', 'পিস', 'ডজন', 'লিটার', 'বস্তা', 'মণ', 'অন্যান্য',
  ];

  /// Distance filters in km; `null` = সারা বাংলাদেশ.
  static const List<double?> distanceFilters = [1, 5, 10, 20, 50, null];

  static const popularSearches = [
    'দেশি মুরগি', 'ইলিশ', 'আম', 'চিনিগুঁড়া চাল', 'খাঁটি মধু',
    'গরুর দুধ', 'নকশিকাঁথা', 'টমেটো', 'জামদানি', 'ছাগল',
  ];

  static const reportReasons = [
    'ভুল বা বিভ্রান্তিকর তথ্য',
    'নকল বা নিম্নমানের পণ্য',
    'অস্বাভাবিক দাম',
    'নিষিদ্ধ পণ্য',
    'প্রতারণার সন্দেহ',
    'অন্য কোনো কারণ',
  ];
}
