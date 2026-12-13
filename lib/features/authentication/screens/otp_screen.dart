import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/repositories/interfaces/auth_repository.dart';
import '../auth_controller.dart';
import '../widgets.dart';
import 'phone_entry_screen.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.phone, required this.purpose});
  final String phone;
  final OtpPurpose purpose;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _otp = TextEditingController();
  final _focus = FocusNode();
  bool _loading = false;
  String? _error;
  int _seconds = 60;
  Timer? _timer;

  bool get _isRegister => widget.purpose == OtpPurpose.register;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_seconds <= 1) t.cancel();
      setState(() => _seconds--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otp.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = Bn.toLatinDigits(_otp.text);
    if (code.length != 6) {
      setState(() => _error = '৬ সংখ্যার OTP কোড দিন');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).verifyOtp(widget.phone, code);
      if (!mounted) return;
      showAppSnack(context, 'মোবাইল নম্বর যাচাই সম্পন্ন হয়েছে',
          kind: SnackKind.success);
      context.pushReplacement(
          '/set-password?phone=${widget.phone}&purpose=${_isRegister ? 'register' : 'reset'}');
    } catch (e) {
      if (mounted) setState(() => _error = ErrorMapper.toBangla(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    try {
      await ref
          .read(authControllerProvider.notifier)
          .requestOtp(widget.phone, widget.purpose);
      if (!mounted) return;
      _startTimer();
      showAppSnack(context, 'নতুন OTP পাঠানো হয়েছে', kind: SnackKind.success);
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'OTP যাচাই করুন',
      subtitle: '${Bn.digits(widget.phone)} নম্বরে পাঠানো ৬ সংখ্যার কোডটি লিখুন',
      children: [
        AuthSteps(
          current: 1,
          labels: _isRegister
              ? const ['মোবাইল নম্বর', 'OTP যাচাই', 'নাম ও পাসওয়ার্ড']
              : const ['মোবাইল নম্বর', 'OTP যাচাই', 'নতুন পাসওয়ার্ড'],
        ),
        const SizedBox(height: 28),
        _OtpBoxes(
          controller: _otp,
          focusNode: _focus,
          hasError: _error != null,
          onCompleted: (_) => _verify(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!,
              style: const TextStyle(color: AppColors.error, fontSize: 13)),
        ],
        const SizedBox(height: 20),
        Center(
          child: _seconds > 0
              ? Text('${Bn.digits(_seconds)} সেকেন্ড পর আবার কোড পাঠাতে পারবেন',
                  style: Theme.of(context).textTheme.bodySmall)
              : TextButton.icon(
                  onPressed: _resend,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('আবার কোড পাঠান'),
                ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: AppButton(
            label: 'যাচাই করুন',
            icon: Icons.verified_user_outlined,
            loading: _loading,
            onPressed: _verify,
          ),
        ),
        const SizedBox(height: 20),
        const DemoNotice(
          text: 'ডেমো সংস্করণ: কোনো SMS পাঠানো হয় না। '
              'পরীক্ষার জন্য OTP কোড ১২৩৪৫৬ ব্যবহার করুন।',
        ),
      ],
    );
  }
}

/// Six visual boxes backed by one hidden text field.
class _OtpBoxes extends StatefulWidget {
  const _OtpBoxes({
    required this.controller,
    required this.focusNode,
    required this.hasError,
    required this.onCompleted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasError;
  final ValueChanged<String> onCompleted;

  @override
  State<_OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<_OtpBoxes> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
    widget.focusNode.addListener(_rebuild);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.focusNode.requestFocus();
    });
  }

  void _rebuild() => setState(() {});

  void _onChange() {
    setState(() {});
    if (widget.controller.text.length == 6) {
      widget.onCompleted(widget.controller.text);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    widget.focusNode.removeListener(_rebuild);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    return Semantics(
      label: 'OTP কোড',
      textField: true,
      child: GestureDetector(
        onTap: () => widget.focusNode.requestFocus(),
        child: Stack(
          children: [
            Row(
              children: List.generate(6, (i) {
                final filled = i < text.length;
                final active =
                    widget.focusNode.hasFocus && i == text.length.clamp(0, 5);
                final color = widget.hasError
                    ? AppColors.error
                    : active
                        ? AppColors.primary
                        : AppColors.border;
                return Expanded(
                  child: Container(
                    height: 56,
                    margin: EdgeInsets.only(right: i == 5 ? 0 : 8),
                    decoration: BoxDecoration(
                      color: filled ? AppColors.primaryLight : AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: color, width: active ? 2 : 1.2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      filled ? Bn.digits(text[i]) : '',
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                  ),
                );
              }),
            ),
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  showCursor: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯]')),
                    LengthLimitingTextInputFormatter(6),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
