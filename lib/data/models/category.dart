/// Product category. Visuals are referenced by [iconKey] so the backend
/// can deliver categories as plain JSON.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.subcategories,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String iconKey;
  final int colorValue;
  final List<String> subcategories;
  final String? imageUrl;

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'] as String,
        name: j['name'] as String,
        iconKey: j['iconKey'] as String? ?? 'other',
        colorValue: j['colorValue'] as int? ?? 0xFF14975A,
        subcategories: (j['subcategories'] as List?)?.cast<String>() ?? [],
        imageUrl: j['imageUrl'] as String?,
      );
}
