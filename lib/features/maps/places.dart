import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/services/location_service.dart';
import '../../core/services/map_service.dart';
import '../../core/storage/local_storage.dart';
import '../../data/models/spot.dart';
import '../../data/repositories/repository_providers.dart';
import '../location/location_controller.dart';

/// Finds the phone. Leaves the area chosen for browsing unchanged.
class Locator {
  Locator(this._ref);
  final Ref _ref;

  /// Falls back to the last real GPS position, never to a hand-picked area,
  /// whose point is only the middle of a district.
  Future<LatLng?> position() async {
    final saved = _ref.read(locationControllerProvider).location;
    final gps = await _ref.read(locationServiceProvider).getCurrentPosition();
    if (gps.status == GpsStatus.success && gps.position != null) {
      return LatLng(gps.position!.latitude, gps.position!.longitude);
    }
    return saved != null && saved.isGps && saved.hasCoordinates
        ? LatLng(saved.latitude!, saved.longitude!)
        : null;
  }

  /// [position] with the name of the place.
  Future<Spot?> spot() async {
    final at = await position();
    if (at == null) return null;
    return await _ref.read(mapServiceProvider).nameOf(at) ??
        Spot(name: 'আমার বর্তমান জায়গা', at: at);
  }
}

final locatorProvider = Provider<Locator>(Locator.new);

final myPositionProvider = FutureProvider.autoDispose<LatLng?>(
    (ref) => ref.watch(locatorProvider).position(),
    retry: (_, _) => null);

enum SavedSlot {
  home('🏠', 'বাসা'),
  shop('🏪', 'দোকান');

  const SavedSlot(this.emoji, this.label);
  final String emoji;
  final String label;
}

class SavedPlaces {
  const SavedPlaces({this.slots = const {}, this.recent = const []});
  final Map<SavedSlot, Spot> slots;

  /// Newest first.
  final List<Spot> recent;
}

/// Kept on this phone only.
class SavedPlacesController extends Notifier<SavedPlaces> {
  static const _maxRecent = 5;

  @override
  SavedPlaces build() {
    final raw =
        ref.watch(localStorageProvider).getJson(LocalStorage.kSavedPlaces);
    if (raw is! Map) return const SavedPlaces();
    Spot spot(Object? j) => Spot.fromJson(Map<String, dynamic>.from(j as Map));
    return SavedPlaces(
      slots: {
        for (final s in SavedSlot.values)
          if (raw[s.name] != null) s: spot(raw[s.name]),
      },
      recent: [for (final j in raw['recent'] as List? ?? const []) spot(j)],
    );
  }

  Future<void> setSlot(SavedSlot slot, Spot spot) => _save(SavedPlaces(
      slots: {...state.slots, slot: spot}, recent: state.recent));

  Future<void> addRecent(Spot spot) => _save(SavedPlaces(
        slots: state.slots,
        recent: [
          spot,
          ...state.recent.where((s) => s.label != spot.label),
        ].take(_maxRecent).toList(),
      ));

  Future<void> _save(SavedPlaces places) async {
    state = places;
    await ref.read(localStorageProvider).setJson(LocalStorage.kSavedPlaces, {
      for (final e in places.slots.entries) e.key.name: e.value.toJson(),
      'recent': [for (final s in places.recent) s.toJson()],
    });
  }
}

final savedPlacesProvider =
    NotifierProvider<SavedPlacesController, SavedPlaces>(
        SavedPlacesController.new);
