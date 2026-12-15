import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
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
        job.status.next != null;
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(job.workerName, style: t.titleSmall),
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
