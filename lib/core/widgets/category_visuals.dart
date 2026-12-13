import 'package:material_ui/material_ui.dart';

import '../../data/models/category.dart';

/// Emoji per category key – colourful, offline, and clear for every user.
const categoryEmoji = <String, String>{
  'agri': '🌾',
  'veg': '🥬',
  'fruit': '🥭',
  'fish': '🐟',
  'poultry': '🐔',
  'livestock': '🐄',
  'grain': '🍚',
  'dairy': '🥛',
  'homefood': '🍲',
  'fashion': '👗',
  'electronics': '📱',
  'furniture': '🛋️',
  'handicraft': '🧺',
  'cosmetics': '💄',
  'grocery': '🛒',
  'other': '📦',
};

String emojiFor(String? key) => categoryEmoji[key] ?? '🛍️';

class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category, this.size = 56});

  final Category category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Color(category.colorValue);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      alignment: Alignment.center,
      child: Text(
        emojiFor(category.iconKey),
        style: TextStyle(fontSize: size * 0.48),
      ),
    );
  }
}
