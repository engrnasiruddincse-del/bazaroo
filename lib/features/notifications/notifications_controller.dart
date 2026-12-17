import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/local_storage.dart';
import '../../data/models/app_notification.dart';
import '../../data/repositories/interfaces/notification_repository.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';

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

/// The notification switch in settings. Off hides the unread count; the list
/// itself keeps everything.
class NotificationsEnabled extends Notifier<bool> {
  @override
  bool build() => ref
      .watch(localStorageProvider)
      .getBool(LocalStorage.kNotificationsEnabled, fallback: true);

  Future<void> set(bool on) async {
    state = on;
    await ref
        .read(localStorageProvider)
        .setBool(LocalStorage.kNotificationsEnabled, on);
  }
}

final notificationsEnabledProvider =
    NotifierProvider<NotificationsEnabled, bool>(NotificationsEnabled.new);

final unreadNotificationCountProvider = Provider<int>((ref) {
  if (!ref.watch(signedInProvider) || !ref.watch(notificationsEnabledProvider)) {
    return 0;
  }
  final list = ref.watch(notificationsControllerProvider).asData?.value ?? [];
  return list.where((n) => !n.isRead).length;
});
