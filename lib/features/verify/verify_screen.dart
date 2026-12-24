import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../core/services/image_picker_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/bn_format.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/leave_guard.dart';
import '../../core/widgets/states.dart';
import '../../data/models/verification.dart';
import 'verification_controller.dart';

/// Sends the NID and a selfie, so customers see "যাচাই করা".
class VerifyScreen extends ConsumerWidget {
  const VerifyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(verificationControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('পরিচয় যাচাই')),
      body: value.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(verificationControllerProvider),
        ),
        data: (v) => switch (v.status) {
          VerifyStatus.verified => _Done(v),
          VerifyStatus.pending => _Waiting(v),
          _ => _VerifyForm(
            rejected: v.status == VerifyStatus.rejected ? v : null,
          ),
        },
      ),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done(this.v);
  final Verification v;

  @override
  Widget build(BuildContext context) => EmptyState(
    emoji: '✅',
    title: 'আপনার পরিচয় যাচাই হয়েছে',
    message:
        'আপনার দোকান ও সেবায় "যাচাই করা" চিহ্ন দেখা যাচ্ছে। এনআইডি: ${Bn.digits(v.maskedNid)}',
  );
}

class _Waiting extends StatelessWidget {
  const _Waiting(this.v);
  final Verification v;

  @override
  Widget build(BuildContext context) => EmptyState(
    emoji: '⏳',
    title: 'যাচাই চলছে',
    message: [
      'বাজারুর লোক আপনার কার্ড ও ছবি মিলিয়ে দেখছেন। সাধারণত ১–২ দিন লাগে, হয়ে গেলে জানিয়ে দেব।',
      'এনআইডি: ${Bn.digits(v.maskedNid)}',
      if (v.submittedAt != null) 'পাঠিয়েছেন: ${Bn.dateTime(v.submittedAt!)}',
    ].join('\n'),
  );
}

class _VerifyForm extends ConsumerStatefulWidget {
  const _VerifyForm({this.rejected});
  final Verification? rejected;

  @override
  ConsumerState<_VerifyForm> createState() => _VerifyFormState();
}

class _VerifyFormState extends ConsumerState<_VerifyForm> {
  final _form = GlobalKey<FormState>();
  final _nid = TextEditingController();
  String? _front, _back, _selfie;
  bool _sending = false;

  @override
  void dispose() {
    _nid.dispose();
    super.dispose();
  }

  Future<String?> _pick({required bool selfie}) async {
    final camera =
        selfie ||
        await showModalBottomSheet<bool>(
              context: context,
              builder: (c) => SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.photo_camera_outlined),
                      title: const Text('ক্যামেরা দিয়ে তুলুন'),
                      onTap: () => Navigator.pop(c, true),
                    ),
                    ListTile(
                      leading: const Icon(Icons.photo_library_outlined),
                      title: const Text('গ্যালারি থেকে নিন'),
                      onTap: () => Navigator.pop(c, false),
                    ),
                  ],
                ),
              ),
            ) ==
            true;
    try {
      return await ref
          .read(imagePickerServiceProvider)
          .pickOne(camera: camera, front: selfie);
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
      return null;
    }
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(verificationControllerProvider.notifier)
          .submit(
            nidNumber: _nid.text,
            frontPhoto: _front,
            backPhoto: _back,
            selfie: _selfie,
          );
      if (mounted) {
        showAppSnack(
          context,
          'পাঠানো হয়েছে, যাচাই হলে জানিয়ে দেব',
          kind: SnackKind.success,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return LeaveGuard(
      changed: () =>
          !_sending &&
          (_nid.text.trim().isNotEmpty ||
              _front != null ||
              _back != null ||
              _selfie != null),
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.rejected case final r?) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(Radii.lg),
                ),
                child: Text(
                  'আগের বার যাচাই হয়নি।${r.note.isEmpty ? '' : ' কারণ: ${r.note}'} আবার পাঠান।',
                  style: t.bodyMedium,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'যাচাই করা দোকান ও মিস্ত্রি বেশি কাজ পান',
              style: t.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'জাতীয় পরিচয়পত্রের দুই পাশের ছবি আর আপনার নিজের একটি ছবি দিন। বাজারুর লোক মিলিয়ে দেখে "যাচাই করা" চিহ্ন দেবেন।',
              style: t.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nid,
              keyboardType: TextInputType.number,
              inputFormatters: const [BnDigitsFormatter()],
              decoration: const InputDecoration(
                labelText: 'জাতীয় পরিচয়পত্রের নম্বর',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              validator: (v) => nidError(cleanNid(v ?? '')),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _Slot(
                    label: 'কার্ডের সামনে',
                    icon: Icons.credit_card_rounded,
                    path: _front,
                    onTap: () async {
                      final p = await _pick(selfie: false);
                      if (p != null && mounted) setState(() => _front = p);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Slot(
                    label: 'কার্ডের পেছনে',
                    icon: Icons.flip_rounded,
                    path: _back,
                    onTap: () async {
                      final p = await _pick(selfie: false);
                      if (p != null && mounted) setState(() => _back = p);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Slot(
                    label: 'আপনার ছবি',
                    icon: Icons.face_rounded,
                    path: _selfie,
                    onTap: () async {
                      final p = await _pick(selfie: true);
                      if (p != null && mounted) setState(() => _selfie = p);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'আপনার কার্ড শুধু যাচাইয়ের কাজে লাগবে। গ্রাহক বা অন্য কেউ দেখবেন না।',
                    style: t.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AppButton(
              label: 'যাচাইয়ের জন্য পাঠান',
              icon: Icons.verified_user_rounded,
              loading: _sending,
              onPressed: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.label,
    required this.icon,
    required this.path,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final String? path;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = path;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.lg),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(Radii.lg),
                  border: Border.all(
                    color: p == null ? AppColors.primary : AppColors.success,
                    width: 1.5,
                  ),
                ),
                child: p == null
                    ? Icon(icon, size: 34, color: AppColors.primary)
                    : AppImage(p, fallbackEmoji: '🪪'),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
