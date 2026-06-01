import 'package:flutter/material.dart';
import 'package:gci/core/controllers/notification_group_controller.dart';

class NotificationRulesTab extends StatefulWidget {
  const NotificationRulesTab({super.key});

  @override
  State<NotificationRulesTab> createState() => _NotificationRulesTabState();
}

class _NotificationRulesTabState extends State<NotificationRulesTab> {
  final _ruleCtrl = NotificationEventRuleController();
  final _groupCtrl = NotificationGroupController();
  List<Map<String, dynamic>> _manualGroups = [];

  @override
  void initState() {
    super.initState();
    _ruleCtrl.fetchData();
    _groupCtrl.fetchData().then((_) {
      if (mounted) {
        setState(() => _manualGroups = _groupCtrl.data);
      }
    });
    _ruleCtrl.addListener(_update);
  }

  @override
  void dispose() {
    _ruleCtrl.removeListener(_update);
    super.dispose();
  }

  void _update() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text(
            'Regras de Disparo Automático (Triggers)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _ruleCtrl.data.length,
            itemBuilder: (context, index) {
              final rule = _ruleCtrl.data[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ExpansionTile(
                  leading: Icon(
                    Icons.flash_on,
                    color: rule['is_active'] == true
                        ? Colors.amber
                        : Colors.grey,
                  ),
                  title: Text(
                    '${rule['event_name']} (${rule['status_target'] ?? 'Todos'})',
                  ),
                  subtitle: Text('ID Template: ${rule['template_id']}'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetail(
                            'Papéis Alvos:',
                            rule['target_roles']?.toString(),
                          ),
                          _buildDetail(
                            'Grupos Alvos:',
                            rule['target_groups']?.toString(),
                          ),
                          _buildDetail(
                            'Canais:',
                            rule['preferred_channels']?.toString(),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                icon: const Icon(Icons.edit),
                                label: const Text('Editar'),
                                onPressed: () => _editRule(rule),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _editRule(Map<String, dynamic> rule) async {
    final Map<String, dynamic> editedRule = Map<String, dynamic>.from(rule);
    final List<String> targetRoles = List<String>.from(
      rule['target_roles'] ?? [],
    );
    final List<String> targetGroups = List<String>.from(
      rule['target_groups'] ?? [],
    );
    final List<String> channels = List<String>.from(
      rule['preferred_channels'] ?? ['push'],
    );

    // Mapeia os estados internos (keys do banco) para Booleanos
    final Map<String, bool> rolesState = {
      'autor': targetRoles.contains('autor'),
      'gestao':
          targetRoles.contains('gestao') || targetRoles.contains('gestão'),
      'responsavel': targetRoles.contains('responsavel'),
      'sindico':
          targetRoles.contains('sindico') || targetRoles.contains('sindicos'),
      'gerente':
          targetRoles.contains('gerente') || targetRoles.contains('gerentes'),
      'sub_gerente':
          targetRoles.contains('sub_gerente') ||
          targetRoles.contains('sub_gerentes'),
      'construtora':
          targetRoles.contains('construtora') ||
          targetRoles.contains('construtoras'),
      'moradores': targetRoles.contains('moradores'),
      'titulares': targetRoles.contains('titulares'),
      'funcionarios': targetRoles.contains('funcionarios'),
      'prestadores': targetRoles.contains('prestadores'),
      'fornecedores': targetRoles.contains('fornecedores'),
    };

    // Labels amigáveis para exibir na UI
    final Map<String, String> roleLabels = {
      'autor': 'Autor do Chamado',
      'gestao': 'Gestão (Adm/Gerente)',
      'responsavel': 'Responsável Atual',
      'sindico': 'Síndico',
      'gerente': 'Gerente Predial',
      'sub_gerente': 'Sub-Gerente',
      'construtora': 'Construtora',
      'moradores': 'Moradores (Todos)',
      'titulares': 'Titulares (Apenas)',
      'funcionarios': 'Funcionários',
      'prestadores': 'Prestadores de Serviço',
      'fornecedores': 'Fornecedores',
    };

    final Map<String, bool> groupsState = {
      for (var g in _manualGroups) g['slug']: targetGroups.contains(g['slug']),
    };

    final Map<String, bool> channelsState = {
      'push': channels.contains('push'),
      'whatsapp': channels.contains('whatsapp'),
      'email': channels.contains('email'),
    };

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Editar Regra: ${rule['event_name']}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Destinatários (Papéis)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Wrap(
                      children: rolesState.keys.map((role) {
                        return _buildCheck(
                          roleLabels[role] ?? role,
                          rolesState[role]!,
                          (v) {
                            setDialogState(() => rolesState[role] = v);
                          },
                        );
                      }).toList(),
                    ),
                    const Divider(),
                    const Text(
                      'Destinatários (Grupos Manuais)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Wrap(
                      children: _manualGroups.map((g) {
                        final slug = g['slug'];
                        return _buildCheck(
                          g['name'],
                          groupsState[slug] ?? false,
                          (v) {
                            setDialogState(() => groupsState[slug] = v);
                          },
                        );
                      }).toList(),
                    ),
                    const Divider(),
                    const Text(
                      'Canais Preferenciais',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Wrap(
                      children: channelsState.keys.map((chan) {
                        return _buildCheck(chan, channelsState[chan]!, (v) {
                          setDialogState(() => channelsState[chan] = v);
                        });
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    editedRule['target_roles'] = rolesState.entries
                        .where((e) => e.value)
                        .map((e) => e.key)
                        .toList();
                    editedRule['target_groups'] = groupsState.entries
                        .where((e) => e.value)
                        .map((e) => e.key)
                        .toList();
                    editedRule['preferred_channels'] = channelsState.entries
                        .where((e) => e.value)
                        .map((e) => e.key)
                        .toList();

                    // Limpa o controller e carregar dados para salvar
                    _ruleCtrl.clear();
                    for (var key in editedRule.keys) {
                      _ruleCtrl[key] = editedRule[key];
                    }

                    await _ruleCtrl.saveRecord();
                    Navigator.pop(context);
                    _ruleCtrl.fetchData();
                  },
                  child: const Text('Salvar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildCheck(String label, bool value, Function(bool) onChanged) {
    return SizedBox(
      width: 180,
      child: CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          label,
          style: const TextStyle(fontSize: 13),
          overflow: TextOverflow.visible,
        ),
        value: value,
        dense: true,
        onChanged: (v) => onChanged(v ?? false),
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
  }

  Widget _buildDetail(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.black87, fontSize: 13),
          children: [
            TextSpan(
              text: '$label ',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            TextSpan(text: value ?? 'Padrão'),
          ],
        ),
      ),
    );
  }
}
