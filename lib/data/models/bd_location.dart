/// Bangladesh administrative hierarchy: বিভাগ → জেলা → উপজেলা → ইউনিয়ন.
///
/// [lat]/[lng] on divisions and districts are APPROXIMATE administrative
/// centres, used only to estimate distance after a manual selection. They
/// are never shown as the user's GPS position.
class BdDivision {
  const BdDivision(this.name, this.lat, this.lng, this.districts);
  final String name;
  final double lat;
  final double lng;
  final List<BdDistrict> districts;
}

class BdDistrict {
  const BdDistrict(this.name, this.lat, this.lng, [this.upazilas = const []]);
  final String name;
  final double lat;
  final double lng;
  final List<BdUpazila> upazilas;
}

class BdUpazila {
  const BdUpazila(this.name, [this.unions = const []]);
  final String name;
  final List<String> unions;
}
