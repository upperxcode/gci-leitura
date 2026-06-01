// --------------------------------------------------------------------------
// -- ARQUIVO: tipo_servico.dart --------------------------------------------
// --------------------------------------------------------------------------
// Enum para os tipos de serviço.

enum TipoServico {
  agua,
  gas,
  energia,
  condominio;

  String get label {
    switch (this) {
      case TipoServico.agua:
        return 'Água';
      case TipoServico.gas:
        return 'Gás';
      case TipoServico.energia:
        return 'Energia';
      case TipoServico.condominio:
        return 'Condomínio';
    }
  }

  // Helper para converter string do banco para Enum
  static TipoServico fromString(String value) {
    return TipoServico.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => TipoServico.condominio,
    );
  }
}
