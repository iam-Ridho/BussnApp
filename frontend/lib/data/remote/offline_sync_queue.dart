import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_models.dart';
import 'api_client.dart';

/// Antrean operasi offline persisten (PRD 5.3 & DoD #4):
/// - Maksimum 500 operasi dengan peringatan pada 80% (400 operasi).
/// - FIFO per batch (maks 100 operasi per request ke POST /sync/batch).
/// - Jeda ulang eksponensial: 5, 15, 45, 135 detik bila jaringan masih putus.
class OfflineSyncQueue {
  OfflineSyncQueue._();

  static final OfflineSyncQueue instance = OfflineSyncQueue._();

  static const String _storageKey = 'bussn_offline_sync_queue_v1';
  static const int maxOps = 500;
  static const int warningThreshold = 400; // 80%
  static const List<int> _backoffSeconds = [5, 15, 45, 135];

  final List<_QueuedSyncOp> _ops = [];
  bool _loaded = false;
  bool _flushing = false;
  int _retryAttempt = 0;
  Timer? _retryTimer;

  static bool isNetworkError(Object error) {
    return error is SocketException ||
        error is http.ClientException ||
        error is TimeoutException ||
        error is HandshakeException;
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _ops
          ..clear()
          ..addAll(
            decoded.map(
              (e) => _QueuedSyncOp.fromJson(e as Map<String, dynamic>),
            ),
          );
      }
    } catch (_) {
      // Abaikan bila SharedPreferences belum siap di environment test.
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_ops.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<int> get pendingCount async {
    await _ensureLoaded();
    return _ops.length;
  }

  Future<bool> get isNearLimit async {
    await _ensureLoaded();
    return _ops.length >= warningThreshold;
  }

  Future<List<AppTransaction>> get pendingLocalTransactions async {
    await _ensureLoaded();
    return _ops
        .where((op) => op.type == 'create_transaction' && op.localTx != null)
        .map((op) => op.localTx!)
        .toList()
        .reversed
        .toList();
  }

  Future<void> enqueueCreate({
    required String clientUuid,
    required Map<String, dynamic> payload,
    required AppTransaction optimisticTx,
  }) async {
    await _ensureLoaded();
    if (_ops.length >= maxOps) {
      throw const ApiException(
        statusCode: 507,
        code: 'OFFLINE_QUEUE_FULL',
        message: 'Antrean offline penuh (maks 500 catatan). Hubungkan internet untuk sinkron.',
      );
    }
    _ops.add(
      _QueuedSyncOp(
        type: 'create_transaction',
        clientUuid: clientUuid,
        payload: payload,
        localTx: optimisticTx,
      ),
    );
    await _persist();
  }

  Future<void> enqueueDelete({required String clientUuid}) async {
    await _ensureLoaded();
    // Jika transaksi baru masih di antrean lokal dan belum pernah ke server, hapus langsung dari antrean.
    final idx = _ops.indexWhere(
      (op) => op.type == 'create_transaction' && op.clientUuid == clientUuid,
    );
    if (idx >= 0) {
      _ops.removeAt(idx);
      await _persist();
      return;
    }
    if (_ops.length >= maxOps) return;
    _ops.add(
      _QueuedSyncOp(
        type: 'delete_transaction',
        clientUuid: clientUuid,
        payload: const {},
      ),
    );
    await _persist();
  }

  Future<int> flush(BussnApiClient api) async {
    await _ensureLoaded();
    if (_flushing || _ops.isEmpty || !await api.hasToken()) return 0;
    _flushing = true;
    int syncedCount = 0;

    try {
      while (_ops.isNotEmpty) {
        final batch = _ops.take(100).toList();
        final res = await api.post(
          '/sync/batch',
          body: {
            'operations': [
              for (final op in batch)
                {
                  'type': op.type,
                  'client_uuid': op.clientUuid,
                  'payload': op.payload,
                },
            ],
          },
        ) as Map<String, dynamic>;

        final results = (res['results'] as List<dynamic>? ?? const []);
        final resolvedUuids = <String>{};
        for (final raw in results) {
          final r = raw as Map<String, dynamic>;
          final st = r['status'] as String?;
          if (st == 'ok' || st == 'duplicate') {
            resolvedUuids.add(r['client_uuid'] as String);
            syncedCount++;
          }
        }
        if (resolvedUuids.isEmpty) break;
        _ops.removeWhere((op) => resolvedUuids.contains(op.clientUuid));
        await _persist();
      }
      _retryAttempt = 0;
      _retryTimer?.cancel();
      _retryTimer = null;
      return syncedCount;
    } catch (e) {
      if (isNetworkError(e)) {
        _scheduleRetry(api);
      }
      return syncedCount;
    } finally {
      _flushing = false;
    }
  }

  void _scheduleRetry(BussnApiClient api) {
    if (_retryTimer?.isActive ?? false) return;
    final delaySec = _backoffSeconds[_retryAttempt.clamp(0, _backoffSeconds.length - 1)];
    if (_retryAttempt < _backoffSeconds.length - 1) {
      _retryAttempt++;
    }
    _retryTimer = Timer(Duration(seconds: delaySec), () {
      flush(api);
    });
  }
}

class _QueuedSyncOp {
  const _QueuedSyncOp({
    required this.type,
    required this.clientUuid,
    required this.payload,
    this.localTx,
  });

  final String type;
  final String clientUuid;
  final Map<String, dynamic> payload;
  final AppTransaction? localTx;

  Map<String, dynamic> toJson() => {
        'type': type,
        'client_uuid': clientUuid,
        'payload': payload,
        if (localTx != null) 'local_tx': localTx!.toJson(),
      };

  factory _QueuedSyncOp.fromJson(Map<String, dynamic> json) => _QueuedSyncOp(
        type: json['type'] as String,
        clientUuid: json['client_uuid'] as String,
        payload: Map<String, dynamic>.from(
          json['payload'] as Map? ?? const {},
        ),
        localTx: json['local_tx'] != null
            ? AppTransaction.fromJson(
                Map<String, dynamic>.from(json['local_tx'] as Map),
              )
            : null,
      );
}
