// --------------------------------------------------------------------------
// -- ARQUIVO: DatabaseViewer.dart (Sem a Column) ---------------------------
// --------------------------------------------------------------------------
import 'package:gci/core/utils/app_constants.dart';
import 'package:gci/core/components/jx_text_style.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:gci/core/ui/pages/base_page.dart';

// Classe principal que exibe a lista de tabelas do banco de dados
class DatabaseViewer extends StatefulWidget {
  const DatabaseViewer({super.key});

  @override
  State<DatabaseViewer> createState() => _DatabaseViewerState();
}

class _DatabaseViewerState extends State<DatabaseViewer> {
  Future<Database>? _database;
  Future<List<String>>? _tables;
  String? _selectedTable;

  @override
  void initState() {
    super.initState();
    _initializeDatabase();
  }

  // Inicializa a conexão com o banco de dados
  Future<void> _initializeDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, appDabaseName);

    setState(() {
      _database = openDatabase(path);
      _tables = _getTables();
    });
  }

  // Obtém a lista de tabelas do banco de dados
  Future<List<String>> _getTables() async {
    final db = await _database;
    if (db == null) {
      return [];
    }
    // A consulta 'sqlite_master' é padrão para obter metadados do banco de dados
    final List<Map<String, dynamic>> tables = await db.query(
      'sqlite_master',
      where: 'type = ?',
      whereArgs: ['table'],
    );

    return tables.map((e) => e['name'] as String).toList();
  }

  // Obtém o conteúdo de uma tabela específica
  Future<List<Map<String, dynamic>>> _getTableContent(String tableName) async {
    final db = await _database;
    if (db == null) {
      return [];
    }
    return await db.query(tableName);
  }

  Widget _buildTableList() {
    return FutureBuilder<List<String>>(
      future: _tables,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(
            child: Text('Erro ao carregar tabelas: ${snapshot.error}'),
          );
        }

        // --- AQUI ESTÁ A CORREÇÃO ---
        // Verificamos primeiro se o dado é nulo, e só depois se a lista está vazia.
        if (snapshot.data == null || snapshot.data!.isEmpty) {
          return const Center(child: Text('Nenhuma tabela encontrada.'));
        }
        // --- FIM DA CORREÇÃO ---

        return ListView.builder(
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final tableName = snapshot.data![index];
            return Card(
              child: ListTile(
                title: Text(tableName),
                onTap: () {
                  setState(() {
                    _selectedTable = tableName;
                  });
                },
              ),
            );
          },
        );
      },
    );
  }

  // Constrói a tela de visualização do conteúdo de uma tabela
  Widget _buildTableContent() {
    if (_selectedTable == null) {
      return const Center(child: Text('Selecione uma tabela para visualizar.'));
    }

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _getTableContent(_selectedTable!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(
            child: Text('Erro ao carregar dados: ${snapshot.error}'),
          );
        } else if (snapshot.data!.isEmpty) {
          return Center(child: Text('A tabela $_selectedTable está vazia.'));
        }

        return SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Conteúdo da Tabela: $_selectedTable',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              // Exibe os dados em uma lista formatada
              ...snapshot.data!.map((row) {
                return Card(
                  color: Colors.blue,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: row.entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4.0),
                          child: Text(
                            '${entry.key}: ${entry.value}',
                            style: JxTextStyle.get(
                              context,
                              size: 16,
                              color: Colors.amber,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      title: 'Database',
      showDrawer: _selectedTable == null,
      body: Center(
        child: _selectedTable == null
            ? _buildTableList()
            : Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => setState(() => _selectedTable = null),
                      ),
                      const Text("Voltar para tabelas"),
                    ],
                  ),
                  Expanded(child: _buildTableContent()),
                ],
              ),
      ),
    );
  }
}
