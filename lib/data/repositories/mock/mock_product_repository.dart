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
    return [..._loadMine(), ..._others()];
  }

  /// Other sellers' demo products, with what is left of them on this phone.
  List<Product> _others() {
    final left = _storage.getJson(LocalStorage.kStock);
    return [
      for (final p in mockProducts)
        if (p.sellerId != _me)
          if (left is Map && left[p.id] is num)
            _withStock(p, (left[p.id] as num).toDouble())
          else
            p,
    ];
  }

  /// Nothing left means sold out; goods that come back go on sale again,
  /// unless the seller took the product down.
  Product _withStock(Product p, double quantity) {
    final left = quantity <= 0 ? 0.0 : (quantity * 1000).round() / 1000;
    return p.copyWith(
      quantity: left,
      status: left == 0 && p.status == ProductStatus.active
          ? ProductStatus.soldOut
          : left > 0 &&
                  p.quantity <= 0 &&
                  p.status == ProductStatus.soldOut
              ? ProductStatus.active
              : p.status,
    );
  }

  @override
  Future<List<Product>> changeStock(Map<String, double> change) async {
    final mine = _loadMine();
    final others = _others();
    final changed = <Product>[];
    for (final list in [mine, others]) {
      for (final (i, p) in list.indexed) {
        final by = change[p.id];
        if (by == null) continue;
        list[i] = _withStock(p, p.quantity + by);
        changed.add(list[i]);
      }
    }
    await _saveMine(mine);
    final left = _storage.getJson(LocalStorage.kStock);
    await _storage.setJson(LocalStorage.kStock, {
      if (left is Map) ...left,
      for (final p in changed)
        if (p.sellerId != _me) p.id: p.quantity,
    });
    return changed;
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
