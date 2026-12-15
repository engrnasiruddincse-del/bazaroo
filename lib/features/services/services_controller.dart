import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/bn_format.dart';
import '../../core/utils/distance_utils.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/location_info.dart';
import '../../data/models/service.dart';
import '../../data/repositories/repository_providers.dart';
import '../location/location_controller.dart';
import '../notifications/notifications_controller.dart';
import '../work/earnings.dart';
import '../work/jobs_controller.dart';

final serviceCategoriesProvider = FutureProvider<List<ServiceCategory>>(
    (ref) => ref.watch(serviceRepositoryProvider).fetchCategories());

final serviceCategoryByIdProvider =
    Provider.family<ServiceCategory?, String>((ref, id) => ref
        .watch(serviceCategoriesProvider)
        .asData
        ?.value
        .where((c) => c.id == id)
        .firstOrNull);

class BusinessesController extends AsyncNotifier<List<Business>> {
  @override
  Future<List<Business>> build() =>
      ref.watch(serviceRepositoryProvider).fetchBusinesses();

  Future<Business> add(Business business) async {
    final saved =
        await ref.read(serviceRepositoryProvider).addBusiness(business);
    state = AsyncData([saved, ...?state.asData?.value]);
    // Registering also creates a sample incoming request.
    ref.invalidate(bookingsControllerProvider);
    return saved;
  }
}

final businessesControllerProvider =
    AsyncNotifierProvider<BusinessesController, List<Business>>(
        BusinessesController.new);

final businessByIdProvider = Provider.family<Business?, String>((ref, id) => ref
    .watch(businessesControllerProvider)
    .asData
    ?.value
    .where((b) => b.id == id)
    .firstOrNull);

double? distanceToBusiness(LocationInfo? from, Business b) {
  if (from == null ||
      !from.hasCoordinates ||
      b.latitude == null ||
      b.longitude == null) {
    return null;
  }
  return DistanceUtils.haversineKm(
      from.latitude!, from.longitude!, b.latitude!, b.longitude!);
}

/// All businesses, nearest first; unknown distances go last.
final sortedBusinessesProvider = Provider<AsyncValue<List<Business>>>((ref) {
  final loc = ref.watch(locationControllerProvider).location;
  double d(Business b) => distanceToBusiness(loc, b) ?? double.infinity;
  return ref.watch(businessesControllerProvider).whenData(
      (l) => [...l]..sort((a, b) {
          final byDistance = d(a).compareTo(d(b));
          return byDistance != 0 ? byDistance : b.rating.compareTo(a.rating);
        }));
});

class BookingsController extends AsyncNotifier<List<Booking>> {
  @override
  Future<List<Booking>> build() =>
      ref.watch(serviceRepositoryProvider).fetchBookings();

  Future<Booking> create(Booking booking) async {
    final saved =
        await ref.read(serviceRepositoryProvider).createBooking(booking);
    state = AsyncData([saved, ...?state.asData?.value]);
    await _notify(
      saved.kind == BusinessKind.shop
          ? 'দোকানে অর্ডার পাঠানো হয়েছে'
          : 'বুকিংয়ের অনুরোধ পাঠানো হয়েছে',
      '${saved.businessName} • ${Bn.currency(saved.total)}',
    );
    return saved;
  }

  Future<void> setStatus(Booking booking, BookingStatus status) async {
    if (status == BookingStatus.accepted &&
        booking.kind == BusinessKind.service &&
        booking.businessOwnerId == AppConstants.currentUserId) {
      checkCanWork(earningsFrom(
          await ref.read(jobsControllerProvider.future),
          await future,
          ref.read(paidCommissionProvider)));
    }
    await _update(booking.copyWith(
        status: status,
        doneAt: status == BookingStatus.done ? DateTime.now() : null));
    await _notify('${booking.businessName}: ${status.label(booking.kind)}',
        'বুকিংয়ের অবস্থা পরিবর্তন হয়েছে।');
  }

  Future<void> rate(Booking booking, int stars) =>
      _update(booking.copyWith(rating: stars));

  Future<void> _update(Booking booking) async {
    final saved =
        await ref.read(serviceRepositoryProvider).updateBooking(booking);
    state = AsyncData([
      for (final b in state.asData?.value ?? const <Booking>[])
        b.id == saved.id ? saved : b,
    ]);
  }

  Future<void> _notify(String title, String body) =>
      ref.read(notificationsControllerProvider.notifier).push(
          title: title,
          body: body,
          type: NotificationType.order,
          route: '/bookings');
}

final bookingsControllerProvider =
    AsyncNotifierProvider<BookingsController, List<Booking>>(
        BookingsController.new);

/// Requests waiting for the current user's business to respond.
final pendingIncomingBookingsProvider = Provider<int>((ref) =>
    (ref.watch(bookingsControllerProvider).asData?.value ?? const [])
        .where((b) =>
            b.businessOwnerId == AppConstants.currentUserId &&
            b.status == BookingStatus.requested)
        .length);
