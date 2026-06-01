import 'package:flutter/foundation.dart';
import 'package:gci/core/utils/app_constants.dart';
import 'package:gci_common/services/profile_service.dart';
import 'package:get_it/get_it.dart';
import 'package:uuid/uuid.dart';
import 'package:jxlog/jx_log.dart';
import 'package:jxwidgets/widgets/core/filter_express.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gci/core/components/database_manager.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:sqflite/sqflite.dart';
import 'package:jxcore/exceptions/base_exceptions.dart';

class SupabaseDataSource implements JxDataSource {
  late final SupabaseClient _supabase;
  SupabaseClient get client => _supabase;

  final String tableName;
  String _writeTableName;
  String get writeTable => _writeTableName;

  set writeTable(String value) {
    _writeTableName = value;
  }

  final _profile = GetIt.I.get<ProfileService>();

  SupabaseDataSource(
    this.tableName, {
    String? writeTableName,
    SupabaseClient? client,
  }) : _writeTableName = writeTableName ?? tableName.replaceAll('_view', ''),
       _supabase = client ??
           (GetIt.I.isRegistered<SupabaseClient>()
               ? GetIt.I.get<SupabaseClient>()
               : Supabase.instance.client);

  /// Define se a plataforma atual suporta persistência offline (Apenas Android/Mobile)
  bool get _isOfflineSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  // ... (Métodos de Leitura fetchData, fetchAll, fetchList permanecem iguais) ...
  @override
  Future<Map<String, dynamic>?> fetchData(String id) async {
    try {
      dynamic query = client.from(tableName).select();

      final administradoraId = _profile.administradora;
      final effectiveCondoId = _profile.condominioId;

      // 1. Segurança: Administradora
      if (!globalTables.contains(writeTable) && administradoraId != null) {
        query = query.eq('administradora_id', administradoraId);
      }

      // 2. Segurança: Condomínio
      if (!tablesWithoutCondominioId.contains(writeTable) &&
          effectiveCondoId != null) {
        query = query.eq('condominio_id', effectiveCondoId);
      }

      // 3. Busca por ID (Suporta Filtros Compostos: "id:10;pessoa_id:10")
      if (id.contains(';') && id.contains(':')) {
        final pairs = id.split(';');
        for (var p in pairs) {
          final parts = p.split(':');
          if (parts.length == 2) {
            query = query.eq(parts[0].trim(), parts[1].trim());
          }
        }
      } else {
        query = query.eq('id', id);
      }

      // 4. Limit 1 para evitar PGRST116 (Multiplicity Error)
      final result = await query
          .order('id', ascending: false)
          .limit(1)
          .maybeSingle();

      if (result == null) {
        JxLog.info(
          'fetchData: Nenhum registro encontrado ($tableName, id: $id)',
        );
      }

      return result;
    } catch (e) {
      JxLog.error('Erro fetchData ($tableName, id: $id): $e');
      return null;
    }
  }

  /// Busca a data da última alteração do condomínio para fins de sincronia.
  Future<DateTime?> getCondominioLastUpdate(int condominioId) async {
    if (condominioId < 1) return null;
    try {
      final res = await client
          .from('condominios')
          .select('last_update_at')
          .eq('id', condominioId)
          .maybeSingle();

      if (res != null && res['last_update_at'] != null) {
        return DateTime.parse(res['last_update_at']);
      }
    } catch (e) {
      JxLog.error(
        'Erro ao buscar last_update_at do condomínio $condominioId: $e',
      );
    }
    return null;
  }

  // Arquivo: gci/controllers/core/supabase_data_source.dart

  Future<List<Map<String, dynamic>>> fetchList({
    required List<JxField> fields,
    List<String> excludedSelectFields = const [],
    List<FilterExpress> filters = const [],
    required String orderBy,
  }) async {
    if (fields.isEmpty) return [];

    try {
      // 1. Inicia a Query
      dynamic query = client.from(tableName).select();

      final administradoraId = _profile.administradora;
      final effectiveCondoId = _profile.condominioId;

      // 2. Segurança: Administradora (Multi-Tenancy Global)
      if (!globalTables.contains(writeTable) && administradoraId != null) {
        JxLog.info(
          "🛡️ Aplicando filtro Administradora: $administradoraId ($writeTable)",
        );
        query = query.eq('administradora_id', administradoraId);
      }

      // 3. Segurança: Condomínio (Lógica Invertida)
      // Se a tabela NÃO está na lista de exceções, OBRIGAMOS o filtro.
      if (!tablesWithoutCondominioId.contains(writeTable)) {
        if (effectiveCondoId != null) {
          query = query.eq('condominio_id', effectiveCondoId);
          JxLog.info("Condomínio ID: $effectiveCondoId ($writeTable)");
        } else {
          JxLog.warning(
            "⚠️ Alerta: Tabela '$writeTable' acessada sem Condomínio ID.",
          );
        }
      }

      // 4. Filtros Dinâmicos (Vindos do Controller)
      if (filters.isNotEmpty) {
        for (var filter in filters) {
          JxLog.info(
            "🔍 Aplicando filtro dinâmico: ${filter.fieldName} ${filter.operator} ${filter.value}",
          );

          // Se for campo numérico e o valor for uma string vazia, ignora para evitar erro 22P02 no Postgres
          final field = fields.firstWhere(
            (f) => f.name == filter.fieldName,
            orElse: () => JxField.of('', FtString()),
          );
          if ((field.type is FtInteger || field.type is FtDouble) &&
              filter.value.toString().trim().isEmpty) {
            JxLog.info("🚫 Pulando filtro numérico vazio: ${filter.fieldName}");
            continue;
          }

          switch (filter.operator) {
            case FilterOperator.equal:
              query = query.eq(filter.fieldName, filter.value);
              break;
            case FilterOperator.contains:
              final field = fields.firstWhere(
                (f) => f.name == filter.fieldName,
                orElse: () => JxField.of('', FtString()),
              );
              if (field.type is FtInteger || field.type is FtDouble) {
                query = query.eq(filter.fieldName, filter.value);
              } else {
                query = query.ilike(filter.fieldName, '%${filter.value}%');
              }
              break;
            case FilterOperator.greaterThan:
              query = query.gt(filter.fieldName, filter.value);
              break;
            case FilterOperator.lessThan:
              query = query.lt(filter.fieldName, filter.value);
              break;
            case FilterOperator.greaterThanOrEqual:
              query = query.gte(filter.fieldName, filter.value);
              break;
            case FilterOperator.lessThanOrEqual:
              query = query.lte(filter.fieldName, filter.value);
              break;
            case FilterOperator.notEqual:
              query = query.neq(filter.fieldName, filter.value);
              break;
            case FilterOperator.startsWith:
              final field = fields.firstWhere(
                (f) => f.name == filter.fieldName,
                orElse: () => JxField.of('', FtString()),
              );
              if (field.type is FtInteger || field.type is FtDouble) {
                query = query.eq(filter.fieldName, filter.value);
              } else {
                query = query.ilike(filter.fieldName, '${filter.value}%');
              }
              break;
            case FilterOperator.endsWith:
              final field = fields.firstWhere(
                (f) => f.name == filter.fieldName,
                orElse: () => JxField.of('', FtString()),
              );
              if (field.type is FtInteger || field.type is FtDouble) {
                query = query.eq(filter.fieldName, filter.value);
              } else {
                query = query.ilike(filter.fieldName, '%${filter.value}');
              }
              break;
          }
        }
      }

      // 5. Filtro Global 'Ativo' (Soft Delete)
      // Se o campo existe no modelo e não foi filtrado explicitamente, traz apenas ativos.
      final hasAtivoField = fields.any((f) => f.name == 'ativo');
      final hasAtivoFilter = filters.any((f) => f.fieldName == 'ativo');

      if (hasAtivoField && !hasAtivoFilter) {
        query = query.eq('ativo', true);
      }

      // 5. Ordenação
      if (orderBy.isNotEmpty) {
        // Se tiver ponto (ex: tabela.campo), o Supabase pode reclamar se não for join.
        // Assumindo ordenação simples por enquanto.
        query = query.order(orderBy, ascending: true);
      }

      final response = await query;
      final list = List<Map<String, dynamic>>.from(response);
      JxLog.info(
        'SupabaseDataSource.fetchList [$tableName]: Final Query Result Count = ${list.length}',
      );
      return list;
    } catch (e) {
      JxLog.warn('Falha fetchList online ($tableName): $e');

      // FALLBACK OFFLINE (Apenas se for Android)
      if (_isOfflineSupported) {
        try {
          JxLog.info('Tentando carregar dados locais para $tableName...');
          final localData = await DatabaseManager().query(
            tableName,
            orderBy: orderBy,
          );

          if (localData.isNotEmpty) {
            final filtered = _applyMemoryFilters(localData, filters);
            JxLog.info(
              'Dados locais carregados e filtrados: ${filtered.length}',
            );
            return filtered;
          } else {
            JxLog.warn('Dados locais vazios para $tableName.');
          }
        } catch (localError) {
          JxLog.error('Erro no fallback local: $localError');
        }
      }

      return [];
    }
  }

  List<Map<String, dynamic>> _applyMemoryFilters(
    List<Map<String, dynamic>> data,
    List<FilterExpress> filters,
  ) {
    if (filters.isEmpty) return data;

    return data.where((row) {
      for (var filter in filters) {
        final rowVal = row[filter.fieldName];
        final filterVal = filter.value;

        // Skip check if field missing (or handle as null?)
        if (!row.containsKey(filter.fieldName)) continue;

        bool matches = false;
        switch (filter.operator) {
          case FilterOperator.equal:
            matches = rowVal.toString() == filterVal.toString();
            break;
          case FilterOperator.contains:
            matches = rowVal.toString().toLowerCase().contains(
              filterVal.toString().toLowerCase(),
            );
            break;
          default:
            matches = rowVal == filterVal;
        }
        if (!matches) return false;
      }
      return true;
    }).toList();
  }
  // ---------------------------------------------------------------------------
  // MÉTODOS DE ESCRITA
  // ---------------------------------------------------------------------------

  @override
  Future<Map<String, dynamic>?> saveData(
    String id,
    Map<String, dynamic> data,
  ) async {
    final bool isUpdate = id.isNotEmpty && id != '0' && id != 'null';
    Map<String, dynamic>? result;

    try {
      // 1. Tenta Salvar no SUPABASE primeiro (Direto)
      if (isUpdate) {
        result = await client
            .from(writeTable)
            .update(data)
            .eq('id', id)
            .select()
            .maybeSingle();
      } else {
        result = await client
            .from(writeTable)
            .insert(data)
            .select()
            .maybeSingle();
      }
      JxLog.info('✅ Salvo no Supabase com sucesso ($writeTable)');

      // 2. Se for Android, replica no banco local (Cache)
      if (_isOfflineSupported) {
        try {
          final db = await DatabaseManager().database;
          final payload = Map<String, dynamic>.from(data);
          if (isUpdate) {
            payload['id'] = id;
          }
          payload['sync'] = 1; // Já está no Supabase
          payload['local_updated_at'] = DateTime.now().millisecondsSinceEpoch;
          payload['ativo'] = 1;

          await db.insert(
            _writeTableName,
            payload,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          JxLog.info('💾 Cache local atualizado.');
        } catch (e) {
          JxLog.warn('Aviso: Falha ao atualizar cache local: $e');
        }
      }
    } catch (e) {
      // 3. FALLBACK OFFLINE (Apenas se for Android)
      if (!_isOfflineSupported) {
        throw _handleSupabaseError(e, _writeTableName);
      }

      try {
        JxLog.info('💾 Tentando salvamento OFFLINE...');
        final db = await DatabaseManager().database;
        final payload = Map<String, dynamic>.from(data);
        if (!isUpdate) {
          if (_writeTableName == 'chamados') {
            final localUuid = const Uuid().v4();
            payload['id'] = localUuid;
            result = Map<String, dynamic>.from(payload);
          } else {
            payload.remove('id');
          }
        } else {
          payload['id'] = id;
        }
        payload['sync'] = 0; // Pendente de sincronia
        payload['local_updated_at'] = DateTime.now().millisecondsSinceEpoch;
        payload['ativo'] = 1;

        await db.insert(
          _writeTableName,
          payload,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        JxLog.info('✅ Salvo localmente com sucesso. Pendente de sync.');
      } catch (localError) {
        JxLog.error(
          'Erro crítico no fallback local ($_writeTableName): $localError',
        );
        throw JxDatabaseException(
          'Erro ao salvar localmente: $localError',
          severity: JxSeverity.error,
        );
      }
    }
    return result;
  }

  /// Mapeia erros técnicos do Supabase para mensagens amigáveis
  JxDatabaseException _handleSupabaseError(Object error, String table) {
    if (error is PostgrestException) {
      // Violação de constraint Unique (Ex: unique_funcionario_ativo)
      if (error.code == '23505') {
        String msg =
            'Este registro já existe ou viola uma regra de exclusividade.';

        if (error.message.contains('unique_funcionario_ativo')) {
          msg =
              'Já existe um funcionário ATIVO para esta pessoa neste condomínio.';
        } else if (error.message.contains('unique_prestador_ativo')) {
          msg = 'Esta pessoa já está vinculada como prestador ativo.';
        }

        return JxDatabaseException(
          msg,
          code: error.code,
          details: error.details.toString(),
          severity: JxSeverity
              .warning, // Warning porque é um erro de negócio/validação
        );
      }

      // Outros erros do Supabase
      return JxDatabaseException(
        'Erro no banco de dados: ${error.message}',
        code: error.code,
        details: error.details.toString(),
        severity: JxSeverity.error,
      );
    }

    return JxDatabaseException(
      'Erro inesperado ao salvar: $error',
      severity: JxSeverity.error,
    );
  }

  @override
  Future<bool> deleteData(String id) async {
    try {
      dynamic query = client.from(writeTable).delete();

      final administradoraId = _profile.administradora;
      final effectiveCondoId = _profile.condominioId;

      // Segurança: Administradora
      if (!globalTables.contains(writeTable) && administradoraId != null) {
        query = query.eq('administradora_id', administradoraId);
      }

      // Segurança: Condomínio
      if (!tablesWithoutCondominioId.contains(writeTable) &&
          effectiveCondoId != null) {
        query = query.eq('condominio_id', effectiveCondoId);
      }

      // Suporta Filtros Compostos
      if (id.contains(';') && id.contains(':')) {
        final pairs = id.split(';');
        for (var p in pairs) {
          final parts = p.split(':');
          if (parts.length == 2) {
            query = query.eq(parts[0].trim(), parts[1].trim());
          }
        }
      } else {
        query = query.eq('id', id);
      }

      await query;
      return true;
    } catch (e) {
      JxLog.error('Erro deleteData ($writeTable): $e');
      return false;
    }
  }
}
