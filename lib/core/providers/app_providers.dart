import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final localeProvider = StateProvider<Locale>((ref) => const Locale('ar'));
final receiptPaperSizeProvider = StateProvider<String>((ref) => '80');
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
final navIndexProvider = StateProvider<int>((ref) => 0);

// Prevent leaving checkout while the atomic save or system print dialog runs.
final saleInProgressProvider = StateProvider<bool>((ref) => false);
