import 'package:jxrdata/jxrdata.dart';

class LoteResponsavelModel extends JxModel {
  @override
  String get tableName => 'lotes_responsavel_view'; // Defined by user SQL

  @override
  List<JxField> get defineFields => [
    JxField.of('id', FtInteger()),
    JxField.of('condominio_id', FtInteger()),
    JxField.of('administradora_id', FtString()),
    JxField.of('quadra', FtString()),
    JxField.of('numero_lote', FtString()),
    JxField.of('nome_responsavel', FtString()),
    JxField.of('display_text', FtString()),
  ];
}
