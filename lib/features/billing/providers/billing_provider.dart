import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/bill.dart';
import '../../../models/product.dart';
import '../../../core/database/database_helper.dart';

final productLookupProvider = Provider<Future<Product?> Function(String)>(
  (ref) => DatabaseHelper.instance.getProductByBarcode,
);

class CartNotifier extends Notifier<List<BillItem>> {
  final Map<String, int> _stockMap = {};
  bool _locked = false;
  int _generation = 0;
  void setLocked(bool value) => _locked = value;
  @override
  List<BillItem> build() => [];

  Future<bool> addItem(Product product) async {
    final generation = _generation;
    final fresh = await ref.read(productLookupProvider)(product.barcode);
    // A deleted product must not be reintroduced from a stale catalog card.
    if (_locked || generation != _generation) {
      return false;
    }
    _stockMap[product.barcode] = fresh?.quantity ?? 0;
    if (fresh == null) {
      state = [...state];
      return false;
    }
    final index = state.indexWhere((i) => i.barcode == product.barcode);
    final quantity = index < 0 ? 0 : state[index].quantity;
    if (quantity >= fresh.quantity) {
      // Publish refreshed stock even though the requested increase was rejected.
      state = [...state];
      return false;
    }
    if (index < 0) {
      state = [
        ...state,
        BillItem(
          barcode: fresh.barcode,
          name: fresh.name,
          price: fresh.price,
          costPrice: fresh.costPrice,
          quantity: 1,
        ),
      ];
    } else {
      state = [
        for (var i = 0; i < state.length; i++)
          i == index ? _withQuantity(state[i], quantity + 1) : state[i],
      ];
    }
    return true;
  }

  Future<bool> incrementItem(String barcode) async {
    final item = state.where((i) => i.barcode == barcode).firstOrNull;
    if (item == null) {
      return false;
    }
    return addItem(
      Product(
        barcode: item.barcode,
        name: item.name,
        price: item.price,
        quantity: 0,
      ),
    );
  }

  BillItem _withQuantity(BillItem item, int quantity) => BillItem(
    barcode: item.barcode,
    name: item.name,
    price: item.price,
    costPrice: item.costPrice,
    quantity: quantity,
  );

  void decrementItem(String barcode) {
    final item = state.where((i) => i.barcode == barcode).firstOrNull;
    if (item == null) {
      return;
    }
    if (item.quantity <= 1) {
      removeItem(barcode);
      return;
    }
    state = [
      for (final i in state)
        i.barcode == barcode ? _withQuantity(i, i.quantity - 1) : i,
    ];
  }

  void removeItem(String barcode) {
    _generation++;
    _stockMap.remove(barcode);
    state = state.where((i) => i.barcode != barcode).toList();
  }

  void clearCart() {
    _generation++;
    _stockMap.clear();
    state = [];
  }

  int availableStock(String barcode) => _stockMap[barcode] ?? 0;
  int inCartQty(String barcode) =>
      state.where((i) => i.barcode == barcode).firstOrNull?.quantity ?? 0;
}

final cartProvider = NotifierProvider<CartNotifier, List<BillItem>>(
  CartNotifier.new,
);
final cartTotalProvider = Provider<double>(
  (ref) => ref.watch(cartProvider).fold(0, (sum, item) => sum + item.subtotal),
);
