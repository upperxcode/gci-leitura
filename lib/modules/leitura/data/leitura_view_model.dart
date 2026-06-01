import 'package:jxrdata/jxrdata.dart';

class LeituraViewModel extends JxModel {
  @override
  String get tableName => 'leituras_view';

  @override
  List<JxField> get defineFields {
    return [
      // IDs e Chaves
      JxField.of('id', const FtInteger(), visible: false),
      JxField.of('condominio_id', const FtInteger(), visible: false),
      JxField.of('lote_id', const FtInteger(), visible: false),
      JxField.of('medidor_id', const FtInteger(), visible: false),
      JxField.of('tipo_leitura_id', const FtInteger(), visible: false),

      // Metadados
      JxField.of('mes', const FtInteger(), visible: false),
      JxField.of('ano', const FtInteger(), visible: false),

      // 1. Rota e Ordem
      JxField.of(
        'rota_nome',
        const FtString(),
        displayName: 'Rota',
        readOnly: true,
        width: 100,
      ),
      JxField.of(
        'ordem_leitura',
        const FtInteger(),
        displayName: 'Seq.',
        readOnly: true,
        width: 50,
      ),

      // 2. Endereço e Responsável
      JxField.of(
        'endereco_resumo',
        const FtString(),
        displayName: 'Endereço',
        readOnly: true,
        width: 150,
      ),
      JxField.of(
        'nome_responsavel',
        const FtString(),
        displayName: 'Responsável',
        readOnly: true,
        width: 150,
      ),

      // 3. Identificação do Medidor (Hidrômetro)
      JxField.of(
        'tipo_servico',
        const FtString(),
        displayName: 'Serviço',
        readOnly: true,
        width: 80,
      ),
      // 👇 AQUI ESTÁ O NÚMERO DO HIDRÔMETRO (Mapeado do banco 'serial_medidor')
      JxField.of(
        'serial_medidor',
        const FtString(),
        displayName: 'Nº Hidrômetro', // Display amigável
        readOnly: true,
        width: 100,
      ),

      // 4. Leituras
      JxField.of(
        'anterior',
        const FtDouble(),
        displayName: 'Ant.',
        readOnly: true,
        width: 80,
      ),
      JxField.of(
        'atual',
        const FtDouble(),
        displayName: 'Atual',
        readOnly: true,
        width: 80,
      ),
      JxField.of(
        'consumo',
        const FtDouble(),
        displayName: 'Consumo',
        readOnly: true,
        width: 80,
      ),

      // 5. Financeiro
      JxField.of(
        'excesso',
        const FtDouble(),
        displayName: 'Excesso',
        readOnly: true,
        width: 80,
      ),
      JxField.of(
        'valor_a_pagar',
        const FtMoney(),
        displayName: 'Valor (R\$)',
        readOnly: true,
        width: 100,
      ),

      // 6. Auditoria
      JxField.of('foto', const FtString(), visible: false),
      JxField.of(
        'editado',
        const FtBool(),
        displayName: 'Manual?',
        readOnly: true,
        width: 60,
      ),
    ];
  }

  // --- GETTERS & SETTERS ---

  // --- GETTERS & SETTERS ---

  @override
  int? get id => this['id'] as int?;
  set id(int? v) => setField('id', v);

  int? get condominioId => this['condominio_id'] as int?;
  set condominioId(int? v) => setField('condominio_id', v);

  int? get loteId => this['lote_id'] as int?;
  set loteId(int? v) => setField('lote_id', v);

  int? get medidorId => this['medidor_id'] as int?;
  set medidorId(int? v) => setField('medidor_id', v);

  String? get serialMedidor => this['serial_medidor'] as String?;
  set serialMedidor(String? v) => setField('serial_medidor', v);

  String? get tipoServico => this['tipo_servico'] as String?;
  set tipoServico(String? v) => setField('tipo_servico', v);

  String? get rotaNome => this['rota_nome'] as String?;
  set rotaNome(String? v) => setField('rota_nome', v);

  int? get ordemLeitura => this['ordem_leitura'] as int?;
  set ordemLeitura(int? v) => setField('ordem_leitura', v);

  String? get enderecoResumo => this['endereco_resumo'] as String?;
  set enderecoResumo(String? v) => setField('endereco_resumo', v);

  String? get nomeResponsavel => this['nome_responsavel'] as String?;
  set nomeResponsavel(String? v) => setField('nome_responsavel', v);

  // Usando double para leituras (FtDecimal)
  double? get anterior => this['anterior'] as double?;
  set anterior(double? v) => setField('anterior', v);

  double? get atual => this['atual'] as double?;
  set atual(double? v) => setField('atual', v);

  double? get consumo => this['consumo'] as double?;
  set consumo(double? v) => setField('consumo', v);

  double? get excesso => this['excesso'] as double?;
  set excesso(double? v) => setField('excesso', v);

  double? get valorAPagar => this['valor_a_pagar'] as double?;
  set valorAPagar(double? v) => setField('valor_a_pagar', v);

  int? get mes => this['mes'] as int?;
  set mes(int? v) => setField('mes', v);

  int? get ano => this['ano'] as int?;
  set ano(int? v) => setField('ano', v);

  String? get foto => this['foto'] as String?;
  set foto(String? v) => setField('foto', v);

  bool? get editado => this['editado'] as bool?;
  set editado(bool? v) => setField('editado', v);

  // 👇 RENOMEADO PARA FACILITAR SEU USO NO CÓDIGO
  // No banco é 'serial_medidor', mas no código você chama de 'numeroHidrometro'
  String? get numeroHidrometro => this['serial_medidor'] as String?;
  set numeroHidrometro(String? v) => setField('serial_medidor', v);

  // (adicione os demais getters aqui se precisar que eu liste todos novamente)
}
