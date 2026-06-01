// --------------------------------------------------------------------------
// -- ARQUIVO: EquipeModel.dart ---------------------------------------------
// --------------------------------------------------------------------------
// Modelo de dados para a tabela 'Pessoa'.

import 'package:jxrdata/jxrdata.dart';

class EquipeListModel extends JxModel {
  //
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtString()),
    JxField.of('nome', FtString()),
  ];

  @override
  final tableName = "profiles_view";
}
