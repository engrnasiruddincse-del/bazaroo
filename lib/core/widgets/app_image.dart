import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Shows a network URL or a local file path, with a branded placeholder and
/// a graceful fallback when loading fails.
class AppImage extends StatelessWidget {
  const AppImage(
    this.source, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.fallbackEmoji = '🛍️',
  });

  final String source;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final String fallbackEmoji;

  /// Disabled in widget tests (no network / cache plugins there).
  static bool networkEnabled = true;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (source.isEmpty || (!networkEnabled && source.startsWith('http'))) {
      child = _fallback();
    } else if (source.startsWith('http')) {
      child = CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        width: width,
        height: height,
        fadeInDuration: const Duration(milliseconds: 250),
        placeholder: (_, _) => _placeholder(),
        errorWidget: (_, _, _) => _fallback(),
      );
    } else {
      child = Image.file(
        File(source),
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }
    if (borderRadius != null) {
      child = ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: AppColors.surfaceMuted,
      );

  Widget _fallback() => Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primaryLight, AppColors.secondaryLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text(fallbackEmoji, style: const TextStyle(fontSize: 36)),
          ),
        ),
      );
}

class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.url, this.size = 44, this.name});

  final String? url;
  final double size;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final initial =
        (name == null || name!.isEmpty) ? '👤' : name!.characters.first;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primaryLight,
        border: Border.all(color: Colors.white, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null || url!.isEmpty
          ? Center(
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: size * 0.42,
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          // Clip inside the border, or a square photo flattens the circle.
          : ClipOval(
              child: SizedBox.expand(
                  child: AppImage(url!, fallbackEmoji: '👤'))),
    );
  }
}
