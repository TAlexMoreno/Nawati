import 'package:nawati/features/catalog/domain/entities/product.dart';
import 'package:objectbox/objectbox.dart';

@Entity()
class ProductObx {
  @Id()
  int id = 0;

  @Unique()
  String sku;

  String name;
  String description;
  double price;
  String imageUrl;
  String searchContext;

  @HnswIndex(dimensions: 384)
  @Property(type: PropertyType.floatVector)
  List<double>? embedding;

  ProductObx({
    required this.sku,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.searchContext,
    this.embedding,
  });

  factory ProductObx.fromDomain(Product product) {
    return ProductObx(
      sku: product.sku,
      name: product.name,
      description: product.description,
      price: product.price,
      imageUrl: product.imageUrl,
      searchContext: product.searchContext,
    );
  }

  Product toDomain() {
    return Product(
      sku: sku,
      name: name,
      description: description,
      price: price,
      imageUrl: imageUrl,
      searchContext: searchContext,
    );
  }
}
