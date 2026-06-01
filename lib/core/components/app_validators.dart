class AppValidators {
  /// Valida números de endereço conforme regra do banco:
  /// - Máximo 10 caracteres
  /// - Proíbe prefixos como "Nº", "Casa", "Num"
  static String? numeroEndereco(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Deixa o validador 'required' cuidar disso se for obrigatório
    }

    final texto = value.trim();

    // 1. Regra de Tamanho
    if (texto.length > 10) {
      return 'Máx. 10 carac. Use o campo Complemento.';
    }

    // 2. Regra de Prefixo (Regex igual ao do Banco)
    // ^      : Começo da linha
    // n...   : Variações de Numero, Num, N., Nº
    // casa   : Palavra Casa
    final proibidos = RegExp(r'^(n[uú]m|n[oº]\.?|casa)', caseSensitive: false);

    if (proibidos.hasMatch(texto)) {
      return 'Não digite "Nº" ou "Casa". Apenas o valor (Ex: 129A).';
    }

    return null; // Válido
  }
}
