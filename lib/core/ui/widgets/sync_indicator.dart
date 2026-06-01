import 'package:flutter/material.dart';
import 'package:gci/core/models/sync_status_model.dart';

/// Indicador global de status de sincronização.
/// Mostra um ícone colorido conforme o estado (syncing/stale/ok)
/// com contagem de pendentes e tooltip informativo.
class SyncIndicator extends StatelessWidget {
  final VoidCallback? onTap;

  const SyncIndicator({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: SyncStatusModel(),
      builder: (context, _) {
        final model = SyncStatusModel();

        // Determinar cor e ícone
        Color statusColor;
        IconData statusIcon;
        String tooltip;

        if (model.isSyncing) {
          statusColor = Colors.blue;
          statusIcon = Icons.sync;
          tooltip = 'Sincronizando...';
        } else if (model.isDataStale) {
          statusColor = Colors.orange;
          statusIcon = Icons.sync_problem;
          tooltip = 'Dados desatualizados (>48h)';
        } else {
          statusColor = const Color(0xFF4ADE80); // Green-400
          statusIcon = Icons.cloud_done_outlined;
          tooltip = 'Sincronizado';
        }

        // Adicionar info de último sync ao tooltip
        if (model.lastSyncTime != null) {
          final time = model.lastSyncTime!;
          final timeStr =
              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
          tooltip += ' • Último: $timeStr';
        }

        // Adicionar pendentes
        if (model.pendingCount > 0) {
          tooltip += ' • ${model.pendingCount} pendente(s)';
        }

        return Tooltip(
          message: tooltip,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(6.0),
              child: model.isSyncing
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: statusColor,
                      ),
                    )
                  : Icon(statusIcon, size: 18, color: statusColor),
            ),
          ),
        );
      },
    );
  }
}
