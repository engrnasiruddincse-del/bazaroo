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

class Pricing {
  Pricing._();

  static const nearDelivery = 80.0;
  static const farDelivery = 150.0;

  /// [nearDelivery] covers this far; each further km costs [deliveryPerKm], up
  /// to [farDelivery].
  static const nearKm = 5.0;
  static const deliveryPerKm = 10.0;

  /// By road distance when it is known, otherwise by district.
  static double deliveryFee({double? km, required bool sameDistrict}) {
    if (km == null) return sameDistrict ? nearDelivery : farDelivery;
    final extra = km <= nearKm ? 0 : (km - nearKm) * deliveryPerKm;
    return (((nearDelivery + extra) / 10).round() * 10.0)
        .clamp(nearDelivery, farDelivery);
  }

  /// Cash jobs leave Bazaroo's share with the worker. At this much unpaid,
  /// no new work can be taken until it is settled.
  static const maxOwed = 500.0;

  /// Vehicles with a fare shown up front: (starting fare, per km).
  static const tripFares = <String, (double, double)>{
    'ride': (30, 15),
    'ridecng': (50, 20),
    'van': (50, 25),
    'rentcar': (500, 35),
    'truck': (800, 50),
  };

  /// Estimated fare, rounded to ten taka.
  static double tripFare(String vehicleId, double km) {
    final (start, perKm) = tripFares[vehicleId]!;
    return ((start + perKm * km) / 10).round() * 10.0;
  }
}
