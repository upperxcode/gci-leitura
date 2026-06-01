// --------------------------------------------------------------------------
// -- ARQUIVO: pessoa_canais_contato.dart ---------------------------------------------
// --------------------------------------------------------------------------
// Modelo de dados para a tabela 'canais_contato'.
import 'package:gci_common/models/lookup.dart';
import 'package:gci_common/models/lookup_local.dart';
import 'package:gci/core/utils/static_lookups.dart';
import 'package:gci_common/models/pessoa_model.dart';
import 'package:jxrdata/jxrdata.dart';

class CanaisContatoModel extends JxModel {
  //
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtInteger()),
    JxField.of(
      'pessoa_id',
      FtInteger(),
      lookupTable: MapLookup(PessoaOptionModel()),
    ),
    JxField.of(
      'tipo',
      FtString(),
      lookupTable: MapLookupLocal(TipoCanal.asOptions),
      displayName: "Tipo Contato",
    ),
    JxField.of('valor', FtString(), displayName: "Descrição do Canal"),
    JxField.of('observacao', FtString()),
    JxField.of('created_at', FtDateTime(), readOnly: true),
  ];

  @override
  final tableName = "canais_contato";
}
