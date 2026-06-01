// --------------------------------------------------------------------------
// -- ARQUIVO: endereco_pessoa_model.dart ---------------------------------------------
// --------------------------------------------------------------------------
// Modelo de dados para a tabela 'enderecos_pessoas'.
import 'package:gci_common/models/lookup.dart';
import 'package:gci_common/models/lookup_local.dart';
import 'package:gci/core/utils/static_lookups.dart';
import 'package:gci_common/models/pessoa_model.dart';
import 'package:jxrdata/jxrdata.dart';

class EnderecoPessoaModel extends JxModel {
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
      lookupTable: MapLookupLocal(TipoEndereco.asOptions),
      displayName: "Tipo Endereço",
    ),
    JxField.of('cep', FtString(), displayName: "CEP"),
    JxField.of('logradouro', FtString(), displayName: "Logradouro"),
    JxField.of('numero', FtString(), displayName: "Número"),
    JxField.of(
      'complemento',
      FtString(),
      displayName: "Complemento",
      notNull: false,
    ),
    JxField.of('bairro', FtString(), displayName: "Bairro"),
    JxField.of('cidade', FtString(), displayName: "Cidade"),
    JxField.of('uf', FtString(), displayName: "UF"),
    JxField.of('principal', FtBool(), displayName: "Principal"),
    JxField.of('created_at', FtDateTime(), readOnly: true),
  ];

  @override
  final tableName = "enderecos_pessoas";
}
