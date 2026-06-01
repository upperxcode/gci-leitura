import 'package:flutter/material.dart';
import 'package:gci/core/components/database_manager.dart';
import 'package:gci/core/models/sync_status_model.dart';
import 'package:gci/core/models/table_sync.dart';
import 'package:gci/core/ui/pages/base_page.dart';

class SyncPage extends StatefulWidget {
  const SyncPage({super.key});

  @override
  State<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends State<SyncPage> {
  final _syncModel = SyncStatusModel();
  String? _resultMessage;
  bool _isSuccess = true;

  @override
  void initState() {
    super.initState();
    _syncModel.loadStatus();
  }

  Future<void> _fullSync() async {
    _syncModel.setSyncing(true);
    setState(() => _resultMessage = null);

    try {
      final success = await DatabaseManager().fullSync();
      await _syncModel.loadStatus();
      setState(() {
        _isSuccess = success;
        _resultMessage = success
            ? 'Sincronização completa realizada com sucesso!'
            : 'Sincronização parcial — verifique sua conexão.';
      });
    } catch (e) {
      setState(() {
        _isSuccess = false;
        _resultMessage = 'Erro: $e';
      });
    } finally {
      _syncModel.setSyncing(false);
    }
  }

  Future<void> _uploadOnly() async {
    _syncModel.setSyncing(true);
    setState(() => _resultMessage = null);

    try {
      final success = await DatabaseManager().uploadOnlySync();
      await _syncModel.loadStatus();
      setState(() {
        _isSuccess = success;
        _resultMessage = success
            ? 'Upload de pendentes concluído!'
            : 'Falha no upload — sem conexão.';
      });
    } catch (e) {
      setState(() {
        _isSuccess = false;
        _resultMessage = 'Erro: $e';
      });
    } finally {
      _syncModel.setSyncing(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BasePage(
      title: 'Sincronização de Dados',
      body: ListenableBuilder(
        listenable: _syncModel,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status Card
                _buildStatusCard(theme),
                const SizedBox(height: 20),

                // Actions
                _buildActionsSection(theme),
                const SizedBox(height: 20),

                // Result Message
                if (_resultMessage != null) _buildResultBanner(theme),
                const SizedBox(height: 20),

                // Synced Tables
                _buildTablesSection(theme),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusCard(ThemeData theme) {
    Color statusColor;
    IconData statusIcon;
    String statusText;

    if (_syncModel.isSyncing) {
      statusColor = Colors.blue;
      statusIcon = Icons.sync;
      statusText = 'Sincronizando...';
    } else if (_syncModel.isDataStale) {
      statusColor = Colors.orange;
      statusIcon = Icons.sync_problem;
      statusText = 'Dados desatualizados (>48h)';
    } else {
      statusColor = Colors.green;
      statusIcon = Icons.cloud_done;
      statusText = 'Dados sincronizados';
    }

    String lastSyncText = 'Nunca sincronizado';
    if (_syncModel.lastSyncTime != null) {
      final t = _syncModel.lastSyncTime!;
      lastSyncText =
          '${t.day.toString().padLeft(2, '0')}/${t.month.toString().padLeft(2, '0')}/${t.year} '
          '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: statusColor.withValues(alpha: 0.3)),
      ),
      color: statusColor.withValues(alpha: 0.05),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: _syncModel.isSyncing
                  ? SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: statusColor,
                      ),
                    )
                  : Icon(statusIcon, size: 28, color: statusColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    statusText,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Último sync: $lastSyncText',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (_syncModel.pendingCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${_syncModel.pendingCount} registro(s) pendente(s) de envio',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.orange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionsSection(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: _syncModel.isSyncing ? null : _fullSync,
            icon: const Icon(Icons.sync),
            label: const Text('Sync Completo'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _syncModel.isSyncing ? null : _uploadOnly,
            icon: const Icon(Icons.cloud_upload),
            label: const Text('Enviar Pendentes'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultBanner(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (_isSuccess ? Colors.green : Colors.red).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: (_isSuccess ? Colors.green : Colors.red).withValues(
            alpha: 0.3,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _isSuccess ? Icons.check_circle : Icons.error,
            color: _isSuccess ? Colors.green : Colors.red,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _resultMessage!,
              style: TextStyle(
                color: _isSuccess ? Colors.green : Colors.red,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTablesSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tabelas Sincronizadas',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ...readonlyTablesToSync.map(
          (info) => ListTile(
            dense: true,
            leading: const Icon(Icons.table_chart, size: 18),
            title: Text(info.localTableName),
            subtitle: Text(
              info.supabaseTableName != info.localTableName
                  ? 'Supabase: ${info.supabaseTableName}'
                  : 'Somente leitura',
              style: theme.textTheme.bodySmall,
            ),
            trailing: Icon(
              Icons.check_circle_outline,
              size: 18,
              color: theme.colorScheme.primary.withValues(alpha: 0.5),
            ),
          ),
        ),
        ListTile(
          dense: true,
          leading: const Icon(Icons.edit_note, size: 18),
          title: const Text('leituras'),
          subtitle: Text(
            'Bidirecional (offline-first)',
            style: theme.textTheme.bodySmall,
          ),
          trailing: _syncModel.pendingCount > 0
              ? Badge(
                  label: Text('${_syncModel.pendingCount}'),
                  child: const Icon(Icons.cloud_upload, size: 18),
                )
              : Icon(
                  Icons.check_circle_outline,
                  size: 18,
                  color: theme.colorScheme.primary.withValues(alpha: 0.5),
                ),
        ),
      ],
    );
  }
}
