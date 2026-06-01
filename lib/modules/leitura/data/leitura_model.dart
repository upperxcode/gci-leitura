import 'package:gci/modules/leitura/data/base_leitura_model.dart';
import 'package:jxrdata/jxrdata.dart';

/// Modelo de dados local para o SQLite.
/// Estende a base com campos de controle para sincronização incremental e soft-delete.
class LeituraModel extends BaseLeituraModel {
  @override
  final List<JxField> defineFields = [
    ...BaseLeituraModel.commonFields,
    JxField.of(
      'local_updated_at',
      FtInteger(),
      visible: false,
      readOnly: true,
    ), // Timestamp local para sincronização incremental
    JxField.of('ativo', FtBool(), visible: false), // Soft-delete local
    JxField.of(
      'sync',
      FtBool(),
      visible: false,
    ), // Controle de upload (Rigid Sync)
  ];

  @override
  List<String> get excludedSelectFields => ['local_updated_at'];

  @override
  final tableName = "leituras";
}
