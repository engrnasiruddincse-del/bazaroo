import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/repositories/interfaces/auth_repository.dart';
import '../../legal/legal_screen.dart';
import '../auth_controller.dart';
import '../widgets.dart';

/// Step 1 of registration / password reset: enter mobile number → OTP.
class PhoneEntryScreen extends ConsumerStatefulWidget {
  const PhoneEntryScreen({super.key, required this.purpose});
  final OtpPurpose purpose;

  @override
  ConsumerState<PhoneEntryScreen> createState() => _PhoneEntryScreenState();
}

class _PhoneEntryScreenState extends ConsumerState<PhoneEntryScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  bool _loading = false;

  bool get _isRegister => widget.purpose == OtpPurpose.register;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final phone = normalizedPhone(_phone);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .requestOtp(phone, widget.purpose);
      if (!mounted) return;
      showAppSnack(context, 'আপনার নম্বরে OTP পাঠানো হয়েছে',
          kind: SnackKind.success);
      context.push(
          '/otp?phone=$phone&purpose=${_isRegister ? 'register' : 'reset'}');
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
      title: _isRegister ? 'নতুন অ্যাকাউন্ট তৈরি' : 'পাসওয়ার্ড পুনরুদ্ধার',
      subtitle: _isRegister
          ? 'আপনার মোবাইল নম্বর দিন। নম্বর যাচাইয়ের জন্য একটি OTP কোড পাঠানো হবে।'
          : 'অ্যাকাউন্টের মোবাইল নম্বর দিন। নতুন পাসওয়ার্ড দিতে OTP কোড পাঠানো হবে।',
      children: [
        _Steps(current: 0, isRegister: _isRegister),
        const SizedBox(height: 24),
        Form(key: _form, child: PhoneField(controller: _phone)),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: AppButton(
            label: 'OTP পাঠান',
            icon: Icons.sms_outlined,
            loading: _loading,
            onPressed: _sendOtp,
          ),
        ),
        if (_isRegister) ...[
          const SizedBox(height: 14),
          const Center(child: LegalConsent()),
          Center(
            child: TextButton(
              onPressed: () => context.go('/login'),
              child: const Text('আগেই অ্যাকাউন্ট আছে? প্রবেশ করুন'),
            ),
          ),
        ],
      ],
    );
  }
}

/// 3-step progress for registration: নম্বর → OTP → পাসওয়ার্ড.
class _Steps extends StatelessWidget {
  const _Steps({required this.current, required this.isRegister});
  final int current;
  final bool isRegister;

  @override
  Widget build(BuildContext context) => AuthSteps(
        current: current,
        labels: isRegister
            ? const ['মোবাইল নম্বর', 'OTP যাচাই', 'নাম ও পাসওয়ার্ড']
            : const ['মোবাইল নম্বর', 'OTP যাচাই', 'নতুন পাসওয়ার্ড'],
      );
}

class AuthSteps extends StatelessWidget {
  const AuthSteps({super.key, required this.current, required this.labels});
  final int current;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 5,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: i <= current ? primary : const Color(0xFFE3E6E1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: i == current ? FontWeight.w700 : FontWeight.w500,
                    color: i <= current ? primary : const Color(0xFF8C9799),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
