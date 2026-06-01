import 'package:jxrdata/jxrdata.dart';

class DummyDataSource implements JxDataSource {
  @override
  Future<bool> deleteData(String id) {
    throw UnimplementedError();
  }

  @override
  Future<Map<String, dynamic>?> fetchData(String id) {
    throw UnimplementedError();
  }

  @override
  Future<Map<String, dynamic>?> saveData(String id, Map<String, dynamic> data) {
    throw UnimplementedError();
  }
}
