import 'package:flutter/material.dart';
import 'package:jxlog/jx_log.dart';
import 'package:jxwidgets/widgets/table_grids/jx_table_grid_controller.dart';

extension JxGridActions on JxTableGridController {
  // --- A QUE JÁ FIZEMOS (EDITAR) ---
  Future<void> editSelection(
    BuildContext context,
    String routeName, {
    VoidCallback? onBack,
    String idField = 'id',
    String? messageIfEmpty,
    dynamic selectedId, // New parameter
  }) async {
    // 1. Se não foi passado, tenta obter via controller
    selectedId ??= getValue(idField);

    // DEBUG:
    JxLog.debug('[JxGridActions] editSelection - idField: $idField');
    JxLog.debug('[JxGridActions] activeIndex: $activeIndex');
    JxLog.debug('[JxGridActions] selectedId: $selectedId');

    final Map<String, dynamic>? activeRow = this.activeRow;
    if (activeRow != null) {
      JxLog.debug(
        '[JxGridActions] Campos na linha: ${activeRow.keys.join(', ')}',
      );
    }

    // Fallback A: Busca a chave ignorando Case (Ex: 'id' vs 'ID')
    // Fallback B: Se não selecionou nada, pega a primeira linha se a grid não estiver vazia
    if (selectedId == null) {
      try {
        Map<String, dynamic>? targetRow = activeRow;
        if (targetRow == null && data.isNotEmpty) {
          targetRow = data.first;
        }

        if (targetRow != null) {
          final foundKey = targetRow.keys.firstWhere(
            (k) => k.toLowerCase() == idField.toLowerCase(),
            orElse: () => '',
          );
          if (foundKey.isNotEmpty) {
            selectedId = targetRow[foundKey];
            JxLog.info('[JxGridActions] ID via case fallback: "$foundKey"');
          }
        }
      } catch (_) {}
    }

    JxLog.info('[JxGridActions] Selected ID final: $selectedId');

    if (!context.mounted) return;

    JxLog.info('[JxGridActions] mounted activeIndex: $activeIndex');
    JxLog.info('[JxGridActions] selectedId: $selectedId');

    if (selectedId != null) {
      JxLog.info('[JxGridActions] Navegando para: $routeName');
      JxLog.info('[JxGridActions] Arguments: $selectedId');

      // Use standard Navigator
      await Navigator.of(context).pushNamed(routeName, arguments: selectedId);

      if (onBack != null) onBack();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(messageIfEmpty ?? "Selecione um item para editar."),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// 🧺 Inserir novo registro
  Future<void> insertRecord(
    BuildContext context,
    String routeName, {
    VoidCallback? onBack,
    Object? arguments,
  }) async {
    if (!context.mounted) return;

    // Use standard Navigator
    await Navigator.of(context).pushNamed(routeName, arguments: arguments);

    if (onBack != null) onBack();
  }

  /// 🗑️ Exclui o item selecionado com confirmação
  Future<void> deleteSelection(
    BuildContext context, {
    required Future<bool?> Function(String id) onDelete,
    VoidCallback? onBack,
    String idField = 'id',
    String? confirmTitle,
    String? confirmMessage,
  }) async {
    dynamic selectedId = getValue(idField);

    // Reaproveita lógica de fallback
    if (selectedId == null) {
      try {
        Map<String, dynamic>? row = activeRow;
        if (row == null && data.isNotEmpty) {
          row = data.first;
        }

        if (row != null) {
          final foundKey = row.keys.firstWhere(
            (k) => k.toLowerCase() == idField.toLowerCase(),
            orElse: () => '',
          );
          if (foundKey.isNotEmpty) selectedId = row[foundKey];
        }
      } catch (_) {}
    }

    if (!context.mounted) return;

    if (selectedId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Selecione um item para excluir.")),
      );
      return;
    }

    final bool confirm =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(confirmTitle ?? 'Confirmar Exclusão'),
            content: Text(
              confirmMessage ?? 'Tem certeza que deseja excluir este registro?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('CANCELAR'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('EXCLUIR'),
              ),
            ],
          ),
        ) ??
        false;

    if (confirm && context.mounted) {
      final success = await onDelete(selectedId.toString());
      if (success == true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Excluído com sucesso!")),
          );
        }
        if (onBack != null) onBack();
      }
    }
  }
}
