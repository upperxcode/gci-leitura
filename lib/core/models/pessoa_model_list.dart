// --------------------------------------------------------------------------
// -- ARQUIVO: PessoaModel.dart ---------------------------------------------
// --------------------------------------------------------------------------
// Modelo de dados para a tabela 'Pessoa'.

import 'package:jxrdata/jxrdata.dart';

class PessoaModelList extends JxModel {
  //
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtString()),
    JxField.of('nome', FtString()),
  ];

  @override
  final tableName = "pessoas";
}
