import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gci/core/controllers/notification_group_controller.dart';

class NotificationTemplatesTab extends StatefulWidget {
  const NotificationTemplatesTab({super.key});

  @override
  State<NotificationTemplatesTab> createState() =>
      _NotificationTemplatesTabState();
}

class _NotificationTemplatesTabState extends State<NotificationTemplatesTab> {
  final _ctrl = GetIt.instance.get<NotificationTemplateController>();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    await _ctrl.fetchData();
    setState(() => _isLoading = false);
  }

  void _create() {
    final slugCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Novo Template'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: slugCtrl,
                decoration: const InputDecoration(
                  labelText: 'Slug (ex: comunicado_geral)',
                  hintText: 'Identificador único sem espaços',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Assunto (Placeholder: {{titulo}}, {{id}})',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bodyCtrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Corpo da Mensagem',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(labelText: 'Descrição'),
              ),
              const SizedBox(height: 16),
              _buildVariablesHelp(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (slugCtrl.text.isEmpty) return;

              _ctrl.clear();
              _ctrl['slug'] = slugCtrl.text.trim();
              _ctrl['title_template'] = titleCtrl.text;
              _ctrl['body_template'] = bodyCtrl.text;
              _ctrl['description'] = descCtrl.text;

              await _ctrl.saveRecord();
              if (mounted) Navigator.pop(ctx);
              _load();
            },
            child: const Text('Criar'),
          ),
        ],
      ),
    );
  }

  void _edit(Map<String, dynamic> template) {
    final titleCtrl = TextEditingController(
      text: template['title_template'] ?? '',
    );
    final bodyCtrl = TextEditingController(
      text: template['body_template'] ?? '',
    );
    final descCtrl = TextEditingController(text: template['description'] ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Editar Template: ${template['slug']}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Assunto (Placeholder: {{titulo}}, {{id}})',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bodyCtrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Corpo da Mensagem',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(labelText: 'Descrição'),
              ),
              const SizedBox(height: 16),
              _buildVariablesHelp(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Carrega valores originais no controller
              for (var key in template.keys) {
                _ctrl[key] = template[key];
              }
              // Atualiza campos editados
              _ctrl['title_template'] = titleCtrl.text;
              _ctrl['body_template'] = bodyCtrl.text;
              _ctrl['description'] = descCtrl.text;

              await _ctrl.saveRecord();
              if (mounted) Navigator.pop(ctx);
              _load();
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    final templates = _ctrl.data;

    return Scaffold(
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: templates.length,
        itemBuilder: (context, index) {
          final t = templates[index];
          return Card(
            child: ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(t['slug'] ?? 'Sem nome'),
              subtitle: Text(t['title_template'] ?? ''),
              trailing: IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _edit(t),
              ),
              onTap: () => _edit(t),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _create,
        tooltip: 'Novo Template',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildVariablesHelp() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.help_outline, size: 18, color: Colors.blue.shade800),
              const SizedBox(width: 8),
              Text(
                'Dicas de Variáveis',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Use {{chave}} para inserir dados dinâmicos:',
            style: TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 4),
          _varItem('titulo', 'Título do chamado ou assunto principal'),
          _varItem('id', 'ID numérico do registro (ex: chamado)'),
          _varItem('status', 'Situação atual (ex: Aberto, Concluído)'),
          _varItem('prioridade', 'Nível de urgência'),
          _varItem('nome', 'Nome do destinatário (se disponível)'),
          const SizedBox(height: 12),
          Divider(color: Colors.blue.shade100),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.format_bold, size: 18, color: Colors.blue.shade800),
              const SizedBox(width: 8),
              Text(
                'Formatação (WhatsApp)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _formatItem('*negrito*', 'texto em negrito'),
          _formatItem('_itálico_', 'texto em itálico'),
          _formatItem('~riscado~', 'texto riscado'),
          _formatItem('```mono```', 'fonte monoespaçada'),
        ],
      ),
    );
  }

  Widget _formatItem(String key, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 12, color: Colors.black87),
          children: [
            TextSpan(
              text: '$key: ',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
                color: Colors.green.shade700,
              ),
            ),
            TextSpan(text: desc),
          ],
        ),
      ),
    );
  }

  Widget _varItem(String key, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 12, color: Colors.black87),
          children: [
            TextSpan(
              text: '{{$key}}: ',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
                color: Colors.blue,
              ),
            ),
            TextSpan(text: desc),
          ],
        ),
      ),
    );
  }
}
