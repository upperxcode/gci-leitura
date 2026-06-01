import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gci/core/data/local_database_service.dart';

class SyncStatusModel extends ChangeNotifier {
  static final SyncStatusModel _instance = SyncStatusModel._internal();
  factory SyncStatusModel() => _instance;
  SyncStatusModel._internal();

  DateTime? _lastSyncTime;
  bool _isDataStale = false;
  bool _isSyncing = false;
  int _pendingCount = 0;

  DateTime? get lastSyncTime => _lastSyncTime;
  bool get isDataStale => _isDataStale;
  bool get isSyncing => _isSyncing;
  int get pendingCount => _pendingCount;

  /// Carrega o status inicial do disco
  Future<void> loadStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt('sync_timestamp_global_sync');

    if (last != null) {
      _lastSyncTime = DateTime.fromMillisecondsSinceEpoch(last);
      _checkStaleness();
    } else {
      _isDataStale = true;
    }

    await loadPendingCount();
    notifyListeners();
  }

  /// Atualiza o timestamp de sincronização global e notifica ouvintes
  Future<void> updateGlobalSyncTimestamp() async {
    final now = DateTime.now();
    _lastSyncTime = now;
    _isDataStale = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      'sync_timestamp_global_sync',
      now.millisecondsSinceEpoch,
    );

    await loadPendingCount();
    notifyListeners();
  }

  /// Carrega contagem de leituras pendentes de sync
  Future<void> loadPendingCount() async {
    try {
      if (kIsWeb) {
        _pendingCount = 0;
        return;
      }
      final db = await LocalDatabaseService().database;
      final result = await db.rawQuery(
        "SELECT COUNT(*) as cnt FROM leituras WHERE sync = 0 OR sync IS NULL",
      );
      _pendingCount = (result.first['cnt'] as int?) ?? 0;
    } catch (_) {
      _pendingCount = 0;
    }
  }

  /// Marca início de sync
  void setSyncing(bool value) {
    _isSyncing = value;
    notifyListeners();
  }

  void _checkStaleness() {
    if (_lastSyncTime == null) {
      _isDataStale = true;
      return;
    }
    final age = DateTime.now().difference(_lastSyncTime!);
    const fortyEightHours = Duration(hours: 48);
    _isDataStale = age > fortyEightHours;
  }
}
