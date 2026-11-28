import 'package:flutter_test/flutter_test.dart';
import 'package:store_desk/models/product.dart';
import 'package:store_desk/models/bill.dart';

void main() {
  group('Product persistence model', () {
    test('round trips cost price and category', () {
      final product = Product(barcode: '123', name: 'Tea', price: 12, costPrice: 7, category: 'Grocery', quantity: 4);
      final restored = Product.fromMap(product.toMap());
      expect(restored.costPrice, 7);
      expect(restored.category, 'Grocery');
      expect(restored.quantity, 4);
    });

    test('reads legacy rows without optional fields', () {
      final product = Product.fromMap({'id': 1, 'barcode': '123', 'name': 'Tea', 'price': 12, 'quantity': 4});
      expect(product.costPrice, 0);
      expect(product.category, 'General');
    });
  });

  group('Bill calculations', () {
    test('calculates line subtotal and estimated profit', () {
      final item = BillItem(barcode: '1', name: 'Item', price: 20, costPrice: 12, quantity: 3);
      expect(item.subtotal, 60);
      expect(item.estimatedProfit, 24);
    });

    test('legacy bill items default cost price to zero', () {
      final item = BillItem.fromMap({'barcode': '1', 'name': 'Legacy', 'price': 5, 'quantity': 2});
      expect(item.costPrice, 0);
      expect(item.subtotal, 10);
    });
  });
}
