import '../../mock_data/mock_categories.dart';
import '../../mock_data/mock_sellers.dart';
import '../../models/category.dart';
import '../../models/review.dart';
import '../../models/seller.dart';
import '../interfaces/catalog_repository.dart';

class MockCategoryRepository implements CategoryRepository {
  @override
  Future<List<Category>> fetchCategories() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return mockCategories;
  }
}

class MockSellerRepository implements SellerRepository {
  @override
  Future<List<Seller>> fetchSellers() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return mockSellers;
  }

  @override
  Future<List<Review>> fetchReviews(String sellerId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return mockReviews.where((r) => r.sellerId == sellerId).toList();
  }
}
