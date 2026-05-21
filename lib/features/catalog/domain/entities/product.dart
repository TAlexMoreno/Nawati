class Product {
  final String sku;
  final String name;
  final double price;
  final String imageUrl;
  final String description;
  final String searchContext;

  Product({
    required this.sku,
    required this.name,
    required this.price,
    required this.description,
    required this.imageUrl,
    required this.searchContext,
  });
}
