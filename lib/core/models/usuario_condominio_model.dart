import 'package:jxrdata/jxrdata.dart';

class UsuarioCondominioModel extends JxModel {
  @override
  String get tableName => 'usuario_condominio';

  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtInteger()),
    JxField.of('usuario_id', FtString()),
    JxField.of('condominio_id', FtInteger()),
    JxField.of('role', FtString()), // Ex: admin, sindico, etc.
  ];

  UsuarioCondominioModel();
}
