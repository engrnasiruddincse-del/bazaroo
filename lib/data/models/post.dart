import 'package:material_ui/material_ui.dart';

enum PostType { general, question, advice, need }

extension PostTypeX on PostType {
  String get label => switch (this) {
        PostType.general => 'আলাপ',
        PostType.question => 'প্রশ্ন',
        PostType.advice => 'পরামর্শ',
        PostType.need => 'লাগবে',
      };

  Color get color => switch (this) {
        PostType.general => const Color(0xFF5F6B6D),
        PostType.question => const Color(0xFF2563EB),
        PostType.advice => const Color(0xFF14975A),
        PostType.need => const Color(0xFFD97706),
      };
}

class PostComment {
  const PostComment({
    required this.id,
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.authorId,
    this.authorAvatar = '',
  });

  final String id;
  final String? authorId;
  final String authorAvatar;
  final String authorName;
  final String text;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorId': authorId,
        'authorAvatar': authorAvatar,
        'authorName': authorName,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PostComment.fromJson(Map<String, dynamic> j) => PostComment(
        id: j['id'] as String,
        authorId: j['authorId'] as String?,
        authorAvatar: j['authorAvatar'] as String? ?? '',
        authorName: j['authorName'] as String,
        text: j['text'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

/// A community post, optionally linked to a product.
class Post {
  const Post({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.text,
    required this.type,
    required this.createdAt,
    this.authorAvatar = '',
    this.area = '',
    this.district = '',
    this.image = '',
    this.productId,
    this.likes = 0,
    this.likedByMe = false,
    this.comments = const [],
  });

  final String id;
  final String authorId;
  final String authorName;
  final String authorAvatar;
  final String text;
  final PostType type;
  final DateTime createdAt;
  final String area;
  final String district;
  final String image;
  final String? productId;
  final int likes;
  final bool likedByMe;
  final List<PostComment> comments;

  String get locationLabel =>
      [area, district].where((s) => s.trim().isNotEmpty).toSet().join(', ');

  Post copyWith({int? likes, bool? likedByMe, List<PostComment>? comments}) =>
      Post(
        id: id,
        authorId: authorId,
        authorName: authorName,
        authorAvatar: authorAvatar,
        text: text,
        type: type,
        createdAt: createdAt,
        area: area,
        district: district,
        image: image,
        productId: productId,
        likes: likes ?? this.likes,
        likedByMe: likedByMe ?? this.likedByMe,
        comments: comments ?? this.comments,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorId': authorId,
        'authorName': authorName,
        'authorAvatar': authorAvatar,
        'text': text,
        'type': type.name,
        'createdAt': createdAt.toIso8601String(),
        'area': area,
        'district': district,
        'image': image,
        'productId': productId,
        'likes': likes,
        'likedByMe': likedByMe,
        'comments': comments.map((c) => c.toJson()).toList(),
      };

  factory Post.fromJson(Map<String, dynamic> j) => Post(
        id: j['id'] as String,
        authorId: j['authorId'] as String,
        authorName: j['authorName'] as String,
        authorAvatar: j['authorAvatar'] as String? ?? '',
        text: j['text'] as String,
        type: PostType.values.byName(j['type'] as String),
        createdAt: DateTime.parse(j['createdAt'] as String),
        area: j['area'] as String? ?? '',
        district: j['district'] as String? ?? '',
        image: j['image'] as String? ?? '',
        productId: j['productId'] as String?,
        likes: j['likes'] as int? ?? 0,
        likedByMe: j['likedByMe'] as bool? ?? false,
        comments: (j['comments'] as List? ?? [])
            .map((e) =>
                PostComment.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}
