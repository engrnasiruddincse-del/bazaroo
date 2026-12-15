import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Soft backgrounds for category tiles, used in turn.
const pastels = [
  Color(0xFFDDF3DF), Color(0xFFDCEBFC), Color(0xFFFFE7D6),
  Color(0xFFE9E3FB), Color(0xFFFFF1CC), Color(0xFFFCE0E8),
  Color(0xFFD9F2F0),
];

/// Coloured category tile: a big picture with its name below.
class PastelTile extends StatelessWidget {
  const PastelTile({
    super.key,
    required this.emoji,
    required this.title,
    required this.color,
    required this.onTap,
    this.subtitle,
  });

  final String emoji;
  final String title;
  final String? subtitle;
  final Color color;
  final VoidCallback onTap;

  /// Height that fits two text lines at the user's font size.
  static double extent(BuildContext context) =>
      74 + 42 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(Radii.xl),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(fontSize: 36, height: 1.25)),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: subtitle == null ? 2 : 1,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: t.titleSmall?.copyWith(height: 1.2),
              ),
              if (subtitle != null)
                Text(subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(fontSize: 12, height: 1.3)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three-per-row grid of [PastelTile]s.
class PastelGrid extends StatelessWidget {
  const PastelGrid({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => GridView(
        shrinkWrap: true,
        primary: false,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 150,
          mainAxisExtent: PastelTile.extent(context),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        children: children,
      );
}
