import 'package:material_ui/material_ui.dart';

/// Buyer-facing white-label defaults. Customize this file when rebranding.
class AppConfig {
  AppConfig._();
  static const String appName = '5arm-barm';
  static const String businessName = '5arm-barm';
  static const String currencyCode = 'EGP';
  static const String currencySymbol = 'ج.م';
  static const double taxPercent = 0;
  static const int lowStockThreshold = 5;
  static const String receiptHeader = '';
  static const String receiptFooter = 'Thank you for your purchase';
  static const Color primaryColor = Color(0xFF087F8C);
  static const Color secondaryColor = Color(0xFF16A36A);
  static const Color surfaceColor = Color(0xFFF7F8FC);
  static String formatMoney(num value) =>
      '$currencySymbol ${value.toStringAsFixed(2)}';
}
