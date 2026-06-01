import 'package:gci/core/controllers/generic_controller.dart';

import 'package:gci/modules/cadastros/data/rotas/rota_model.dart';
import 'package:jxlog/log.dart';

class RotaController extends GenericController<RotaModel> {
  // Ajuste o factory conforme a assinatura do seu GenericController
  RotaController() : super(RotaModel(), (f) => RotaModel());

  @override
  Future<bool> load(String id) async {
    await loadById(id);
    return true;
  }

  @override
  Future<void> loadById(dynamic id) async {
    isLoading = true;
    notifyListeners();
    try {
      // Usa a RPC criada 'obter_rota_pelo_id' para buscar o registro com GeoJSON já convertido
      final response = await client.rpc(
        'obter_rota_pelo_id',
        params: {'p_id': id},
      );

      // response deve ser um Map<String, dynamic> representando o registro
      if (response != null && response is Map) {
        Map<String, dynamic> record = Map<String, dynamic>.from(response);

        // Popula os campos
        for (var field in fields!) {
          if (record.containsKey(field.name)) {
            // O campo 'caminho' já vem como JSON do banco graças à função
            field.value = record[field.name];
          }
        }
      } else {
        JxLog.warn("Rota não encontrada ou resposta inválida para ID: $id");
      }
    } catch (e) {
      JxLog.error("Erro ao carregar rota via RPC (loadById): $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  @override
  bool isLoading = false;

  // ---------------------------------------------------------------------------
  // 1. SEU MÉTODO PERSONALIZADO (Refatorado)
  // ---------------------------------------------------------------------------
  Future<void> criarRotaPadrao({
    required String nome,
    required double lat,
    required double long,
  }) async {
    isLoading = true;
    notifyListeners();

    try {
      // Precisamos passar também os IDs de contexto (Condomínio/Admin)
      // Supondo que você tenha acesso ao usuário logado ou passe por parâmetro
      final condominioId = profile.condominioId!;
      final adminId = profile.administradora;

      JxLog.info("criarRotaPadrao chamado");
      JxLog.info("condominioId: $condominioId");
      JxLog.info("adminId: $adminId");
      JxLog.info("nome: $nome");
      JxLog.info("lat: $lat");
      JxLog.info("long: $long");

      await client.rpc(
        'criar_rota_padrao',
        params: {
          'p_condominio_id': condominioId,
          'p_administradora_id': adminId,
          'p_nome': nome,
          'p_lat': lat,
          'p_long': long,
        },
      );

      // Recarrega a lista para mostrar a nova rota
      await filter();
    } catch (e) {
      JxLog.error("Erro ao criar rota padrão: $e");
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // 2. LEITURA ESPECIAL (PostGIS -> GeoJSON)
  // Essencial para o CRUD padrão funcionar
  // ---------------------------------------------------------------------------
  // @override // Removido override pois não existe no pai com essa assinatura
  Future<void> filter([String? filter]) async {
    isLoading = true;
    notifyListeners();

    try {
      // Postgrest retorna geometria como GeoJSON automaticamente em versões recentes
      // ou WKB/Hex. A sintaxe anterior tentava fazer um JOIN/Relation inexistente.
      var query = client.from(tableName!).select('*');

      // (Opcional) Aplique seus filtros de condomínio aqui
      // query = query.eq('condominio_id', usuarioLogado.condominioId);

      // [FIX] Centralized Security Logic
      // Bypassing SupabaseDataSource requires manual Security Filter application.
      query = applySecurityFilters(query);

      final response = await query.order('id');

      // Armazena como List<Map> diretamente, pois SupabaseController usa 'data' (List<Map>)
      data = List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      JxLog.error("Erro ao carregar rotas: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // 3. SALVAMENTO PADRÃO (Edição completa)
  // ---------------------------------------------------------------------------
  @override
  Future<bool?> saveRecord({dynamic id}) async {
    // Validação Manual (pois o override bypassa o GenericController)
    // Se o seu GenericController tiver validação pública, chame-a.
    // Caso contrário, use a lógica dos JxFields:
    JxLog.info("saveRecord chamado");
    if (fields != null) {
      // ... lógica de validação e siblings ...
    }

    isLoading = true;
    notifyListeners();

    try {
      final Map<String, dynamic> payload = {};

      if (fields != null) {
        for (var f in fields!) {
          // Monta o payload garantindo que GeoJSON vá corretamente
          payload[f.dbName] = f.value;
        }
      }

      // Chama a função RPC genérica 'salvar_rota' (aquela maior que criamos antes)
      // para lidar com a edição completa dos dados
      await client.rpc('salvar_rota', params: {'payload': payload});

      await filter();
      return true;
    } catch (e) {
      JxLog.error("Erro saveRecord: $e");
      return false;
    } finally {
      isLoading = false;
      JxLog.info("saveRecord finalizado");
      notifyListeners();
    }
  }
}
