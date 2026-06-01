// --------------------------------------------------------------------------
// -- ARQUIVO: static_lookups.dart ------------------------------------------
// --------------------------------------------------------------------------
// Este arquivo centraliza Enums de dados estáticos usadas em lookups (combos).

import 'package:flutter/material.dart';

// ==============================================================================
// 1. SEXO
// ==============================================================================
enum Sexo {
  masculino(1, 'Masculino'),
  feminino(2, 'Feminino'),
  outro(3, 'Outro');

  final int id;
  final String label;

  const Sexo(this.id, this.label);

  /// Gera a lista compatível com componentes de Dropdown legados
  static List<Map<String, dynamic>> get asOptions {
    return Sexo.values.map((e) => {"id": e.id, "nome": e.label}).toList();
  }

  /// Converte Inteiro do banco (1, 2, 3) para Enum
  static Sexo? fromId(int? id) {
    if (id == null) return null;
    try {
      return Sexo.values.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }
}

// ==============================================================================
// 2. TIPO DE PESSOA
// ==============================================================================
enum TipoPessoa {
  fisica(1, 'Física'),
  juridica(2, 'Jurídica');

  final int id;
  final String label;

  const TipoPessoa(this.id, this.label);

  static List<Map<String, dynamic>> get asOptions {
    return TipoPessoa.values.map((e) => {"id": e.id, "nome": e.label}).toList();
  }

  static TipoPessoa? fromId(int? id) {
    if (id == null) return null;
    try {
      return TipoPessoa.values.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }
}

// ==============================================================================
// 3. ESTADO CIVIL
// ==============================================================================
enum EstadoCivil {
  solteiro('Solteiro'),
  casado('Casado'),
  divorciado('Divorciado'),
  viuvo('Viúvo'),
  separado('Separado'),
  uniaoEstavel('União Estável');

  final String valor; // O texto exato para o banco (Constraint)

  const EstadoCivil(this.valor);

  static List<Map<String, dynamic>> get asOptions {
    return EstadoCivil.values
        .map((e) => {"id": e.valor, "nome": e.valor})
        .toList();
  }

  static EstadoCivil? fromDb(String? valor) {
    if (valor == null) return null;
    try {
      return EstadoCivil.values.firstWhere(
        (e) => e.valor.toLowerCase() == valor.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }
}

// ==============================================================================
// 4. TIPO DE CANAL DE CONTATO
// ==============================================================================
enum TipoCanal {
  whatsapp('WHATSAPP', 'WhatsApp', Icons.chat),
  telefone('TELEFONE', 'Telefone Fixo', Icons.phone),
  celular('CELULAR', 'Celular', Icons.smartphone),
  email('EMAIL', 'E-mail', Icons.email),
  instagram('INSTAGRAM', 'Instagram', Icons.camera_alt),
  facebook('FACEBOOK', 'Facebook', Icons.facebook),
  linkedin('LINKEDIN', 'LinkedIn', Icons.business),
  website('WEBSITE', 'Website', Icons.language),
  telegram('TELEGRAM', 'Telegram', Icons.send),
  outro('OUTRO', 'Outro', Icons.link);

  final String valorDb; // Valor MAIÚSCULO para o banco
  final String label; // Valor bonito para a tela
  final dynamic icon;

  const TipoCanal(this.valorDb, this.label, this.icon);

  static List<Map<String, dynamic>> get asOptions {
    return TipoCanal.values
        .map((e) => {"id": e.valorDb, "nome": e.label, "icon": e.icon})
        .toList();
  }

  static TipoCanal? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return TipoCanal.values.firstWhere(
        (e) => e.valorDb == dbValue.toUpperCase(),
      );
    } catch (_) {
      return TipoCanal.outro;
    }
  }
}

enum Parentesco {
  titular('TITULAR', 'Titular', Icons.person),
  conjuge('CONJUGE', 'Cônjuge/Companheiro(a)', Icons.favorite),
  filho('FILHO', 'Filho(a)', Icons.child_care),
  paiMae('PAI_MAE', 'Pai/Mãe', Icons.elderly),
  irmao('IRMAO', 'Irmão(ã)', Icons.people),
  avo('AVO', 'Avô/Avó', Icons.blind),
  neto('NETO', 'Neto(a)', Icons.child_friendly),
  tio('TIO', 'Tio(a)', Icons.badge),
  primo('PRIMO', 'Primo(a)', Icons.group),
  agregado('AGREGADO', 'Agregado', Icons.person_add),
  funcionario('FUNCIONARIO', 'Funcionário(a)', Icons.work),
  outro('OUTRO', 'Outro', Icons.help_outline);

  final String valorDb;
  final String label;
  final dynamic icon;

  const Parentesco(this.valorDb, this.label, this.icon);

  // Getter para o Dropdown
  static List<Map<String, dynamic>> get asOptions {
    return Parentesco.values
        .map((e) => {"id": e.valorDb, "nome": e.label, "icon": e.icon})
        .toList();
  }

  // Converter do banco para Enum
  static Parentesco? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return Parentesco.values.firstWhere(
        (e) => e.valorDb == dbValue.toUpperCase(),
      );
    } catch (_) {
      return Parentesco.outro;
    }
  }
}

enum Especialidade {
  encanador('ENCANADOR', 'Encanador / Hidráulica', Icons.water),
  eletricista('ELETRICISTA', 'Eletricista', Icons.bolt),
  pedreiro('PEDREIRO', 'Pedreiro / Alvenaria', Icons.construction),
  pintor('PINTOR', 'Pintor', Icons.brush),
  marceneiro('MARCENEIRO', 'Marceneiro', Icons.build),
  serralheiro('SERRALHEIRO', 'Serralheiro', Icons.door_sliding), // Grade/Portão
  jardinagem('JARDINAGEM', 'Jardinagem', Icons.eco),
  piscineiro('PISCINEIRO', 'Piscineiro', Icons.pool),
  limpeza('LIMPEZA', 'Limpeza / Conservação', Icons.clean_hands),
  chaveiro('CHAVEIRO', 'Chaveiro', Icons.key),
  arCondicionado('AR_CONDICIONADO', 'Ar Condicionado', Icons.ac_unit),
  vidraceiro('VIDRACEIRO', 'Vidraceiro', Icons.grid_on), // Janela
  dedetizacao('DEDETIZACAO', 'Dedetização', Icons.bug_report),
  gas('GAS', 'Gás / Aquecedor', Icons.propane_tank),
  engenharia('ENGENHARIA', 'Engenharia / Arquitetura', Icons.engineering),
  manutencaoGeral(
    'MANUTENCAO_GERAL',
    'Manutenção Geral (Marido de Aluguel)',
    Icons.work,
  ),
  outro('OUTRO', 'Outro', Icons.help);

  final String valorDb;
  final String label;
  final dynamic icon;

  const Especialidade(this.valorDb, this.label, this.icon);

  // Getter para o Dropdown
  static List<Map<String, dynamic>> get asOptions {
    return Especialidade.values
        .map((e) => {"id": e.valorDb, "nome": e.label, "icon": e.icon})
        .toList();
  }

  // Converter do banco para Enum
  static Especialidade? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return Especialidade.values.firstWhere(
        (e) => e.valorDb == dbValue.toUpperCase(),
      );
    } catch (_) {
      return Especialidade.outro;
    }
  }
}

// ==============================================================================
// TIPO DE CONTA
// ==============================================================================
enum TipoContaBancaria {
  corrente('CORRENTE', 'Conta Corrente'),
  poupanca('POUPANCA', 'Conta Poupança'),
  pagamento('PAGAMENTO', 'Conta de Pagamento');

  final String valorDb;
  final String label;

  const TipoContaBancaria(this.valorDb, this.label);

  static List<Map<String, dynamic>> get asOptions {
    return TipoContaBancaria.values
        .map((e) => {"id": e.valorDb, "nome": e.label})
        .toList();
  }

  static TipoContaBancaria? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return TipoContaBancaria.values.firstWhere((e) => e.valorDb == dbValue);
    } catch (_) {
      return null;
    }
  }
}

// ==============================================================================
// TIPO DE CHAVE PIX
// ==============================================================================
enum TipoChavePix {
  cpf('CPF', 'CPF', Icons.badge),
  cnpj('CNPJ', 'CNPJ', Icons.business),
  email('EMAIL', 'E-mail', Icons.email),
  celular('CELULAR', 'Celular', Icons.smartphone),
  aleatoria('ALEATORIA', 'Chave Aleatória', Icons.shuffle);

  final String valorDb;
  final String label;
  final dynamic icon;

  const TipoChavePix(this.valorDb, this.label, this.icon);

  static List<Map<String, dynamic>> get asOptions {
    return TipoChavePix.values
        .map((e) => {"id": e.valorDb, "nome": e.label, "icon": e.icon})
        .toList();
  }

  static TipoChavePix? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return TipoChavePix.values.firstWhere((e) => e.valorDb == dbValue);
    } catch (_) {
      return null;
    }
  }
}

enum TipoEndereco {
  cobranca('COBRANCA', 'Cobrança', Icons.receipt),
  correspondencia('CORRESPONDENCIA', 'Correspondência', Icons.email),
  residencial('RESIDENCIAL', 'Residencial', Icons.home),
  comercial('COMERCIAL', 'Comercial', Icons.work),
  outro('OUTRO', 'Outro', Icons.location_on);

  final String valorDb;
  final String label;
  final dynamic icon;

  const TipoEndereco(this.valorDb, this.label, this.icon);

  // Getter para o Dropdown
  static List<Map<String, dynamic>> get asOptions {
    return TipoEndereco.values
        .map((e) => {"id": e.valorDb, "nome": e.label, "icon": e.icon})
        .toList();
  }

  static TipoEndereco? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return TipoEndereco.values.firstWhere((e) => e.valorDb == dbValue);
    } catch (_) {
      return null;
    }
  }
}

// ==============================================================================
// CARGOS DO CONDOMÍNIO
// ==============================================================================
enum CargoFuncionario {
  zelador('ZELADOR', 'Zelador', Icons.key),
  porteiro('PORTEIRO', 'Porteiro', Icons.store),
  vigia('VIGIA', 'Vigia / Segurança', Icons.shield),
  auxLimpeza('AUX_LIMPEZA', 'Aux. de Limpeza', Icons.clean_hands),
  jardineiro('JARDINEIRO', 'Jardineiro', Icons.eco),
  manutencao('MANUTENCAO', 'Manutencista', Icons.build),
  gerente('GERENTE_PREDIAL', 'Gerente / Gerente Predial', Icons.person),
  subGerente('SUB_GERENTE', 'Sub-gerente', Icons.person),
  recepcionista(
    'RECEPCIONISTA',
    'Recepcionista',
    Icons.notifications_active,
  ), // Novo
  conselheiroFiscal(
    'CONSELHEIRO_FISCAL',
    'Conselheiro Fiscal',
    Icons.account_balance,
  ), // Novo
  subsindico('SUBSINDICO', 'Subsíndico', Icons.admin_panel_settings), // Novo
  folguista('FOLGUISTA', 'Folguista', Icons.calendar_today), // Novo
  ascensorista('ASCENSORISTA', 'Ascensorista', Icons.elevator), // Novo
  administrativo('ADMINISTRATIVO', 'Administrativo', Icons.computer),
  outro('OUTRO', 'Outro', Icons.badge);

  final String valorDb;
  final String label;
  final dynamic icon;

  const CargoFuncionario(this.valorDb, this.label, this.icon);

  static List<Map<String, dynamic>> get asOptions {
    return CargoFuncionario.values
        .map((e) => {"id": e.valorDb, "nome": e.label, "icon": e.icon})
        .toList();
  }

  static CargoFuncionario? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return CargoFuncionario.values.firstWhere((e) => e.valorDb == dbValue);
    } catch (_) {
      return null;
    }
  }
}

// ==============================================================================
// TURNOS DE TRABALHO
// ==============================================================================
enum TurnoTrabalho {
  manha('MANHA', 'Manhã', Icons.wb_sunny),
  tarde('TARDE', 'Tarde', Icons.wb_cloudy),
  noite('NOITE', 'Noite', Icons.brightness_3),
  integral('INTEGRAL', 'Integral (Comercial)', Icons.access_time),
  escala12x36('ESCALA_12X36', 'Escala 12x36', Icons.calendar_today),
  outro('OUTRO', 'Outro', Icons.help_outline);

  final String valorDb;
  final String label;
  final dynamic icon;

  const TurnoTrabalho(this.valorDb, this.label, this.icon);

  static List<Map<String, dynamic>> get asOptions {
    return TurnoTrabalho.values
        .map((e) => {"id": e.valorDb, "nome": e.label, "icon": e.icon})
        .toList();
  }
}

enum StatusChamado {
  aberto('ABERTO', 'Aberto', Colors.blue),
  emCotacao('EM_COTACAO', 'Em Cotação', Colors.purple),
  aguardandoAprovacao(
    'AGUARDANDO_APROVACAO',
    'Aguardando Aprovação',
    Colors.orange,
  ),
  agendado('AGENDADO', 'Agendado', Colors.teal),
  emExecucao('EM_EXECUCAO', 'Em Execução', Colors.amber),
  impedimento('IMPEDIMENTO', 'Impedimento', Colors.redAccent),
  concluido('CONCLUIDO', 'Concluído', Colors.green),
  cancelado('CANCELADO', 'Cancelado', Colors.grey);

  final String valorDb;
  final String label;
  final Color cor;

  const StatusChamado(this.valorDb, this.label, this.cor);

  // Para Dropdown
  static List<Map<String, dynamic>> get asOptions {
    return StatusChamado.values
        .map(
          (e) => {
            "id": e.valorDb,
            "nome": e.label,
            "color": e.cor, // Útil se seu combo suportar bolinha colorida
          },
        )
        .toList();
  }

  // Converter do Banco
  static StatusChamado? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return StatusChamado.values.firstWhere(
        (e) => e.valorDb == dbValue.toUpperCase(),
      );
    } catch (_) {
      return StatusChamado.aberto; // Fallback seguro
    }
  }
}

enum CategoriaChamado {
  eletrica('ELETRICA', 'Elétrica', Icons.bolt),
  hidraulica('HIDRAULICA', 'Hidráulica', Icons.water),
  alvenaria('ALVENARIA', 'Alvenaria / Civil', Icons.home),
  pintura('PINTURA', 'Pintura', Icons.brush),
  jardinagem('JARDINAGEM', 'Jardinagem', Icons.eco),
  dedetizacao('DEDETIZACAO', 'Dedetização', Icons.bug_report),
  seguranca('SEGURANCA', 'Segurança', Icons.shield),
  elevacao('ELEVACAO', 'Elevação / Elevadores', Icons.elevator),
  climatizacao('CLIMATIZACAO', 'Climatização / Ar Cond.', Icons.ac_unit),
  limpeza('LIMPEZA', 'Limpeza', Icons.clean_hands),
  sistemaIncendio(
    'SISTEMA_INCENDIO',
    'Sistema de Incêndio',
    Icons.fire_extinguisher,
  ),
  administrativo('ADMINISTRATIVO', 'Administrativo', Icons.description),
  piscina('PISCINA', 'Piscina', Icons.pool),
  gasistica('GASISTICA', 'Gasística / Gás', Icons.propane_tank),
  portoes('PORTOES', 'Portões', Icons.door_front_door),
  marcenaria('MARCENARIA', 'Marcenaria', Icons.build),
  serralheria('SERRALHERIA', 'Serralheria', Icons.door_sliding),
  outro('OUTRO', 'Outro', Icons.help);

  final String valorDb;
  final String label;
  final dynamic icon;

  const CategoriaChamado(this.valorDb, this.label, this.icon);

  static List<Map<String, dynamic>> get asOptions {
    return CategoriaChamado.values
        .map((e) => {"id": e.valorDb, "nome": e.label, "icon": e.icon})
        .toList();
  }

  static CategoriaChamado? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return CategoriaChamado.values.firstWhere(
        (e) => e.valorDb == dbValue.toUpperCase(),
      );
    } catch (_) {
      return CategoriaChamado.outro;
    }
  }
}

enum PrioridadeChamado {
  baixa('BAIXA', 'Baixa', Colors.green, Icons.search),
  normal('NORMAL', 'Normal', Colors.blue, Icons.info),
  alta('ALTA', 'Alta', Colors.orange, Icons.warning),
  critica('CRITICA', 'Crítica', Colors.red, Icons.whatshot);

  final String valorDb;
  final String label;
  final Color cor;
  final dynamic icon;

  const PrioridadeChamado(this.valorDb, this.label, this.cor, this.icon);

  static List<Map<String, dynamic>> get asOptions {
    return PrioridadeChamado.values
        .map((e) => {"id": e.valorDb, "nome": e.label, "icon": e.icon})
        .toList();
  }

  static PrioridadeChamado? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return PrioridadeChamado.values.firstWhere(
        (e) => e.valorDb == dbValue.toUpperCase(),
      );
    } catch (_) {
      return PrioridadeChamado.normal;
    }
  }
}

enum CategoriaAtivo {
  eletrica('ELETRICA', 'Elétrica', Icons.bolt),
  hidraulica('HIDRAULICA', 'Hidráulica', Icons.water),
  elevadores('ELEVADORES', 'Elevadores', Icons.elevator),
  seguranca('SEGURANCA', 'Segurança', Icons.shield),
  areaComum('AREA_COMUM', 'Área Comum', Icons.park),
  moveis('MOVEIS', 'Móveis / Decoração', Icons.chair),
  outro('OUTRO', 'Outro', Icons.add_box_outlined);

  final String valorDb;
  final String label;
  final dynamic icon;

  const CategoriaAtivo(this.valorDb, this.label, this.icon);

  static List<Map<String, dynamic>> get asOptions {
    return CategoriaAtivo.values
        .map((e) => {"id": e.valorDb, "nome": e.label, "icon": e.icon})
        .toList();
  }

  static CategoriaAtivo? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return CategoriaAtivo.values.firstWhere(
        (e) => e.valorDb == dbValue.toUpperCase(),
      );
    } catch (_) {
      return CategoriaAtivo.outro;
    }
  }
}

enum FrequenciaManutencao {
  diaria('DIARIA', 'Diária', 0, 1),
  semanal('SEMANAL', 'Semanal', 0, 7),
  quinzenal('QUINZENAL', 'Quinzenal', 0, 15),
  mensal('MENSAL', 'Mensal', 1, 0),
  bimestral('BIMESTRAL', 'Bimestral', 2, 0),
  trimestral('TRIMESTRAL', 'Trimestral', 3, 0),
  quadrimestral('QUADRIMESTRAL', 'Quadrimestral', 4, 0), // Novo
  semestral('SEMESTRAL', 'Semestral', 6, 0), // Novo
  anual('ANUAL', 'Anual', 12, 0); // Novo

  final String valorDb;
  final String label;
  final int meses; // Para somar meses cheios
  final int dias; // Para somar dias (se meses for 0)

  const FrequenciaManutencao(this.valorDb, this.label, this.meses, this.dias);

  // Helper para calcular a próxima data
  DateTime calcularProximaData(DateTime dataBase) {
    if (meses > 0) {
      // Lógica simplificada: soma meses (o Dart ajusta os dias automaticamente)
      // Ex: DateTime(2024, 1, 10) vira DateTime(2024, 5, 10) para Quadrimestral
      return DateTime(dataBase.year, dataBase.month + meses, dataBase.day);
    } else {
      return dataBase.add(Duration(days: dias));
    }
  }

  static List<Map<String, dynamic>> get asOptions {
    return FrequenciaManutencao.values
        .map((e) => {"id": e.valorDb, "nome": e.label})
        .toList();
  }

  static FrequenciaManutencao? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return FrequenciaManutencao.values.firstWhere(
        (e) => e.valorDb == dbValue.toUpperCase(),
      );
    } catch (_) {
      return null;
    }
  }
}

// Defina isso em um arquivo de constantes ou utils
class ConstantesCatalogos {
  static const List<String> unidadesMedida = [
    'UN',
    'KG',
    'L',
    'M',
    'M2',
    'M3',
    'CX',
    'PCT',
    'LATA',
    'GL',
    'ROLO',
    'PAR',
    'JOGO',
    'SC',
    'FRD',
  ];

  static const List<Map<String, dynamic>> tiposItem = [
    {'id': 'CONSUMO', 'nome': 'Consumo'},
    {'id': 'MANUTENCAO', 'nome': 'Manutenção'},
    {'id': 'ATIVO', 'nome': 'Ativo'},
  ];
}

class OpcoesPagamento {
  /// Mapeamento: Valor no Banco -> Texto na Tela
  static const Map<String, dynamic> mapa = {
    'A_VISTA': 'À Vista (Dinheiro/Débito)',
    'PIX': 'Pix',
    'BOLETO_A_VISTA': 'Boleto à Vista',
    'BOLETO_15_DIAS': 'Boleto 15 Dias',
    'BOLETO_30_DIAS': 'Boleto 30 Dias',
    'BOLETO_28_56_DIAS': 'Boleto 28/56 Dias',
    'CARTAO_CREDITO': 'Cartão de Crédito',
    'TRANSFERENCIA': 'Transferência Bancária',
    'OUTRO': 'Outro (Ver Obs.)',
  };

  /// Lista pronta para usar em componentes de Dropdown/Select
  /// Retorna lista de objetos com 'value' e 'label'
  static List<Map<String, dynamic>> get listaParaDropdown {
    return mapa.entries.map((e) {
      return {'value': e.key, 'label': e.value};
    }).toList();
  }

  /// Helper para pegar o texto formatado dado o código do banco
  static String formatar(String? codigo) {
    return mapa[codigo] ?? codigo ?? 'Não informado';
  }
}

class StatusContas {
  /// Mapeamento: Valor no Banco -> Texto na Tela
  static const Map<String, dynamic> mapa = {
    'ABERTO': 'ABERTO',
    'PAGO': 'PAGO',
    'CANCELADO': 'CANCELADO',
  };

  /// Lista pronta para usar em componentes de Dropdown/Select
  /// Retorna lista de objetos com 'value' e 'label'
  static List<Map<String, dynamic>> get listaParaDropdown {
    return mapa.entries.map((e) {
      return {'value': e.key, 'label': e.value};
    }).toList();
  }

  /// Helper para pegar o texto formatado dado o código do banco
  static String formatar(String? codigo) {
    return mapa[codigo] ?? codigo ?? 'Não informado';
  }
}

class CategoriaSistema {
  static const List<Map<String, dynamic>> options = [
    // --- RECEITAS ---
    {'id': 'TAXA_ORDINARIA', 'nome': 'Taxa Ordinária'},
    {'id': 'TAXA_EXTRA', 'nome': 'Taxa Extra / Rateio'},
    {'id': 'FUNDO_RESERVA', 'nome': 'Fundo de Reserva'},
    {'id': 'MULTAS_JUROS', 'nome': 'Multas e Juros'},
    {'id': 'ALUGUEL_AREAS', 'nome': 'Aluguel de Áreas (Salão/Churrasqueira)'},
    {'id': 'VENDAS_DIVERSAS', 'nome': 'Vendas (Tags/Controles)'},

    // --- DESPESAS FIXAS ---
    {'id': 'CONSUMO_AGUA', 'nome': 'Água e Esgoto'},
    {'id': 'CONSUMO_GAS', 'nome': 'Gás'},
    {'id': 'CONSUMO_ENERGIA', 'nome': 'Energia Elétrica'},
    {'id': 'TARIFAS_BANCARIAS', 'nome': 'Tarifas Bancárias'},
    {'id': 'IMPOSTOS_TAXAS', 'nome': 'Impostos e Taxas'},
    {'id': 'SEGUROS', 'nome': 'Seguros'},

    // --- DESPESAS OPERACIONAIS ---
    {'id': 'FOLHA_PAGAMENTO', 'nome': 'Folha de Pagamento'},
    {'id': 'MANUTENCAO_PREDIAL', 'nome': 'Manutenção Predial'},
    {'id': 'DESPESAS_ADM', 'nome': 'Despesas Administrativas'},
    {'id': 'OBRAS', 'nome': 'Obras e Benfeitorias'},

    {'id': 'OUTROS', 'nome': 'Outros'},
  ];
}

enum TipoLeitura {
  agua('1', 'Água', Icons.water),
  gas('2', 'Gás', Icons.local_fire_department),
  energia('3', 'Energia Elétrica', Icons.bolt);

  final String valorDb;
  final String label;
  final dynamic icon;

  const TipoLeitura(this.valorDb, this.label, this.icon);

  static List<Map<String, dynamic>> get asOptions {
    return TipoLeitura.values
        .map((e) => {"id": e.valorDb, "nome": e.label, "icon": e.icon})
        .toList();
  }

  static TipoLeitura? fromDb(String? dbValue) {
    if (dbValue == null) return null;
    try {
      return TipoLeitura.values.firstWhere(
        (e) => e.valorDb == dbValue.toUpperCase(),
      );
    } catch (_) {
      return null;
    }
  }
}
