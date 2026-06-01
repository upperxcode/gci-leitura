import 'package:flutter/material.dart';
import 'package:gci/core/controllers/generic_controller.dart';
import 'package:gci/modules/admin/data/config/pessoa_filter_model.dart';
import 'package:gci_common/services/profile_service.dart';
import 'package:get_it/get_it.dart';
import 'package:jxwidgets/widgets/core/filter_express.dart';

class MemberSelectionDialog extends StatefulWidget {
  final String groupId;
  final Function(List<int> selectedIds) onSelected;

  const MemberSelectionDialog({
    super.key,
    required this.groupId,
    required this.onSelected,
  });

  @override
  State<MemberSelectionDialog> createState() => _MemberSelectionDialogState();
}

class _MemberSelectionDialogState extends State<MemberSelectionDialog> {
  final _store = getController<PessoaFilterModel>();
  final _searchCtrl = TextEditingController();
  final _profile = GetIt.I<ProfileService>();

  bool _filterMorador = false;
  bool _filterFuncionario = false;
  bool _filterPrestador = false;
  bool _filterFornecedor = false;

  final List<int> _selectedPessoaIds = [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  void _fetch() {
    final filters = <FilterExpress>[];

    if (_searchCtrl.text.isNotEmpty) {
      filters.add(
        FilterExpress(
          fieldName: 'nome',
          operator: FilterOperator.contains,
          value: '%${_searchCtrl.text}%',
        ),
      );
    }

    if (_filterMorador) {
      filters.add(
        FilterExpress(
          fieldName: 'eh_morador',
          operator: FilterOperator.equal,
          value: true,
        ),
      );
    }
    if (_filterFuncionario) {
      filters.add(
        FilterExpress(
          fieldName: 'eh_funcionario',
          operator: FilterOperator.equal,
          value: true,
        ),
      );
    }
    if (_filterPrestador) {
      filters.add(
        FilterExpress(
          fieldName: 'eh_prestador',
          operator: FilterOperator.equal,
          value: true,
        ),
      );
    }
    if (_filterFornecedor) {
      filters.add(
        FilterExpress(
          fieldName: 'eh_fornecedor',
          operator: FilterOperator.equal,
          value: true,
        ),
      );
    }

    // Filtro por Condomínio se não for fornecedor (fornecedores são globais)
    if (!_filterFornecedor && _profile.condominioId != null) {
      filters.add(
        FilterExpress(
          fieldName: 'condominio_id',
          operator: FilterOperator.equal,
          value: _profile.condominioId,
        ),
      );
    }

    _store.setSqlFilter(filters);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Selecionar Membros'),
      content: SizedBox(
        width: 500,
        height: 600,
        child: Column(
          children: [
            TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Buscar por nome...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _fetch,
                ),
              ),
              onSubmitted: (_) => _fetch(),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('Morador'),
                  selected: _filterMorador,
                  onSelected: (val) => setState(() {
                    _filterMorador = val;
                    _fetch();
                  }),
                ),
                FilterChip(
                  label: const Text('Funcionário'),
                  selected: _filterFuncionario,
                  onSelected: (val) => setState(() {
                    _filterFuncionario = val;
                    _fetch();
                  }),
                ),
                FilterChip(
                  label: const Text('Prestador'),
                  selected: _filterPrestador,
                  onSelected: (val) => setState(() {
                    _filterPrestador = val;
                    _fetch();
                  }),
                ),
                FilterChip(
                  label: const Text('Fornecedor'),
                  selected: _filterFornecedor,
                  onSelected: (val) => setState(() {
                    _filterFornecedor = val;
                    _fetch();
                  }),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: ListenableBuilder(
                listenable: _store,
                builder: (context, _) {
                  if (_store.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return ListView.builder(
                    itemCount: _store.data.length,
                    itemBuilder: (context, index) {
                      final person = _store.data[index];
                      final id = person['id'] as int;
                      final isSelected = _selectedPessoaIds.contains(id);

                      return CheckboxListTile(
                        value: isSelected,
                        title: Text(person['nome'] ?? 'Sem nome'),
                        subtitle: Text(
                          person['email'] ?? person['telefone'] ?? '',
                        ),
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _selectedPessoaIds.add(id);
                            } else {
                              _selectedPessoaIds.remove(id);
                            }
                          });
                        },
                      );
                    },
                  );
                },
              ),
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
          onPressed: _selectedPessoaIds.isEmpty
              ? null
              : () {
                  widget.onSelected(_selectedPessoaIds);
                  Navigator.pop(context);
                },
          child: Text('Adicionar (${_selectedPessoaIds.length})'),
        ),
      ],
    );
  }
}
