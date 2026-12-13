import '../../models/category.dart';
import '../../models/review.dart';
import '../../models/seller.dart';

abstract class CategoryRepository {
  Future<List<Category>> fetchCategories();
}

abstract class SellerRepository {
  Future<List<Seller>> fetchSellers();
  Future<List<Review>> fetchReviews(String sellerId);
}
