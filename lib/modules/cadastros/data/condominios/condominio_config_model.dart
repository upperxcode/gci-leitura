import 'package:jxrdata/jxrdata.dart';

class CondominioConfigModel extends JxModel {
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtInteger()),
    JxField.of('condominio_id', FtInteger()),
    JxField.of('administradora_id', FtString(), notNull: false),
    JxField.of('req_foto_leitura_agua', FtBool()),
    JxField.of('req_foto_leitura_gas', FtBool()),
    JxField.of('req_foto_leitura_energia', FtBool()),
    JxField.of('req_foto_ticket_abertura', FtBool()),
    JxField.of('req_foto_ticket_conclusao', FtBool()),
    JxField.of('outras_configs', const FtMap(), notNull: false),
    JxField.of('ativo', FtBool()),
    JxField.of('created_at', FtDateTime(), readOnly: true, visible: false),
    JxField.of('updated_at', FtDateTime(), readOnly: true, visible: false),
  ];

  @override
  final String tableName = "condominio_configs";
}
