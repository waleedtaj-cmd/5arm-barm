import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Arabic is the first-run language. The setting screen can switch it to English.
final localeProvider = StateProvider<Locale>((ref) => const Locale('ar'));

/// A4, roll80, or roll58. The selected value is used by the receipt renderer.
final receiptPaperSizeProvider = StateProvider<String>((ref) => 'roll58');
