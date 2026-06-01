import 'package:gci/core/models/lookup_local.dart';
import 'package:gci/core/utils/static_lookups.dart' show TipoLeitura;
import 'package:gci/modules/cadastros/data/condominios/condominio_model.dart';
import 'package:gci/core/models/lookup.dart';
import 'package:gci/modules/cadastros/data/lotes/lote_model.dart';
import 'package:jxrdata/jxrdata.dart';

/// Classe base com todos os campos comuns entre o banco local e a nuvem.
abstract class BaseLeituraModel extends JxModel {
  static List<JxField> get commonFields => [
    JxField.of('id', FtInteger()),
    JxField.of('ano', FtInteger()),
    JxField.of('mes', FtInteger()),
    JxField.of(
      'tipo_leitura_id',
      FtInteger(),
      lookupTable: MapLookupLocal(TipoLeitura.asOptions),
    ),
    JxField.of(
      'condominio_id',
      FtInteger(),
      lookupTable: MapLookup(CondominioModel()),
    ),
    JxField.of(
      'lote_id',
      FtInteger(),
      lookupTable: MapLookup(LoteModel()),
      displayName: 'Unidade',
    ),
    JxField.of('anterior', FtInteger()),
    JxField.of('atual', FtInteger(), displayName: "Leitura Atual"),
    JxField.of('leitura', FtString()), // Campo TEXT no PostgreSQL
    JxField.of('foto', FtString()),
    JxField.of('ocr', FtString()),
    JxField.of('editado', FtBool()),
    JxField.of('administradora_id', FtString(), visible: false),
    JxField.of('created_at', FtDateTime(), readOnly: true),
  ];
}
