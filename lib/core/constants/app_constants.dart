/// Static product constants shared across features.
class AppConstants {
  AppConstants._();

  static const appName = 'Bazaroo';
  static const appNameBn = 'বাজারু';
  static const taglineBn = 'আপনার পণ্য, সবার বাজার।';
  static const taglineEn = 'Buy Local. Sell Anywhere.';
  /// Same as `version` in pubspec.yaml; a test keeps the two equal.
  static const appVersion = '1.13.0';

  /// Where friends get the app.
  static const downloadLink =
      'https://github.com/engrnasiruddincse-del/bazaroo/releases/latest/download/app-release.apk';
  static const supportPhone = '09610000000';

  /// Current demo user id (buyer + seller).
  static const currentUserId = 'u_me';

  /// The seller types a unit of their own.
  static const otherUnit = 'অন্যান্য';
  static const maxPhotos = 5;

  static const units = [
    'কেজি', 'গ্রাম', 'পিস', 'হালি', 'ডজন', 'জোড়া', 'আঁটি', 'লিটার', 'মণ',
    'বস্তা', otherUnit, //
  ];

  /// Distance filters in km; `null` = সারা বাংলাদেশ.
  static const List<double?> distanceFilters = [1, 5, 10, 20, 50, null];

  static const popularSearches = [
    'দেশি মুরগি', 'ইলিশ', 'ধান কাটা', 'কেক', 'আম', 'চিনিগুঁড়া চাল', 'খাঁটি মধু',
    'গরুর দুধ', 'নকশিকাঁথা', 'টমেটো', 'জামদানি', 'ছাগল',
  ];

  static const personReportReasons = [
    'প্রতারণার সন্দেহ',
    'অগ্রিম টাকা চাইছেন',
    'গালাগালি বা হুমকি',
    'বিরক্তিকর মেসেজ',
    'অন্য কোনো কারণ',
  ];

  static const businessReportReasons = [
    'টাকা নিয়ে কাজ করেনি',
    'খারাপ বা অর্ধেক কাজ করেছে',
    'বলা দামের চেয়ে বেশি চেয়েছে',
    'খারাপ ব্যবহার বা হুমকি',
    'ভুয়া দোকান বা প্রতারণা',
    'অন্য কোনো কারণ',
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
