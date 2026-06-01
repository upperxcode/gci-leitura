import 'package:jxrdata/jxrdata.dart';

class MapLookupLocal implements Lookup {
  final List<Map<String, dynamic>> data;

  MapLookupLocal(this.data);

  @override
  Future<List<Map<String, dynamic>>> loadData() async {
    return data;
  }
}
