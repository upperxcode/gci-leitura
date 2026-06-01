// Arquivo: lib/core/ui/components/mini_sidebar.dart

import 'package:flutter/material.dart';
import 'package:gci/core/utils/app_constants.dart';

/// Sidebar ultra-compacta (70px) apenas com ícones
class MiniSidebar extends StatefulWidget {
  const MiniSidebar({super.key});

  @override
  State<MiniSidebar> createState() => _MiniSidebarState();
}

class _MiniSidebarState extends State<MiniSidebar> {
  String _currentRoute = dashboardRoute;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Atualiza rota atual
    final route = ModalRoute.of(context)?.settings.name;
    if (route != null && route != _currentRoute) {
      setState(() {
        _currentRoute = route;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 70,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        border: Border(right: BorderSide(color: theme.dividerColor, width: 1)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 16),

          // Logo
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                'K',
                style: TextStyle(
                  color: theme.colorScheme.onPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Menu items
          _NavIcon(
            icon: Icons.dashboard_outlined,
            label: 'Dashboard',
            route: dashboardRoute,
            currentRoute: _currentRoute,
            onTap: () => _navigateTo(dashboardRoute),
          ),

          _NavIcon(
            icon: Icons.build_outlined,
            label: 'Chamados',
            route: chamadosRoute,
            currentRoute: _currentRoute,
            onTap: () => _navigateTo(chamadosRoute),
          ),

          _NavIcon(
            icon: Icons.people_outline,
            label: 'Cadastros',
            route: conCondominioRoute,
            currentRoute: _currentRoute,
            onTap: () => _navigateTo(conCondominioRoute),
          ),

          _NavIcon(
            icon: Icons.bar_chart_outlined,
            label: 'Relatórios',
            route: relFaturaRoute,
            currentRoute: _currentRoute,
            onTap: () => _navigateTo(relFaturaRoute),
          ),

          const Spacer(),

          // Bottom actions
          _NavIcon(
            icon: Icons.palette_outlined,
            label: 'Temas e Cores',
            route: '/config/theme-compact',
            currentRoute: _currentRoute,
            onTap: () => _navigateTo('/config/theme-compact'),
          ),

          _NavIcon(
            icon: Icons.settings_outlined,
            label: 'Configurações',
            route: configAdmRoute,
            currentRoute: _currentRoute,
            onTap: () => _navigateTo(configAdmRoute),
          ),

          _NavIcon(
            icon: Icons.person_outline,
            label: 'Perfil',
            route: configProfileRoute,
            currentRoute: _currentRoute,
            onTap: () => _navigateTo(configProfileRoute),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _navigateTo(String route) {
    Navigator.of(context).pushNamed(route);
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final String route;
  final String currentRoute;
  final VoidCallback onTap;

  const _NavIcon({
    required this.icon,
    required this.label,
    required this.route,
    required this.currentRoute,
    required this.onTap,
  });

  bool get isActive => currentRoute == route;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Tooltip(
      message: label,
      preferBelow: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: isActive
                    ? theme.colorScheme.primaryContainer
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: isActive
                    ? Border.all(color: theme.colorScheme.primary, width: 2)
                    : null,
                // Efeito de baixo relevo (encravado/embossed)
                boxShadow: isActive
                    ? null
                    : [
                        // Sombra superior esquerda (luz)
                        BoxShadow(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : Colors.white.withValues(alpha: 0.8),
                          offset: const Offset(-2, -2),
                          blurRadius: 4,
                          spreadRadius: 0,
                        ),
                        // Sombra inferior direita (sombra)
                        BoxShadow(
                          color: isDark
                              ? Colors.black.withValues(alpha: 0.4)
                              : Colors.black.withValues(alpha: 0.15),
                          offset: const Offset(2, 2),
                          blurRadius: 4,
                          spreadRadius: 0,
                        ),
                      ],
              ),
              child: Icon(
                icon,
                size: 24,
                color: isActive
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
