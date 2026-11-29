import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../models/product.dart';
import '../config/app_config.dart';
import '../../models/bill.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();
  Future<Database> get database async { if (_database != null) return _database!; _database = await _initDB('pos_app.db'); return _database!; }
  Future<Database> _initDB(String fileName) async { final p = await getDatabasesPath(); return openDatabase(join(p, fileName), version: 3, onCreate: _createDB, onUpgrade: _upgradeDB); }
  Future<void> _createDB(Database db, int version) async {
    await db.execute('CREATE TABLE products (id INTEGER PRIMARY KEY AUTOINCREMENT, barcode TEXT NOT NULL UNIQUE, name TEXT NOT NULL, price REAL NOT NULL, cost_price REAL NOT NULL DEFAULT 0, category TEXT NOT NULL DEFAULT \'General\', quantity INTEGER NOT NULL DEFAULT 0)');
    await db.execute('CREATE TABLE bills (id INTEGER PRIMARY KEY AUTOINCREMENT, bill_number TEXT NOT NULL, items TEXT NOT NULL, subtotal REAL NOT NULL DEFAULT 0, discount_amount REAL NOT NULL DEFAULT 0, tax_amount REAL NOT NULL DEFAULT 0, total_amount REAL NOT NULL, payment_method TEXT NOT NULL DEFAULT \'Cash\', created_at TEXT NOT NULL)');
    await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
    await db.insert('settings', {'key': 'receipt_paper_size', 'value': '80'});
    await db.insert('settings', {'key': 'store_name', 'value': AppConfig.businessName});
  }
  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE products ADD COLUMN cost_price REAL NOT NULL DEFAULT 0');
      await db.execute("ALTER TABLE products ADD COLUMN category TEXT NOT NULL DEFAULT 'General'");
      await db.execute('ALTER TABLE bills ADD COLUMN subtotal REAL NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE bills ADD COLUMN discount_amount REAL NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE bills ADD COLUMN tax_amount REAL NOT NULL DEFAULT 0');
      await db.execute("ALTER TABLE bills ADD COLUMN payment_method TEXT NOT NULL DEFAULT 'Cash'");
      await db.execute('UPDATE bills SET subtotal = total_amount WHERE subtotal = 0');
    }
    if (oldVersion < 3) {
      await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
      await db.insert('settings', {'key': 'receipt_paper_size', 'value': '80'});
      await db.insert('settings', {'key': 'store_name', 'value': AppConfig.businessName});
    }
  }
  Future<String> getSetting(String key, {String defaultValue = ''}) async {
    final rows = await (await database).query('settings', columns: ['value'], where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? defaultValue : rows.first['value'] as String;
  }
  Future<void> setSetting(String key, String value) async {
    await (await database).insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<int> insertProduct(Product p) async => (await database).insert('products', p.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);
  Future<List<Product>> getAllProducts() async => (await (await database).query('products', orderBy: 'name COLLATE NOCASE ASC')).map(Product.fromMap).toList();
  Future<Product?> getProductByBarcode(String barcode) async { final rows = await (await database).query('products', where: 'barcode = ?', whereArgs: [barcode], limit: 1); return rows.isEmpty ? null : Product.fromMap(rows.first); }
  Future<int> updateProduct(Product p) async { if (p.id == null) throw ArgumentError('Product ID is required'); return (await database).update('products', p.toMap(), where: 'id = ?', whereArgs: [p.id]); }
  Future<int> updateProductQuantity(String barcode, int quantity) async { if (quantity < 0) throw ArgumentError.value(quantity, 'quantity'); return (await database).update('products', {'quantity': quantity}, where: 'barcode = ?', whereArgs: [barcode]); }
  Future<int> deleteProduct(int id) async => (await database).delete('products', where: 'id = ?', whereArgs: [id]);
  Future<List<String>> getCategories() async { final rows = await (await database).rawQuery('SELECT DISTINCT category FROM products ORDER BY category COLLATE NOCASE'); return rows.map((r) => r['category'] as String).toList(); }
  Map<String, Object?> _billMap(Bill b) => {'bill_number': b.billNumber, 'items': jsonEncode(b.items.map((e) => e.toMap()).toList()), 'subtotal': b.subtotal, 'discount_amount': b.discountAmount, 'tax_amount': b.taxAmount, 'total_amount': b.totalAmount, 'payment_method': b.paymentMethod, 'created_at': b.createdAt.toIso8601String()};
  Future<int> insertBill(Bill b) async => (await database).insert('bills', _billMap(b));
  Future<void> completeSale(Bill bill) async { final db = await database; await db.transaction((txn) async { for (final item in bill.items) { final rows = await txn.query('products', columns: ['quantity'], where: 'barcode = ?', whereArgs: [item.barcode], limit: 1); if (rows.isEmpty) throw StateError('A product in this sale no longer exists'); final available = (rows.first['quantity'] as num).toInt(); if (item.quantity <= 0 || item.quantity > available) throw StateError('Insufficient stock for ${item.name}. Available: $available'); } await txn.insert('bills', _billMap(bill)); for (final item in bill.items) { await txn.rawUpdate('UPDATE products SET quantity = quantity - ? WHERE barcode = ? AND quantity >= ?', [item.quantity, item.barcode, item.quantity]); } }); }
  Future<List<Bill>> getAllBills() async { final rows = await (await database).query('bills', orderBy: 'created_at DESC'); return rows.map((r) { final raw = jsonDecode(r['items'] as String) as List<dynamic>; final items = raw.map((e) => BillItem.fromMap(Map<String, dynamic>.from(e as Map))).toList(); return Bill(id: r['id'] as int?, billNumber: r['bill_number'] as String, items: items, subtotal: (r['subtotal'] as num?)?.toDouble(), discountAmount: (r['discount_amount'] as num?)?.toDouble() ?? 0, taxAmount: (r['tax_amount'] as num?)?.toDouble() ?? 0, totalAmount: (r['total_amount'] as num).toDouble(), paymentMethod: r['payment_method'] as String? ?? 'Cash', createdAt: DateTime.parse(r['created_at'] as String)); }).toList(); }
  Future<Map<String, dynamic>> getDashboardSummary({DateTime? now}) async { final db = await database; final d = now ?? DateTime.now(); final start = DateTime(d.year,d.month,d.day).toIso8601String(); final end = DateTime(d.year,d.month,d.day+1).toIso8601String(); final sums = await db.rawQuery('SELECT COUNT(*) AS bills, COALESCE(SUM(total_amount),0) AS sales FROM bills WHERE created_at >= ? AND created_at < ?', [start,end]); final rows = await db.query('bills', columns: ['items','discount_amount'], where: 'created_at >= ? AND created_at < ?', whereArgs: [start,end]); double profit = 0; for (final row in rows) { final list = (jsonDecode(row['items'] as String) as List).map((e) => BillItem.fromMap(Map<String,dynamic>.from(e as Map))); profit += list.fold<double>(0,(s,i)=>s+i.estimatedProfit) - ((row['discount_amount'] as num?)?.toDouble() ?? 0); } final stock = await db.rawQuery('SELECT SUM(CASE WHEN quantity > 0 AND quantity <= ? THEN 1 ELSE 0 END) AS low_stock, SUM(CASE WHEN quantity = 0 THEN 1 ELSE 0 END) AS out_stock FROM products', [AppConfig.lowStockThreshold]); return {'sales':(sums.first['sales'] as num).toDouble(),'bills':(sums.first['bills'] as num).toInt(),'profit':profit,'lowStock':(stock.first['low_stock'] as num?)?.toInt() ?? 0,'outOfStock':(stock.first['out_stock'] as num?)?.toInt() ?? 0}; }
  Future<int> deleteBill(int id) async => (await database).delete('bills', where: 'id = ?', whereArgs: [id]);
  Future<Map<String,dynamic>> exportStoreData() async => {'format':'storedesk-backup','version':1,'exportedAt':DateTime.now().toIso8601String(),'products':await (await database).query('products'),'bills':await (await database).query('bills')};
  Future<void> importStoreData(Map<String,dynamic> data) async { if(data['format']!='storedesk-backup'||data['products'] is! List||data['bills'] is! List) throw const FormatException('Invalid backup file'); final db=await database; await db.transaction((txn) async { await txn.delete('bills'); await txn.delete('products'); for(final row in data['products'] as List){await txn.insert('products',Map<String,Object?>.from(row as Map));} for(final row in data['bills'] as List){await txn.insert('bills',Map<String,Object?>.from(row as Map));} }); }
  Future<void> resetStoreData() async { final db=await database; await db.transaction((txn) async {await txn.delete('bills'); await txn.delete('products');}); }
}
