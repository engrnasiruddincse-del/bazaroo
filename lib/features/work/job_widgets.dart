import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/rating_form.dart';
import '../../data/models/job.dart';
import '../../data/repositories/repository_providers.dart';
import '../orders/widgets/order_steps.dart';
import '../products/widgets/product_actions.dart';
import 'jobs_controller.dart';

/// Runs [action] and shows any failure in Bangla.
Future<void> tryJob(
    BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } catch (e) {
    if (context.mounted) {
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }
}

/// A point, or the written address when there is none, as Google Maps reads it.
String mapsPlace(String name, LatLng? at) =>
    at == null ? name : '${at.latitude},${at.longitude}';

/// Opens the way to a place in Google Maps or the browser.
Future<void> openDirections(String name, LatLng? at) => openLink(Uri.https(
    'www.google.com', '/maps/dir/',
    {'api': '1', 'destination': mapsPlace(name, at)}));

Future<void> openLink(Uri uri) async {
  final bool opened;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    throw AppFailure('অ্যাপটি খোলা যায়নি।', cause: e);
  }
  if (!opened) throw const AppFailure('অ্যাপটি খোলা যায়নি।');
}

/// One of the user's trips in a list.
class TripTile extends StatelessWidget {
  const TripTile({super.key, required this.job});
  final Job job;

  @override
  Widget build(BuildContext context) => SurfaceCard(
        padding: EdgeInsets.zero,
        onTap: () => context.push('/trip/${job.id}'),
        child: ListTile(
          title: Text('${job.title}: ${job.dropoff}'),
          subtitle: Text(jobHeadline(job)),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      );
}

/// "From" above "to", joined by a line.
class RouteLines extends StatelessWidget {
  const RouteLines({super.key, required this.from, required this.to});
  final String from;
  final String to;

  @override
  Widget build(BuildContext context) => Column(children: [
        _row(context, Icons.trip_origin_rounded, AppColors.primary, from),
        const SizedBox(height: 6),
        _row(context, Icons.location_on_rounded, AppColors.error, to),
      ]);

  Widget _row(BuildContext context, IconData icon, Color color, String text) =>
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      );
}

/// Where a delivery or trip stands, for the buyer, seller or passenger.
class JobTracker extends ConsumerWidget {
  const JobTracker({super.key, required this.job});
  final Job job;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final hasWorker = job.workerName.isNotEmpty;
    final demo = ref.watch(appConfigProvider).isDemo &&
        job.workerId != AppConstants.currentUserId &&
        job.status.next != null &&
        !job.openForOffers;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(jobHeadline(job), style: t.titleMedium),
          if (job.status == JobStatus.open)
            Text('কেউ কাজটি নিলে তাঁর নাম ও ফোন নম্বর এখানে আসবে।',
                style: t.bodySmall),
          if (job.status != JobStatus.cancelled) ...[
            const SizedBox(height: 14),
            StepsRow(
              step: job.status.step,
              labels: job.isDelivery
                  ? const ['রাইডার পেয়েছি', 'পণ্য নিয়েছেন', 'পৌঁছে গেছে']
                  : const ['চালক পেয়েছি', 'যাত্রা শুরু', 'যাত্রা শেষ'],
              icons: [
                Icons.person_rounded,
                job.isDelivery
                    ? Icons.inventory_2_rounded
                    : Icons.directions_car_rounded,
                Icons.flag_rounded,
              ],
            ),
          ],
          if (hasWorker && job.status.isActive) ...[
            const Divider(height: 24),
            Row(
              children: [
                AppAvatar(
                    url: job.workerPhoto, name: job.workerName, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(job.workerName, style: t.titleSmall),
                      Text(
                          job.workerRating == null
                              ? job.isDelivery
                                  ? 'নতুন রাইডার'
                                  : 'নতুন চালক'
                              : '⭐ ${Bn.number(job.workerRating!)}',
                          style: t.bodySmall),
                      Text(Bn.digits(job.workerPhone), style: t.bodySmall),
                    ],
                  ),
                ),
                IconButton.filled(
                  tooltip: 'কল করুন',
                  onPressed: () =>
                      openDialer(context, job.workerName, job.workerPhone),
                  icon: const Icon(Icons.call_rounded),
                ),
              ],
            ),
            if (job.workerPlate.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    border: Border.all(color: AppColors.text, width: 1.5),
                    borderRadius: BorderRadius.circular(8)),
                child: Text(Bn.digits(job.workerPlate), style: t.titleMedium),
              ),
            ],
          ],
          if (job.status == JobStatus.done &&
              job.customerId == AppConstants.currentUserId) ...[
            const Divider(height: 24),
            _RateWorker(job: job),
          ],
          if (demo)
            TextButton(
              onPressed: () => tryJob(
                  context,
                  () =>
                      ref.read(jobsControllerProvider.notifier).demoStep(job)),
              child: const Text('ডেমো: পরের ধাপ দেখুন'),
            ),
        ],
      ),
    );
  }
}

/// Stars for the rider or driver, once, after the work is done.
class _RateWorker extends ConsumerWidget {
  const _RateWorker({required this.job});
  final Job job;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RatingForm(
        question: '${job.workerName} কেমন ছিলেন?',
        rating: job.rating,
        review: job.review,
        onSend: (stars, review) => tryJob(
            context,
            () => ref
                .read(jobsControllerProvider.notifier)
                .rate(job, stars, review)),
      );
}
