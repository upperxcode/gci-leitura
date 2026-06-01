import 'package:gci_common/models/lookup.dart';
import 'package:gci/core/models/pessoa_model_list.dart';
import 'package:jxrdata/jxrdata.dart';

class FuncionarioModel extends JxModel {
  @override
  String get tableName => 'funcionarios_view';

  // Mudamos de uma variável final para um GETTER.
  // Isso permite criar variáveis locais interligadas.
  @override
  List<JxField> get defineFields {
    // 1. Criamos a Admissão PRIMEIRO (Localmente)
    final admissao = JxField.of(
      'data_admissao',
      const FtDate(noFuture: true),
      displayName: 'Admissão',
    );

    // 2. Criamos a Demissão referenciando a variável local 'admissao'
    final demissao = JxField.of(
      'data_demissao',
      const FtDate(noFuture: true),
      displayName: 'Demissão',
      notNull: false, // Opcional
      rules: [
        // Agora 'admissao' é o objeto vivo que está na lista abaixo
        JxRule(
          admissao,
          RuleType.greaterOrEqual,
          customMessage: 'A demissão deve ser posterior ou igual à admissão.',
        ),
      ],
    );

    // 3. Retornamos a lista usando as variáveis criadas
    return [
      JxField.of("id", const FtInteger()),
      JxField.of("condominio_id", const FtInteger(), visible: false),
      JxField.of("nome", const FtString(), displayName: "Nome", readOnly: true),

      JxField.of(
        "pessoa_id",
        const FtInteger(),
        lookupTable: MapLookup(PessoaModelList()),
        displayName: "Pessoa",
      ),

      JxField.of("cargo", const FtString(), displayName: "Cargo"),
      JxField.of("turno", const FtString(), displayName: "Turno"),

      // Aqui inserimos as instâncias que criamos lá em cima
      // (Não use JxField.from, use a variável direta)
      admissao,
      demissao,

      JxField.of("matricula", const FtString(), displayName: "Matrícula"),

      JxField.of(
        "empresa_terceirizada",
        const FtString(),
        displayName: "Empresa Terceirizada",
        notNull: false,
      ),

      JxField.of("ativo", const FtBool(), displayName: "Ativo"),

      JxField.of(
        "observacoes",
        const FtString(),
        displayName: "Observações",
        notNull: false,
      ),

      JxField.of(
        "created_at",
        const FtDateTime(),
        readOnly: true,
        visible: false,
      ),
      JxField.of(
        "updated_at",
        const FtDateTime(),
        readOnly: true,
        visible: false,
      ),
    ];
  }
}
