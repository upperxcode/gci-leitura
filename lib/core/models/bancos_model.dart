// --------------------------------------------------------------------------
// -- ARQUIVO: bancos_model.dart ---------------------------------------------
// --------------------------------------------------------------------------
import 'package:jxrdata/jxrdata.dart';

class BancosModel extends JxModel {
  //
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtInteger()),
    JxField.of('codigo', FtString(), displayName: "Código"),
    JxField.of('nome', FtString(), displayName: "Nome"),
    JxField.of('ispb', FtString()),
    JxField.of('ativo', FtBool()),
    JxField.of('created_at', FtDateTime(), readOnly: true),
  ];

  @override
  final tableName = "bancos";
}
