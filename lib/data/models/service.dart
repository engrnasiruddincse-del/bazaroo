import 'package:material_ui/material_ui.dart';

import '../../core/utils/bn_format.dart';

/// The group of vehicles for hire: no home visit, priced by trip or day.
const transportGroup = 'পরিবহন';

/// `service` is booked for a date and time; `shop` is ordered from with a cart.
enum BusinessKind { service, shop }

/// Delivered as data so new service types can be added by the backend
/// without publishing a new APK.
class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.name,
    required this.emoji,
    required this.group,
    this.kind = BusinessKind.service,
    this.byDay = false,
    this.toOrder = false,
    this.building = false,
    this.examples = const [],
  });

  final String id;
  final String name;
  final String emoji;
  final String group;
  final BusinessKind kind;

  /// Workers hired by the head and the day, such as a harvest team.
  final bool byDay;

  /// Made after it is ordered, so the customer says which day it is for.
  final bool toOrder;

  /// Building and repair work on a house: priced after seeing the job, with
  /// or without materials.
  final bool building;

  /// What people in this line usually offer: name and unit. The owner only
  /// has to add a price.
  final List<(String, String)> examples;

  factory ServiceCategory.fromJson(Map<String, dynamic> j) => ServiceCategory(
        id: j['id'] as String,
        name: j['name'] as String,
        emoji: j['emoji'] as String? ?? '🛠️',
        group: j['group'] as String? ?? 'অন্যান্য',
        kind: j['kind'] == 'shop' ? BusinessKind.shop : BusinessKind.service,
        byDay: j['byDay'] as bool? ?? false,
        toOrder: j['toOrder'] as bool? ?? false,
        building: j['building'] as bool? ?? false,
        examples: [
          for (final e in j['examples'] as List? ?? const [])
            ((e as Map)['name'] as String, e['unit'] as String? ?? ''),
        ],
      );
}

/// Who buys the bricks, paint or tiles for building work.
enum Materials {
  unsaid,
  labourOnly,
  withMaterials,
  either;

  /// For the customer reading a business page.
  String get forCustomer => switch (this) {
        Materials.unsaid => '',
        Materials.labourOnly => 'শুধু মজুরি নেন, মালামাল আপনি কিনবেন',
        Materials.withMaterials => 'মালামাল সহ কাজ করেন',
        Materials.either => 'মালামাল সহ বা শুধু মজুরি, দুইভাবেই করেন',
      };

  /// On a booking.
  String get label => switch (this) {
        Materials.labourOnly => 'শুধু মজুরি, মালামাল গ্রাহক কিনবেন',
        Materials.withMaterials => 'মালামাল সহ',
        _ => '',
      };

  static Materials parse(Object? name) =>
      Materials.values.where((m) => m.name == name).firstOrNull ??
      Materials.unsaid;
}

/// One priced line: a service ("এসি ওয়াশ") or a shop item ("মিনিকেট চাল").
class Offering {
  const Offering({
    required this.id,
    required this.name,
    required this.price,
    this.unit = '',
  });

  final String id;
  final String name;
  final double price;
  final String unit;

  /// Priced for one worker for one day.
  bool get perWorker => unit == workerUnit;
  static const workerUnit = 'জন';

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'price': price, 'unit': unit};

  factory Offering.fromJson(Map<String, dynamic> j) => Offering(
        id: j['id'] as String,
        name: j['name'] as String,
        price: (j['price'] as num).toDouble(),
        unit: j['unit'] as String? ?? '',
      );
}

/// A service provider (mechanic, cleaner, parlour) or a local shop.
class Business {
  const Business({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.categoryId,
    required this.kind,
    required this.phone,
    required this.area,
    required this.district,
    required this.offerings,
    this.about = '',
    this.hours = '',
    this.homeService = true,
    this.deliveryFee = 0,
    this.rating = 0,
    this.reviewCount = 0,
    this.isVerified = false,
    this.latitude,
    this.longitude,
    this.photo = '',
    this.isOpen = true,
    this.teamSize = 0,
    this.needsMeals = false,
    this.leadDays = 0,
    this.photos = const [],
    this.materials = Materials.unsaid,
    this.quoteVisit = false,
  });

  final String id;
  final String ownerId;
  final String name;
  final String categoryId;
  final BusinessKind kind;
  final String phone;
  final String area;
  final String district;
  final List<Offering> offerings;
  final String about;
  final String hours;

  /// Services: goes to the customer's home. Shops: delivers.
  final bool homeService;
  final double deliveryFee;
  final double rating;
  final int reviewCount;
  final bool isVerified;
  final double? latitude;
  final double? longitude;
  final String photo;

  /// Closed by the owner for now: customers do not see it.
  final bool isOpen;

  /// Workers who can come together; 0 when not said.
  final int teamSize;

  /// The customer feeds the workers.
  final bool needsMeals;

  /// Days needed to make an order.
  final int leadDays;

  /// Photos of earlier work, so customers can judge the hand.
  final List<String> photos;

  final Materials materials;

  /// Comes to see the job and then says a price.
  final bool quoteVisit;

  Business withOpen(bool open) =>
      Business.fromJson({...toJson(), 'isOpen': open});

  bool get isShop => kind == BusinessKind.shop;
  String get locationLabel =>
      [area, district].where((s) => s.trim().isNotEmpty).toSet().join(', ');
  double? get startingPrice => offerings.isEmpty
      ? null
      : offerings.map((o) => o.price).reduce((a, b) => a < b ? a : b);

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerId': ownerId,
        'name': name,
        'categoryId': categoryId,
        'kind': kind.name,
        'phone': phone,
        'area': area,
        'district': district,
        'offerings': offerings.map((o) => o.toJson()).toList(),
        'about': about,
        'hours': hours,
        'homeService': homeService,
        'deliveryFee': deliveryFee,
        'rating': rating,
        'reviewCount': reviewCount,
        'isVerified': isVerified,
        'latitude': latitude,
        'longitude': longitude,
        'photo': photo,
        'isOpen': isOpen,
        'teamSize': teamSize,
        'needsMeals': needsMeals,
        'leadDays': leadDays,
        'photos': photos,
        'materials': materials.name,
        'quoteVisit': quoteVisit,
      };

  factory Business.fromJson(Map<String, dynamic> j) => Business(
        id: j['id'] as String,
        ownerId: j['ownerId'] as String,
        name: j['name'] as String,
        categoryId: j['categoryId'] as String,
        kind: BusinessKind.values.byName(j['kind'] as String),
        phone: j['phone'] as String? ?? '',
        area: j['area'] as String? ?? '',
        district: j['district'] as String? ?? '',
        offerings: (j['offerings'] as List? ?? [])
            .map((e) => Offering.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        about: j['about'] as String? ?? '',
        hours: j['hours'] as String? ?? '',
        homeService: j['homeService'] as bool? ?? true,
        deliveryFee: (j['deliveryFee'] as num?)?.toDouble() ?? 0,
        rating: (j['rating'] as num?)?.toDouble() ?? 0,
        reviewCount: j['reviewCount'] as int? ?? 0,
        isVerified: j['isVerified'] as bool? ?? false,
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        photo: j['photo'] as String? ?? '',
        isOpen: j['isOpen'] as bool? ?? true,
        teamSize: j['teamSize'] as int? ?? 0,
        needsMeals: j['needsMeals'] as bool? ?? false,
        leadDays: j['leadDays'] as int? ?? 0,
        photos: [for (final p in j['photos'] as List? ?? const []) p as String],
        materials: Materials.parse(j['materials']),
        quoteVisit: j['quoteVisit'] as bool? ?? false,
      );
}

enum BookingStatus { requested, accepted, inProgress, done, cancelled }

extension BookingStatusX on BookingStatus {
  String label(BusinessKind kind) => switch (this) {
        BookingStatus.requested => 'অনুরোধ পাঠানো',
        BookingStatus.accepted => 'গৃহীত',
        BookingStatus.inProgress =>
          kind == BusinessKind.shop ? 'ডেলিভারি পথে' : 'কাজ চলছে',
        BookingStatus.done => 'সম্পন্ন',
        BookingStatus.cancelled => 'বাতিল',
      };

  Color get color => switch (this) {
        BookingStatus.requested => const Color(0xFFEA8A0C),
        BookingStatus.accepted => const Color(0xFF2563EB),
        BookingStatus.inProgress => const Color(0xFF7C3AED),
        BookingStatus.done => const Color(0xFF16A34A),
        BookingStatus.cancelled => const Color(0xFFDC2626),
      };

  bool get isOpen =>
      this != BookingStatus.done && this != BookingStatus.cancelled;

  bool get customerCanCancel =>
      this == BookingStatus.requested || this == BookingStatus.accepted;

  BookingStatus? get next => switch (this) {
        BookingStatus.requested => BookingStatus.accepted,
        BookingStatus.accepted => BookingStatus.inProgress,
        BookingStatus.inProgress => BookingStatus.done,
        _ => null,
      };
}

class BookingLine {
  const BookingLine({
    required this.name,
    required this.price,
    required this.quantity,
    this.unit = '',
    this.days = 1,
  });

  final String name;
  final double price;
  final int quantity;
  final String unit;

  /// How many days the workers come; 1 for everything else.
  final int days;

  double get total => price * quantity * days;

  /// "৫ জন × ৩ দিন"
  String get amount => [
        '${Bn.digits(quantity)}${unit == Offering.workerUnit ? ' $unit' : ''}',
        if (days > 1) '${Bn.digits(days)} দিন',
      ].join(' × ');

  Map<String, dynamic> toJson() =>
      {
        'name': name,
        'price': price,
        'quantity': quantity,
        'unit': unit,
        'days': days,
      };

  factory BookingLine.fromJson(Map<String, dynamic> j) => BookingLine(
        name: j['name'] as String,
        price: (j['price'] as num).toDouble(),
        quantity: j['quantity'] as int,
        unit: j['unit'] as String? ?? '',
        days: j['days'] as int? ?? 1,
      );
}

/// A service booking or a shop order.
class Booking {
  const Booking({
    required this.id,
    required this.businessId,
    required this.businessName,
    required this.businessOwnerId,
    required this.kind,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.lines,
    required this.address,
    required this.createdAt,
    this.status = BookingStatus.requested,
    this.scheduledAt,
    this.deliveryFee = 0,
    this.note = '',
    this.rating,
    this.doneAt,
    this.cancelReason = '',
    this.needsMeals = false,
    this.materials = Materials.unsaid,
    this.quote = false,
    this.quoteAmount,
    this.quoteDays = 0,
    this.quoteNote = '',
    this.quoteAgreed = false,
  });

  final String id;
  final String businessId;
  final String businessName;
  final String businessOwnerId;
  final BusinessKind kind;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final List<BookingLine> lines;
  final String address;
  final DateTime createdAt;
  final BookingStatus status;
  final DateTime? scheduledAt;
  final double deliveryFee;
  final String note;

  /// Stars the customer gave once the work was done.
  final int? rating;
  final DateTime? doneAt;
  final String cancelReason;

  /// Agreed when booking: the customer feeds the workers.
  final bool needsMeals;

  /// Who buys the materials, for building work.
  final Materials materials;

  /// The customer asked the worker to see the job and say a price.
  final bool quote;

  /// The price the worker said after seeing the job.
  final double? quoteAmount;
  final int quoteDays;
  final String quoteNote;

  /// The customer took the price; the work can start.
  final bool quoteAgreed;

  /// A price was sent and the customer has not answered.
  bool get awaitsAnswer => quote && quoteAmount != null && !quoteAgreed;

  /// Seen, but no price sent yet.
  bool get awaitsQuote => quote && quoteAmount == null;

  double get subtotal => lines.fold(0, (s, l) => s + l.total);
  double get total => subtotal + deliveryFee;

  Booking copyWith(
          {BookingStatus? status,
          int? rating,
          DateTime? doneAt,
          String? cancelReason,
          List<BookingLine>? lines,
          double? quoteAmount,
          int? quoteDays,
          String? quoteNote,
          bool? quoteAgreed}) =>
      Booking(
        id: id,
        businessId: businessId,
        businessName: businessName,
        businessOwnerId: businessOwnerId,
        kind: kind,
        customerId: customerId,
        customerName: customerName,
        customerPhone: customerPhone,
        lines: lines ?? this.lines,
        address: address,
        createdAt: createdAt,
        status: status ?? this.status,
        scheduledAt: scheduledAt,
        deliveryFee: deliveryFee,
        note: note,
        rating: rating ?? this.rating,
        doneAt: doneAt ?? this.doneAt,
        cancelReason: cancelReason ?? this.cancelReason,
        needsMeals: needsMeals,
        materials: materials,
        quote: quote,
        quoteAmount: quoteAmount ?? this.quoteAmount,
        quoteDays: quoteDays ?? this.quoteDays,
        quoteNote: quoteNote ?? this.quoteNote,
        quoteAgreed: quoteAgreed ?? this.quoteAgreed,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'businessId': businessId,
        'businessName': businessName,
        'businessOwnerId': businessOwnerId,
        'kind': kind.name,
        'customerId': customerId,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'lines': lines.map((l) => l.toJson()).toList(),
        'address': address,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        'scheduledAt': scheduledAt?.toIso8601String(),
        'deliveryFee': deliveryFee,
        'note': note,
        'rating': rating,
        'doneAt': doneAt?.toIso8601String(),
        'cancelReason': cancelReason,
        'needsMeals': needsMeals,
        'materials': materials.name,
        'quote': quote,
        'quoteAmount': quoteAmount,
        'quoteDays': quoteDays,
        'quoteNote': quoteNote,
        'quoteAgreed': quoteAgreed,
      };

  factory Booking.fromJson(Map<String, dynamic> j) => Booking(
        id: j['id'] as String,
        businessId: j['businessId'] as String,
        businessName: j['businessName'] as String,
        businessOwnerId: j['businessOwnerId'] as String,
        kind: BusinessKind.values.byName(j['kind'] as String),
        customerId: j['customerId'] as String,
        customerName: j['customerName'] as String,
        customerPhone: j['customerPhone'] as String? ?? '',
        lines: (j['lines'] as List)
            .map((e) =>
                BookingLine.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        address: j['address'] as String? ?? '',
        createdAt: DateTime.parse(j['createdAt'] as String),
        status: BookingStatus.values.byName(j['status'] as String),
        scheduledAt: j['scheduledAt'] == null
            ? null
            : DateTime.parse(j['scheduledAt'] as String),
        deliveryFee: (j['deliveryFee'] as num?)?.toDouble() ?? 0,
        note: j['note'] as String? ?? '',
        rating: j['rating'] as int?,
        doneAt: j['doneAt'] == null
            ? null
            : DateTime.parse(j['doneAt'] as String),
        cancelReason: j['cancelReason'] as String? ?? '',
        needsMeals: j['needsMeals'] as bool? ?? false,
        materials: Materials.parse(j['materials']),
        quote: j['quote'] as bool? ?? false,
        quoteAmount: (j['quoteAmount'] as num?)?.toDouble(),
        quoteDays: j['quoteDays'] as int? ?? 0,
        quoteNote: j['quoteNote'] as String? ?? '',
        quoteAgreed: j['quoteAgreed'] as bool? ?? false,
      );
}
