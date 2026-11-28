import 'package:flutter/widgets.dart';

const Map<String, String> _arabic = {
  "Dashboard": "لوحة التحكم",
  "Inventory": "المخزون",
  "Billing": "نقطة البيع",
  "Bills": "الفواتير",
  "Settings": "الإعدادات",
  "Today's sales": "مبيعات اليوم",
  "Bills today": "فواتير اليوم",
  "Estimated profit": "الأرباح التقديرية",
  "Low stock": "مخزون منخفض",
  "Out of stock": "نفد المخزون",
  "Quick actions": "إجراءات سريعة",
  "Start sale": "بدء عملية بيع",
  "Sales history": "سجل المبيعات",
  "Complete payment": "إتمام الدفع",
  "Discount amount": "قيمة الخصم",
  "Discount type": "نوع الخصم",
  "Fixed amount": "مبلغ ثابت",
  "Percentage": "نسبة مئوية",
  "Payment method": "طريقة الدفع",
  "Cancel": "إلغاء",
  "Confirm": "تأكيد",
  "Sale completed successfully": "تمت عملية البيع بنجاح",
  "Clear": "مسح",
  "Retry": "إعادة المحاولة",
  "Tap to Scan Barcode": "اضغط لمسح الباركود",
  "Cart is empty": "السلة فارغة",
  "Scan a product to add it": "امسح باركود منتج لإضافته",
  "Total": "الإجمالي",
  "Checkout & Generate Bill": "إتمام البيع وإنشاء الفاتورة",
  "Bills History": "سجل الفواتير",
  "No bills yet": "لا توجد فواتير حتى الآن",
  "Bills will appear here after checkout": "ستظهر الفواتير هنا بعد إتمام البيع",
  "Delete Bill": "حذف الفاتورة",
  "Delete": "حذف",
  "TOTAL": "الإجمالي",
  "Print / View PDF": "طباعة / عرض PDF",
  "Barcode": "الباركود",
  "Scan or type barcode": "امسح الباركود أو اكتبه",
  "Point camera at barcode": "وجّه الكاميرا نحو الباركود",
  "Product Name": "اسم المنتج",
  "e.g. Coca Cola 500ml": "مثال: منتج 500 مل",
  "Cost price (optional)": "سعر التكلفة (اختياري)",
  "0.00": "0.00",
  "Category": "التصنيف",
  "e.g. Grocery": "مثال: مواد غذائية",
  "Quantity": "الكمية",
  "Save Product": "حفظ المنتج",
  "Update Product": "تحديث المنتج",
  "Search by name, barcode or category": "ابحث بالاسم أو الباركود أو التصنيف",
  "All items": "كل المنتجات",
  "Add product": "إضافة منتج",
  "Delete product?": "حذف المنتج؟",
  "Edit": "تعديل",
  "Language": "اللغة",
  "Copy JSON backup": "نسخ نسخة احتياطية JSON",
  "Backup copied to clipboard": "تم نسخ النسخة الاحتياطية",
  "Restore JSON backup": "استعادة نسخة JSON الاحتياطية",
  "Restore backup": "استعادة النسخة الاحتياطية",
  "Paste JSON backup": "ألصق النسخة الاحتياطية JSON هنا",
  "Restore": "استعادة",
  "Backup restored": "تمت استعادة النسخة الاحتياطية",
  "Load sample data": "إضافة بيانات تجريبية",
  "Sample data added": "تمت إضافة البيانات التجريبية",
  "Reset store data": "مسح بيانات المتجر",
  "Store data reset": "تم مسح بيانات المتجر",
  "Continue": "متابعة",
  "Edit Product": "تعديل المنتج",
  "Add Product": "إضافة منتج",
  "Cash": "نقداً",
  "Card": "بطاقة",
  "Bank transfer": "تحويل بنكي",
  "Wallet": "محفظة إلكترونية",
  "Enter a valid cost": "أدخل سعر تكلفة صحيحاً",
  "Enter a valid price": "أدخل سعراً صحيحاً",
  "Enter a valid quantity": "أدخل كمية صحيحة",
  "Required": "هذا الحقل مطلوب",

};

String tr(BuildContext context, String value) {
  if (Localizations.localeOf(context).languageCode != 'ar') return value;
  final direct = _arabic[value];
  if (direct != null) return direct;
  if (value.startsWith('Unable to load analytics: ')) return 'تعذّر تحميل الإحصائيات: ${value.substring(27)}';
  if (value.startsWith('Product not found for barcode: ')) return 'لم يتم العثور على منتج بالباركود: ${value.substring(31)}';
  if (value.endsWith(' is out of stock')) return 'المنتج ${value.substring(0, value.length - 16)} غير متوفر في المخزون';
  if (value.startsWith('Barcode lookup failed: ')) return 'فشل البحث بالباركود: ${value.substring(23)}';
  if (value.startsWith('Bills today: ')) return 'فواتير اليوم: ' + value.substring(13);
  if (value.startsWith('Estimated profit: ')) return 'الأرباح التقديرية: ' + value.substring(18);
  if (value.endsWith(' each')) return value.substring(0, value.length - 5) + ' للقطعة';
  if (value.endsWith(' added to cart')) return 'تمت إضافة ' + value.substring(0, value.length - 14) + ' إلى السلة';
  if (value.endsWith(' — maximum stock reached')) return value.substring(0, value.length - 25) + ' — وصلت للحد الأقصى للمخزون';
  if (RegExp(r'^\\d+ items? return 'المجموع الفرعي: ${value.substring(10)}';
  if (value.startsWith('Tax rate: ')) return 'نسبة الضريبة: ${value.substring(10)}';
  if (value.startsWith('Sale saved, but receipt could not be opened: ')) return 'تم حفظ البيع، لكن تعذّر فتح الإيصال: ${value.substring(45)}';
  if (value.startsWith('Could not complete sale: ')) return 'تعذّر إتمام عملية البيع: ${value.substring(24)}';
  if (value.startsWith('Could not save product: ')) return 'تعذّر حفظ المنتج: ${value.substring(23)}';
  if (value.startsWith('Could not load inventory: ')) return 'تعذّر تحميل المخزون: ${value.substring(25)}';
  if (value.startsWith('Delete ') && value.endsWith('?')) return 'حذف ' + value.substring(7, value.length - 1) + '؟';
  if (value.startsWith('Delete "') && value.endsWith(' from inventory?')) return 'هل تريد حذف المنتج ' + value.substring(8, value.length - 16) + ' من المخزون؟';
  if (value.startsWith('Operation failed: ')) return 'فشلت العملية: ${value.substring(18)}';
  if (value.startsWith('Error: ')) return 'خطأ: ${value.substring(7)}';
  if (value.startsWith('Stock: ') && value.contains(' |  In cart: ')) return value.replaceFirst('Stock: ', 'المخزون: ').replaceFirst(' |  In cart: ', ' | في السلة: ');
  if (value.startsWith('Print / View')) return 'طباعة / عرض PDF';
  if (value == 'Cart is empty') return 'السلة فارغة';
  if (value == 'No products yet. Add your first product.') return 'لا توجد منتجات. أضف أول منتج.';
  if (value == 'No matching products') return 'لا توجد منتجات مطابقة';
  return value;
}
).hasMatch(value)) return value.split(' ').first + ' منتجات';
  if (value.startsWith('x') && RegExp(r'^x\\d+ return 'المجموع الفرعي: ${value.substring(10)}';
  if (value.startsWith('Tax rate: ')) return 'نسبة الضريبة: ${value.substring(10)}';
  if (value.startsWith('Sale saved, but receipt could not be opened: ')) return 'تم حفظ البيع، لكن تعذّر فتح الإيصال: ${value.substring(45)}';
  if (value.startsWith('Could not complete sale: ')) return 'تعذّر إتمام عملية البيع: ${value.substring(24)}';
  if (value.startsWith('Could not save product: ')) return 'تعذّر حفظ المنتج: ${value.substring(23)}';
  if (value.startsWith('Could not load inventory: ')) return 'تعذّر تحميل المخزون: ${value.substring(25)}';
  if (value.startsWith('Delete ') && value.endsWith('?')) return 'حذف ' + value.substring(7, value.length - 1) + '؟';
  if (value.startsWith('Delete "') && value.endsWith(' from inventory?')) return 'هل تريد حذف المنتج ' + value.substring(8, value.length - 16) + ' من المخزون؟';
  if (value.startsWith('Operation failed: ')) return 'فشلت العملية: ${value.substring(18)}';
  if (value.startsWith('Error: ')) return 'خطأ: ${value.substring(7)}';
  if (value.startsWith('Stock: ') && value.contains(' |  In cart: ')) return value.replaceFirst('Stock: ', 'المخزون: ').replaceFirst(' |  In cart: ', ' | في السلة: ');
  if (value.startsWith('Print / View')) return 'طباعة / عرض PDF';
  if (value == 'Cart is empty') return 'السلة فارغة';
  if (value == 'No products yet. Add your first product.') return 'لا توجد منتجات. أضف أول منتج.';
  if (value == 'No matching products') return 'لا توجد منتجات مطابقة';
  return value;
}
).hasMatch(value)) return '×' + value.substring(1);
  if (value.startsWith('Subtotal: ')) return 'المجموع الفرعي: ${value.substring(10)}';
  if (value.startsWith('Tax rate: ')) return 'نسبة الضريبة: ${value.substring(10)}';
  if (value.startsWith('Sale saved, but receipt could not be opened: ')) return 'تم حفظ البيع، لكن تعذّر فتح الإيصال: ${value.substring(45)}';
  if (value.startsWith('Could not complete sale: ')) return 'تعذّر إتمام عملية البيع: ${value.substring(24)}';
  if (value.startsWith('Could not save product: ')) return 'تعذّر حفظ المنتج: ${value.substring(23)}';
  if (value.startsWith('Could not load inventory: ')) return 'تعذّر تحميل المخزون: ${value.substring(25)}';
  if (value.startsWith('Delete ') && value.endsWith('?')) return 'حذف ' + value.substring(7, value.length - 1) + '؟';
  if (value.startsWith('Delete "') && value.endsWith(' from inventory?')) return 'هل تريد حذف المنتج ' + value.substring(8, value.length - 16) + ' من المخزون؟';
  if (value.startsWith('Operation failed: ')) return 'فشلت العملية: ${value.substring(18)}';
  if (value.startsWith('Error: ')) return 'خطأ: ${value.substring(7)}';
  if (value.startsWith('Stock: ') && value.contains(' |  In cart: ')) return value.replaceFirst('Stock: ', 'المخزون: ').replaceFirst(' |  In cart: ', ' | في السلة: ');
  if (value.startsWith('Print / View')) return 'طباعة / عرض PDF';
  if (value == 'Cart is empty') return 'السلة فارغة';
  if (value == 'No products yet. Add your first product.') return 'لا توجد منتجات. أضف أول منتج.';
  if (value == 'No matching products') return 'لا توجد منتجات مطابقة';
  return value;
}
