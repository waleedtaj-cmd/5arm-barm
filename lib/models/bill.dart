class BillItem {
  final String barcode;
  final String name;
  final double price;
  final double costPrice;
  int quantity;
  BillItem({required this.barcode, required this.name, required this.price, this.costPrice = 0, required this.quantity});
  double get subtotal => price * quantity;
  double get estimatedProfit => (price - costPrice) * quantity;
  Map<String, dynamic> toMap() => {'barcode': barcode, 'name': name, 'price': price, 'cost_price': costPrice, 'quantity': quantity};
  factory BillItem.fromMap(Map<String, dynamic> map) => BillItem(
    barcode: map['barcode'] as String? ?? '', name: map['name'] as String? ?? '',
    price: (map['price'] as num?)?.toDouble() ?? 0, costPrice: (map['cost_price'] as num?)?.toDouble() ?? 0,
    quantity: (map['quantity'] as num?)?.toInt() ?? 0,
  );
}

class Bill {
  final int? id;
  final String billNumber;
  final List<BillItem> items;
  final double subtotal;
  final double discountAmount;
  final double taxAmount;
  final double totalAmount;
  final String paymentMethod;
  final DateTime createdAt;
  Bill({this.id, required this.billNumber, required this.items, double? subtotal, this.discountAmount = 0, this.taxAmount = 0, required this.totalAmount, this.paymentMethod = 'Cash', required this.createdAt})
    : subtotal = subtotal ?? items.fold<double>(0, (sum, item) => sum + item.subtotal);
  double get estimatedProfit => items.fold<double>(0, (sum, item) => sum + item.estimatedProfit) - discountAmount;
  Map<String, dynamic> toMap() => {'id': id, 'bill_number': billNumber, 'items': items.map((e) => e.toMap()).toList(), 'subtotal': subtotal, 'discount_amount': discountAmount, 'tax_amount': taxAmount, 'total_amount': totalAmount, 'payment_method': paymentMethod, 'created_at': createdAt.toIso8601String()};
}
