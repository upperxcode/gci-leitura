// Arquivo: lib/core/ui/components/command_bar.dart

import 'package:flutter/material.dart';
import 'package:gci/core/components/jx_text_style.dart';
import 'package:gci_common/services/profile_service.dart';
import 'package:get_it/get_it.dart';

/// Barra de comando no topo com busca e ações rápidas
class CommandBar extends StatelessWidget {
  final VoidCallback onCommandPaletteToggle;

  const CommandBar({
    super.key,
    required this.onCommandPaletteToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profileService = GetIt.instance.get<ProfileService>();
    final condominioNome = profileService.condominioNome ?? 'Não selecionado';

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        border: Border(
          bottom: BorderSide(
            color: theme.dividerColor,
            width: 1,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Search/Command input
          Expanded(
            child: _CommandSearchField(
              onTap: onCommandPaletteToggle,
            ),
          ),

          const SizedBox(width: 12),

          // Condomínio selector
          _CommandButton(
            icon: Icons.business_outlined,
            label: condominioNome,
            onTap: () => Navigator.of(context).pushNamed('/selectCondominio'),
          ),

          const SizedBox(width: 8),

          // Refresh
          _CommandIconButton(
            icon: Icons.refresh,
            tooltip: 'Atualizar',
            onTap: () {
              // Trigger refresh do controller da página atual
              // Pode usar um GlobalKey ou BLoC para isso
            },
          ),

          const SizedBox(width: 8),

          // Command Palette shortcut button
          _CommandIconButton(
            icon: Icons.search,
            tooltip: 'Abrir Command Palette (Ctrl+K)',
            onTap: onCommandPaletteToggle,
          ),

          const SizedBox(width: 8),

          // Notifications
          _CommandIconButton(
            icon: Icons.notifications_outlined,
            badge: '3',
            tooltip: 'Notificações',
            onTap: () {
              // Abrir painel de notificações
            },
          ),
        ],
      ),
    );
  }
}

class _CommandSearchField extends StatelessWidget {
  final VoidCallback onTap;

  const _CommandSearchField({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: theme.dividerColor.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search,
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Buscar ou executar comando...',
                style: JxTextStyle.get(
                  context,
                  size: 13,
                  isSecondary: true,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: theme.dividerColor,
                ),
              ),
              child: Text(
                'Ctrl+K',
                style: JxTextStyle.get(
                  context,
                  size: 10,
                  isSecondary: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommandButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _CommandButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(
                  label,
                  style: JxTextStyle.get(context, size: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.arrow_drop_down,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommandIconButton extends StatelessWidget {
  final IconData icon;
  final String? badge;
  final String tooltip;
  final VoidCallback onTap;

  const _CommandIconButton({
    required this.icon,
    this.badge,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  border: Border.all(color: theme.dividerColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          if (badge != null)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(
                  minWidth: 18,
                  minHeight: 18,
                ),
                child: Center(
                  child: Text(
                    badge!,
                    style: TextStyle(
                      color: theme.colorScheme.onError,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
