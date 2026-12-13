import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/app_notification.dart';
import '../../data/repositories/interfaces/notification_repository.dart';
import '../../data/repositories/repository_providers.dart';

class NotificationsController extends AsyncNotifier<List<AppNotification>> {
  NotificationRepository get _repo => ref.read(notificationRepositoryProvider);

  @override
  Future<List<AppNotification>> build() => _repo.fetchNotifications();

  List<AppNotification> get _current => state.asData?.value ?? const [];

  Future<void> push({
    required String title,
    required String body,
    required NotificationType type,
    String? route,
  }) async {
    final n = AppNotification(
      id: 'n${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      type: type,
      createdAt: DateTime.now(),
      route: route,
    );
    await _repo.add(n);
    state = AsyncData([n, ..._current]);
  }

  Future<void> markRead(String id) async {
    await _repo.markRead(id);
    state = AsyncData([
      for (final n in _current) n.id == id ? n.copyWith(isRead: true) : n,
    ]);
  }

  Future<void> markAllRead() async {
    await _repo.markAllRead();
    state = AsyncData([for (final n in _current) n.copyWith(isRead: true)]);
  }
}

final notificationsControllerProvider =
    AsyncNotifierProvider<NotificationsController, List<AppNotification>>(
        NotificationsController.new);

final unreadNotificationCountProvider = Provider<int>((ref) {
  final list = ref.watch(notificationsControllerProvider).asData?.value ?? [];
  return list.where((n) => !n.isRead).length;
});
