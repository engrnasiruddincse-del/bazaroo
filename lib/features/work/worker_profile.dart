import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/local_storage.dart';
import '../../data/repositories/repository_providers.dart';

enum RiderType {
  student('🎓', 'ছাত্র রাইডার', 'পড়ার ফাঁকে কাজ'),
  local('🏘️', 'এলাকার রাইডার', 'নিজের এলাকায়'),
  professional('🛵', 'পেশাদার রাইডার', 'সারা দিন কাজ');

  const RiderType(this.emoji, this.label, this.hint);
  final String emoji;
  final String label;
  final String hint;
}

/// How the user wants to earn: as a rider, a driver, or both.
class WorkerProfile {
  const WorkerProfile(
      {this.riderType,
      this.vehicleId,
      this.plate = '',
      this.photo = '',
      this.online = true});

  /// Null when not delivering.
  final RiderType? riderType;

  /// Service category of the vehicle driven; null when not driving.
  final String? vehicleId;
  final String plate;

  /// Shown to customers so they know who is coming.
  final String photo;
  final bool online;

  bool get delivers => riderType != null;

  WorkerProfile withOnline(bool value) => WorkerProfile(
      riderType: riderType,
      vehicleId: vehicleId,
      plate: plate,
      photo: photo,
      online: value);

  Map<String, dynamic> toJson() => {
        'riderType': riderType?.name,
        'vehicleId': vehicleId,
        'plate': plate,
        'photo': photo,
        'online': online,
      };

  factory WorkerProfile.fromJson(Map<String, dynamic> j) => WorkerProfile(
        riderType: RiderType.values.asNameMap()[j['riderType']],
        vehicleId: j['vehicleId'] as String?,
        plate: j['plate'] as String? ?? '',
        photo: j['photo'] as String? ?? '',
        online: j['online'] as bool? ?? true,
      );
}

/// Kept on this phone until a backend can verify and store it.
class WorkerProfileController extends Notifier<WorkerProfile?> {
  @override
  WorkerProfile? build() {
    final raw =
        ref.watch(localStorageProvider).getJson(LocalStorage.kWorkerProfile);
    return raw is Map
        ? WorkerProfile.fromJson(Map<String, dynamic>.from(raw))
        : null;
  }

  Future<void> save(WorkerProfile profile) async {
    state = profile;
    await ref
        .read(localStorageProvider)
        .setJson(LocalStorage.kWorkerProfile, profile.toJson());
  }
}

final workerProfileProvider =
    NotifierProvider<WorkerProfileController, WorkerProfile?>(
        WorkerProfileController.new);
