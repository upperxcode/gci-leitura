import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gci_common/gci_common.dart';
import 'package:jxlog/jx_log.dart';

/// Um botão de alternância (toggle) simples para o Modo Admin,
/// projetado para ficar na barra de status.
/// Exibe um escudo vermelho se o modo admin estiver ativo e
/// um escudo cinza se estiver inativo.
/// Renderiza SizedBox.shrink() se o usuário não possuir privilégios de administrador.
class AdminModeToggle extends StatelessWidget {
  const AdminModeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = GetIt.instance.get<ProfileService>();

    return ListenableBuilder(
      listenable: profile,
      builder: (context, _) {
        // Se o usuário não tiver privilégio de administrador, não exibe o botão
        final bool canBeAdmin = profile.role.any((r) {
          final normalized = r.trim().toLowerCase();
          return normalized == 'admin' ||
              normalized == 'administrador' ||
              normalized == 'master';
        });

        if (!canBeAdmin) {
          return const SizedBox.shrink();
        }

        final bool isActive = profile.isAdminMode;
        final Color iconColor = isActive ? Colors.redAccent : Colors.grey;
        final IconData icon = isActive
            ? Icons.admin_panel_settings
            : Icons.admin_panel_settings_outlined;
        final String tooltip = isActive
            ? 'Modo Admin: Ativo (Clique para desativar)'
            : 'Modo Admin: Inativo (Clique para ativar)';

        return Tooltip(
          message: tooltip,
          child: InkWell(
            onTap: () {
              JxLog.info("toggleAdminMode via status bar icon");
              profile.toggleAdminMode();
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(6.0),
              child: Icon(
                icon,
                size: 18,
                color: iconColor,
              ),
            ),
          ),
        );
      },
    );
  }
}
