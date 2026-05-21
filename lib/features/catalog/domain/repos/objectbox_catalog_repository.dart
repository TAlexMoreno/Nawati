import 'package:nawati/core/local_db/objectbox_db.dart';
import 'package:nawati/features/catalog/data/local_db/models/product_obx.dart';
import 'package:nawati/features/catalog/domain/entities/product.dart';
import 'package:nawati/features/catalog/domain/repos/i_product_repository.dart';
import 'package:nawati/objectbox.g.dart';

class ObjectboxCatalogRepository implements ICatalogRepository {
  final ObjectboxDb objectBox;
  Box<ProductObx> get productBox => objectBox.store.box<ProductObx>();
  ObjectboxCatalogRepository(this.objectBox);

  @override
  Future<Product> getProductBySku(String sku) {
    final productObx = productBox
        .query(ProductObx_.sku.equals(sku))
        .build()
        .findFirst();
    if (productObx == null) {
      throw Exception('Product with SKU $sku not found');
    }
    return Future.value(productObx.toDomain());
  }

  @override
  Future<List<Product>> getProducts() {
    final productsObx = productBox.getAll();
    return Future.value(productsObx.map((p) => p.toDomain()).toList());
  }

  @override
  Future<List<Product>> searchProducts(String query) {
    final productsObx = productBox
        .query(ProductObx_.searchContext.contains(query, caseSensitive: false))
        .build()
        .find();
    return Future.value(productsObx.map((p) => p.toDomain()).toList());
  }
}
