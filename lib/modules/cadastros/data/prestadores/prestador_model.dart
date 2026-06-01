import 'package:gci/core/models/pessoa_model_list.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:gci_common/models/lookup.dart';

class PrestadorModel extends JxModel {
  @override
  String get tableName => 'prestadores_view';

  @override
  final List<JxField> defineFields = [
    JxField.of("id", FtInteger()),
    JxField.of("nome", FtString(), displayName: "Nome", readOnly: true),
    JxField.of(
      "pessoa_id",
      FtInteger(),
      lookupTable: MapLookup(PessoaModelList()),
      displayName: "Pessoa",
    ),
    JxField.of("nome_fantasia", FtString(), displayName: "Nome Fantasia"),
    JxField.of("especialidades", FtList(), displayName: "Especialidades"),
    JxField.of(
      "inscricao_municipal",
      FtString(),
      displayName: "Inscrição Municipal",
    ),
    JxField.of("observacoes", FtString(), displayName: "Observações"),
    JxField.of("avaliacao_media", FtInteger(), displayName: "Avaliação (0-5)"),
    JxField.of("ativo", FtBool(), displayName: "Ativo"),

    JxField.of("created_at", FtDateTime(), readOnly: true, visible: false),
    JxField.of("updated_at", FtDateTime(), readOnly: true, visible: false),
  ];

  PrestadorModel([super.fields]);
}
