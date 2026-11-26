/// Field names match products/{id} in the assignment manual.
class Product {
  final String id, title, description, category, imageUrl;
  final int price, stock;

  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.imageUrl,
    required this.price,
    required this.stock,
  });

  factory Product.fromMap(String id, Map<String, dynamic> data) {
    return Product(
      id: id,
      title: requiredText(data, 'title'),
      description: requiredText(data, 'description'),
      category: requiredText(data, 'category'),
      imageUrl: requiredText(data, 'imageUrl'),
      price: nonNegativeInt(data, 'price'),
      stock: nonNegativeInt(data, 'stock'),
    );
  }
}

String requiredText(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('The $key field must be a non-empty string.');
  }
  return value;
}

int nonNegativeInt(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value is! num || !value.isFinite || value < 0 || value != value.round()) {
    throw FormatException(
      'The $key field must be a non-negative whole number.',
    );
  }
  return value.toInt();
}
