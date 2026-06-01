// --------------------------------------------------------------------------
// -- ARQUIVO: RotaModel.dart -----------------------------------------------
// --------------------------------------------------------------------------
// Modelo de dados para a tabela 'rotas'.

import 'package:jxrdata/jxrdata.dart';

class RotaModel extends JxModel {
  @override
  String get tableName => 'rotas';

  @override
  List<JxField> get defineFields => [
    JxField.of('id', FtInteger(), visible: false),
    JxField.of('nome', FtString(), displayName: 'Nome da Rota', width: 200),
    JxField.of('endereco_inicio', FtString(), displayName: 'Endereço Início'),
    JxField.of('endereco_fim', const FtString(), displayName: 'Endereço Fim'),
    JxField.of(
      'ponto_inicio',
      const FtString(),
      displayName: 'Ponto Início',
      readOnly: true,
    ),
    JxField.of(
      'ponto_fim',
      const FtString(),
      displayName: 'Ponto Fim',
      readOnly: true,
    ),

    JxField.of(
      'administradora_id',
      FtInteger(),
      visible: false,
      notNull: false,
    ),

    JxField.of(
      'caminho',
      const FtMap(), // Armazena Map (GeoJSON)
      displayName: 'Caminho (GeoJSON)',
      visible: false,
      notNull: false,
    ),
    JxField.of(
      'distancia_metros',
      FtDouble(),
      displayName: 'Distância (m)',
      visible: false,
      notNull: false,
    ),

    // JxField.of('created_at', FtDateTime(), visible: false, readOnly: true),
    // JxField.of('updated_at', FtDateTime(), visible: false, readOnly: true),
  ];
}
