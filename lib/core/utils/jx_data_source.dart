/// Interface abstrata para uma fonte de dados.
/// Permite que o JxModelController seja agnóstico à implementação da persistência.
abstract class JxDataSource {
  Future<Map<String, dynamic>?> fetchData(String id);
  Future<void> saveData(String id, Map<String, dynamic> data);
  Future<bool> deleteData(String id);

  // Adicione outras operações de fonte de dados conforme necessário (ex: create, delete)
}
