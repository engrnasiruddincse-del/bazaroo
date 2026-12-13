import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/repositories/interfaces/auth_repository.dart';
import '../auth_controller.dart';
import '../widgets.dart';
import 'phone_entry_screen.dart';

/// Registration step 3 (name + password) or password reset.
class SetPasswordScreen extends ConsumerStatefulWidget {
  const SetPasswordScreen({super.key, required this.phone, required this.purpose});
  final String phone;
  final OtpPurpose purpose;

  @override
  ConsumerState<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends ConsumerState<SetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;

  bool get _isRegister => widget.purpose == OtpPurpose.register;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final auth = ref.read(authControllerProvider.notifier);
    try {
      if (_isRegister) {
        await auth.register(widget.phone, _name.text, _password.text);
        if (!mounted) return;
        showAppSnack(context, 'অ্যাকাউন্ট তৈরি হয়েছে! এবার প্রোফাইল সাজিয়ে নিন।',
            kind: SnackKind.success);
        context.go('/profile-setup');
      } else {
        await auth.resetPassword(widget.phone, _password.text);
        if (!mounted) return;
        showAppSnack(context, 'নতুন পাসওয়ার্ড সেট হয়েছে। এবার প্রবেশ করুন।',
            kind: SnackKind.success);
        context.go('/login');
      }
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: _isRegister ? 'নাম ও পাসওয়ার্ড দিন' : 'নতুন পাসওয়ার্ড দিন',
      subtitle: _isRegister
          ? 'পরবর্তীতে এই মোবাইল নম্বর ও পাসওয়ার্ড দিয়ে প্রবেশ করবেন।'
          : 'কমপক্ষে ৬ অক্ষরের একটি নতুন পাসওয়ার্ড দিন।',
      children: [
        AuthSteps(
          current: 2,
          labels: _isRegister
              ? const ['মোবাইল নম্বর', 'OTP যাচাই', 'নাম ও পাসওয়ার্ড']
              : const ['মোবাইল নম্বর', 'OTP যাচাই', 'নতুন পাসওয়ার্ড'],
        ),
        const SizedBox(height: 24),
        Form(
          key: _form,
          child: Column(
            children: [
              if (_isRegister) ...[
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'আপনার পূর্ণ নাম',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) => Validators.required(v, 'নাম'),
                ),
                const SizedBox(height: 14),
              ],
              PasswordField(
                controller: _password,
                label: _isRegister ? 'পাসওয়ার্ড' : 'নতুন পাসওয়ার্ড',
                validator: validateNewPassword,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 14),
              PasswordField(
                controller: _confirm,
                label: 'পাসওয়ার্ড আবার লিখুন',
                textInputAction: TextInputAction.done,
                validator: (v) =>
                    v != _password.text ? 'দুটি পাসওয়ার্ড মিলছে না' : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: AppButton(
            label: _isRegister ? 'অ্যাকাউন্ট তৈরি করুন' : 'পাসওয়ার্ড সংরক্ষণ করুন',
            icon: Icons.check_circle_outline_rounded,
            loading: _loading,
            onPressed: _submit,
          ),
        ),
      ],
    );
  }
}
