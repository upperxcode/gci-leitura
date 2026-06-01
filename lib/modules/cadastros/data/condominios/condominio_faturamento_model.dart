// --------------------------------------------------------------------------
// -- ARQUIVO: CondominioFaturamentoModel.dart ------------------------------
// --------------------------------------------------------------------------
// Modelo de dados para a tabela 'condominio_faturamentos'.

import 'package:jxrdata/jxrdata.dart';

class CondominioFaturamentoModel extends JxModel {
  @override
  String get tableName => 'condominio_faturamentos';

  @override
  List<JxField> get defineFields => [
    JxField.of('id', FtInteger(), visible: false),
    JxField.of('condominio_id', FtInteger(), visible: false),

    // Tipo de serviço (armazenado como string, mas tratado via Enum na UI)
    JxField.of(
      'tipo_servico',
      FtString(),
      displayName: 'Tipo de Serviço',
      width: 150,
    ),

    JxField.of(
      'dia_padrao_vencimento',
      FtInteger(),
      displayName: 'Dia Vencimento',
      width: 100,
    ),
    JxField.of(
      'dias_corte',
      FtInteger(),
      displayName: 'Dias para Corte',
      width: 100,
    ),
    JxField.of('administradora_id', FtInteger(), visible: false),

    // JxField.of('created_at', FtDateTime(), visible: false, readOnly: true),
    // JxField.of('updated_at', FtDateTime(), visible: false, readOnly: true),
  ];
}
