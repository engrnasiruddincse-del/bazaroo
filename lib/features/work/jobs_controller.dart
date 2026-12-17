import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/commission.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/bn_format.dart';
import '../../data/mock_data/mock_jobs.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/job.dart';
import '../../data/models/order.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';
import '../notifications/notifications_controller.dart';
import '../orders/orders_controller.dart';
import '../products/products_controller.dart';
import '../services/services_controller.dart';
import 'earnings.dart';
import 'worker_profile.dart';

class JobsController extends AsyncNotifier<List<Job>> {
  @override
  Future<List<Job>> build() => ref.watch(jobRepositoryProvider).fetchJobs();

  Future<Job> create(Job job) async {
    await future;
    final saved = await ref.read(jobRepositoryProvider).createJob(job);
    state = AsyncData([saved, ...?state.asData?.value]);
    if (saved.openForOffers && ref.read(appConfigProvider).isDemo) {
      Timer(const Duration(seconds: 2), () {
        if (ref.mounted) demoOffers(saved.id);
      });
    }
    return saved;
  }

  Future<void> _checkCanWork() async => checkCanWork(earningsFrom(
      await future,
      await ref.read(bookingsControllerProvider.future),
      ref.read(paidCommissionProvider)));

  JobWorker _me(Job job) {
    final user = ref.read(authControllerProvider);
    final me = ref.read(workerProfileProvider);
    return (
      id: AppConstants.currentUserId,
      name: user?.name ?? '',
      phone: user?.phone ?? '',
      plate: job.vehicleId == null ? '' : me?.plate ?? '',
      photo: me?.photo ?? '',
      rating: null,
    );
  }

  /// The current user takes an open job with a fixed price.
  Future<void> accept(Job job) async {
    await _checkCanWork();
    await _update(job.takenBy(_me(job)));
  }

  /// The current user, as a driver, names a price for someone's trip.
  Future<void> offer(Job job, double price, {int? minutes}) async {
    await _checkCanWork();
    final now = _open(job.id);
    final range = Pricing.fareRange(now.suggested!);
    if (price < range.low || price > range.high) {
      throw const AppFailure('এই দাম সীমার বাইরে। আবার ঠিক করুন।');
    }
    await _update(now.copyWith(offers: [
      ...now.offers.where((o) => o.worker.id != AppConstants.currentUserId),
      FareOffer(worker: _me(job), price: price, minutes: minutes),
    ]));
  }

  Future<void> withdrawOffer(Job job) async {
    final now = _open(job.id);
    await _update(now.copyWith(offers: [
      ...now.offers.where((o) => o.worker.id != AppConstants.currentUserId),
    ]));
  }

  /// The passenger picks a driver; that price is final.
  Future<void> choose(Job job, FareOffer offer) async =>
      _update(_open(job.id).takenBy(offer.worker, price: offer.price));

  /// The passenger offers more or less while still looking.
  Future<void> changePrice(Job job, double price) async =>
      _update(_open(job.id).copyWith(price: price), notify: false);

  /// Demo only: made-up drivers answer the passenger.
  Future<void> demoOffers(String id) async {
    final job = _byId(id);
    if (job == null || !job.openForOffers) return;
    await _update(job.copyWith(offers: demoOffersFor(job)));
  }

  Job? _byId(String id) =>
      state.asData?.value.where((j) => j.id == id).firstOrNull;

  /// The newest state of a trip that must still be open for offers.
  Job _open(String id) {
    final job = _byId(id);
    if (job == null || !job.openForOffers) {
      throw const AppFailure('এই যাত্রা আর খোলা নেই।');
    }
    return job;
  }

  Future<void> release(Job job) => _update(job.released());

  /// Moves a taken job one step on. Finishing a delivery finishes the order.
  /// A trip only starts with the passenger's [code].
  Future<void> advance(Job job, {String? code}) async {
    final next = job.status.next;
    if (next == null || job.status == JobStatus.open) return;
    if (next == JobStatus.started && job.startCode.isNotEmpty &&
        code != job.startCode) {
      throw const AppFailure(
          'কোডটি মিলছে না। যাত্রীর কাছ থেকে আবার জেনে নিন।');
    }
    final done = next == JobStatus.done;
    await _update(job.copyWith(
        status: next, doneAt: done ? DateTime.now() : null));
    if (job.orderId == null) return;
    final order = ref.read(orderByIdProvider(job.orderId!));
    if (order != null && order.status.isOpen) {
      await ref
          .read(ordersControllerProvider.notifier)
          .updateStatus(
              order.id, done ? OrderStatus.delivered : OrderStatus.shipped,
              notify: done);
    }
  }

  Future<void> cancel(Job job, {String reason = ''}) => _update(
      job.copyWith(status: JobStatus.cancelled, cancelReason: reason));

  Future<void> rate(Job job, int stars, String review) =>
      _update(job.copyWith(rating: stars, review: review), notify: false);

  /// Demo only: a made-up worker takes the job or does the next step.
  Future<void> demoStep(Job job) => job.status == JobStatus.open
      ? _update(job.takenBy(demoWorkerFor(job)))
      : advance(job, code: job.startCode);

  /// Keeps the delivery in step with its order.
  Future<void> orderChanged(Order order) async {
    if (!order.homeDelivery || order.byCourier) return;
    final job = (await future).where((j) => j.orderId == order.id).firstOrNull;
    if (order.status == OrderStatus.readyForPickup && job == null) {
      final user = ref.read(authControllerProvider);
      final goods = ref.read(productByIdProvider(order.productId));
      await create(Job(
        id: 'j${DateTime.now().microsecondsSinceEpoch}',
        kind: JobKind.delivery,
        title: [
          for (final i in order.items)
            '${i.name} × ${Bn.number(i.quantity)} ${i.unit}',
        ].join(', '),
        pickup: user?.address.isNotEmpty == true
            ? user!.address
            : order.sellerName,
        dropoff: order.deliveryAddress,
        pickupAt: goods != null &&
                goods.hasCoordinates &&
                !goods.isApproximateLocation
            ? LatLng(goods.latitude!, goods.longitude!)
            : null,
        dropoffAt: order.deliveryAt,
        price: order.deliveryFee,
        vehicleId: order.vehicleId,
        goodsPrice: order.subtotal,
        orderId: order.id,
        customerId: order.buyerId,
        customerName: order.buyerName,
        customerPhone: order.buyerPhone,
        sellerId: order.sellerId,
        sellerName: order.sellerName,
        sellerPhone: user?.phone ?? '',
        createdAt: DateTime.now(),
      ));
    } else if (job != null &&
        (order.status == OrderStatus.cancelled && job.status != JobStatus.done ||
            // The seller carried it without a rider.
            order.status == OrderStatus.delivered &&
                job.status == JobStatus.open)) {
      await cancel(job, reason: order.cancelReason);
    }
  }

  Future<void> _update(Job job, {bool notify = true}) async {
    final saved = await ref.read(jobRepositoryProvider).updateJob(job);
    state = AsyncData([
      for (final j in state.asData?.value ?? const <Job>[])
        j.id == saved.id ? saved : j,
    ]);
    if (!notify ||
        saved.customerId != AppConstants.currentUserId ||
        saved.status == JobStatus.cancelled) {
      return;
    }
    await ref.read(notificationsControllerProvider.notifier).push(
          title: jobHeadline(saved),
          body: saved.title,
          type: NotificationType.order,
          route: saved.isDelivery ? '/order/${saved.orderId}' : '/trip/${saved.id}',
        );
  }
}

/// One sentence saying where a job stands, for the people waiting on it.
String jobHeadline(Job j) {
  final who = j.isDelivery ? 'রাইডার' : 'চালক';
  return switch (j.status) {
    JobStatus.open => j.offers.isEmpty
        ? '$who খোঁজা হচ্ছে'
        : '${Bn.digits(j.offers.length)} জন চালক দাম দিয়েছেন',
    JobStatus.accepted => '$who ${j.workerName} আসছেন',
    JobStatus.started =>
      j.isDelivery ? 'রাইডার পণ্য নিয়ে রওনা দিয়েছেন' : 'যাত্রা চলছে',
    JobStatus.done => j.isDelivery ? 'পণ্য পৌঁছে গেছে' : 'যাত্রা শেষ হয়েছে',
    JobStatus.cancelled => 'বাতিল হয়েছে',
  };
}

final jobsControllerProvider =
    AsyncNotifierProvider<JobsController, List<Job>>(JobsController.new);

final _jobsProvider = Provider<List<Job>>(
    (ref) => ref.watch(jobsControllerProvider).asData?.value ?? const []);

final jobByIdProvider = Provider.family<Job?, String>((ref, id) =>
    ref.watch(_jobsProvider).where((j) => j.id == id).firstOrNull);

/// The delivery of one order, unless it was called off.
final orderJobProvider = Provider.family<Job?, String>((ref, orderId) => ref
    .watch(_jobsProvider)
    .where((j) => j.orderId == orderId && j.status != JobStatus.cancelled)
    .firstOrNull);

final myTripsProvider = Provider<List<Job>>((ref) => [
      for (final j in ref.watch(_jobsProvider))
        if (!j.isDelivery && j.customerId == AppConstants.currentUserId) j,
    ]);

/// Jobs the current user has taken, newest first.
final myJobsProvider = Provider<List<Job>>((ref) => [
      for (final j in ref.watch(_jobsProvider))
        if (j.workerId == AppConstants.currentUserId) j,
    ]);

/// Open jobs that suit the current user, never their own requests.
final availableJobsProvider = Provider<List<Job>>((ref) {
  final me = ref.watch(workerProfileProvider);
  if (me == null || !me.online) return const [];
  return [
    for (final j in ref.watch(_jobsProvider))
      if (j.status == JobStatus.open &&
          j.customerId != AppConstants.currentUserId &&
          j.sellerId != AppConstants.currentUserId &&
          (j.vehicleId == null ? me.delivers : me.vehicleId == j.vehicleId))
        j,
  ];
});
