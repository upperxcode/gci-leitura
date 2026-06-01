import 'package:gci/core/components/database_manager.dart';
import 'package:gci/core/components/jx_table.dart';
import 'package:gci/core/utils/dummy_data_source.dart';
import 'package:jxwidgets/widgets/core/filter_express.dart';
import 'package:jxlog/jx_log.dart';
import 'package:sqflite/sqflite.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:flutter/foundation.dart'; // Import kIsWeb

import 'package:gci_common/services/profile_service.dart';
import 'package:get_it/get_it.dart';

abstract class SqliteController<T extends JxModel>
    extends JxModelController<T> {
  final profile = GetIt.instance.get<ProfileService>();
  Database? db;
  JxTable? table;

  List<FilterExpress> _sqlCurrentFilter = [];
  bool _isSqlFiltered = false;

  List<Map<String, dynamic>> dataList = [];

  @override
  List<Map<String, dynamic>> get data => dataList;

  SqliteController(T model, T Function(List<JxField>?) factory)
    : super(
        model: model,
        modelFactory: factory,
        dataSource: DummyDataSource(),
      ) {
    _init();
  }

  Future<void> _init() async {
    if (kIsWeb) return; // Do nothing on web
    db = await DatabaseManager().database;
    // O JxModel aqui serve como um template da estrutura da tabela.
    table = JxTable(model, db);
  }

  void setSqlFilter(List<FilterExpress> filter) {
    _sqlCurrentFilter = filter;
    _isSqlFiltered = filter.isNotEmpty;
    fetchData();
  }

  void onAfterFetchData() {}

  Future<bool?> saveRecord() async {
    if (kIsWeb) {
      JxLog.info("SqliteController.saveRecord ignored on Web");
      return true;
    }
    await _ensureInitialized();
    final recordData = currentData;
    bool result = false;

    JxLog.info("SqliteController.saveRecord: $recordData");

    try {
      // Se o ID for nulo ou 0, é uma inserção.
      if (recordData['id'] == null || recordData['id'] == 0) {
        recordData.remove('id'); // Deixa o DB gerar o ID
        await table!.insertRecord(recordData);
      } else {
        // Caso contrário, é uma atualização.
        await table!.updateRecord(recordData);
      }
      result = true;
    } catch (e) {
      JxLog.error('Erro ao salvar no SQLite: $e');
      result = false;
    }
    return result;
  }

  Future<bool?> deleteRecord() async {
    if (kIsWeb) return true;
    await _ensureInitialized();
    final recordId = currentData['id'];

    if (recordId != null) {
      try {
        final int idToUse = recordId is int ? recordId : int.parse(recordId.toString());
        await table!.deleteRecord(idToUse);
        return true;
      } catch (e) {
        JxLog.error('Erro ao deletar do SQLite: $e');
        return false;
      }
    }
    return false;
  }

  @override
  Future<bool> refresh() async {
    try {
      await fetchData();
      notifyListeners();
      return true;
    } catch (e) {
      JxLog.error("Erro ao fazer o fetch: $e ");
      return false;
    }
  }

  Future<void> fetchData({String? where, List<dynamic>? whereArgs}) async {
    if (kIsWeb) {
      JxLog.info("SqliteController.fetchData ignored on Web");
      dataList = [];
      notifyListeners();
      return;
    }

    await _ensureInitialized();
    JxLog.info("SqliteController.fetchData para a tabela $tableName");
    dataList.clear();

    try {
      // Construct where clause from Filters if generic 'where' is not provided
      String? finalWhere = where;
      List<dynamic>? finalWhereArgs = whereArgs;

      List<String> whereParts = [];
      finalWhereArgs ??= [];

      // Automatic filtering by selected condominium
      if (profile.condominioId != null) {
        whereParts.add("condominio_id = ?");
        finalWhereArgs.add(profile.condominioId);
      }

      if (_isSqlFiltered && _sqlCurrentFilter.isNotEmpty) {
        for (var filter in _sqlCurrentFilter) {
          final column = filter.fieldName;
          final operator = filter.operator;
          final value = filter.value;

          switch (operator) {
            case FilterOperator.equal:
              whereParts.add("$column = ?");
              finalWhereArgs.add(value);
              break;
            case FilterOperator.notEqual:
              whereParts.add("$column != ?");
              finalWhereArgs.add(value);
              break;
            case FilterOperator.greaterThan:
              whereParts.add("$column > ?");
              finalWhereArgs.add(value);
              break;
            case FilterOperator.lessThan:
              whereParts.add("$column < ?");
              finalWhereArgs.add(value);
              break;
            case FilterOperator.greaterThanOrEqual:
              whereParts.add("$column >= ?");
              finalWhereArgs.add(value);
              break;
            case FilterOperator.lessThanOrEqual:
              whereParts.add("$column <= ?");
              finalWhereArgs.add(value);
              break;
            case FilterOperator.contains:
              whereParts.add("$column LIKE ?");
              finalWhereArgs.add("%$value%");
              break;
            case FilterOperator.startsWith:
              whereParts.add("$column LIKE ?");
              finalWhereArgs.add("$value%");
              break;
            case FilterOperator.endsWith:
              whereParts.add("$column LIKE ?");
              finalWhereArgs.add("%$value");
              break;
          }
        }
      }

      if (whereParts.isNotEmpty) {
        final generatedWhere = whereParts.join(' AND ');
        if (finalWhere != null) {
          finalWhere = "($finalWhere) AND ($generatedWhere)";
        } else {
          finalWhere = generatedWhere;
        }
      }

      dataList = await table!.getAllMaps(
        where: finalWhere,
        whereArgs: finalWhereArgs,
      );

      onAfterFetchData();

      onAfterFetchData();

      notifyListeners();
    } catch (e) {
      JxLog.error('Erro ao buscar dados no SQLite: $e');
      dataList = [];
    }
  }

  /// Garante que o DB e a tabela estejam inicializados antes de usá-los.
  Future<void> _ensureInitialized() async {
    if (kIsWeb) return;
    if (db == null || table == null) {
      await _init();
    }
  }
}
