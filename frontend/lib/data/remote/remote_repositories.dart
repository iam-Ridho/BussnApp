import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/models/app_models.dart';
import '../../domain/repositories/ai_chat_repository.dart';
import '../../domain/repositories/auth_profile_repository.dart';
import '../../domain/repositories/catalog_stock_repository.dart';
import '../../domain/repositories/diagnosis_repository.dart';
import '../../domain/repositories/receipt_repository.dart';
import '../../domain/repositories/report_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../demo/demo_local_store.dart';
import '../demo/demo_repositories.dart';
import '../dummy.dart';
import 'api_client.dart';
import 'offline_sync_queue.dart';

part 'remote_auth_repository.dart';
part 'remote_transaction_repository.dart';
part 'remote_receipt_repository.dart';
part 'remote_catalog_repository.dart';
part 'remote_report_repository.dart';
part 'remote_diagnosis_repository.dart';
part 'remote_ai_repository.dart';

String _newUuidV4() {
  final rng = Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int b) => b.toRadixString(16).padLeft(2, '0');
  final h = bytes.map(hex).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _todayIso() => _iso(DateTime.now());

String _mapNibToApi(String uiNib) {
  final lower = uiNib.toLowerCase();
  if (lower.contains('sudah') || lower == 'punya') return 'punya';
  if (lower.contains('proses')) return 'proses';
  return 'belum';
}

String _mapNibFromApi(String apiNib) {
  switch (apiNib) {
    case 'punya':
      return BussnDummy.nibStatuses[0];
    case 'proses':
      return BussnDummy.nibStatuses[1];
    default:
      return BussnDummy.nibStatuses[2];
  }
}

int _parseMonths(String duration) {
  final match = RegExp(r'\d+').firstMatch(duration);
  final numVal = int.tryParse(match?.group(0) ?? '') ?? 6;
  if (duration.toLowerCase().contains('tahun')) return numVal * 12;
  return numVal;
}

int _parseEmployees(String emp) {
  final match = RegExp(r'\d+').firstMatch(emp);
  return int.tryParse(match?.group(0) ?? '') ?? 1;
}
