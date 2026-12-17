import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../auth_controller.dart';
import '../widgets.dart';

/// New password for someone who is signed in and knows the current one.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _again = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .changePassword(_current.text, _new.text);
      if (!mounted) return;
      showAppSnack(context, 'পাসওয়ার্ড বদলানো হয়েছে',
          kind: SnackKind.success);
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('পাসওয়ার্ড বদলান')),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              PasswordField(
                controller: _current,
                label: 'এখনকার পাসওয়ার্ড',
                textInputAction: TextInputAction.next,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.push('/forgot-password'),
                  child: const Text('পাসওয়ার্ড ভুলে গেছেন?'),
                ),
              ),
              const SizedBox(height: 6),
              PasswordField(
                controller: _new,
                label: 'নতুন পাসওয়ার্ড',
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    validateNewPassword(v) ??
                    (v == _current.text
                        ? 'আগেরটির থেকে আলাদা পাসওয়ার্ড দিন'
                        : null),
              ),
              const SizedBox(height: 14),
              PasswordField(
                controller: _again,
                label: 'নতুন পাসওয়ার্ড আবার লিখুন',
                textInputAction: TextInputAction.done,
                validator: (v) =>
                    v != _new.text ? 'দুটি পাসওয়ার্ড মিলছে না' : null,
              ),
              const SizedBox(height: 22),
              AppButton(
                label: 'পাসওয়ার্ড বদলান',
                icon: Icons.check_rounded,
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      );
}
