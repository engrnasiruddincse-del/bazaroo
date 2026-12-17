import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app_root.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/order.dart';
import '../../orders/orders_controller.dart';
import '../auth_controller.dart';
import '../widgets.dart';

/// Permanently removes the account after the password is confirmed.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _working = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await showConfirmDialog(
      context,
      title: 'অ্যাকাউন্ট মুছে ফেলবেন?',
      message: 'সব তথ্য চিরতরে মুছে যাবে। আর ফিরিয়ে আনা যাবে না।',
      confirmLabel: 'হ্যাঁ, মুছে ফেলুন',
      destructive: true,
      icon: Icons.delete_forever_rounded,
    );
    if (!ok || !mounted) return;
    setState(() => _working = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .deleteAccount(_password.text);
      if (mounted) AppRoot.restart(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _working = false);
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final open = [
      ...?ref.watch(purchasesProvider).asData?.value,
      ...?ref.watch(salesProvider).asData?.value,
    ].where((o) => o.status.isOpen).length;
    return Scaffold(
      appBar: AppBar(title: const Text('অ্যাকাউন্ট মুছে ফেলুন')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('যা যা মুছে যাবে', style: t.titleMedium),
                const SizedBox(height: 8),
                for (final line in const [
                  'আপনার নাম, নম্বর, ঠিকানা ও ছবি',
                  'আপনার পণ্য, দোকান, সেবা ও পোস্ট',
                  'অর্ডার, বুকিং, যাত্রা ও আয়ের হিসাব',
                  'মেসেজ, কার্ট ও পছন্দের তালিকা',
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.remove_circle_outline_rounded,
                            size: 20, color: AppColors.error),
                        const SizedBox(width: 8),
                        Expanded(child: Text(line, style: t.bodyMedium)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (open > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.secondaryLight,
                borderRadius: BorderRadius.circular(Radii.md),
              ),
              child: Text(
                'আপনার ${Bn.digits(open)}টি অর্ডার এখনো চলছে। আগে সেগুলো শেষ বা বাতিল করলে ভালো, নইলে অন্য পক্ষ অপেক্ষায় থাকবেন।',
                style: t.bodyMedium,
              ),
            ),
          ],
          const SizedBox(height: 18),
          Form(
            key: _form,
            child: PasswordField(
                controller: _password, label: 'নিশ্চিত করতে পাসওয়ার্ড দিন'),
          ),
          const SizedBox(height: 18),
          AppButton(
            label: 'অ্যাকাউন্ট মুছে ফেলুন',
            icon: Icons.delete_forever_rounded,
            color: AppColors.error,
            loading: _working,
            onPressed: _delete,
          ),
        ],
      ),
    );
  }
}
