class Review {
  const Review({
    required this.id,
    required this.sellerId,
    required this.reviewerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.productId,
  });

  final String id;
  final String sellerId;
  final String? productId;
  final String reviewerName;
  final double rating;
  final String comment;
  final DateTime createdAt;
}
