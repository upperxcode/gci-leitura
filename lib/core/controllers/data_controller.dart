// controllers/data_controller.dart

import 'package:flutter/material.dart';

class DataController extends ChangeNotifier {
  DateTime _dataAtual = DateTime.now();

  DateTime get dataAtual => _dataAtual;

  void setData(DateTime novaData) {
    if (_dataAtual != novaData) {
      _dataAtual = novaData;
      notifyListeners();
    }
  }
}
