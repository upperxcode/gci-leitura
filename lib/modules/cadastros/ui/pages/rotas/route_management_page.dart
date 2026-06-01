import 'package:flutter/material.dart';
import 'package:gci/core/controllers/generic_controller.dart';
import 'package:gci/core/ui/pages/base_page.dart';
import 'package:gci/modules/cadastros/data/rotas/rota_model.dart';

class RouteManagementPage extends StatefulWidget {
  const RouteManagementPage({super.key});

  @override
  State<RouteManagementPage> createState() => _RouteManagementPageState();
}

class _RouteManagementPageState extends State<RouteManagementPage> {
  // Controller dedicado para Rotas
  final GenericController<RotaModel> _controller = GenericController<RotaModel>(
    RotaModel(),
    (f) => RotaModel(),
  );

  @override
  void initState() {
    super.initState();
    _fetchRotas();
  }

  Future<void> _fetchRotas() async {
    // Busca todas as rotas (sem filtro complexo por enquanto)
    await _controller.fetchData();
    setState(() {});
  }

  void _createNewRoute() {
    // Navega para a tela de gravação (que vamos criar)
    Navigator.of(context).pushNamed('/rotas/recorder').then((saved) {
      if (saved == true) {
        _fetchRotas(); // Recarrega se salvou algo
      }
    });
  }

  Future<void> _deleteRoute(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Rota'),
        content: const Text('Tem certeza que deseja excluir esta rota?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await _controller.deleteById(id);
      if (success) {
        _fetchRotas();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Rota excluída com sucesso!')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rotas = _controller.data;

    return BasePage(
      title: 'Gerenciar Rotas',
      body: rotas.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.map_outlined, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Nenhuma rota salva.',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: _createNewRoute,
                    icon: const Icon(Icons.add),
                    label: const Text('Gravar Nova Rota'),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: rotas.length,
              itemBuilder: (context, index) {
                final rota = rotas[index];
                final dist = rota['distancia_metros']?.toString() ?? '0';
                final nome = rota['nome'] ?? 'Rota sem nome';

                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.route)),
                    title: Text(
                      nome,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('Distância: ${dist}m'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteRoute(rota['id'].toString()),
                    ),
                    onTap: () {
                      // Visualizar detalhes (Futuro)
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Visualização em breve...'),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
      floatingActionButton: rotas.isNotEmpty
          ? FloatingActionButton(
              onPressed: _createNewRoute,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
