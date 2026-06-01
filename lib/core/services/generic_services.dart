import 'dart:developer';

import 'package:jxhttpclient/jxhttpclient.dart';

Future<void> fetchData(String json) async {
  try {
    final config = JxHttpRequestConfig(
      url: 'https://api.example.com/users',
      method: JxHttpMethod.get,
      headers: {'Authorization': 'Bearer seu_token_aqui'},
    );

    final result = await JxHttpClientService().request(
      config: config,
      parser: (data) => json,
    );

    if (result.isSuccess) {
      // Processar dados
      final userData = result.data;
      log('Dados recebidos: $userData');
    } else {
      // Tratar erro
      log('Erro: ${result.message}');
    }
  } catch (e) {
    log('Erro na requisição: $e');
  }
}
