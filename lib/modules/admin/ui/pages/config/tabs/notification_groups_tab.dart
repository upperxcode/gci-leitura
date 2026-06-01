import 'package:flutter/material.dart';
import 'package:gci/core/controllers/notification_group_controller.dart';
import 'package:gci/modules/admin/ui/pages/config/components/member_selection_dialog.dart';
import 'package:gci_common/services/profile_service.dart';
import 'package:get_it/get_it.dart';

class NotificationGroupsTab extends StatefulWidget {
  const NotificationGroupsTab({super.key});

  @override
  State<NotificationGroupsTab> createState() => _NotificationGroupsTabState();
}

class _NotificationGroupsTabState extends State<NotificationGroupsTab> {
  final _groupCtrl = NotificationGroupController();
  final _memberCtrl = NotificationGroupMemberController();

  Map<String, dynamic>? _selectedGroup;

  @override
  void initState() {
    super.initState();
    _groupCtrl.fetchData();
    _groupCtrl.addListener(_update);
    _memberCtrl.addListener(_update);
  }

  @override
  void dispose() {
    _groupCtrl.removeListener(_update);
    _memberCtrl.removeListener(_update);
    super.dispose();
  }

  void _update() => setState(() {});

  Future<void> _addGroup() async {
    final nameCtrl = TextEditingController();
    final slugCtrl = TextEditingController();
    final jidCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Novo Grupo Manual'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nome do Grupo (ex: Equipe de TI)',
              ),
            ),
            TextField(
              controller: slugCtrl,
              decoration: const InputDecoration(
                labelText: 'Slug (ex: equipe_ti)',
              ),
            ),
            TextField(
              controller: jidCtrl,
              decoration: const InputDecoration(
                labelText: 'WhatsApp Group JID (Opcional)',
                hintText: '123456789@g.us',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              _groupCtrl['name'] = nameCtrl.text;
              _groupCtrl['slug'] = slugCtrl.text;
              _groupCtrl['whatsapp_group_id'] = jidCtrl.text.trim().isEmpty
                  ? null
                  : jidCtrl.text.trim();
              await _groupCtrl.saveRecord();
              Navigator.pop(ctx);
              _groupCtrl.fetchData();
            },
            child: const Text('Criar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Lista de Grupos
        Expanded(
          flex: 4,
          child: Container(
            decoration: BoxDecoration(
              border: Border(right: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ElevatedButton.icon(
                    onPressed: _addGroup,
                    icon: const Icon(Icons.add),
                    label: const Text('Novo Grupo'),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _groupCtrl.data.length,
                    itemBuilder: (context, index) {
                      final group = _groupCtrl.data[index];
                      final isSelected = _selectedGroup?['id'] == group['id'];
                      return ListTile(
                        leading: const Icon(Icons.folder_shared_outlined),
                        title: Text(group['name']),
                        subtitle: Text(
                          '${group['slug']}${group['whatsapp_group_id'] != null ? ' • WhatsApp: ${group['whatsapp_group_id']}' : ''}',
                        ),
                        selected: isSelected,
                        onTap: () {
                          setState(() => _selectedGroup = group);
                          _memberCtrl.fetchByGroup(group['id']);
                        },
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: Colors.grey,
                          ),
                          onPressed: () async {
                            await _groupCtrl.deleteById(group['id']);
                            _groupCtrl.fetchData();
                            if (isSelected) {
                              setState(() => _selectedGroup = null);
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        // Detalhes / Membros
        Expanded(
          flex: 6,
          child: _selectedGroup == null
              ? const Center(
                  child: Text('Selecione um grupo para gerenciar membros'),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Membros de: ${_selectedGroup!['name']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _addMember(_selectedGroup!['id']),
                            icon: const Icon(Icons.person_add_alt_1),
                            label: const Text('Adicionar'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _memberCtrl.data.length,
                        itemBuilder: (context, index) {
                          final member = _memberCtrl.data[index];
                          return ListTile(
                            leading: const Icon(Icons.person),
                            title: Text(
                              member['nome_pessoa'] ??
                                  'ID: ${member['pessoa_id']}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () async {
                                await _memberCtrl.deleteById(member['id']);
                                _memberCtrl.fetchByGroup(_selectedGroup!['id']);
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _addMember(String groupId) async {
    await showDialog(
      context: context,
      builder: (ctx) => MemberSelectionDialog(
        groupId: groupId,
        onSelected: (selectedIds) async {
          final profile = GetIt.I<ProfileService>();
          for (var pessoaId in selectedIds) {
            // Verifica se o membro já existe para evitar erro de Unique
            final exists = _memberCtrl.data.any(
              (m) => m['pessoa_id'] == pessoaId,
            );
            if (!exists) {
              _memberCtrl.clear();
              _memberCtrl['group_id'] = groupId;
              _memberCtrl['pessoa_id'] = pessoaId;
              _memberCtrl['administradora_id'] = profile.administradora;
              await _memberCtrl.saveRecord();
            }
          }
          _memberCtrl.fetchByGroup(groupId);
        },
      ),
    );
  }
}
