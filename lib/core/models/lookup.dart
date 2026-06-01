import 'package:gci/core/components/database_manager.dart';
import 'package:gci/core/components/jx_table.dart';
import 'package:flutter/foundation.dart';
import 'package:jxrdata/jxrdata.dart';

import 'package:sqflite/sqflite.dart';

class MapLookup implements Lookup {
  final JxModel model;

  MapLookup(this.model);
  @override
  Future<List<Map<String, dynamic>>> loadData() async {
    // 1. Obtém a instância do banco de dados
    Database? db;
    if (!kIsWeb) {
      db = await DatabaseManager().database;
    }
    // 2. Cria a tabela JxTable
    final table = JxTable(model, db);

    // 3. Obtém a lista de mapas diretamente do banco de dados
    final maps = await table.getAllMaps();

    // 4. Retorna a lista de mapas para ser usada no lookup
    return maps;
  }
}
