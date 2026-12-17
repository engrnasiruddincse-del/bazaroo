import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/states.dart';
import '../services_controller.dart';
import '../widgets/business_card.dart';

/// The user's own shops and services.
class MyBusinessesScreen extends ConsumerWidget {
  const MyBusinessesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void add() => context.push('/add-business');
    final mine = ref.watch(myBusinessesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('আমার দোকান ও সেবা')),
      body: ref.watch(businessesControllerProvider).when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(businessesControllerProvider)),
            data: (_) => mine.isEmpty
                ? EmptyState(
                    emoji: '🏪',
                    title: 'এখনো কিছু যোগ করেননি',
                    message:
                        'দোকান, ঘরে তৈরি কেক, ধান কাটা, মিস্ত্রির কাজ, যা পারেন যোগ করুন।',
                    actions: [
                      FilledButton(
                          onPressed: add, child: const Text('যোগ করুন')),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final b in mine)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: BusinessCard(business: b),
                        ),
                      OutlinedButton.icon(
                        onPressed: add,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('আরেকটি যোগ করুন'),
                      ),
                    ],
                  ),
          ),
    );
  }
}

