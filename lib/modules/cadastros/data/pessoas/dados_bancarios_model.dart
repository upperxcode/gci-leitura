// --------------------------------------------------------------------------
// -- ARQUIVO: dados_bancarios_model.dart ---------------------------------------------
// --------------------------------------------------------------------------
// Modelo de dados para a tabela 'dados_bancarios'.
import 'package:gci_common/models/lookup.dart';
import 'package:gci_common/models/lookup_local.dart';
import 'package:gci/core/utils/static_lookups.dart';
import 'package:gci_common/models/pessoa_model.dart';
import 'package:jxrdata/jxrdata.dart';

class DadosBancariosModel extends JxModel {
  //
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtInteger()),
    JxField.of(
      'pessoa_id',
      FtInteger(),
      lookupTable: MapLookup(PessoaOptionModel()),
    ),
    JxField.of('banco_id', FtString(), displayName: "Cód. Banco"),
    JxField.of('agencia', FtString(), displayName: "Agência"),
    JxField.of('conta', FtString(), displayName: "Conta"),
    JxField.of(
      'tipo_conta',
      FtString(),
      lookupTable: MapLookupLocal(TipoContaBancaria.asOptions),
      displayName: "Tipo de Conta",
    ),
    JxField.of('chave_pix', FtString(), displayName: "Chave Pix"),
    JxField.of(
      'tipo_chave_pix',
      FtString(),
      lookupTable: MapLookupLocal(TipoChavePix.asOptions),
      displayName: "Tipo Chave Pix",
    ),
    JxField.of('principal', FtBool(), displayName: "Principal"),
    JxField.of('observacao', FtString(), displayName: "Observação"),
    JxField.of('created_at', FtDateTime(), readOnly: true),
  ];

  @override
  final tableName = "dados_bancarios";
}
