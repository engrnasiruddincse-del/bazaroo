import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/commission.dart';
import '../../core/errors/app_failure.dart';
import '../../core/storage/local_storage.dart';
import '../../core/utils/bn_format.dart';
import '../../data/models/job.dart';
import '../../data/models/service.dart';
import '../../data/repositories/repository_providers.dart';
import '../services/services_controller.dart';
import 'jobs_controller.dart';

/// One finished, paid piece of work.
class Earning {
  const Earning(
      {required this.work,
      required this.title,
      required this.gross,
      required this.at});
  final PaidWork work;
  final String title;
  final double gross;
  final DateTime at;

  double get commission => work.commissionOn(gross);
  double get net => work.earningsOn(gross);
}

class Earnings {
  const Earnings(this.items, this.paid);

  /// Newest first.
  final List<Earning> items;

  /// Commission already handed over to Bazaroo.
  final double paid;

  double get total => items.fold(0, (s, e) => s + e.net);

  double get owed => items.fold(0.0, (s, e) => s + e.commission) - paid;
  bool get blocked => owed >= Pricing.maxOwed;

  double onDay(DateTime d) => items
      .where((e) =>
          e.at.year == d.year && e.at.month == d.month && e.at.day == d.day)
      .fold(0, (s, e) => s + e.net);
}

class PaidCommission extends Notifier<double> {
  @override
  double build() =>
      ref.watch(localStorageProvider).getDouble(LocalStorage.kCommissionPaid) ??
      0;

  Future<void> add(double amount) async {
    state += amount;
    await ref
        .read(localStorageProvider)
        .setDouble(LocalStorage.kCommissionPaid, state);
  }
}

final paidCommissionProvider =
    NotifierProvider<PaidCommission, double>(PaidCommission.new);

/// Deliveries, trips and services the current user has finished. Shop orders
/// are left out: selling products is free of commission.
Earnings earningsFrom(
        List<Job> jobs, List<Booking> bookings, double paid) =>
    Earnings(
        [
          for (final j in jobs)
            if (j.workerId == AppConstants.currentUserId &&
                j.status == JobStatus.done &&
                j.doneAt != null)
              Earning(
                  work: j.work, title: j.title, gross: j.price, at: j.doneAt!),
          for (final b in bookings)
            if (b.businessOwnerId == AppConstants.currentUserId &&
                b.kind == BusinessKind.service &&
                b.status == BookingStatus.done &&
                b.doneAt != null)
              Earning(
                  work: PaidWork.service,
                  title: b.lines.map((l) => l.name).join(', '),
                  gross: b.total,
                  at: b.doneAt!),
        ]..sort((a, b) => b.at.compareTo(a.at)),
        paid);

final earningsProvider = Provider<Earnings>((ref) => earningsFrom(
    ref.watch(jobsControllerProvider).asData?.value ?? const [],
    ref.watch(bookingsControllerProvider).asData?.value ?? const [],
    ref.watch(paidCommissionProvider)));

/// Throws when too much commission is unpaid to take new work. The jobs and
/// bookings controllers pass their own data, since neither may read itself
/// or [earningsProvider], which depends on both.
void checkCanWork(Earnings e) {
  if (e.blocked) {
    throw AppFailure(
        'বাজারুর বকেয়া ${Bn.currency(e.owed)} হয়েছে। "আমার আয়" থেকে শোধ করলে আবার কাজ নিতে পারবেন।');
  }
}
