// --------------------------------------------------------------------------
// -- ARQUIVO: PessoaModel.dart ---------------------------------------------
// --------------------------------------------------------------------------
// Modelo de dados para a tabela 'pessoa'.
import 'package:gci/core/models/lookup_local.dart';
import 'package:gci/core/utils/static_lookups.dart';
import 'package:jxrdata/jxrdata.dart';

class PessoaModel extends JxModel {
  //
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtInteger(), visible: false),
    JxField.of(
      'tipo',
      FtInteger(),
      displayName: "Tipo Pessoa",
      visible: false,
      mapOptions: TipoCanal.asOptions,
    ),

    JxField.of('nome', FtString(), displayName: "Nome"),
    JxField.of('cpf_cnpj', FtCpfCnpj(), displayName: "CPF/CNPJ"),

    JxField.of(
      'sexo',
      FtInteger(),
      lookupTable: MapLookupLocal(Sexo.asOptions),
      visible: false,
    ),
    JxField.of(
      "foto_url",
      FtString(),
      displayName: "Foto",
      notNull: false,
      gridVisible: false,
    ),
    JxField.of(
      "estado_civil",
      FtInteger(),
      displayName: "Estado Civil",
      lookupTable: MapLookupLocal(EstadoCivil.asOptions),
      gridVisible: false,
    ),
    JxField.of(
      "data_nascimento",
      FtDate(),
      displayName: "Data de Nascimento",
      gridVisible: false,
    ),
    JxField.of('email', FtEmail(), displayName: "E-mail", notNull: false),
    JxField.of(
      'telefone',
      FtTelefone(),
      displayName: "Telefone",
      notNull: false,
    ),
    JxField.of('ativo', FtBool(), displayName: "Ativo"),
    JxField.of('created_at', FtDateTime(), readOnly: true, visible: false),
    JxField.of('updated_at', FtDateTime(), readOnly: true, visible: false),
  ];

  static String table = "pessoas";

  @override
  final tableName = table;
}

class PessoaOptionModel extends JxModel {
  //
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtInteger()),
    JxField.of('nome', FtString()),
  ];

  @override
  final tableName = PessoaModel.table;
}
