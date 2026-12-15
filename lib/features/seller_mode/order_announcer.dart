import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/speech_output.dart';
import '../../core/storage/local_storage.dart';
import '../../core/utils/bn_format.dart';
import '../../data/models/order.dart';
import '../../data/models/service.dart';
import '../../data/repositories/repository_providers.dart';
import '../orders/orders_controller.dart';
import '../orders/widgets/order_steps.dart';
import '../services/services_controller.dart';

/// On/off switch for reading new orders aloud.
class ReadOrdersSetting extends Notifier<bool> {
  @override
  bool build() => ref
      .watch(localStorageProvider)
      .getBool(LocalStorage.kReadOrders, fallback: true);

  Future<void> set(bool on) async {
    state = on;
    await ref.read(localStorageProvider).setBool(LocalStorage.kReadOrders, on);
    if (!on) await ref.read(speechOutputProvider).stop();
  }
}

final readOrdersProvider =
    NotifierProvider<ReadOrdersSetting, bool>(ReadOrdersSetting.new);

/// Reads each new order or booking aloud once, while the app is open.
/// Watched by the main shell.
final orderAnnouncerProvider = Provider<void>((ref) {
  final storage = ref.watch(localStorageProvider);

  Future<void> announce(Map<String, String> waiting) async {
    final known = storage.getStringList(LocalStorage.kAnnouncedOrders).toSet();
    final fresh = waiting.keys.where((id) => !known.contains(id)).toList();
    if (fresh.isEmpty) return;
    await storage
        .setStringList(LocalStorage.kAnnouncedOrders, [...known, ...fresh]);
    if (!ref.read(readOrdersProvider)) return;
    try {
      await ref
          .read(speechOutputProvider)
          .speak(fresh.map((id) => waiting[id]).join(' '), interrupt: false);
    } catch (_) {
      // No Bangla voice on this phone; the "শুনুন" button explains that.
    }
  }

  ref.listen(salesProvider, fireImmediately: true, (_, next) {
    announce({
      for (final o in next.asData?.value ?? const <Order>[])
        if (o.status == OrderStatus.pending) o.id: orderSpeech(o),
    });
  });
  ref.listen(bookingsControllerProvider, fireImmediately: true, (_, next) {
    announce({
      for (final b in next.asData?.value ?? const <Booking>[])
        if (b.businessOwnerId == AppConstants.currentUserId &&
            b.status == BookingStatus.requested)
          b.id: 'নতুন ${b.kind == BusinessKind.shop ? 'অর্ডার' : 'বুকিং'} '
              'এসেছে। ${b.customerName}, '
              '${b.lines.map((l) => l.name).join(', ')}। '
              'মোট ${Bn.number(b.total)} টাকা।',
    });
  });
});
