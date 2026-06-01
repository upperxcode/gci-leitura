import 'package:jxrdata/jxrdata.dart';

class AdministradoraModel extends JxModel {
  @override
  String get tableName => "administradoras";

  @override
  final List<JxField> defineFields = [
    // ID (UUID no banco é String no Dart)
    JxField.of('id', FtString()),

    // Identificação
    JxField.of('nome', FtString(), displayName: 'Razão Social / Nome'),
    JxField.of(
      'cnpj',
      FtCnpj(), // <--- Ativa máscara e validação de CNPJ automática
      displayName: 'CNPJ',
    ),
    JxField.of('responsavel', FtString(), displayName: 'Nome do Responsável'),

    // Contato
    JxField.of(
      'telefone',
      FtTelefone(), // <--- Ativa máscara (XX) XXXXX-XXXX
      displayName: 'Telefone de Contato',
    ),

    JxField.of('cep', FtCep(), displayName: 'CEP'),
    JxField.of(
      'logradouro',
      FtString(),
      displayName: 'Logradouro',
    ), // [MDL-FIX] Renamed from endereco
    JxField.of(
      'numero',
      FtString(),
      displayName: 'Número',
    ), // [NEW] Link with validator in UI
    JxField.of(
      'complemento',
      FtString(),
      displayName: 'Complemento',
      notNull: false,
    ),
    JxField.of('bairro', FtString(), displayName: 'Bairro'), // [NEW]
    JxField.of('cidade', FtString(), displayName: 'Cidade'),
    JxField.of(
      'uf',
      FtUf(), // <--- Limita a 2 caracteres e força Uppercase
      displayName: 'UF',
    ),

    // Auditoria (Read Only - gerenciado pelo banco)
    JxField.of(
      'created_at',
      FtDateTime(),
      displayName: 'Data de Cadastro',
      readOnly: true,
    ),
    JxField.of(
      'updated_at',
      FtDateTime(),
      displayName: 'Última Atualização',
      readOnly: true,
      visible: false, // Geralmente não mostramos updated_at na grid
    ),
  ];
}
