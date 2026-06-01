import 'package:gci/core/components/database_manager.dart';
import 'package:gci/core/components/jx_table.dart';
import 'package:gci/core/controllers/generic_controller.dart';
import 'package:gci/core/utils/funcs.dart';
import 'package:gci_common/models/leitura_model.dart';
import 'package:jxlog/jx_log.dart';

class OfflineLeituraController extends GenericController<LeituraModel> {
  OfflineLeituraController(
    super.prototype,
    super.factory, {
    super.tableName,
    super.writeTableName,
  });

  @override
  Future<bool?> saveRecord({dynamic id}) async {
    try {
      // OFFLINE FIRST APPROACH
      // Sempre salva no banco local (SQLite).
      // O sync (DatabaseManager) se encarrega de enviar para o Supabase.

      final db = await DatabaseManager().database;
      final table = JxTable(LeituraModel(), db);

      // Usa listToMapSqlite para converter corretamente booleanos para int
      final Map<String, dynamic> recordData = listToMapSqlite(fields ?? []);

      // Se temos ID passado (update explícito), usamos.
      // Caso contrário, mantemos o que já veio dos fields (se houver).
      if (id != null && id.toString() != 'null') {
        recordData['id'] = id;
      } else if (recordData['id'] == null ||
          recordData['id'].toString() == 'null') {
        // Apenas remove se for realmente um novo registro (ID ausente em ambos)
        recordData.remove('id');
      }

      // IMPORTANTE para Sincronização Incremental:
      // Atualiza o timestamp local para que o DatabaseManager saiba que este registro mudou.
      recordData['local_updated_at'] = DateTime.now().millisecondsSinceEpoch;
      recordData['ativo'] = 1; // Garante que o registro nasce ativo
      recordData['sync'] = 0; // Marca como pendente de upload (Rigid Sync)

      // JxTable insertRecord lida com Insert ou Replace se houver conflito de PK.
      // Ele retorna o ROWID (ou o ID da PK) do registro inserido/atualizado.
      final generatedId = await table.insertRecord(recordData);

      // IMPORTANTE: Atualiza o ID nos fields para que as próximas operações (ou o sync)
      // saibam qual é o ID real deste registro no SQLite.
      if (generatedId > 0) {
        this['id'] = generatedId;
        JxLog.info(
          'Registro salvo no banco LOCAL com sucesso (ID: $generatedId).',
        );
      } else {
        JxLog.info('Registro salvo no banco LOCAL com sucesso (Update).');
      }

      return true;
    } catch (e) {
      JxLog.error('Erro ao salvar Leitura Localmente: $e');
      rethrow;
    }
  }

  /// Método auxiliar para forçar sincronização manual da tela, se necessário.
  Future<void> syncNow() async {
    await DatabaseManager().fullSync();
  }
}
