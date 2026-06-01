import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:jxlog/log.dart';
import 'package:jxrdata/jxrdata.dart'; // Ajuste conforme seu import real
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A classe JxTable gerencia a dualidade entre SQLite (Local) e Supabase (Remoto).
/// Ela atua como um padrão "Adapter" ou "Strategy", decidindo onde persistir dados.
class JxTable {
  final JxModel model;
  final Database? db;
  final SupabaseClient? supabaseClient;

  // Cache do nome e colunas para evitar acesso repetitivo ao model
  late final String tableName;
  late final String columnsSql;

  JxTable(this.model, [this.db, this.supabaseClient]) {
    _init();
  }

  JxTable.of(this.model, [this.db, this.supabaseClient]) {
    _init();
  }

  void _init() {
    tableName = model.tableName;
    final fields = model.fields;

    if (tableName.isEmpty) {
      throw Exception('Nome da tabela vazio no JxModel.');
    }

    // Se fields for nulo, tenta usar o defineFields se disponível ou lança erro
    if (fields == null || fields.isEmpty) {
      // Dependendo da sua implementação do JxModel novo, pode ser necessário instanciar
      // throw Exception('Campos vazios no JxModel.');
    }

    columnsSql = fields?.map((field) => field.dbName).join(', ') ?? '*';
  }

  /// Helper para determinar se usamos banco local (SQLite) ou remoto direto.
  /// No Web, sempre usamos remoto. No Mobile/Desktop, usamos local se o DB foi fornecido.
  bool get _isLocal => !kIsWeb && db != null;

  /// Retorna a lista de campos SQL (útil para selects)
  String get fieldsList => columnsSql;

  // --------------------------------------------------------------------------
  // -- OPERAÇÕES DE ESTRUTURA (DDL) ------------------------------------------
  // --------------------------------------------------------------------------

  Future<void> createTable() async {
    if (!_isLocal) {
      JxLog.trace('Ambiente Web/Remoto: Criação de tabela SQLite ignorada.');
      return;
    }

    final sql = 'CREATE TABLE IF NOT EXISTS $tableName ($columnsSql)';
    JxLog.info('SQLite: Criando tabela $tableName');
    await db!.execute(sql);
  }

  // --------------------------------------------------------------------------
  // -- CRUD (Create, Read, Update, Delete) ----------------------------------
  // --------------------------------------------------------------------------

  /// Retorna todos os registros.
  Future<List<JxModel>> getRecords() async {
    final List<Map<String, dynamic>> maps = _isLocal
        ? await _localGetAll()
        : await _remoteGetAll();

    return JxTable.fromMaps(maps, model);
  }

  /// Retorna registro por ID.
  Future<JxModel?> getRecordById(int id) async {
    final map = _isLocal ? await _localGetById(id) : await _remoteGetById(id);

    if (map != null) {
      return JxTable.fromMap(map, model);
    }
    return null;
  }

  /// Insere registro. Retorna o ID do novo registro.
  Future<int> insertRecord(Map<String, dynamic> recordData) async {
    // Adiciona timestamp local para sincronização incremental
    // Apenas se o modelo tiver o campo definido
    if (_isLocal && !recordData.containsKey('local_updated_at')) {
      // Verifica se o modelo tem o campo local_updated_at
      final hasLocalUpdatedAt = model.defineFields.any(
        (field) => field.dbName == 'local_updated_at',
      );

      if (hasLocalUpdatedAt) {
        recordData['local_updated_at'] = DateTime.now().millisecondsSinceEpoch;
      }
    }

    if (_isLocal) {
      return await _localInsert(recordData);
    } else {
      return await _remoteInsert(recordData);
    }
  }

  /// Atualiza registro. Retorna número de linhas afetadas.
  Future<int> updateRecord(Map<String, dynamic> recordData) async {
    // Atualiza timestamp local para sincronização incremental
    // Apenas se o modelo tiver o campo definido
    if (_isLocal) {
      final hasLocalUpdatedAt = model.defineFields.any(
        (field) => field.dbName == 'local_updated_at',
      );

      if (hasLocalUpdatedAt) {
        recordData['local_updated_at'] = DateTime.now().millisecondsSinceEpoch;
      }

      return await _localUpdate(recordData);
    } else {
      return await _remoteUpdate(recordData);
    }
  }

  /// Deleta registro por ID.
  Future<int> deleteRecord(int id) async {
    if (_isLocal) {
      return await _localDelete(id);
    } else {
      return await _remoteDelete(id);
    }
  }

  /// Deleta TUDO (Cuidado).
  Future<void> deleteAllRecords() async {
    if (_isLocal) {
      await db!.delete(tableName);
    } else {
      if (supabaseClient == null) throw Exception('Supabase Client null');
      await supabaseClient!
          .from(tableName)
          .delete()
          .neq('id', -1); // Delete all hack (safe mode usually requires where)
    }
  }

  // --------------------------------------------------------------------------
  // -- FILTROS AVANÇADOS (Where String) --------------------------------------
  // --------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> getAllMaps({
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    if (_isLocal) {
      return await db!.query(tableName, where: where, whereArgs: whereArgs);
    } else {
      return await _remoteGetWithFilter(where, whereArgs);
    }
  }

  // --------------------------------------------------------------------------
  // -- IMPLEMENTAÇÃO: SQLite (Local) -----------------------------------------
  // --------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> _localGetAll() async {
    return await db!.query(tableName);
  }

  Future<Map<String, dynamic>?> _localGetById(int id) async {
    final maps = await db!.query(tableName, where: 'id = ?', whereArgs: [id]);
    return maps.isNotEmpty ? maps.first : null;
  }

  Future<int> _localInsert(Map<String, dynamic> data) async {
    return await db!.insert(
      tableName,
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> _localUpdate(Map<String, dynamic> data) async {
    final id = data['id'];
    return await db!.update(tableName, data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> _localDelete(int id) async {
    return await db!.delete(tableName, where: 'id = ?', whereArgs: [id]);
  }

  // --------------------------------------------------------------------------
  // -- IMPLEMENTAÇÃO: Supabase (Remoto) --------------------------------------
  // --------------------------------------------------------------------------

  SupabaseClient get _supa {
    if (supabaseClient == null) {
      throw Exception('Supabase Client não inicializado');
    }
    return supabaseClient!;
  }

  Future<List<Map<String, dynamic>>> _remoteGetAll() async {
    final response = await _supa.from(tableName).select();
    return List<Map<String, dynamic>>.from(response);
  }

  Future<Map<String, dynamic>?> _remoteGetById(int id) async {
    final response = await _supa.from(tableName).select().eq('id', id);
    if (response.isNotEmpty) {
      return response.first;
    }
    return null;
  }

  Future<int> _remoteInsert(Map<String, dynamic> data) async {
    // .select() no final é crucial para recuperar o ID gerado pelo Postgres
    final response = await _supa.from(tableName).insert(data).select();
    if (response.isNotEmpty) {
      return response.first['id'] ?? 0;
    }
    return 0;
  }

  Future<int> _remoteUpdate(Map<String, dynamic> data) async {
    final id = data['id'];
    // Remove ID do payload para evitar erro de update na PK (opcional, depende do banco)
    final updateData = Map<String, dynamic>.from(data)..remove('id');

    final response = await _supa
        .from(tableName)
        .update(updateData)
        .eq('id', id)
        .select();

    return response.length;
  }

  Future<int> _remoteDelete(int id) async {
    final response = await _supa.from(tableName).delete().eq('id', id).select();
    return response.length;
  }

  /// Tenta converter uma string SQL "WHERE" simples para filtros Supabase.
  /// NOTA: Isso é frágil e suporta apenas condições simples (=, >, <).
  Future<List<Map<String, dynamic>>> _remoteGetWithFilter(
    String? where,
    List<dynamic>? whereArgs,
  ) async {
    var query = _supa.from(tableName).select(columnsSql);

    if (where != null && whereArgs != null && where.isNotEmpty) {
      // Divide por AND. Ex: "id = ? AND status > ?"
      final parts = where.split(RegExp(r'\s+AND\s+', caseSensitive: false));

      for (int i = 0; i < parts.length; i++) {
        if (i >= whereArgs.length) break; // Segurança

        final part = parts[i].trim();
        final value = whereArgs[i];

        if (part.contains('=')) {
          final col = part.split('=')[0].trim();
          query = query.eq(col, value);
        } else if (part.contains('>')) {
          final col = part.split('>')[0].trim();
          query = query.gt(col, value);
        } else if (part.contains('<')) {
          final col = part.split('<')[0].trim();
          query = query.lt(col, value);
        } else if (part.toLowerCase().contains('like')) {
          final col = part
              .split(RegExp(r'\s+LIKE\s+', caseSensitive: false))[0]
              .trim();
          query = query.like(col, value);
        }
      }
    }

    final response = await query.order('id', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  // --------------------------------------------------------------------------
  // -- SYNC & UTILS ----------------------------------------------------------
  // --------------------------------------------------------------------------

  /// Converte Maps -> Models usando a nova arquitetura do JxModel
  static List<JxModel> fromMaps(
    List<Map<String, dynamic>> maps,
    JxModel prototype,
  ) {
    if (maps.isEmpty) return [];
    // Assume que prototype tem os fields definidos
    final fields = prototype.fields ?? [];
    return maps.map((map) => JxModel.fromJson(map, fields)).toList();
  }

  static JxModel fromMap(Map<String, dynamic> map, JxModel prototype) {
    return JxModel.fromJson(map, prototype.fields ?? []);
  }

  /// Sincroniza [Supabase -> Local]
  Future<void> syncFromSupabase() async {
    if (!_isLocal) return;

    try {
      final remoteData = await _remoteGetAll();

      await db!.transaction((txn) async {
        // Limpa tabela local
        await txn.delete(tableName);

        // Insere em lote
        final batch = txn.batch();
        for (var map in remoteData) {
          batch.insert(
            tableName,
            map,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      });

      JxLog.info('Sync DOWN ($tableName): ${remoteData.length} registros.');
    } catch (e) {
      JxLog.error('Erro Sync DOWN ($tableName): $e');
    }
  }

  /// Sincroniza [Local -> Supabase]
  /// Estratégia simples: Loop e Upsert.
  /// Idealmente deveria usar um campo 'last_modified' ou tabela de log de alterações.
  Future<void> syncToSupabase() async {
    if (!_isLocal) return;

    try {
      final localData = await _localGetAll();

      int count = 0;
      for (var record in localData) {
        // Upsert no Supabase
        await _supa.from(tableName).upsert(record);
        count++;
      }

      JxLog.info('Sync UP ($tableName): $count registros enviados.');
    } catch (e) {
      JxLog.error('Erro Sync UP ($tableName): $e');
    }
  }
}
