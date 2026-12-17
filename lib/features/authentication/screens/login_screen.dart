import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_storage.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/repositories/repository_providers.dart';
import '../auth_controller.dart';
import '../widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.next});

  /// Where the person was going when asked to sign in.
  final String? next;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(normalizedPhone(_phone), _password.text);
      if (!mounted) return;
      showAppSnack(context, 'সফলভাবে প্রবেশ করেছেন', kind: SnackKind.success);
      if (!context.canPop()) {
        _enter();
      } else if (widget.next case final next?) {
        context.pushReplacement(next);
      } else {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _enter() {
    final seen = ref
        .read(localStorageProvider)
        .getBool(LocalStorage.kLocationPromptSeen);
    context.go(seen ? '/home' : '/location-permission');
  }

  Future<void> _lookAround() async {
    await ref.read(localStorageProvider).setBool(LocalStorage.kGuest, true);
    if (mounted) _enter();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: context.canPop(),
      title: 'স্বাগতম! 👋',
      subtitle: 'মোবাইল নম্বর ও পাসওয়ার্ড দিয়ে প্রবেশ করুন',
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              children: [
                PhoneField(controller: _phone),
                const SizedBox(height: 14),
                PasswordField(
                  controller: _password,
                  textInputAction: TextInputAction.done,
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => context.push('/forgot-password'),
            child: const Text('পাসওয়ার্ড ভুলে গেছেন?'),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: AppButton(
            label: 'প্রবেশ করুন',
            icon: Icons.login_rounded,
            loading: _loading,
            onPressed: _submit,
          ),
        ),
        const SizedBox(height: 24),
        const Row(children: [
          Expanded(child: Divider()),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text('অ্যাকাউন্ট নেই?'),
          ),
          Expanded(child: Divider()),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: AppButton(
            label: 'নতুন অ্যাকাউন্ট তৈরি করুন',
            icon: Icons.person_add_alt_1_rounded,
            outlined: true,
            onPressed: () => context.push('/register'),
          ),
        ),
        if (!context.canPop())
          Center(
            child: TextButton(
              onPressed: _lookAround,
              child: const Text('অ্যাকাউন্ট ছাড়া ঘুরে দেখুন'),
            ),
          ),
        const SizedBox(height: 24),
        const DemoNotice(
          text: 'ডেমো সংস্করণ: পরীক্ষার জন্য মোবাইল ০১৭০০০০০০০০ এবং '
              'পাসওয়ার্ড ১২৩৪৫৬ দিয়ে প্রবেশ করতে পারেন। '
              'নতুন অ্যাকাউন্টের OTP সবসময় ১২৩৪৫৬।',
        ),
      ],
    );
  }
}
