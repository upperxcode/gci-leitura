// --------------------------------------------------------------------------
// -- ARQUIVO: CondominioModel.dart -----------------------------------------
// --------------------------------------------------------------------------

import 'package:jxrdata/jxrdata.dart';

/// Modelo de dados para a tabela 'condominio'.
class CondominioModel extends JxModel {
  //
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtInteger()),
    JxField.of('nome', FtString()),
    JxField.of('cnpj', FtCnpj()),
    JxField.of(
      'logradouro',
      FtString(),
      displayName: 'Logradouro',
    ), // [MDL-FIX] Renamed from endereco
    JxField.of('numero', FtString(), displayName: 'Número'),
    JxField.of('bairro', FtString(), displayName: 'Bairro'),
    JxField.of(
      'complemento',
      FtString(),
      displayName: 'Complemento',
      notNull: false,
    ),
    JxField.of('cep', FtCep()),
    JxField.of('telefone', FtTelefone()),
    JxField.of('tipo', FtString()),
    // View Fields (Commented out for Raw Table usage)
    // JxField.of('gerente_id', FtInteger(), visible: false),
    // JxField.of('gerente_nome', FtString(), readOnly: true, visible: false),
    // JxField.of('sub_gerente_id', FtInteger(), visible: false),
    // JxField.of('sub_gerente_nome', FtString(), readOnly: true, visible: false),
    // JxField.of('construtora_id', FtInteger(), visible: false),
    // JxField.of('construtora_nome', FtString(), readOnly: true, visible: false),
    JxField.of('cidade', FtString()),
    JxField.of('uf', FtUf()),
    // JxField.of('created_at', FtDateTime(), readOnly: true, visible: false),
    // JxField.of('updated_at', FtDateTime(), readOnly: true, visible: false),
  ];

  @override
  List<String> get excludedSelectFields => [];

  static String table = "condominios";
  @override
  final tableName = table;
}

class CondominioOptionsModel extends JxModel {
  //
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtInteger()),

    JxField.of('nome', FtString(), displayName: "Condomínio Nome"),
  ];

  @override
  final tableName = CondominioModel.table;
}
