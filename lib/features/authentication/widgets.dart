import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/bazaroo_logo.dart';

/// Shared scaffold for authentication pages.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.showBack = true,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: showBack
          ? AppBar(backgroundColor: AppColors.surface)
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!showBack) const SizedBox(height: 24),
              const BazarooLogo(size: 44),
              const SizedBox(height: 28),
              Text(title, style: t.headlineSmall),
              const SizedBox(height: 6),
              Text(subtitle,
                  style: t.bodyMedium?.copyWith(color: AppColors.textMuted)),
              const SizedBox(height: 28),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class PhoneField extends StatelessWidget {
  const PhoneField({super.key, required this.controller, this.enabled = true});
  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.phone,
      autofillHints: const [AutofillHints.telephoneNumber],
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯+]')),
        LengthLimitingTextInputFormatter(14),
      ],
      decoration: const InputDecoration(
        labelText: 'মোবাইল নম্বর',
        hintText: '০১XXXXXXXXX',
        prefixIcon: Icon(Icons.phone_android_rounded),
        prefixText: '+৮৮  ',
      ),
      validator: Validators.phone,
    );
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'পাসওয়ার্ড',
    this.validator,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      textInputAction: widget.textInputAction,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          tooltip: _obscure ? 'পাসওয়ার্ড দেখুন' : 'পাসওয়ার্ড লুকান',
          icon: Icon(_obscure
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
      validator: widget.validator ??
          (v) => (v == null || v.isEmpty) ? 'পাসওয়ার্ড দিন' : null,
    );
  }
}

String? validateNewPassword(String? v) {
  if (v == null || v.isEmpty) return 'পাসওয়ার্ড দিন';
  if (v.length < 6) return 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে';
  return null;
}

/// Clearly marked demo-only hint.
class DemoNotice extends StatelessWidget {
  const DemoNotice({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.secondaryLight,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.science_outlined,
              color: AppColors.secondaryDark, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    color: Color(0xFF7A4A00), fontSize: 13, height: 1.45)),
          ),
        ],
      ),
    );
  }
}

String normalizedPhone(TextEditingController c) =>
    Validators.normalizePhone(c.text);
