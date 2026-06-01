import 'package:gci/core/models/pessoa_model_list.dart';
import 'package:gci_common/models/lote_model.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:gci_common/models/lookup.dart';

class LotePessoaModel extends JxModel {
  @override
  String get tableName => 'lotes_pessoas_view';

  @override
  final List<JxField> defineFields = [
    JxField.of("id", FtInteger(), readOnly: true),
    JxField.of(
      "lote_id",
      FtInteger(),
      lookupTable: MapLookup(LoteModel()),
      displayName: "Lote/Unidade",
    ),
    JxField.of("lote", FtInteger(), readOnly: true),
    JxField.of(
      "unidade_desc",
      FtString(),
      readOnly: true,
    ), // For display if view has it
    JxField.of(
      "pessoa_id",
      FtInteger(),
      lookupTable: MapLookup(PessoaModelList()),
      displayName: "Pessoa",
    ),
    JxField.of(
      "pessoa_nome",
      FtString(),
      displayName: "Pessoa",
      readOnly: true,
    ),
    JxField.of(
      "pessoa_foto",
      FtString(),
      readOnly: true,
    ), // For display if view has it
    JxField.of(
      "telefone",
      FtString(),
      readOnly: true,
    ), // For display if view has it
    JxField.of("email", FtString(), readOnly: true),
    JxField.of("cpf_cnpj", FtString(), readOnly: true),
    JxField.of("eh_proprietario", FtBool(), displayName: "Proprietário"),

    JxField.of("eh_inquilino", FtBool(), displayName: "Inquilino"),
    JxField.of("eh_morador", FtBool(), displayName: "Morador"),
    JxField.of("eh_responsavel", FtBool(), displayName: "Responsável"),

    JxField.of("data_inicio", FtDate(), displayName: "Início"),
    JxField.of("data_fim", FtDate(), displayName: "Fim", notNull: false),
    JxField.of("parentesco", FtString(), displayName: "Parentesco", notNull: false),

    JxField.of("created_at", FtDateTime(), readOnly: true, visible: false),
    JxField.of("updated_at", FtDateTime(), readOnly: true, visible: false),
  ];
}
