import '../../models/product.dart';

abstract class ProductRepository {
  Future<List<Product>> fetchProducts();
  Future<Product> createProduct(Product product);
  Future<Product> updateProduct(Product product);
  Future<void> deleteProduct(String id);

  /// Adds [change] (product id → amount, below zero when ordered) to the
  /// stock and returns the changed products. A server does this itself while
  /// saving the order; there this only reads the products again.
  Future<List<Product>> changeStock(Map<String, double> change);
}
