// --------------------------------------------------------------------------
// -- ARQUIVO: MedidorModel.dart --------------------------------------------
// --------------------------------------------------------------------------
// Modelo de dados para a tabela 'medidores'.

import 'package:jxrdata/jxrdata.dart';

class MedidorModel extends JxModel {
  @override
  String get tableName => 'medidores';

  @override
  List<JxField> get defineFields => [
    JxField.of('id', FtInteger(), visible: false),
    JxField.of(
      'identificador',
      FtString(),
      displayName: 'Identificador (Serial)',
      width: 150,
    ),
    JxField.of(
      'tipo_servico',
      FtString(),
      displayName: 'Tipo de Serviço',
      width: 150,
    ),
    JxField.of(
      'leitura_inicial',
      FtDouble(),
      displayName: 'Leitura Inicial',
      width: 120,
    ),
    JxField.of('lote_id', FtInteger(), visible: false),
    JxField.of(
      'descricao',
      FtString(),
      displayName: 'Descrição',
      gridVisible: false,
      notNull: false,
    ),
    JxField.of(
      'ativo',
      FtBool(),
      displayName: 'Ativo',
      value: true,
      gridVisible: false,
      notNull: false,
    ),
    JxField.of(
      'data_instalacao',
      FtDate(),
      displayName: 'Data de Instalação',
      gridVisible: false,
      notNull: false,
    ),
    JxField.of(
      'data_remocao',
      FtDate(),
      displayName: 'Data de Remoção',
      gridVisible: false,
      notNull: false,
    ),
    JxField.of(
      'created_at',
      FtDateTime(),
      visible: false,
      readOnly: true,
      notNull: false,
    ),
    JxField.of(
      'administradora_id',
      FtString(),
      visible: false,
      notNull: false,
    ),
  ];
}
