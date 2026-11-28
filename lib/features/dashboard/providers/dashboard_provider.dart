import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
final dashboardSummaryProvider = FutureProvider<Map<String, dynamic>>((ref) => DatabaseHelper.instance.getDashboardSummary());
