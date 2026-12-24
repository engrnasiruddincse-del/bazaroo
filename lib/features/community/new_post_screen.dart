import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../core/services/image_picker_service.dart';
import '../../core/utils/bn_format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/leave_guard.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/voice_input.dart';
import '../../data/models/post.dart';
import '../products/products_controller.dart';
import 'community_controller.dart';

class NewPostScreen extends ConsumerStatefulWidget {
  const NewPostScreen(
      {super.key, this.type = PostType.general, this.pickPhoto = false, this.text = ''});
  final PostType type;

  /// Opens the gallery straight away.
  final bool pickPhoto;

  /// Already written when the page opens.
  final String text;

  @override
  ConsumerState<NewPostScreen> createState() => _NewPostScreenState();
}

class _NewPostScreenState extends ConsumerState<NewPostScreen> {
  late final _text = TextEditingController(text: widget.text);
  late PostType _type = widget.type;
  String _image = '';

  /// Typed text, a photo or a linked product would be lost on leaving.
  bool _changed() =>
      !_sending &&
      (_text.text.trim() != widget.text.trim() ||
          _image.isNotEmpty ||
          _productId != null);
  String? _productId;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    if (widget.pickPhoto) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _pick(camera: false));
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool camera}) async {
    try {
      final path = await ImagePickerService().pickOne(camera: camera);
      if (path != null && mounted) setState(() => _image = path);
    } catch (e) {
      if (mounted) {
        showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
      }
    }
  }

  Future<void> _publish() async {
    if (_text.text.trim().isEmpty) {
      showAppSnack(context, 'কিছু লিখুন', kind: SnackKind.error);
      return;
    }
    setState(() => _sending = true);
    try {
      await ref.read(communityControllerProvider.notifier).publish(
          text: _text.text, type: _type, image: _image, productId: _productId);
      if (!mounted) return;
      showAppSnack(context, 'পোস্ট হয়েছে', kind: SnackKind.success);
      context.go('/community');
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mine = ref.watch(myProductsProvider).where((p) => p.isActive);
    return LeaveGuard(
      changed: _changed,
      child: Scaffold(
      appBar: AppBar(title: const Text('নতুন পোস্ট')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final type in PostType.values)
                ChoiceChip(
                  label: Text(type.label),
                  selected: _type == type,
                  onSelected: (_) => setState(() => _type = type),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            minLines: 5,
            maxLines: 12,
            maxLength: 1000,
            buildCounter: bnCounter,
            decoration: InputDecoration(
              hintText: switch (_type) {
                PostType.need => 'কী লাগবে, কতটুকু এবং কোথায় লিখুন',
                PostType.question => 'আপনার প্রশ্ন লিখুন',
                PostType.advice => 'আপনার অভিজ্ঞতা বা পরামর্শ লিখুন',
                PostType.general => 'কী ভাবছেন?',
              },
            ),
          ),
          Material(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(Radii.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(Radii.md),
              onTap: () async {
                final text = await showVoiceInput(context, dictation: true);
                if (text != null && text.isNotEmpty && mounted) {
                  appendSpoken(_text, text);
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.mic_rounded, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('লিখতে কষ্ট? বলুন, লেখা হয়ে যাবে',
                          style: Theme.of(context).textTheme.titleSmall),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_image.isNotEmpty) ...[
            AppImage(_image,
                width: double.infinity,
                height: 200,
                borderRadius: BorderRadius.circular(Radii.md)),
            TextButton(
              onPressed: () => setState(() => _image = ''),
              child: const Text('ছবি সরান'),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _pick(camera: true),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('ক্যামেরা'),
              ),
              OutlinedButton.icon(
                onPressed: () => _pick(camera: false),
                icon: const Icon(Icons.photo_outlined),
                label: const Text('গ্যালারি'),
              ),
            ],
          ),
          if (mine.isNotEmpty) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              initialValue: _productId,
              isExpanded: true,
              decoration: const InputDecoration(
                  labelText: 'আপনার পণ্য যুক্ত করুন (ঐচ্ছিক)'),
              items: [
                const DropdownMenuItem(value: null, child: Text('কোনোটি নয়')),
                for (final p in mine)
                  DropdownMenuItem(
                      value: p.id,
                      child: Text(p.name, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _productId = v),
            ),
          ],
          const SizedBox(height: 20),
          AppButton(
            label: 'পোস্ট করুন',
            icon: Icons.send_rounded,
            loading: _sending,
            onPressed: _publish,
          ),
        ],
      ),
    ),
    );
  }
}
