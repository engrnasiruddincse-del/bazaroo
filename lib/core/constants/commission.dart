import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Bazaroo's share of each kind of paid work. The only place these numbers
/// live; a backend should send them once it exists.
enum PaidWork {
  delivery(0.25, 'ডেলিভারি'),
  service(0.10, 'সেবা'),
  trip(0.10, 'গাড়ি');

  const PaidWork(this.rate, this.label);
  final double rate;
  final String label;

  /// Bazaroo's share in whole taka.
  double commissionOn(double gross) => (gross * rate).roundToDouble();

  /// What the rider, provider or driver keeps.
  double earningsOn(double gross) => gross - commissionOn(gross);
}

/// How one kind of vehicle is priced. All amounts are Bazaroo's own starting
/// guesses until real local rates are known.
class Fare {
  const Fare(this.start, this.perKm,
      {this.perMinute = 0, this.minimum = 0, this.hint = ''});
  final double start;
  final double perKm;

  /// Only charged in cities, where traffic decides how long a trip takes.
  final double perMinute;
  final double minimum;
  final String hint;
}

/// A suggested fare and what it is made of.
typedef FareParts = ({double start, double distance, double time, double total});

/// Prices passenger and driver may agree on, in steps of [step].
typedef FareRange = ({double low, double high, double step});

class Pricing {
  Pricing._();

  static const nearDelivery = 80.0;
  static const farDelivery = 150.0;

  /// [nearDelivery] covers this far; each further km costs [deliveryPerKm], up
  /// to [farDelivery].
  static const nearKm = 5.0;
  static const deliveryPerKm = 10.0;

  /// Goods up to this weight cost nothing extra.
  static const freeKg = 2.0;
  static const riderPerKg = 15.0;

  /// A motorbike or bicycle carries no more than this.
  static const riderMaxKg = 20.0;
  static const courierPerKg = 25.0;
  static const courierMaxKg = 50.0;

  /// A rider's charge by road distance when it is known.
  static double riderFee({double? km, required double kg}) {
    final extra = km == null || km <= nearKm ? 0 : (km - nearKm) * deliveryPerKm;
    final byDistance = (((nearDelivery + extra) / 10).round() * 10.0)
        .clamp(nearDelivery, farDelivery);
    return byDistance + _extraKg(kg) * riderPerKg;
  }

  static double courierFee(double kg) =>
      farDelivery + _extraKg(kg) * courierPerKg;

  static double _extraKg(double kg) =>
      math.max(0, (kg - freeKg).ceilToDouble());

  /// Cash jobs leave Bazaroo's share with the worker. At this much unpaid,
  /// no new work can be taken until it is settled.
  static const maxOwed = 500.0;

  /// Vehicles with a fare shown up front.
  static const tripFares = <String, Fare>{
    'ride': Fare(25, 15, perMinute: 0.5, minimum: 50),
    'easybike': Fare(20, 12, minimum: 30),
    'ridecng': Fare(50, 20, perMinute: 1, minimum: 80),
    'van': Fare(50, 25, minimum: 50, hint: 'মানুষ ও অল্প মাল'),
    'nosimon':
        Fare(200, 30, minimum: 300, hint: 'শুধু মালের জন্য, মহাসড়কে নয়'),
    'rentcar': Fare(500, 35),
    'truck': Fare(800, 50, hint: 'বেশি মালের জন্য'),
  };

  /// Vehicles without a registration number.
  static const noPlate = {'easybike', 'van', 'nosimon'};

  static const _villageOrder = [
    'easybike', 'van', 'ride', 'nosimon', 'ridecng', 'truck', 'rentcar', //
  ];
  static const _cityOrder = [
    'ride', 'ridecng', 'easybike', 'rentcar', 'van', 'truck', //
  ];

  /// Vehicles to offer, the usual ones for the area first.
  static List<String> vehiclesFor({required bool city}) =>
      city ? _cityOrder : _villageOrder;

  static FareParts fareParts(String vehicleId, double km,
      {int minutes = 0, bool city = false}) {
    final f = tripFares[vehicleId]!;
    final distance = f.perKm * km;
    final time = city ? f.perMinute * minutes : 0.0;
    final total = math.max(f.minimum, f.start + distance + time);
    return (
      start: f.start,
      distance: distance,
      time: time,
      total: (total / 10).round() * 10.0,
    );
  }

  /// Suggested fare, rounded to ten taka.
  static double tripFare(String vehicleId, double km,
          {int minutes = 0, bool city = false}) =>
      fareParts(vehicleId, km, minutes: minutes, city: city).total;

  /// From 20% below to 30% above the suggestion, so nobody is cheated.
  static FareRange fareRange(double suggested) {
    final step = suggested < 100
        ? 5.0
        : suggested < 1000
            ? 10.0
            : 50.0;
    return (
      low: (suggested * 0.8 / step).ceil() * step,
      high: (suggested * 1.3 / step).floor() * step,
      step: step,
    );
  }

  /// Below this share of the suggestion drivers usually say no.
  static const lowOffer = 0.9;
}

/// Middle and radius in km of the big cities.
const _cities = <(double, double, double)>[
  (23.780, 90.400, 15), // ঢাকা
  (23.995, 90.415, 7), // গাজীপুর
  (23.623, 90.500, 6), // নারায়ণগঞ্জ
  (22.350, 91.805, 11), // চট্টগ্রাম
  (24.895, 91.870, 6), // সিলেট
  (22.820, 89.550, 7), // খুলনা
  (24.370, 88.600, 6), // রাজশাহী
  (22.700, 90.365, 5), // বরিশাল
  (25.745, 89.255, 6), // রংপুর
  (24.750, 90.410, 5), // ময়মনসিংহ
  (23.460, 91.180, 5), // কুমিল্লা
];

/// Cities have traffic and their own vehicles; everywhere else is village.
bool isCity(LatLng at) => _cities.any((c) =>
    const Distance().as(LengthUnit.Meter, at, LatLng(c.$1, c.$2)) <=
    c.$3 * 1000);
