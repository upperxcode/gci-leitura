import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:gci/core/components/database_manager.dart';
import 'package:jxlog/jx_log.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';

class AutoSyncService {
  static final AutoSyncService _instance = AutoSyncService._internal();
  factory AutoSyncService() => _instance;
  AutoSyncService._internal();

  Timer? _timer;
  bool _isRunning = false;

  // Configuração de Intervalos
  static const Duration _debugInterval = Duration(seconds: 60);
  static const Duration _prodInterval = Duration(minutes: 5);

  Duration get _interval => kDebugMode ? _debugInterval : _prodInterval;

  void start() {
    if (_isRunning) return;

    JxLog.info(
      '🔄 AutoSyncService: Iniciado (Intervalo: ${_interval.inSeconds}s)',
    );
    _isRunning = true;

    // Executa imediatamente ao iniciar (opcional, ou espera o primeiro tick)
    _runSync();

    _timer = Timer.periodic(_interval, (timer) async {
      await _runSync();
    });
  }

  void stop() {
    _timer?.cancel();
    _isRunning = false;
    JxLog.info('⏹️ AutoSyncService: Parado.');
  }

  Future<void> _runSync() async {
    // 1. Verifica conectividade antes de tentar
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none) ||
        connectivityResult.isEmpty) {
      JxLog.info('⚠️ AutoSync: Sem conexão. Pular.');
      return;
    }

    try {
      // Usa o uploadOnlySync (mais leve) para o automático
      await DatabaseManager().uploadOnlySync();
    } catch (e) {
      JxLog.error('❌ AutoSync: Erro durante execução - $e');
    }
  }
}
