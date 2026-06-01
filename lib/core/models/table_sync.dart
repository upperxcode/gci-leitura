// Defina uma estrutura de dados para as tabelas.
import 'package:gci/core/models/usuario_condominio_model.dart';
import 'package:gci_common/models/condominio_model.dart';
import 'package:gci/modules/cadastros/data/pessoas/pessoa_model.dart';
import 'package:gci_common/models/tipo_leitura_model.dart';
import 'package:gci/modules/cadastros/data/condominios/condominio_config_model.dart';
import 'package:gci_common/models/lote_model.dart';
import 'package:jxrdata/core/jx_model.dart';

class SyncTableInfo {
  final JxModel modelInstance;
  final String localTableName;
  final String supabaseTableName;
  // A instância do modelo para a tabela

  SyncTableInfo(
    this.modelInstance,
    this.localTableName, {
    String? supabaseTableName,
  }) : supabaseTableName = supabaseTableName ?? localTableName;
}

// Crie a lista de tabelas somente leitura que precisam ser sincronizadas.
final readonlyTablesToSync = [
  SyncTableInfo(CondominioModel(), "condominios"),
  SyncTableInfo(LoteModel(), "lotes"),
  SyncTableInfo(PessoaModel(), "pessoas", supabaseTableName: "pessoas_view"),
  SyncTableInfo(TipoLeituraModel(), "tipo_leitura"),
  SyncTableInfo(CondominioConfigModel(), "condominio_configs"),
  SyncTableInfo(UsuarioCondominioModel(), "usuario_condominio"),
];
