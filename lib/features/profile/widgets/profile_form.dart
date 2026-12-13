import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/services/image_picker_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/app_user.dart';
import '../../../data/models/location_info.dart';
import '../../authentication/auth_controller.dart';
import '../../location/widgets/location_picker_sheet.dart';

/// Editable profile fields shared by profile setup and edit profile.
class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({
    super.key,
    required this.user,
    required this.submitLabel,
    required this.onSaved,
  });

  final AppUser user;
  final String submitLabel;
  final VoidCallback onSaved;

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _address = TextEditingController(text: widget.user.address);
  late String? _avatar = widget.user.avatarUrl;
  late LocationInfo? _location = widget.user.location;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final camera = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('গ্যালারি থেকে নিন'),
              onTap: () => Navigator.pop(ctx, false),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('ক্যামেরা দিয়ে তুলুন'),
              onTap: () => Navigator.pop(ctx, true),
            ),
            if (_avatar != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.error),
                title: const Text('ছবি মুছে ফেলুন'),
                onTap: () {
                  setState(() => _avatar = null);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (camera == null) return;
    try {
      final path = await ImagePickerService().pickOne(camera: camera);
      if (path != null) setState(() => _avatar = path);
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  Future<void> _pickLocation() async {
    final info = await showLocationPicker(context,
        applyToApp: false, initial: _location, title: 'আপনার এলাকা');
    if (info != null) setState(() => _location = info);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final updated = AppUser(
        id: widget.user.id,
        name: _name.text.trim(),
        phone: widget.user.phone,
        avatarUrl: _avatar,
        address: _address.text.trim(),
        location: _location,
        joinedAt: widget.user.joinedAt,
      );
      await ref.read(authControllerProvider.notifier).updateProfile(updated);
      if (!mounted) return;
      showAppSnack(context, 'প্রোফাইল সংরক্ষণ হয়েছে', kind: SnackKind.success);
      widget.onSaved();
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Stack(
                children: [
                  AppAvatar(url: _avatar, size: 108, name: _name.text),
                  Positioned(
                    right: 2,
                    bottom: 2,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: const BoxDecoration(
                          color: AppColors.primary, shape: BoxShape.circle),
                      child: const Icon(Icons.photo_camera_rounded,
                          size: 18, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton(
                onPressed: _pickAvatar, child: const Text('প্রোফাইল ছবি দিন')),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'পূর্ণ নাম',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (v) => Validators.required(v, 'নাম'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            initialValue: Bn.digits(widget.user.phone),
            enabled: false,
            decoration: const InputDecoration(
              labelText: 'মোবাইল নম্বর (যাচাইকৃত)',
              prefixIcon: Icon(Icons.verified_rounded, color: AppColors.success),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _address,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'ঠিকানা',
              hintText: 'বাড়ি, রাস্তা, গ্রাম/মহল্লা',
              prefixIcon: Icon(Icons.home_outlined),
            ),
          ),
          const SizedBox(height: 14),
          InkWell(
            borderRadius: BorderRadius.circular(Radii.md),
            onTap: _pickLocation,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'এলাকা / লোকেশন',
                prefixIcon: Icon(Icons.location_on_outlined),
                suffixIcon: Icon(Icons.chevron_right_rounded),
              ),
              child: Text(
                _location?.fullLabel ?? 'এলাকা নির্বাচন করুন',
                style: TextStyle(
                  color: _location == null ? AppColors.textSubtle : AppColors.text,
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          AppButton(
            label: widget.submitLabel,
            icon: Icons.check_rounded,
            loading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
