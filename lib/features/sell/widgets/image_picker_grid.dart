import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/app_image.dart';

/// Horizontal list of picked images with add/remove.
class ImagePickerGrid extends StatelessWidget {
  const ImagePickerGrid({
    super.key,
    required this.images,
    required this.onAddGallery,
    required this.onAddCamera,
    required this.onRemove,
    this.max = AppConstants.maxPhotos,
    this.hasCover = true,
  });

  final List<String> images;
  final VoidCallback onAddGallery;
  final VoidCallback onAddCamera;
  final ValueChanged<int> onRemove;
  final int max;

  /// The first photo is shown as the cover; false for a plain gallery.
  final bool hasCover;

  @override
  Widget build(BuildContext context) {
    final canAdd = images.length < max;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 108,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              if (canAdd) ...[
                _AddTile(
                    icon: Icons.photo_camera_outlined,
                    label: 'ক্যামেরা',
                    onTap: onAddCamera),
                const SizedBox(width: 10),
                _AddTile(
                    icon: Icons.photo_library_outlined,
                    label: 'গ্যালারি',
                    onTap: onAddGallery),
                const SizedBox(width: 10),
              ],
              for (var i = 0; i < images.length; i++) ...[
                _Preview(
                  path: images[i],
                  isCover: hasCover && i == 0 && max > 1,
                  onRemove: () => onRemove(i),
                ),
                const SizedBox(width: 10),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          max == 1
              ? 'একটি ছবি দেওয়া যাবে'
              : 'সর্বোচ্চ ${Bn.digits(max)}টি ছবি${hasCover ? ' • প্রথম ছবিটি প্রচ্ছদ হিসেবে দেখাবে' : ''} '
                  '(${Bn.digits(images.length)}/${Bn.digits(max)})',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(Radii.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: onTap,
        child: Container(
          width: 96,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.5), width: 1.4),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.primary, size: 30),
              const SizedBox(height: 4),
              Text(label,
                  style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.path, required this.isCover, required this.onRemove});
  final String path;
  final bool isCover;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 108,
      child: Stack(
        children: [
          Positioned.fill(
            child: AppImage(path, borderRadius: BorderRadius.circular(Radii.md)),
          ),
          if (isCover)
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('প্রচ্ছদ',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          Positioned(
            top: 4,
            right: 4,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, color: Colors.white, size: 18),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
