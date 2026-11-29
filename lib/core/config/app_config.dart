import 'package:material_ui/material_ui.dart';

/// Buyer-facing white-label defaults. Customize this file when rebranding.
///
/// For Gumroad buyers: change [businessName], [currencyCode],
/// [currencySymbol], [taxPercent], and the brand colors to match the
/// buyer's store. Keep [appName] as the product name unless the buyer
/// is building a fully custom brand.
class AppConfig {
  AppConfig._();
  static const String appName = 'Flow Till';
  static const String businessName = 'Your Store';
  static const String currencyCode = 'USD';
  static const String currencySymbol = '\$';
  static const double taxPercent = 0;
  static const int lowStockThreshold = 5;
  static const String receiptHeader = '';
  static const String receiptFooter = 'Thank you for your purchase';
  static const Color primaryColor = Color(0xFF087F8C);
  static const Color secondaryColor = Color(0xFF16A36A);
  static const Color surfaceColor = Color(0xFFF7F8FC);
  static String formatMoney(num value) =>
      '$currencySymbol${value.toStringAsFixed(2)}';
}
