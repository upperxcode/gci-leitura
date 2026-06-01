import 'package:flutter/material.dart';
import 'package:gci/core/controllers/supabase_controller.dart'; // <--- Base correta
import 'package:jxrdata/core/jx_model.dart';
import 'package:jxwidgets/widgets/combos/jx_combo_box.dart';

class JxLocalComboBox<T extends JxModel> extends StatelessWidget {
  final SupabaseController<T> controller;
  final List<Map<String, dynamic>> items;
  final String label;
  final String fieldKey;
  final String displayKey;
  final String valueKey;
  final bool isClearable;
  final Widget? prefixIcon;
  final Function(dynamic)? onChanged; // Callback opcional

  const JxLocalComboBox({
    super.key,
    required this.controller,
    required this.items,
    required this.label,
    required this.fieldKey,
    this.displayKey = 'nome', // Valor padrão inteligente
    this.valueKey = 'id', // Valor padrão inteligente
    this.isClearable = true,
    this.prefixIcon,
    this.onChanged,
    this.enabled = true,
  });

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    // 1. Busca o valor atual salvo no controller (ex: 'PAGO')
    final currentValue = controller[fieldKey];

    // 2. Encontra o objeto correspondente na lista
    // Usamos cast e try/catch para evitar erros se o tipo do ID for diferente (int vs string)
    Map<String, dynamic>? selectedItem;

    if (currentValue != null) {
      try {
        selectedItem = items.firstWhere(
          (item) => item[valueKey].toString() == currentValue.toString(),
        );
      } catch (_) {
        // Se não achar (ex: valor antigo que não existe mais na lista), fica null
        selectedItem = null;
      }
    }

    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: AbsorbPointer(
        absorbing: !enabled,
        child: JxComboBox<Map<String, dynamic>>(
          label: label,
          items: items,
          isClearable: isClearable,

          // Como exibir o item na lista
          itemAsString: (item) => item[displayKey]?.toString() ?? '',

          // Item selecionado calculado acima
          selectedItem: selectedItem,

          // Comparação para o Dropdown saber o que marcar
          compareFn: (item1, item2) => item1[valueKey] == item2[valueKey],

          decoration: InputDecoration(
            labelText: label,
            prefixIcon: prefixIcon,
            border: const OutlineInputBorder(),
          ),

          onChanged: (value) {
            // Atualiza o controller automaticamente
            final newValue = value?[valueKey];
            controller[fieldKey] = newValue;

            if (onChanged != null) {
              onChanged!(value);
            }
          },
        ),
      ),
    );
  }
}
