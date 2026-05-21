import 'package:nawati/features/catalog/domain/entities/product.dart';

abstract interface class ICatalogRepository {
  Future<List<Product>> getProducts();
  Future<Product?> getProductBySku(String sku);
  Future<List<Product>> searchProducts(String query);
}
