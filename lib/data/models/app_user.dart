import 'location_info.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.joinedAt,
    this.avatarUrl,
    this.address = '',
    this.location,
  });

  final String id;
  final String name;
  final String phone;
  final String? avatarUrl;
  final String address;
  final LocationInfo? location;
  final DateTime joinedAt;

  AppUser copyWith({
    String? name,
    String? phone,
    String? avatarUrl,
    String? address,
    LocationInfo? location,
  }) =>
      AppUser(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        address: address ?? this.address,
        location: location ?? this.location,
        joinedAt: joinedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'avatarUrl': avatarUrl,
        'address': address,
        'location': location?.toJson(),
        'joinedAt': joinedAt.toIso8601String(),
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: j['phone'] as String,
        avatarUrl: j['avatarUrl'] as String?,
        address: j['address'] as String? ?? '',
        location: j['location'] == null
            ? null
            : LocationInfo.fromJson(
                Map<String, dynamic>.from(j['location'] as Map)),
        joinedAt: DateTime.tryParse(j['joinedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
