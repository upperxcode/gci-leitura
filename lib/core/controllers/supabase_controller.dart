import 'dart:async';
import 'package:flutter/foundation.dart'; // Para @protected, @mustCallSuper e @Deprecated
import 'package:gci/core/utils/app_constants.dart';
import 'package:collection/collection.dart';
import 'package:jxlog/jx_log.dart';
import 'package:get_it/get_it.dart';
import 'package:gci_common/services/profile_service.dart';
import 'package:gci/core/controllers/supabase_data_source.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:jxwidgets/widgets/core/filter_express.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:jxcore/exceptions/base_exceptions.dart';

abstract class SupabaseController<T extends JxModel>
    extends JxModelController<T> {
  // Serviços Injetados
  final profile = GetIt.instance.get<ProfileService>();

  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  bool _isProtected = false;

  bool get isProtected => _isProtected;

  set isProtected(bool value) {
    if (_isProtected != value) {
      _isProtected = value;
      notifyListeners();
    }
  }

  /// Última exceção ocorrida no controller.
  /// A UI pode observar este campo para exibir Snackbars/Dialogs.
  JxBaseException? _lastException;
  JxBaseException? get lastException => _lastException;

  /// Limpa a última exceção (geralmente após exibir a mensagem)
  void clearLastException() {
    _lastException = null;
  }

  @protected
  void setLastException(JxBaseException? exception) {
    _lastException = exception;
    notifyListeners();
  }

  // Estado Local
  List<FilterExpress> _sqlCurrentFilter = [];
  bool _isSqlFiltered = false;
  List<Map<String, dynamic>> dataList = [];
  RealtimeChannel? _realtimeChannel;

  /// Indica se o modelo local tem alterações pendentes que não devem ser sobrescritas por Realtime.
  bool get isModified => fields?.any((f) => f.modified) ?? false;

  // Acesso à camada de dados
  late final SupabaseDataSource _source;

  String orderBy = 'id';

  // ---------------------------------------------------------------------------
  // 1. CONSTRUTOR BLINDADO
  // ---------------------------------------------------------------------------
  SupabaseController(
    T model,
    T Function(List<JxField>?) factory, {
    String? tableName,
    String? writeTableName,
    String orderBy = 'id',
    SupabaseDataSource? dataSource,
  }) : super(
         model: model,
         modelFactory: factory,
         dataSource:
             dataSource ??
             SupabaseDataSource(
               tableName ?? model.tableName,
               writeTableName: writeTableName,
             ),
       ) {
    // Validação de Segurança
    final effectiveName = tableName ?? model.tableName;
    if (effectiveName.isEmpty) {
      JxLog.error("FATAL: TableName vazio para ${model.runtimeType}");
    }

    // Atualiza propriedade do pai
    this.tableName = effectiveName;

    // 2. CORREÇÃO AQUI:
    // Em vez de tentar ler 'dataSource' do pai (que deu erro),
    // instanciamos nossa referência local diretamente.
    _source =
        (dataSource ??
        SupabaseDataSource(effectiveName, writeTableName: writeTableName));

    JxLog.info(
      "SupabaseController Iniciado: Read='$effectiveName' | Write='${_source.writeTable}'",
    );

    // [FIX] Reactive Refresh on Profile Change
    _lastCondoId = profile.condominioId;
    _lastAdminMode = profile.isAdminMode;
    profile.addListener(_onProfileChanged);

    _initRealtime();
    _startPolling();
  }

  // Polling de Versão
  Timer? _pollingTimer;
  DateTime? _lastSyncedUpdate;

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: pollingInterval), (
      timer,
    ) {
      _checkVersion();
    });
  }

  Future<void> _checkVersion() async {
    if (_isDisposed) return;
    final condoId = profile.condominioId;
    if (condoId == null || condoId == 0) return;

    // Tabelas globais não precisam de polling por condomínio (ou precisam de outra lógica)
    if (globalTables.contains(_source.writeTable)) return;

    final remoteUpdate = await _source.getCondominioLastUpdate(condoId);
    if (remoteUpdate == null) return;

    // Primeira execução: captura a data atual como "sincronizada"
    if (_lastSyncedUpdate == null) {
      _lastSyncedUpdate = remoteUpdate;
      return;
    }

    // Se detectou mudança
    if (remoteUpdate.isAfter(_lastSyncedUpdate!)) {
      JxLog.info(
        'Polling: Mudança detectada no condomínio $condoId ($remoteUpdate). Iniciando refresh...',
      );
      _lastSyncedUpdate = remoteUpdate;

      if (!isModified) {
        if (currentId != null) {
          loadById(currentId);
        } else {
          fetchData();
        }
      } else {
        // Se estiver editando, apenas sinaliza
        setRemoteChanges(dataList: dataList);
      }
    }
  }

  void _initRealtime() {
    subscribeToRealtime();
  }

  /// Subscreve para atualizações em tempo real da tabela.
  void subscribeToRealtime() {
    try {
      final table = _source.writeTable;
      if (table.isEmpty) return;

      // Cancela canal anterior se existir
      _realtimeChannel?.unsubscribe();

      _realtimeChannel = Supabase.instance.client
          .channel('public:$table:${identityHashCode(this)}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            callback: (payload) {
              _onRealtimeEvent(payload);
            },
          );

      _realtimeChannel?.subscribe();
    } catch (e) {
      JxLog.error('Erro ao assinar Realtime para ${_source.tableName}: $e');
    }
  }

  void _onRealtimeEvent(PostgresChangePayload payload) {
    if (_isDisposed) return;
    if (isModified) {
      JxLog.debug(
        'Realtime ignorado para ${_source.tableName} devido a modificações locais pendentes.',
      );
      // Sinaliza que há mudanças remotas (mostrará o banner se configurado)
      setRemoteChanges(dataList: dataList);
      return;
    }

    JxLog.debug(
      'Realtime event recebido para ${_source.tableName}: ${payload.eventType}',
    );

    // Se NÃO estiver modificado, aplica as mudanças automaticamente
    if (!isModified) {
      if (currentId != null) {
        // Se estamos em um formulário de edição, recarrega o registro
        loadById(currentId);
      } else {
        // Se estamos em uma lista, recarrega a lista
        fetchData();
      }
    } else {
      // Se estiver modificado, apenas sinaliza para o usuário decidir (banner)
      silentRefresh();
    }
  }

  int? _lastCondoId;
  bool? _lastAdminMode;

  void _onProfileChanged() {
    if (_isDisposed) return;
    bool changed = false;

    if (_lastCondoId != profile.condominioId) {
      JxLog.info(
        'SupabaseController detected Condo Change ($_lastCondoId -> ${profile.condominioId})',
      );
      _lastCondoId = profile.condominioId;
      changed = true;
    }

    if (_lastAdminMode != profile.isAdminMode) {
      JxLog.info(
        'SupabaseController detected Admin Mode Change ($_lastAdminMode -> ${profile.isAdminMode})',
      );
      _lastAdminMode = profile.isAdminMode;
      changed = true;
    }

    if (changed) {
      JxLog.info('Refreshing controller data due to profile/mode change...');
      // Only auto-refresh if we interpret that this controller is 'alive' and has fields configured
      if (fields != null && fields!.isNotEmpty) {
        fetchData();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _pollingTimer?.cancel();
    _realtimeChannel?.unsubscribe();
    profile.removeListener(_onProfileChanged);
    super.dispose();
  }
  // ---------------------------------------------------------------------------
  // 2. ENCAPSULAMENTO & ATALHOS (Developer Experience)
  // ---------------------------------------------------------------------------

  /// 🚫 Desencoraja o acesso direto ao Model para forçar uso dos métodos seguros.
  @override
  @Deprecated(
    'Violação de Encapsulamento. Use controller.fieldByName() ou controller["campo"]',
  )
  T get model => super.model;

  /// 🚫 Desencoraja acesso direto ao DataSource fora de métodos específicos.
  @protected
  SupabaseDataSource get source => _source;

  /// Permite alterar a tabela de escrita dinamicamente (ex: views para tabelas base)
  set writeTableName(String value) {
    if (_source.writeTable != value) {
      // Como _source._writeTableName é final no SupabaseDataSource, 
      // precisamos criar um novo DataSource ou alterar a lógica lá.
      // Para manter a simplicidade e evitar quebra de contrato, vamos adicionar o setter no DataSource também.
      _source.writeTable = value;
      notifyListeners();
    }
  }

  /// Atalho de Leitura: var nome = controller['nome'];
  dynamic operator [](String key) => fieldByName(key);

  /// Atalho de Escrita: controller['nome'] = 'Novo Valor';
  void operator []=(String key, dynamic value) => setFieldByName(key, value);

  /// Leitura segura (Delegação)
  @override
  dynamic fieldByName(String key) {
    return super.model.fieldByName(key);
  }

  /// Escrita segura (Delegação)
  void setFieldByName(String key, dynamic value) {
    super.updateField(key, value);
    // notifyListeners(); // Descomente se precisar de reatividade extrema (Custo de performance)
  }

  /// Acesso direto ao cliente Supabase (para queries customizadas nos filhos)
  SupabaseClient get client => _source.client;

  /// Atalho para o ID do registro atual
  dynamic get id => currentData['id'] ?? fieldByName('id') ?? currentId;

  // ---------------------------------------------------------------------------
  // 3. OPERAÇÕES DE LEITURA (READ)
  // ---------------------------------------------------------------------------

  @override
  List<Map<String, dynamic>> get data => dataList;

  set data(List<Map<String, dynamic>> value) {
    dataList = value;
    notifyListeners();
  }

  // Acessa via super para respeitar encapsulamento
  @override
  List<String> get excludedSelectFields => super.model.excludedSelectFields;

  /// Define filtros SQL fixos para a tela atual
  void setSqlFilter(List<FilterExpress> filter) {
    _sqlCurrentFilter = filter;
    _isSqlFiltered = filter.isNotEmpty;
    fetchData();
  }

  List<FilterExpress> get currentFilters => List.unmodifiable(_sqlCurrentFilter);

  /// Hook para ser sobrescrito (Ex: Hidratação de campos virtuais)
  void onAfterFetchData() {}

  /// Busca principal da tela (popula o dataList)
  Future<void> fetchData() async {
    dataList.clear();
    try {
      if (fields == null || fields!.isEmpty) {
        JxLog.error("Fields vazio.");
        return;
      }

      if (profile.administradora == null &&
          !globalTables.contains(_source.writeTable)) {
        JxLog.error("Adm não definida.");
        return;
      }

      final effectiveFilters = <FilterExpress>[..._sqlCurrentFilter];

      // Busca no DataSource (A segurança agora é implícita no DataSource via ProfileService)
      dataList = await _source.fetchList(
        fields: fields!,
        excludedSelectFields: excludedSelectFields,
        filters: effectiveFilters,
        orderBy: orderBy,
      );

      onAfterFetchData();
      notifyListeners();
    } catch (e) {
      JxLog.error('Erro fetchData: $e');
    }
  }

  /// Realiza um fetch silencioso da lista e detecta mudanças.
  Future<void> silentFetchData() async {
    try {
      final newList = await _source.fetchList(
        fields: fields!,
        excludedSelectFields: excludedSelectFields,
        filters: _sqlCurrentFilter,
        orderBy: orderBy,
      );

      // Compara as listas
      bool listsEqual = const DeepCollectionEquality().equals(
        dataList,
        newList,
      );

      if (!listsEqual) {
        setRemoteChanges(dataList: newList);
      }
    } catch (e) {
      JxLog.error('Erro silentFetchData: $e');
    }
  }

  @override
  Future<void> silentRefresh() async {
    if (currentId != null) {
      await super.silentRefresh();
    } else if (dataList.isNotEmpty) {
      await silentFetchData();
    }
  }

  /// Busca um registro único pelo ID e popula o model atual (Edição)
  Future<void> loadById(dynamic id) async {
    if (id == null) return;
    try {
      // Usa fetchList filtrado por ID para aproveitar a lógica de campos
      final result = await _source.fetchList(
        fields: fields!,
        excludedSelectFields: excludedSelectFields,
        filters: [
          FilterExpress(
            fieldName: 'id',
            operator: FilterOperator.equal,
            value: id,
          ),
        ],
        orderBy: orderBy,
      );

      if (result.isNotEmpty) {
        final record = result.first;
        // Hidrata o Model interno
        for (var field in fields!) {
          if (record.containsKey(field.name)) {
            field.value = record[field.name];
          }
        }
        notifyListeners();
      }
    } catch (e) {
      JxLog.error('Erro loadById: $e');
    }
  }

  /// Busca simplificada e flexível.
  /// Se [filter] for informado, busca especificamente por ele (ignorando filtros de tela).
  /// Se [filter] for nulo, tenta usar os filtros atuais da tela (_sqlCurrentFilter).
  /// A segurança (Condomínio/Adm) é injetada automaticamente no DataSource.
  Future<List<Map<String, dynamic>>> getRecords([FilterExpress? filter]) async {
    try {
      final finalFilters = <FilterExpress>[];

      // Se a tela tem filtros fixos aplicados (ex: tipo = RECEITA), sempre os incluímos
      if (_isSqlFiltered) {
        finalFilters.addAll(_sqlCurrentFilter);
      }

      if (filter != null) {
        // CENÁRIO A: Busca Específica (Ex: Dropdown, Busca por ID)
        // Se o filtro vier sem nome de campo, tentamos adivinhar (comum em searches genéricos).
        if (filter.fieldName.isEmpty) {
          final displayKey = guessDisplayKey();
          filter = FilterExpress(
            fieldName: displayKey,
            operator: filter.operator,
            value: filter.value,
          );
          JxLog.info(
            "getRecords: Campo de busca implícito definido: '$displayKey'",
          );
        }

        finalFilters.add(filter);
        JxLog.info(
          "getRecords: Busca específica por '${filter.fieldName} ${filter.operator} ${filter.value}'",
        );
      } else {
        // CENÁRIO B: Busca Geral (Lista padrão)
        if (!_isSqlFiltered) {
          JxLog.info("getRecords: Busca completa (sem filtros extras)");
        }
      }

      // Chamamos o DataSource.
      return await _source.fetchList(
        fields: fields ?? [],
        excludedSelectFields: excludedSelectFields,
        filters: finalFilters,
        orderBy: orderBy,
      );
    } catch (e) {
      JxLog.error('Erro em getRecords: $e');
      return [];
    }
  }

  @override
  Future<bool> refresh() async {
    await fetchData();
    return true;
  }

  void clear() {
    fields?.forEach((f) => f.value = null);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 4. OPERAÇÕES DE ESCRITA (WRITE) - O "GATEKEEPER"
  // ---------------------------------------------------------------------------

  Future<void> saveData(String id, Map<String, dynamic> data) async {
    //imprimir map data em lista
    JxLog.info(data.toString());
    await _source.saveData(id, data);
  }

  Future<bool?> saveRecord({dynamic id}) async {
    JxLog.info(
      'SupabaseController.saveRecord called. Table: ${_source.writeTable}',
    );
    // 1. Clona os dados atuais
    final recordData = Map<String, dynamic>.from(currentData);
    bool result = false;

    // Usa a tabela de escrita definida no DataSource (Imutável)
    String writeTable = _source.writeTable;

    // Ajuste de ID
    if (id != null) recordData['id'] = id;
    if (recordData['id'] == 0 || recordData['id'] == null) {
      recordData.remove('id');
    }

    // 2. SANITIZAÇÃO (A Regra de Ouro)
    // Remove campos que não existem fisicamente na tabela (Calculated/ReadOnly)
    if (fields != null) {
      for (var field in fields!) {
        // REGRA A: Calculated nunca vai pro banco (Ex: marca_temp)
        if (field.calculated) {
          recordData.remove(field.jsonName);
          recordData.remove(field.name);
          continue;
        }

        // REGRA B: ReadOnly geralmente vem de Trigger/View (Ex: valor_atual)
        if (field.readOnly) {
          recordData.remove(field.jsonName);
          recordData.remove(field.name);
        }
      }
    }

    // 3. Injeção de Contexto (Administradora/Condomínio)
    // 3. Injeção de Contexto (Administradora/Condomínio)
    if (!globalTables.contains(writeTable)) {
      recordData['administradora_id'] = profile.administradora;
      JxLog.debug(': Injected administradora_id: ${profile.administradora}');
    }

    // [REF] Inverted Logic for Condo Injection
    // If table is NOT in the exclusion list, we try to inject condominio_id.
    if (!tablesWithoutCondominioId.contains(writeTable)) {
      if (profile.condominioId != null) {
        recordData['condominio_id'] = profile.condominioId;
        JxLog.debug(': Injected condominio_id: ${profile.condominioId}');
      } else if (!profile.isAdminMode) {
        // Validation: If it requires condo_id (not excluded) and we don't have it...
        // But first check if the model actually has the field to avoid sql error?
        // Usually implied by "not in excluded list".
        if (recordData['condominio_id'] == null) {
          // Double check field existence to be safe
          final hasCondoField =
              fields?.any((f) => f.name == 'condominio_id') ?? true;
          if (hasCondoField) {
            JxLog.error(
              "FATAL: Tentativa de salvar em '$writeTable' sem condomínio (e não está na whitelist).",
            );
            return false;
          }
        }
      }
    }

    // Debug SQL
    _logSqlSimulation(writeTable, recordData);
    JxLog.debug(': Final Payload to Save: $recordData');

    try {
      final recordId = recordData['id'] ?? fieldByName('id') ?? currentId;
      if (recordId != null && recordId != 0 && recordId != '0') {
        // UPDATE: Removemos o ID do payload para evitar erro de identity column no Postgres
        // O ID é passado separadamente para a cláusula WHERE
        final dataToSave = Map<String, dynamic>.from(recordData);
        dataToSave.remove('id');
        await _source.saveData(recordId.toString(), dataToSave);
      } else {
        // INSERT
        final inserted = await _source.saveData("", recordData);
        if (inserted != null && inserted['id'] != null) {
          updateField('id', inserted['id']);
        }
      }
      JxLog.debug(': Save successful.');
      _lastException = null;

      // IMPORTANTE: Após salvamento bem-sucedido, limpamos o estado de modificado de todos os campos
      // para permitir que o Realtime volte a atualizar a UI.
      fields?.forEach((f) => f.modified = false);

      result = true;
    } on JxBaseException catch (e) {
      setLastException(e);
      JxLog.warn('Aviso de negócio/validação no Supabase: ${e.message}');
      result = false;
    } catch (e) {
      setLastException(UnknownJxException('Erro inesperado: $e'));
      JxLog.error(
        'Erro ao salvar no Supabase: $e\nPayload Sanitizado: $recordData',
      );
      result = false;
    }
    return result;
  }

  Future<bool?> deleteRecord() async {
    final recordId = currentData['id'] ?? fieldByName('id') ?? currentId;
    if (recordId != null) {
      return await _source.deleteData(recordId.toString());
    }
    return true;
  }

  Future<bool> deleteById(String id) async {
    return await _source.deleteData(id);
  }

  /// Faz o upload de um arquivo para o Supabase Storage
  Future<String?> uploadFile({
    required String bucket,
    required String path,
    required Uint8List fileBytes,
    String? contentType,
  }) async {
    try {
      await client.storage
          .from(bucket)
          .uploadBinary(
            path,
            fileBytes,
            fileOptions: FileOptions(contentType: contentType, upsert: true),
          );
      final publicUrl = client.storage.from(bucket).getPublicUrl(path);
      return publicUrl;
    } catch (e) {
      JxLog.error('Erro ao fazer upload [bucket=$bucket, path=$path]: $e');
      return null;
    }
  }

  /// Verifica se o usuário atual tem permissão no condomínio especificado.
  /// Utiliza a RPC 'has_role_in_condominio' no banco de dados para segurança e performance.
  Future<bool> checkPermission(int condominioId, {String? role}) async {
    try {
      final bool hasAccess = await client.rpc(
        'has_role_in_condominio',
        params: {'target_condominio_id': condominioId, 'required_role': role},
      );
      return hasAccess;
    } catch (e) {
      JxLog.error('Erro ao verificar permissão: $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // 5. UTILITÁRIOS & DEBUG
  // ---------------------------------------------------------------------------

  void _logSqlSimulation(String table, Map<String, dynamic> data) {
    try {
      final isUpdate = data.containsKey('id') && data['id'] != null;
      final buffer = StringBuffer();

      if (isUpdate) {
        buffer.write('UPDATE public.$table SET ');
        final updates = <String>[];
        data.forEach((key, value) {
          if (key != 'id') {
            updates.add('$key = ${_formatSqlValue(value)}');
          }
        });
        buffer.write(updates.join(', '));
        buffer.write(' WHERE id = ${data['id']};');
      } else {
        buffer.write('INSERT INTO public.$table (');
        buffer.write(data.keys.join(', '));
        buffer.write(') VALUES (');
        buffer.write(data.values.map((v) => _formatSqlValue(v)).join(', '));
        buffer.write(');');
      }

      JxLog.info('🔍 SQL SIMULADO (Copie para DBeaver):');
      JxLog.info('---------------------------------------------------');
      JxLog.info(buffer.toString());
      JxLog.info('---------------------------------------------------');
    } catch (e) {
      JxLog.error('Erro ao gerar log SQL: $e');
    }
  }

  String _formatSqlValue(dynamic value) {
    if (value == null) return 'NULL';
    if (value is String) return "'${value.replaceAll("'", "''")}'";
    if (value is bool) return value ? 'TRUE' : 'FALSE';
    if (value is DateTime) return "'${value.toIso8601String()}'";
    return value.toString();
  }

  Future<Map<String, dynamic>?> fetchById(String id) async {
    return await _source.fetchData(id);
  }

  Future<List<Map<String, dynamic>>> fetchList({
    required List<JxField> fields,
    List<String> excludedSelectFields = const [],
    List<FilterExpress> filters = const [],
    required String orderBy,
  }) async {
    return await _source.fetchList(
      fields: fields,
      excludedSelectFields: excludedSelectFields,
      filters: filters,
      orderBy: orderBy,
    );
  }

  String guessDisplayKey([JxModel? modelToInspect]) {
    final targetFields = modelToInspect?.defineFields ?? fields;

    if (targetFields == null || targetFields.isEmpty) return 'id';

    final names = targetFields.map((e) => e.name).toList();
    if (names.contains('nome_formatado')) return 'nome_formatado';
    if (names.contains('nome')) return 'nome';
    if (names.contains('fornecedor_nome')) return 'fornecedor_nome';
    if (names.contains('name')) return 'name';
    if (names.contains('titulo')) return 'titulo';
    if (names.contains('descricao')) return 'descricao';
    if (names.contains('razao_social')) return 'razao_social';

    return 'id';
  }

  /// [SECURITY] Centralized Filter Application
  /// Use this method when bypassing SupabaseDataSource to ensure security filters are applied.
  /// Usage: query = applySecurityFilters(query);
  dynamic applySecurityFilters(dynamic query, {String? table}) {
    final effectiveTable = table ?? _source.writeTable;

    // 1. Administradora Filter (Global Tables)
    if (!globalTables.contains(effectiveTable)) {
      if (profile.administradora != null) {
        // Check if query is PostgrestFilterBuilder or TransformBuilder to apply .eq
        // Since 'dynamic', we assume it supports .eq
        query = query.eq('administradora_id', profile.administradora);
      }
    }

    // 2. Condominio Filter (Secure by Default — IMPLICIT, always applied)
    // If table is NOT in the exclusion list, we MUST apply the filter.
    if (!tablesWithoutCondominioId.contains(effectiveTable)) {
      if (profile.condominioId != null) {
        query = query.eq('condominio_id', profile.condominioId);
        JxLog.info(
          "🛡️ Security Filter Applied: CondoID=${profile.condominioId} ($effectiveTable)",
        );
      } else {
        JxLog.warning(
          "⚠️ ALERTA: Tabela '$effectiveTable' acessada sem Condomínio ID (Security Filter).",
        );
      }
    }

    return query;
  }
}
