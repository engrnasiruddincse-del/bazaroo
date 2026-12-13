import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_storage.dart';
import '../../mock_data/mock_products.dart';
import '../../models/product.dart';
import '../interfaces/product_repository.dart';

/// Catalogue = static demo products from other sellers + the current
/// user's own products persisted locally (seeded on first launch).
class MockProductRepository implements ProductRepository {
  MockProductRepository(this._storage);

  final LocalStorage _storage;
  static const _me = AppConstants.currentUserId;

  Future<void> _latency() => Future.delayed(const Duration(milliseconds: 450));

  List<Product> _loadMine() {
    final raw = _storage.getJson(LocalStorage.kMyProducts);
    if (raw is List) {
      return raw
          .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    final seed = mockProducts.where((p) => p.sellerId == _me).toList();
    _saveMine(seed);
    return seed;
  }

  Future<void> _saveMine(List<Product> list) => _storage.setJson(
      LocalStorage.kMyProducts, list.map((p) => p.toJson()).toList());

  @override
  Future<List<Product>> fetchProducts() async {
    await _latency();
    final others = mockProducts.where((p) => p.sellerId != _me);
    return [..._loadMine(), ...others];
  }

  @override
  Future<Product> createProduct(Product product) async {
    await _latency();
    final mine = _loadMine()..insert(0, product);
    await _saveMine(mine);
    return product;
  }

  @override
  Future<Product> updateProduct(Product product) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final mine = _loadMine();
    final i = mine.indexWhere((p) => p.id == product.id);
    if (i < 0) throw const AppFailure('শুধু নিজের পণ্য সম্পাদনা করা যায়।');
    mine[i] = product;
    await _saveMine(mine);
    return product;
  }

  @override
  Future<void> deleteProduct(String id) async {
    await Future.delayed(const Duration(milliseconds: 250));
    final mine = _loadMine()..removeWhere((p) => p.id == id);
    await _saveMine(mine);
  }
}
