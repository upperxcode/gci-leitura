import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:jxlog/log.dart';

class BrasilApiService {
  static const String _baseUrl = 'https://brasilapi.com.br/api';

  Future<Map<String, dynamic>?> getCnpj(String cnpj) async {
    final cleanCnpj = cnpj.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanCnpj.isEmpty) return null;

    try {
      final url = Uri.parse('$_baseUrl/cnpj/v1/$cleanCnpj');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        JxLog.error(
          'BrasilAPI Error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }
    } catch (e) {
      JxLog.error('BrasilAPI Exception: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getCep(String cep) async {
    final cleanCep = cep.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanCep.isEmpty) return null;

    try {
      final url = Uri.parse('$_baseUrl/cep/v1/$cleanCep');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        JxLog.error(
          'BrasilAPI Error (CEP): ${response.statusCode} - ${response.body}',
        );
        return null;
      }
    } catch (e) {
      JxLog.error('BrasilAPI Exception (CEP): $e');
      return null;
    }
  }
}
