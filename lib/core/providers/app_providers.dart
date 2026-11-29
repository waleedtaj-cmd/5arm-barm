import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';

final localeProvider = StateProvider<Locale>((ref) => const Locale('en'));
final receiptPaperSizeProvider = StateProvider<String>((ref) => '80');
final storeNameProvider = StateProvider<String>((ref) => AppConfig.businessName);
