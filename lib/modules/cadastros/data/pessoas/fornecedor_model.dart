import 'package:gci_common/models/lookup.dart';
import 'package:gci_common/models/pessoa_model.dart';
import 'package:jxrdata/jxrdata.dart';

class FornecedorModel extends JxModel {
  @override
  String get tableName => 'fornecedores_view';

  @override
  List<JxField> get defineFields => [
    JxField.of('id', FtInteger()),

    // Vínculo com Pessoa (Tabela Pai)
    JxField.of(
      'pessoa_id',
      FtInteger(),
      lookupTable: MapLookup(PessoaModel()),
      displayName: 'Pessoa',
      visible: false,
    ),

    // Dados da View
    JxField.of(
      'nome',
      FtString(),
      displayName: 'Nome Fantasia',
      readOnly: true,
    ),
    JxField.of(
      'cpf_cnpj',
      FtCpfCnpj(),
      displayName: 'CPF/CNPJ',
      readOnly: true,
    ),
    JxField.of(
      'email',
      FtEmail(),
      displayName: 'E-mail',
      notNull: false,
      readOnly: true,
    ),
    JxField.of(
      'telefone',
      FtTelefone(),
      displayName: 'Telefone',
      notNull: false,
      readOnly: true,
    ),
    JxField.of(
      'foto_url',
      FtString(),
      displayName: 'Foto',
      notNull: false,
      readOnly: true,
    ),

    // Dados do Fornecedor
    JxField.of(
      'razao_social',
      FtString(),
      displayName: 'Razão Social',
      notNull: false,
    ),
    JxField.of(
      'inscricao_estadual',
      FtString(),
      displayName: 'I.E.',
      notNull: true,
    ),
    JxField.of(
      'inscricao_municipal',
      FtString(),
      displayName: 'I.M.',
      notNull: false,
    ),
    JxField.of('website', FtString(), displayName: 'Site', notNull: false),
    JxField.of(
      'observacoes_internas',
      FtString(),
      displayName: 'Obs.',
      notNull: false,
    ),

    // Avaliação e Especialidades (Calculados/View)
    JxField.of(
      'avaliacao_media',
      FtDouble(),
      displayName: 'Avaliação',
      readOnly: true,
      notNull: false,
    ),
    JxField.of(
      'especialidades',
      FtList(),
      displayName: 'Especialidades',
      notNull: false,
    ),

    JxField.of('created_at', FtDateTime(), visible: false, readOnly: true),
    JxField.of('updated_at', FtDateTime(), visible: false, readOnly: true),
  ];
}
