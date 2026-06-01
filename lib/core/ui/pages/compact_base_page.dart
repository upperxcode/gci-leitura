// Arquivo: lib/core/ui/pages/compact_base_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gci/core/ui/components/command_bar.dart';
import 'package:gci/core/ui/components/mini_sidebar.dart';
import 'package:gci/core/ui/components/command_palette.dart';

/// BasePage compacto para layout Opção 3
/// Usa MiniSidebar (70px) + CommandBar + Toolbar opcional
class CompactBasePage extends StatefulWidget {
  /// Conteúdo principal da página
  final Widget body;

  /// Widgets personalizados para a toolbar (view switcher, filtros, etc)
  final List<Widget>? toolbarWidgets;

  /// Widgets de ações à direita da toolbar
  final List<Widget>? toolbarActions;

  /// Se deve mostrar a toolbar (padrão: true)
  final bool showToolbar;

  /// Widget do FloatingActionButton opcional
  final Widget? floatingActionButton;

  /// Cor de fundo da página (padrão: theme surface)
  final Color? backgroundColor;

  const CompactBasePage({
    super.key,
    required this.body,
    this.toolbarWidgets,
    this.toolbarActions,
    this.showToolbar = true,
    this.floatingActionButton,
    this.backgroundColor,
  });

  @override
  State<CompactBasePage> createState() => _CompactBasePageState();
}

class _CompactBasePageState extends State<CompactBasePage> {
  bool _showCommandPalette = false;

  void _toggleCommandPalette() {
    setState(() {
      _showCommandPalette = !_showCommandPalette;
    });
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    // Detecta Ctrl+K ou Cmd+K (Mac)
    if (event is KeyDownEvent) {
      final isCtrlK = (event.logicalKey == LogicalKeyboardKey.keyK &&
          (HardwareKeyboard.instance.isControlPressed ||
              HardwareKeyboard.instance.isMetaPressed));

      if (isCtrlK) {
        _toggleCommandPalette();
        return KeyEventResult.handled; // Previne comportamento padrão do navegador
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) => _handleKeyEvent(event),
      child: Scaffold(
        backgroundColor: widget.backgroundColor ?? theme.colorScheme.surface,
        body: Stack(
          children: [
            // Layout principal em Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Mini Sidebar (70px, sempre visível)
                const MiniSidebar(),

                // Área de conteúdo (expande para preencher o resto)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Command Bar (topo)
                      CommandBar(
                        onCommandPaletteToggle: _toggleCommandPalette,
                      ),

                      // Toolbar (opcional)
                      if (widget.showToolbar) _buildToolbar(theme),

                      // Conteúdo da página
                      Expanded(
                        child: widget.body,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Command Palette (modal overlay)
            if (_showCommandPalette)
              CommandPalette(
                onClose: _toggleCommandPalette,
              ),
          ],
        ),
        floatingActionButton: widget.floatingActionButton,
      ),
    );
  }

  Widget _buildToolbar(ThemeData theme) {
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Widgets personalizados (view switcher, etc)
          if (widget.toolbarWidgets != null)
            ...widget.toolbarWidgets!,

          const Spacer(),

          // Ações à direita
          if (widget.toolbarActions != null)
            ...widget.toolbarActions!,
        ],
      ),
    );
  }
}
