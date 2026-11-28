class Product {
  final int? id;
  final String barcode;
  final String name;
  final double price;
  final double costPrice;
  final String category;
  int quantity;

  Product({this.id, required this.barcode, required this.name, required this.price, this.costPrice = 0, this.category = 'General', required this.quantity});

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'barcode': barcode, 'name': name, 'price': price,
    'cost_price': costPrice, 'category': category, 'quantity': quantity,
  };

  factory Product.fromMap(Map<String, dynamic> map) => Product(
    id: map['id'] as int?, barcode: map['barcode'] as String? ?? '',
    name: map['name'] as String? ?? '', price: (map['price'] as num?)?.toDouble() ?? 0,
    costPrice: (map['cost_price'] as num?)?.toDouble() ?? 0,
    category: map['category'] as String? ?? 'General', quantity: (map['quantity'] as num?)?.toInt() ?? 0,
  );

  Product copyWith({int? id, String? barcode, String? name, double? price, double? costPrice, String? category, int? quantity}) => Product(
    id: id ?? this.id, barcode: barcode ?? this.barcode, name: name ?? this.name,
    price: price ?? this.price, costPrice: costPrice ?? this.costPrice,
    category: category ?? this.category, quantity: quantity ?? this.quantity,
  );
}
