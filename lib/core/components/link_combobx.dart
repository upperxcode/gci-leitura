import 'package:flutter/material.dart';
import 'package:gci/core/controllers/supabase_controller.dart'; // <--- A MUDANÇA PRINCIPAL
import 'package:jxlog/jx_log.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:jxwidgets/widgets/combos/jx_combo_box.dart';
import 'package:jxwidgets/widgets/core/filter_express.dart';

class JxLinkedComboBox<T extends JxModel> extends StatefulWidget {
  // MUDANÇA 1: Usamos SupabaseController para aceitar qualquer controller do sistema
  final SupabaseController<T> controller;
  final SupabaseController relationController;

  final String label;
  final String fieldKey; // Campo onde salva o ID (ex: marca_id)
  final String displayKey; // Campo que mostra o texto (ex: nome)
  final bool isClearable;
  final Function(Map<String, dynamic>?)? onChanged;

  // Filtros adicionais (Opcional)
  final FilterExpress? filter;
  final Widget? prefixIcon;
  final bool enabled;

  const JxLinkedComboBox(
    this.controller,
    this.relationController,
    this.label,
    this.fieldKey,
    this.displayKey, {
    super.key,
    this.onChanged,
    this.isClearable = true,
    this.filter,
    this.prefixIcon,
    this.enabled = true,
  });

  @override
  State<JxLinkedComboBox<T>> createState() => _JxLinkedComboBoxState<T>();
}

class _JxLinkedComboBoxState<T extends JxModel>
    extends State<JxLinkedComboBox<T>> {
  Map<String, dynamic>? _selectedItem;

  @override
  void initState() {
    super.initState();
    _initialLoad();
  }

  // Recarrega se o widget pai mudar configurações críticas
  @override
  void didUpdateWidget(covariant JxLinkedComboBox<T> oldWidget) {
    super.didUpdateWidget(oldWidget);

    // 1. Pega o ID atual no Controller (ex: 50)
    final controllerId = widget.controller[widget.fieldKey];

    // 2. Pega o ID atual visual no Combo (ex: null ou antigo)
    final visualId = _selectedItem?['id'];

    // 3. SE MUDOU: Recarrega!
    // Verifica se configurações mudaram OU se o valor do ID desincronizou
    if (oldWidget.controller != widget.controller ||
        oldWidget.fieldKey != widget.fieldKey ||
        controllerId != visualId) {
      // <--- A CORREÇÃO MÁGICA

      _initialLoad();
    }
  }

  Future<void> _initialLoad() async {
    // Acessa via operador [] ou fieldByName
    final currentId = widget.controller[widget.fieldKey];

    if (currentId == null) {
      if (_selectedItem != null && mounted) {
        setState(() => _selectedItem = null);
      }
      return;
    }

    // 1. Tenta achar no cache local do relationController (Rápido)
    final cached = widget.relationController.data
        .where((e) => e['id'] == currentId)
        .firstOrNull;

    if (cached != null) {
      if (mounted) setState(() => _selectedItem = cached);
      return;
    }

    // 2. Se não achou e tem ID, busca no banco (Fetch único)
    try {
      final fetched = await widget.relationController.fetchById(
        currentId.toString(),
      );
      if (mounted && fetched != null) {
        setState(() => _selectedItem = fetched);
      }
    } catch (e) {
      JxLog.error("Erro ao carregar item inicial combobox: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    // Configuração de filtro fixo (se houver)
    // Nota: O ideal seria o getRecords aceitar uma lista de filtros extras,
    // mas por enquanto mantemos a lógica de busca textual.

    return AbsorbPointer(
      absorbing: !widget.enabled,
      child: JxDbComboBox<Map<String, dynamic>>(
        label: widget.label,
        hint: 'Selecione ${widget.label}',
        isClearable: widget.isClearable,

        // MUDANÇA 2: Passamos o 'filter' ajustando o campo
        asyncItems: (FilterExpress? filter) {
          if (filter != null) {
            return widget.relationController.getRecords(
              FilterExpress(
                fieldName: widget.displayKey, // Override field name
                operator: filter.operator,
                value: filter.value,
              ),
            );
          }
          return widget.relationController.getRecords();
        },

        itemAsString: (item) => item[widget.displayKey]?.toString() ?? '',

        // Comparador para saber se o item selecionado é igual a um da lista
        compareFn: (item1, item2) => item1['id'] == item2['id'],

        selectedItem: _selectedItem,

        onChanged: (value) {
          // Atualiza estado local
          setState(() => _selectedItem = value);

          final id = value?['id'];
          JxLog.info('Combobox selecionado: ${widget.fieldKey} = $id');

          // Atualiza o Controller Pai
          widget.controller[widget.fieldKey] = id;

          // Notifica callbacks externos
          if (widget.onChanged != null) widget.onChanged!(value);
        },

        decoration: InputDecoration(
          labelText: widget.label,
          filled: !widget.enabled,
          fillColor: widget.enabled ? null : Colors.grey.withValues(alpha: 0.1),
          border: const OutlineInputBorder(), // Adicionado borda padrão
          prefixIcon: widget.prefixIcon,
        ),
      ),
    );
  }
}
