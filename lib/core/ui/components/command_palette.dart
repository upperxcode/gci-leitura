// Arquivo: lib/core/ui/components/command_palette.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gci/core/components/jx_text_style.dart';
import 'package:gci/core/utils/app_constants.dart';

/// Modal de Command Palette (Ctrl+K) para navegação rápida
class CommandPalette extends StatefulWidget {
  final VoidCallback onClose;

  const CommandPalette({super.key, required this.onClose});

  @override
  State<CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<CommandPalette> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();
  List<_CommandItem> _filteredCommands = [];
  int _selectedIndex = 0;

  final List<_CommandItem> _allCommands = [
    // Navegação
    _CommandItem(
      icon: Icons.dashboard_outlined,
      title: 'Ir para Dashboard',
      category: 'Navegação',
      route: dashboardRoute,
    ),

    _CommandItem(
      icon: Icons.build_outlined,
      title: 'Ir para Chamados',
      category: 'Navegação',
      route: chamadosRoute,
    ),
    _CommandItem(
      icon: Icons.people_outline,
      title: 'Ir para Condomínios',
      category: 'Navegação',
      route: conCondominioRoute,
    ),
    _CommandItem(
      icon: Icons.person_outline,
      title: 'Ir para Pessoas',
      category: 'Navegação',
      route: conPessoaRoute,
    ),
    _CommandItem(
      icon: Icons.home_work_outlined,
      title: 'Ir para Lotes',
      category: 'Navegação',
      route: conLoteRoute,
    ),

    // Ações
    _CommandItem(
      icon: Icons.add,
      title: 'Nova Fatura',
      category: 'Ação',
      route: cadFaturaRoute,
    ),
    _CommandItem(
      icon: Icons.add,
      title: 'Novo Chamado',
      category: 'Ação',
      route: cadChamadoRoute,
    ),
    _CommandItem(
      icon: Icons.add,
      title: 'Nova Conta a Pagar',
      category: 'Ação',
      route: cadContaPagarRoute,
    ),
    _CommandItem(
      icon: Icons.add,
      title: 'Novo Condomínio',
      category: 'Ação',
      route: cadCondominioRoute,
    ),
    _CommandItem(
      icon: Icons.add,
      title: 'Nova Pessoa',
      category: 'Ação',
      route: cadPessoaRoute,
    ),

    // Relatórios
    _CommandItem(
      icon: Icons.list_alt,
      title: 'Relatório de Faturas',
      category: 'Relatório',
      route: relFaturaRoute,
    ),
    _CommandItem(
      icon: Icons.list_alt,
      title: 'Relatório de Contas a Pagar',
      category: 'Relatório',
      route: relContaPagarRoute,
    ),

    // Configurações
    _CommandItem(
      icon: Icons.palette,
      title: 'Temas e Cores',
      category: 'Configuração',
      route: '/config/theme-compact',
    ),
    _CommandItem(
      icon: Icons.settings,
      title: 'Configurações do Sistema',
      category: 'Configuração',
      route: configAdmRoute,
    ),
    _CommandItem(
      icon: Icons.person,
      title: 'Gerenciar Perfis',
      category: 'Configuração',
      route: configProfileRoute,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _filteredCommands = _allCommands;
    _focusNode.requestFocus();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredCommands = _allCommands;
      } else {
        _filteredCommands = _allCommands.where((cmd) {
          return cmd.title.toLowerCase().contains(query) ||
              cmd.category.toLowerCase().contains(query);
        }).toList();
      }
      _selectedIndex = 0;
    });
  }

  void _executeCommand(_CommandItem command) {
    final route = command.route;
    widget.onClose();
    // Delay para fechar o modal antes de navegar
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        Navigator.of(context).pushNamed(route);
      }
    });
  }

  KeyEventResult _handleKeyPress(KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _selectedIndex = (_selectedIndex + 1) % _filteredCommands.length;
      });
      return KeyEventResult.handled;
    } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _selectedIndex =
            (_selectedIndex - 1 + _filteredCommands.length) %
            _filteredCommands.length;
      });
      return KeyEventResult.handled;
    } else if (event.logicalKey == LogicalKeyboardKey.enter) {
      if (_filteredCommands.isNotEmpty) {
        _executeCommand(_filteredCommands[_selectedIndex]);
      }
      return KeyEventResult.handled;
    } else if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onClose();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: widget.onClose,
      child: Container(
        color: Colors.black.withValues(alpha: 0.5),
        child: Center(
          child: GestureDetector(
            onTap: () {}, // Previne fechar ao clicar no conteúdo
            child: Focus(
              autofocus: true,
              onKeyEvent: (node, event) => _handleKeyPress(event),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 600,
                  constraints: const BoxConstraints(maxHeight: 500),
                  margin: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Search input
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: TextField(
                          controller: _searchController,
                          focusNode: _focusNode,
                          decoration: InputDecoration(
                            hintText: 'Digite para buscar...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            filled: true,
                            fillColor:
                                theme.colorScheme.surfaceContainerHighest,
                          ),
                        ),
                      ),

                      Divider(height: 1, color: theme.dividerColor),

                      // Results
                      Flexible(
                        child: _filteredCommands.isEmpty
                            ? _buildEmptyState(theme)
                            : _buildResults(theme),
                      ),

                      // Footer
                      _buildFooter(theme),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off,
            size: 48,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'Nenhum comando encontrado',
            style: JxTextStyle.get(context, isSecondary: true),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(ThemeData theme) {
    return ListView.builder(
      shrinkWrap: true,
      itemCount: _filteredCommands.length,
      itemBuilder: (context, index) {
        final command = _filteredCommands[index];
        final isSelected = index == _selectedIndex;

        return Material(
          color: isSelected
              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3)
              : Colors.transparent,
          child: InkWell(
            onTap: () => _executeCommand(command),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    command.icon,
                    size: 20,
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          command.title,
                          style: JxTextStyle.get(
                            context,
                            size: 14,
                            isBold: isSelected,
                          ),
                        ),
                        Text(
                          command.category,
                          style: JxTextStyle.get(
                            context,
                            size: 11,
                            isSecondary: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      Icons.subdirectory_arrow_left,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildKeyHint(theme, '↑↓', 'Navegar'),
          const SizedBox(width: 16),
          _buildKeyHint(theme, '↵', 'Executar'),
          const SizedBox(width: 16),
          _buildKeyHint(theme, 'Esc', 'Fechar'),
        ],
      ),
    );
  }

  Widget _buildKeyHint(ThemeData theme, String key, String label) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Text(
            key,
            style: JxTextStyle.get(context, size: 10, isSecondary: true),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: JxTextStyle.get(context, size: 11, isSecondary: true),
        ),
      ],
    );
  }
}

class _CommandItem {
  final IconData icon;
  final String title;
  final String category;
  final String route;

  _CommandItem({
    required this.icon,
    required this.title,
    required this.category,
    required this.route,
  });
}
