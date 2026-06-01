import 'package:flutter/foundation.dart';
import 'package:gci_common/gci_common.dart'
    hide JxTable; // Evita conflito com local
import 'dart:io';
import 'package:gci/core/components/jx_table.dart';
// RemoteLeituraModel vem do gci_common (exportado via gci_common.dart)

import 'package:gci/core/models/table_sync.dart';
import 'package:gci/core/models/sync_status_model.dart';
import 'package:gci/core/utils/funcs.dart';
import 'package:gci/core/data/local_database_service.dart';
import 'package:jxlog/log.dart';
import 'package:jxrdata/core/jx_model.dart';
import 'package:gci/core/services/storage_service.dart';
import 'package:gci/core/utils/app_constants.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DatabaseManager implements IDatabaseManager {
  static final DatabaseManager _instance = DatabaseManager._internal();
  factory DatabaseManager() => _instance;
  DatabaseManager._internal();

  @override
  Future<Database> get database async => await LocalDatabaseService().database;

  /// Sincronização completa (bidirecional): Download + Upload
  /// Usada em: Login inicial + Clique manual no botão de sincronização
  Future<bool> fullSync() async {
    JxLog.info('🔄 FULL SYNC: Iniciando sincronização bidirecional...');
    SyncStatusModel().setSyncing(true);

    try {
      // 0. Recupera IDs de condomínios acessíveis
      final accessibleIds = await _getAccessibleCondominioIds();
      if (accessibleIds == null) {
        JxLog.warn('OFFLINE: Full sync abortado.');
        return false; // Offline
      }

      // 1. Download de tabelas de referência
      final readonlySuccess = await _syncReadonlyTables(
        allowedCondominioIds: accessibleIds,
      );

      // 2. Download de leituras existentes
      bool leiturasDownloadSuccess = true;
      try {
        leiturasDownloadSuccess = await _syncLeituras(
          allowedCondominioIds: accessibleIds,
        );
      } catch (e) {
        if (_isNetworkError(e)) {
          JxLog.warn('Download de leituras falhou (offline).');
          leiturasDownloadSuccess = false;
        } else {
          rethrow;
        }
      }

      // 2.2 Download de chamados existentes
      bool chamadosDownloadSuccess = true;
      try {
        chamadosDownloadSuccess = await _syncChamados(
          allowedCondominioIds: accessibleIds,
        );
      } catch (e) {
        if (_isNetworkError(e)) {
          JxLog.warn('Download de chamados falhou (offline).');
          chamadosDownloadSuccess = false;
        } else {
          rethrow;
        }
      }

      // 3. Upload de leituras e chamados pendentes
      final uploadSuccess = await uploadPendingLeituras();
      final uploadChamadosSuccess = await uploadPendingChamados();

      // 4. Atualiza timestamp GLOBAL apenas se sucesso
      if (readonlySuccess &&
          leiturasDownloadSuccess &&
          chamadosDownloadSuccess &&
          uploadSuccess &&
          uploadChamadosSuccess) {
        await SyncStatusModel().updateGlobalSyncTimestamp();
        JxLog.info('✅ FULL SYNC: Completo com sucesso!');

        // Executa a purga de fotos remotas antigas de forma assíncrona
        purgeOldRemotePhotos();

        return true;
      } else {
        JxLog.warn('⚠️ FULL SYNC: Parcialmente concluído.');
        return false;
      }
    } catch (e) {
      JxLog.error('❌ FULL SYNC: Erro - $e');
      return false;
    } finally {
      SyncStatusModel().setSyncing(false);
    }
  }

  /// Sincronização apenas upload (unidirecional): APENAS dados pendentes
  /// Usada em: Timer periódico automático (1min debug / 5min prod)
  Future<bool> uploadOnlySync() async {
    JxLog.info('⬆️ UPLOAD-ONLY SYNC: Enviando dados pendentes...');
    SyncStatusModel().setSyncing(true);
    try {
      final successLeituras = await uploadPendingLeituras();
      final successChamados = await uploadPendingChamados();
      final success = successLeituras && successChamados;
      if (success) {
        await SyncStatusModel().updateGlobalSyncTimestamp();
        JxLog.info('✅ UPLOAD-ONLY SYNC: Concluído.');
      } else {
        JxLog.warn('⚠️ UPLOAD-ONLY SYNC: Falhou (offline ou sem dados).');
      }
      return success;
    } finally {
      SyncStatusModel().setSyncing(false);
    }
  }

  /// Verifica se os dados locais estão desatualizados (>48 horas)
  Future<bool> isDataStale() async {
    final prefs = await SharedPreferences.getInstance();
    final lastSync = prefs.getInt('sync_timestamp_global_sync');
    if (lastSync == null) return true; // Nunca sincronizou

    final age = DateTime.now().millisecondsSinceEpoch - lastSync;
    const fortyEightHours = 48 * 60 * 60 * 1000;
    return age > fortyEightHours;
  }

  /// Obtém a lista de IDs de condomínios vinculados ao usuário.
  /// Retorna null se offline (preservar dados locais), [] se sem permissões (limpar).
  Future<List<int>?> _getAccessibleCondominioIds() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await client
          .from('usuario_condominio')
          .select('condominio_id')
          .eq('usuario_id', user.id)
          .timeout(const Duration(seconds: 30));

      final List<int> ids = (response as List)
          .map((r) => int.tryParse(r['condominio_id'].toString()) ?? 0)
          .where((id) => id > 0)
          .toList();

      JxLog.info('Condomínios acessíveis identificados: ${ids.length}');
      return ids;
    } catch (e) {
      JxLog.warn('Falha ao obter acessos (Modo Restrito): $e');
      // Se for erro de rede, retorna null para indicar "offline, preservar dados locais"
      // Se for outro erro (ex: permissão negada), retorna [] para indicar "limpar"
      if (_isNetworkError(e)) {
        JxLog.info('Modo OFFLINE detectado. Dados locais serão preservados.');
        return null; // Retorna null para sinalizar offline
      }
      return []; // Sem permissões, limpar
    }
  }

  bool _isNetworkError(dynamic error) {
    final errorStr = error.toString().toLowerCase();
    return errorStr.contains('socketexception') ||
        errorStr.contains('failed host lookup') ||
        errorStr.contains('network is unreachable') ||
        errorStr.contains('no address associated with hostname');
  }

  Future<void> _updateLastSyncTimestamp(String tableName) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    await prefs.setInt('sync_timestamp_$tableName', now);
  }

  Future<bool> _uploadPendingPhotos() async {
    final db = await database;
    final pendingPhotos = await db.query(
      'leituras',
      where: 'foto LIKE ?',
      whereArgs: ['PENDING:%'],
    );

    if (pendingPhotos.isEmpty) return true;

    JxLog.info('Enviando ${pendingPhotos.length} fotos pendentes...');
    final storage = SupabaseStorageService();
    int successCount = 0;
    successCount; // Avoid unused variable lint
    bool hasNetworkError = false;

    for (var record in pendingPhotos) {
      final fotoPath = record['foto'] as String;
      final localPath = fotoPath.replaceFirst('PENDING:', '');
      final file = File(localPath);

      if (!await file.exists()) {
        JxLog.warn(
          'Foto pendente não encontrada no disco: $localPath. Limpando referência para evitar loop.',
        );
        await db.update(
          'leituras',
          {
            'foto': null,
            'local_updated_at': DateTime.now().millisecondsSinceEpoch,
          },
          where: 'id = ?',
          whereArgs: [record['id']],
        );
        continue;
      }

      try {
        final fileName =
            '${record['condominio_id']}/${record['ano']}/${record['mes']}/${record['lote_id']}_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final uploadedUrl = await storage.uploadFile(file, fileName);

        if (uploadedUrl != null) {
          await db.update(
            'leituras',
            {
              'foto': uploadedUrl,
              'local_updated_at': DateTime.now().millisecondsSinceEpoch,
            },
            where: 'id = ?',
            whereArgs: [record['id']],
          );
          try {
            await file.delete();
          } catch (_) {}
          successCount++;
        }
      } catch (e) {
        if (_isNetworkError(e)) {
          hasNetworkError = true;
          break;
        }
        JxLog.error('Erro ao processar upload de foto individual: $e');
      }
    }
    return !hasNetworkError;
  }

  Future<bool> uploadPendingLeituras() async {
    final supabase = Supabase.instance.client;
    final photosSuccess = await _uploadPendingPhotos();
    final db = await database;

    final pendingRecords = await db.query(
      'leituras',
      where: 'sync = 0 OR sync IS NULL',
    );
    List<dynamic> syncedIds = [];
    bool hasNetworkError = !photosSuccess;

    if (pendingRecords.isNotEmpty && !hasNetworkError) {
      for (var record in pendingRecords) {
        final data = JxModel.fromJson(
          record,
          RemoteLeituraModel().defineFields,
        ).field2Json();
        final localId = record['id'];
        data.remove('id');
        data.remove('created_at');

        final fotoVal = data['foto']?.toString().toLowerCase();
        if (fotoVal != null &&
            (fotoVal.startsWith('pending:') ||
                fotoVal.startsWith('/data/user/') ||
                fotoVal.startsWith('/storage/'))) {
          data.remove('foto');
        }

        try {
          if (data['condominio_id'] == null ||
              data['lote_id'] == null ||
              data['mes'] == null ||
              data['ano'] == null) {
            continue;
          }

          final existing = await supabase
              .from('leituras')
              .select('id')
              .eq('condominio_id', data['condominio_id'] as Object)
              .eq('lote_id', data['lote_id'] as Object)
              .eq('mes', data['mes'] as Object)
              .eq('ano', data['ano'] as Object)
              .eq('tipo_leitura_id', data['tipo_leitura_id'] as Object)
              .maybeSingle();

          if (existing != null) {
            await supabase
                .from('leituras')
                .update(data)
                .eq('id', existing['id']);
          } else {
            await supabase.from('leituras').insert(data);
          }
          syncedIds.add(localId);
        } catch (e) {
          if (_isNetworkError(e)) {
            hasNetworkError = true;
            break;
          }
        }
      }

      if (syncedIds.isNotEmpty) {
        for (var id in syncedIds) {
          if (id != null) {
            await db.update(
              'leituras',
              {'sync': 1},
              where: 'id = ?',
              whereArgs: [id],
            );
          }
        }
        await _updateLastSyncTimestamp('leituras');
      }
    }
    return !hasNetworkError;
  }

  Future<bool> uploadPendingChamados() async {
    final supabase = Supabase.instance.client;
    final db = await database;

    final pendingRecords = await db.query(
      'chamados',
      where: 'sync = 0 OR sync IS NULL',
    );
    List<dynamic> syncedIds = [];
    bool hasNetworkError = false;

    if (pendingRecords.isNotEmpty) {
      JxLog.info('Enviando ${pendingRecords.length} chamados pendentes...');
      for (var record in pendingRecords) {
        final data = Map<String, dynamic>.from(record);
        final localId = record['id'];

        // Remove campos locais
        data.remove('sync');
        data.remove('local_updated_at');
        // Mantém o ID pois é UUID e foi gerado localmente no offline insert

        try {
          final existing = await supabase
              .from('chamados')
              .select('id')
              .eq('id', localId as Object)
              .maybeSingle();

          if (existing != null) {
            await supabase
                .from('chamados')
                .update(data)
                .eq('id', localId as Object);
          } else {
            await supabase.from('chamados').insert(data);
          }
          syncedIds.add(localId);
        } catch (e) {
          if (_isNetworkError(e)) {
            hasNetworkError = true;
            break;
          } else {
            JxLog.error('Erro ao sincronizar chamado $localId: $e');
          }
        }
      }

      if (syncedIds.isNotEmpty) {
        for (var id in syncedIds) {
          if (id != null) {
            await db.update(
              'chamados',
              {'sync': 1},
              where: 'id = ?',
              whereArgs: [id],
            );
          }
        }
        await _updateLastSyncTimestamp('chamados');
      }
    }
    return !hasNetworkError;
  }

  Future<bool> _syncChamados({List<int>? allowedCondominioIds}) async {
    JxLog.info('Sincronizando chamados...');
    final supabase = Supabase.instance.client;
    final db = await database;

    // Primeiro garante o upload dos pendentes
    final uploadSuccess = await uploadPendingChamados();
    if (!uploadSuccess) {
      return false;
    }

    try {
      var query = supabase
          .from('chamados')
          .select(
            'id, titulo, descricao, status, prioridade, categoria, solicitante_id, responsavel_id, ativo_id, plano_origem_id, data_abertura, data_fechamento, condominio_id, administradora_id, created_at, updated_at',
          );

      if (allowedCondominioIds != null && allowedCondominioIds.isNotEmpty) {
        query = query.filter(
          'condominio_id',
          'in',
          '(${allowedCondominioIds.join(",")})',
        );
      } else if (allowedCondominioIds != null) {
        JxLog.info('Redução de tráfego: Sem condomínios. Pull de chamados ignorado.');
        return true;
      }

      final response = await query;
      JxLog.info('Pull de chamados: ${response.length} registros recebidos.');
      final sqlData = sqliteNormatize(response);

      await db.transaction((txn) async {
        // Limpa apenas registros já sincronizados
        await txn.delete('chamados', where: 'sync = 1 OR sync IS NULL');

        final batch = txn.batch();
        for (var record in sqlData) {
          final localRec = Map<String, dynamic>.from(record);
          localRec['sync'] = 1;
          localRec['local_updated_at'] = DateTime.now().millisecondsSinceEpoch;
          localRec['ativo'] = 1;

          batch.insert(
            'chamados',
            localRec,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      });
      return true;
    } catch (e) {
      JxLog.error('Erro ao baixar chamados: $e');
      return !_isNetworkError(e);
    }
  }

  Future<bool> _syncLeituras({List<int>? allowedCondominioIds}) async {
    JxLog.info('Sincronizando leituras...');
    final supabase = Supabase.instance.client;
    final db = await database;
    final localLeituras = await db.query(
      'leituras',
      where: 'sync = 0 OR sync IS NULL',
    );
    bool hasNetworkError = false;
    List<dynamic> syncedIds = [];

    // UPLOAD
    if (localLeituras.isNotEmpty) {
      for (var localRec in localLeituras) {
        final data = JxModel.fromJson(
          localRec,
          RemoteLeituraModel().defineFields,
        ).field2Json();
        final localId = localRec['id'];
        data.remove('id');
        data.remove('created_at');
        final fotoVal = data['foto']?.toString().toLowerCase();
        if (fotoVal != null &&
            (fotoVal.startsWith('pending:') ||
                fotoVal.startsWith('/data/user/') ||
                fotoVal.startsWith('/storage/'))) {
          data.remove('foto');
        }

        try {
          if (data['condominio_id'] == null || data['lote_id'] == null) {
            continue;
          }
          final existing = await supabase
              .from('leituras')
              .select('id')
              .eq('condominio_id', data['condominio_id'] as Object)
              .eq('lote_id', data['lote_id'] as Object)
              .eq('mes', data['mes'] as Object)
              .eq('ano', data['ano'] as Object)
              .eq('tipo_leitura_id', data['tipo_leitura_id'] as Object)
              .maybeSingle();
          if (existing != null) {
            await supabase
                .from('leituras')
                .update(data)
                .eq('id', existing['id']);
          } else {
            await supabase.from('leituras').insert(data);
          }
          syncedIds.add(localId);
        } catch (e) {
          if (_isNetworkError(e)) {
            hasNetworkError = true;
            break;
          }
        }
      }
      if (syncedIds.isNotEmpty) {
        for (var id in syncedIds) {
          if (id != null) {
            await db.update(
              'leituras',
              {'sync': 1},
              where: 'id = ?',
              whereArgs: [id],
            );
          }
        }
      }
    }

    // PULL
    if (!hasNetworkError) {
      try {
        var query = supabase
            .from('leituras')
            .select(
              'id, ano, mes, tipo_leitura_id, condominio_id, lote_id, anterior, atual, foto, ocr, editado, administradora_id, created_at',
            );

        if (allowedCondominioIds != null && allowedCondominioIds.isNotEmpty) {
          query = query.filter(
            'condominio_id',
            'in',
            '(${allowedCondominioIds.join(",")})',
          );
        } else if (allowedCondominioIds != null) {
          JxLog.info(
            'Redução de tráfego: Sem condomínios. Pull de leituras ignorado.',
          );
          return true;
        }

        final response = await query;
        // await _saveLeiturasToLocalDb(db, sqliteNormatize(response));
        JxLog.info('Pull de leituras: ${response.length} registros');

        final ninetyDaysAgo = DateTime.now()
            .subtract(const Duration(days: 90))
            .millisecondsSinceEpoch;
        await db.delete(
          'leituras',
          where: 'ativo = 0 OR created_at < ?',
          whereArgs: [
            DateTime.fromMillisecondsSinceEpoch(
              ninetyDaysAgo,
            ).toIso8601String(),
          ],
        );
      } catch (e) {
        if (_isNetworkError(e)) hasNetworkError = true;
      }
    }
    return !hasNetworkError;
  }

  // Future<void> _saveLeiturasToLocalDb(
  //   Database db,
  //   List<Map<String, dynamic>> records,
  // ) async {
  //   final leituraTable = JxTable(LeituraModel(), db);
  //   final now = DateTime.now().millisecondsSinceEpoch;
  //   for (var record in records) {
  //     record['local_updated_at'] = now;
  //     record['ativo'] = 1;
  //     record['sync'] = 1;
  //     await leituraTable.insertRecord(record);
  //   }
  // }

  Future<bool> _syncReadonlyTables({List<int>? allowedCondominioIds}) async {
    JxLog.info('Sincronizando tabelas somente leitura...');
    bool allSuccess = true;
    for (final tableInfo in readonlyTablesToSync) {
      try {
        await _syncReadonlyTable(
          tableInfo.localTableName,
          tableInfo.supabaseTableName,
          tableInfo.modelInstance,
          allowedCondominioIds: allowedCondominioIds,
        );
      } catch (e) {
        if (_isNetworkError(e)) {
          allSuccess = false;
        } else {
          JxLog.error('Erro ao sincronizar "${tableInfo.localTableName}": $e');
        }
      }
    }
    return allSuccess;
  }

  Future<void> _syncReadonlyTable(
    String localTableName,
    String supabaseTableName,
    JxModel modelInstance, {
    List<int>? allowedCondominioIds,
  }) async {
    try {
      final supabase = Supabase.instance.client;
      final db = await database;
      final localTable = JxTable(modelInstance, db);

      var query = supabase
          .from(supabaseTableName)
          .select(localTable.fieldsList);

      // IMPORTANTE: Se allowedCondominioIds for NULL, significa que estamos OFFLINE.
      // Neste caso, NÃO devemos limpar os dados locais, apenas abortar a sincronização.
      if (allowedCondominioIds == null) {
        JxLog.info(
          "Modo OFFLINE: Preservando dados locais de '$localTableName'. Sincronização abortada.",
        );
        return; // Sai sem limpar nem sincronizar
      }

      if (allowedCondominioIds.isEmpty) {
        // Se for uma tabela que DEPENDE do condomínio e a lista está vazia (ONLINE mas sem acesso),
        // limpa local
        if (supabaseTableName == 'condominios' ||
            localTableName == 'lotes' ||
            localTableName == 'condominio_configs') {
          await localTable.deleteAllRecords();
          JxLog.info(
            "Multi-Tenant ONLINE: Usuário sem acesso. Tabela local '$localTableName' limpa.",
          );
          return;
        }
      }

      // Aplica filtros apenas se temos a lista de IDs (online com permissões)
      if (allowedCondominioIds.isNotEmpty) {
        if (supabaseTableName == 'condominios') {
          query = query.filter(
            'id',
            'in',
            '(${allowedCondominioIds.join(",")})',
          );
        } else if (localTableName == 'lotes' ||
            localTableName == 'condominio_configs') {
          query = query.filter(
            'condominio_id',
            'in',
            '(${allowedCondominioIds.join(",")})',
          );
        }
      }

      final response = await query;
      JxLog.info(
        "Dados de '$supabaseTableName' recebidos: ${response.length} registros.",
      );
      final sqlData = sqliteNormatize(response);

      // IMPORTANTE: Garante que a tabela existe antes de tentar DELETE/INSERT
      // Isso é crucial para tabelas novas adicionadas ao schema
      await localTable.createTable();

      // Usar TRANSACAO para garantir integridade (Atomicidade)
      // Se falhar no meio, as deleções são revertidas
      await db.transaction((txn) async {
        final batch = txn.batch();
        // Limpa a tabela alvo apenas dentro da transação
        batch.delete(localTableName);
        for (final recordMap in sqlData) {
          batch.insert(
            localTableName,
            recordMap,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      });

      JxLog.info("Sync ATÔMICO de '$localTableName' concluído com sucesso.");
    } catch (e) {
      if (!_isNetworkError(e)) rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> query(
    String tableName, {
    String? orderBy,
  }) async {
    try {
      final db = await database;
      final tables = await db.query(
        'sqlite_master',
        where: 'type = ? AND name = ?',
        whereArgs: ['table', tableName],
      );
      if (tables.isEmpty) return [];
      return await db.query(tableName, orderBy: orderBy);
    } catch (e) {
      return [];
    }
  }

  /// Limpa todas as tabelas locais (Geralmente usado no Logout)
  @override
  Future<void> clearLocalDatabase() async {
    try {
      if (kIsWeb) {
        JxLog.info('Ambiente Web detectado. Limpeza de banco SQLite ignorada.');
        return;
      }

      final db = await database;
      final tables = await db.query(
        'sqlite_master',
        where: 'type = ? AND name NOT LIKE ?',
        whereArgs: ['table', 'sqlite_%'],
      );

      final batch = db.batch();
      for (var table in tables) {
        final tableName = table['name'] as String;
        batch.delete(tableName);
      }
      await batch.commit(noResult: true);
      JxLog.info('Banco local limpo com sucesso.');
    } catch (e) {
      JxLog.error('Erro ao limpar banco local: $e');
    }
  }

  /// Expira e deleta do Supabase Storage fotos com mais de `storageRetentionDays` dias.
  /// Atualiza o campo `foto` para null tanto local quanto remotamente.
  Future<void> purgeOldRemotePhotos() async {
    try {
      final days = storageRetentionDays;
      final limitDate = DateTime.now().subtract(Duration(days: days));
      final limitDateStr = limitDate.toIso8601String().replaceAll('T', ' ').substring(0, 19);

      final db = await database;
      // Seleciona fotos remotas salvas há mais de X dias
      final records = await db.query(
        'leituras',
        where: "foto LIKE 'http%' AND created_at < ?",
        whereArgs: [limitDateStr],
      );

      if (records.isEmpty) {
        JxLog.info('🧹 PURGE: Nenhuma foto remota antiga para expirar.');
        return;
      }

      JxLog.info('🧹 PURGE: Expurgando ${records.length} fotos remotas antigas (> $days dias)...');
      final storage = SupabaseStorageService();
      final supabase = Supabase.instance.client;

      for (var record in records) {
        final id = record['id'];
        final fotoUrl = record['foto']?.toString();
        if (fotoUrl == null) continue;

        final relativePath = _getBucketRelativePath(fotoUrl, 'leituras');
        if (relativePath != null) {
          try {
            // 1. Deleta do storage remoto
            await storage.deleteFile(relativePath);
            JxLog.info('🧹 PURGE: Foto deletada do bucket: $relativePath');

            // 2. Atualiza no banco local para limpar a referência remota
            await db.update(
              'leituras',
              {
                'foto': null,
                'local_updated_at': DateTime.now().millisecondsSinceEpoch,
                'sync': 0, // Garante que a atualização será sincronizada se offline
              },
              where: 'id = ?',
              whereArgs: [id],
            );

            // 3. Tenta atualizar imediatamente na tabela remota do Supabase
            // (Para garantir consistência caso esteja online agora)
            try {
              await supabase
                  .from('leituras')
                  .update({'foto': null})
                  .eq('condominio_id', record['condominio_id'] as Object)
                  .eq('lote_id', record['lote_id'] as Object)
                  .eq('mes', record['mes'] as Object)
                  .eq('ano', record['ano'] as Object)
                  .eq('tipo_leitura_id', record['tipo_leitura_id'] as Object);
              JxLog.info('🧹 PURGE: Tabela remota atualizada (foto=null) para leitura ID: $id');
            } catch (se) {
              JxLog.warn('🧹 PURGE: Falha ao atualizar tabela remota (será sincronizado depois): $se');
            }
          } catch (e) {
            JxLog.error('🧹 PURGE: Falha ao processar expurgo para leitura ID $id: $e');
          }
        }
      }
      JxLog.info('✅ PURGE: Processo de expurgo de fotos concluído.');
    } catch (e) {
      JxLog.error('❌ PURGE: Erro geral na rotina de expurgo - $e');
    }
  }

  String? _getBucketRelativePath(String url, String bucketId) {
    final marker = '/object/public/$bucketId/';
    final index = url.indexOf(marker);
    if (index == -1) return null;
    return url.substring(index + marker.length);
  }
}
