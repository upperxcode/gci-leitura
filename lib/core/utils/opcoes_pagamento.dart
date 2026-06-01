class OpcoesPagamento {
  static const String aVista = 'A_VISTA';
  static const String pix = 'PIX';
  static const String boletoAVista = 'BOLETO_A_VISTA';
  static const String boleto15Dias = 'BOLETO_15_DIAS';
  static const String boleto30Dias = 'BOLETO_30_DIAS';
  static const String boleto28_56Dias = 'BOLETO_28_56_DIAS';
  static const String cartaoCredito = 'CARTAO_CREDITO';
  static const String transferencia = 'TRANSFERENCIA';
  static const String outro = 'OUTRO';

  static Map<String, String> get map => {
    aVista: 'À Vista',
    pix: 'PIX',
    boletoAVista: 'Boleto à Vista',
    boleto15Dias: 'Boleto 15 Dias',
    boleto30Dias: 'Boleto 30 Dias',
    boleto28_56Dias: 'Boleto 28/56 Dias',
    cartaoCredito: 'Cartão de Crédito',
    transferencia: 'Transferência',
    outro: 'Outro',
  };

  static List<Map<String, dynamic>> get asOptions =>
      map.entries.map((e) => {'id': e.key, 'nome': e.value}).toList();
}
