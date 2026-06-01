// --------------------------------------------------------------------------
// -- ARQUIVO: LoteModel.dart -----------------------------------------------
// --------------------------------------------------------------------------
// Modelo de dados para a tabela 'lote'.

import 'package:jxrdata/jxrdata.dart';

class LoteModel extends JxModel {
  @override
  String get tableName => 'lotes';

  @override
  List<JxField> get defineFields => [
    JxField.of('id', FtInteger(), visible: false),
    JxField.of('condominio_id', FtInteger(), visible: false),

    // Identificação visual pronta (Ideal para exibir em Listas e Combos)
    // JxField.of(
    //   'identificacao_completa',
    //   FtString(),
    //   displayName: 'Unidade',
    //   readOnly: true,
    //   width: 210,
    // ),

    // JxField.of(
    //   'condominio_nome',
    //   FtString(),
    //   displayName: 'Condomínio',
    //   readOnly: true,
    //   visible: false,
    // ),
    // JxField.of('condominio_tipo', FtString(), visible: false, readOnly: true),
    JxField.of('quadra', FtInteger(), displayName: 'Quadra/Bloco'),
    JxField.of('numero_lote', FtInteger(), displayName: 'Número', width: 70),
    JxField.of('tamanho', FtDouble(), displayName: 'Tamanho (m²)', width: 80),

    // Dados Agregados
    // JxField.of(
    //   'proprietarios',
    //   FtString(),
    //   displayName: 'Proprietários',
    //   readOnly: true,
    //   notNull: false,
    // ),
    // JxField.of(
    //   'moradores',
    //   FtString(),
    //   displayName: 'Moradores',
    //   readOnly: true,
    //   notNull: false,
    // ),

    // JxField.of(
    //   'ultima_leitura_agua',
    //   FtDouble(),
    //   displayName: 'Última Leitura',
    //   readOnly: true,
    //   notNull: false,
    //   visible: false,
    // ),

    // JxField.of('updated_at', FtDateTime(), visible: false, readOnly: true),
  ];
}
