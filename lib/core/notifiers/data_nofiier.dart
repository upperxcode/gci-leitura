// controllers/data_notifier.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:jxlog/log.dart';

class DataNotifier with ChangeNotifier {
  DateTime _dataAtual = DateTime.now();

  // Getter para acessar a data atual
  DateTime get dataAtual => _dataAtual;

  // Método para atualizar a data
  void setData(DateTime data) {
    JxLog.info("data anterior => $_dataAtual");

    _dataAtual = data;
    notifyListeners();
    JxLog.info("data => $data");
  }

  // Método para definir data com formatação
  void setDataFormatted(String formattedDate) {
    try {
      // Parse da data formatada (dd/MM/yyyy)
      final parts = formattedDate.split('/');
      if (parts.length == 3) {
        final day = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        final year = int.parse(parts[2]);

        _dataAtual = DateTime(year, month, day);
        notifyListeners();
      }
    } catch (e) {
      // Tratar erro de parsing
      JxLog.error('Erro ao formatar data: $e');
    }
  }

  // Método para atualizar apenas o dia
  void setDia(int dia) {
    _dataAtual = DateTime(_dataAtual.year, _dataAtual.month, dia);
    notifyListeners();
  }

  // Método para atualizar apenas o mês
  void setMes(int mes) {
    _dataAtual = DateTime(_dataAtual.year, mes, _dataAtual.day);
    notifyListeners();
  }

  // Método para atualizar apenas o ano
  void setAno(int ano) {
    _dataAtual = DateTime(ano, _dataAtual.month, _dataAtual.day);
    notifyListeners();
  }

  // Método para formatar a data como string
  String getFormattedDate() {
    return DateFormat('dd/MM/yyyy').format(_dataAtual);
  }
}
