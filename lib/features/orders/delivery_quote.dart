import '../../core/constants/commission.dart';
import '../../data/models/product.dart';

enum DeliveryMode { rider, vehicle, courier, none }

/// How an order can reach the buyer, and what that costs.
class DeliveryQuote {
  const DeliveryQuote(this.mode, this.kg, {this.fee = 0, this.vehicleId});
  final DeliveryMode mode;

  /// Estimated weight of the goods.
  final double kg;
  final double fee;

  /// The vehicle that carries goods too heavy for a rider.
  final String? vehicleId;

  bool get possible => mode != DeliveryMode.none;
}

/// Farther than this no local rider or van goes.
const _localKm = 30.0;

/// Smallest vehicle that carries [kg].
String _vehicleFor(double kg) => kg <= 300 ? 'van' : 'truck';

/// [km] is the road distance when both points are exact. [roughKm] may come
/// from district centres and is only used for vehicles.
DeliveryQuote deliveryQuote({
  required double kg,
  required bool sameDistrict,
  double? km,
  double? roughKm,
}) {
  final local = km == null ? sameDistrict : km <= _localKm;
  if (local) {
    final vehicle = _vehicleFor(kg);
    final byVehicle = Pricing.tripFare(vehicle, km ?? Pricing.nearKm);
    final byRider = Pricing.riderFee(km: km, kg: kg);
    return kg <= Pricing.riderMaxKg && byRider <= byVehicle
        ? DeliveryQuote(DeliveryMode.rider, kg, fee: byRider)
        : DeliveryQuote(DeliveryMode.vehicle, kg,
            fee: byVehicle, vehicleId: vehicle);
  }
  if (kg <= Pricing.courierMaxKg) {
    return DeliveryQuote(DeliveryMode.courier, kg, fee: Pricing.courierFee(kg));
  }
  final far = km ?? roughKm;
  return far == null
      ? DeliveryQuote(DeliveryMode.none, kg)
      : DeliveryQuote(DeliveryMode.vehicle, kg,
          fee: Pricing.tripFare('truck', far), vehicleId: 'truck');
}

/// Estimated weight of [quantity] of [p]. Sellers give no weight for things
/// sold by the piece, so those are guessed from the category.
double goodsKg(Product p, double quantity) {
  const byWeight = {
    'কেজি': 1.0, 'গ্রাম': 0.001, 'মণ': 40.0, 'বস্তা': 50.0, 'লিটার': 1.0,
    'আঁটি': 0.3, //
  };
  const pieces = {'হালি': 4.0, 'ডজন': 12.0, 'জোড়া': 2.0};
  if (byWeight[p.unit] case final kg?) return quantity * kg;
  final one = p.name.contains('ডিম')
      ? 0.06
      : switch (p.categoryId) {
          'livestock' => 60.0,
          'furniture' => 30.0,
          'poultry' => 1.5,
          'electronics' => 2.0,
          'fashion' || 'handicraft' || 'fruit' || 'veg' => 0.5,
          'cosmetics' => 0.2,
          _ => 1.0,
        };
  return quantity * (pieces[p.unit] ?? 1) * one;
}

/// Fresh or living goods that may not survive days at a courier.
bool spoilsOnTheWay(Product p) =>
    const {'veg', 'fruit', 'fish', 'poultry', 'livestock', 'dairy', 'homefood'}
        .contains(p.categoryId);
