import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/review.dart';
import '../../data/repositories/repository_providers.dart';
import '../orders/orders_controller.dart';

final _publishedReviewsProvider = FutureProvider.family<List<Review>, String>(
  (ref, sellerId) => ref.watch(sellerRepositoryProvider).fetchReviews(sellerId),
);

/// Reviews of a seller, the user's own ratings first.
final sellerReviewsProvider =
    Provider.family<AsyncValue<List<Review>>, String>((ref, sellerId) {
  final purchases = ref.watch(purchasesProvider).asData?.value ?? const [];
  return ref.watch(_publishedReviewsProvider(sellerId)).whenData((list) => [
        for (final o in purchases)
          if (o.sellerId == sellerId && o.rating != null)
            Review(
              id: 'r_${o.id}',
              sellerId: sellerId,
              productId: o.productId,
              reviewerName: o.buyerName,
              rating: o.rating!.toDouble(),
              comment: o.review,
              createdAt: o.history.last.at,
            ),
        ...list,
      ]);
});
