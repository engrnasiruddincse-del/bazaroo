import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_failure.dart';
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

  Future<void> save(Business business) async {
    final saved =
        await ref.read(serviceRepositoryProvider).updateBusiness(business);
    state = AsyncData([
      for (final b in state.asData?.value ?? const <Business>[])
        b.id == saved.id ? saved : b,
    ]);
  }

  Future<void> delete(String id) async {
    final waiting = (await ref.read(bookingsControllerProvider.future))
        .any((b) => b.businessId == id && b.status.isOpen);
    if (waiting) {
      throw const AppFailure(
          'গ্রাহকের কাজ বাকি আছে। আগে সেগুলো শেষ করুন বা ফিরিয়ে দিন।');
    }
    await ref.read(serviceRepositoryProvider).deleteBusiness(id);
    state = AsyncData([
      for (final b in state.asData?.value ?? const <Business>[])
        if (b.id != id) b,
    ]);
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

final myBusinessesProvider = Provider<List<Business>>((ref) =>
    (ref.watch(businessesControllerProvider).asData?.value ?? const [])
        .where((b) => b.ownerId == AppConstants.currentUserId)
        .toList());

/// Every open business, nearest first; unknown distances go last.
final sortedBusinessesProvider = Provider<AsyncValue<List<Business>>>((ref) {
  final loc = ref.watch(locationControllerProvider).location;
  double d(Business b) => distanceToBusiness(loc, b) ?? double.infinity;
  return ref.watch(businessesControllerProvider).whenData(
      (l) => l.where((b) => b.isOpen).toList()..sort((a, b) {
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

  Future<void> setStatus(Booking booking, BookingStatus status,
      {String? cancelReason}) async {
    if (status == BookingStatus.inProgress &&
        booking.quote &&
        !booking.quoteAgreed) {
      throw const AppFailure('গ্রাহক দামে রাজি হলে তারপর কাজ শুরু করুন');
    }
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
        cancelReason: cancelReason,
        doneAt: status == BookingStatus.done ? DateTime.now() : null));
    await _notify('${booking.businessName}: ${status.label(booking.kind)}',
        'বুকিংয়ের অবস্থা পরিবর্তন হয়েছে।');
  }

  /// The worker saw the job and says what it will cost.
  Future<void> sendQuote(Booking booking,
      {required double amount, required int days, String note = ''}) async {
    if (amount <= 0) throw const AppFailure('সঠিক দাম লিখুন');
    await _update(booking.copyWith(
        quoteAmount: amount, quoteDays: days, quoteNote: note.trim()));
    await _notify('${booking.businessName} দাম পাঠিয়েছে',
        '${Bn.currency(amount)}${days > 0 ? ', ${Bn.digits(days)} দিনে' : ''}। রাজি হলে কাজ শুরু হবে।');
  }

  /// The customer takes the price: it becomes the booking's one line.
  Future<void> agreeQuote(Booking booking) async {
    final amount = booking.quoteAmount;
    if (amount == null) throw const AppFailure('এখনো দাম পাঠানো হয়নি');
    await _update(booking.copyWith(quoteAgreed: true, lines: [
      BookingLine(
          name: booking.quoteNote.isEmpty ? 'চুক্তির কাজ' : booking.quoteNote,
          price: amount,
          quantity: 1),
    ]));
    await _notify('${booking.customerName} দামে রাজি হয়েছেন',
        '${booking.businessName} • ${Bn.currency(amount)}');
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
