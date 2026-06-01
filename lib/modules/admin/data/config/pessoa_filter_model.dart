import 'package:jxrdata/jxrdata.dart';

class PessoaFilterModel extends JxModel {
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtInteger()),
    JxField.of('nome', FtString()),
    JxField.of('email', FtEmail(), notNull: false),
    JxField.of('telefone', FtTelefone(), notNull: false),
    JxField.of('condominio_id', FtInteger(), visible: false),
    JxField.of('administradora_id', FtString(), visible: false),
    JxField.of('eh_morador', FtBool(), displayName: 'Morador'),
    JxField.of('eh_funcionario', FtBool(), displayName: 'Funcionário'),
    JxField.of('eh_prestador', FtBool(), displayName: 'Prestador'),
    JxField.of('eh_fornecedor', FtBool(), displayName: 'Fornecedor'),
  ];

  @override
  String get tableName => 'pessoas_condo_filter_view';
}
