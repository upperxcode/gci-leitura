import 'package:flutter/material.dart';
import 'package:gci/core/controllers/theme_controller.dart';
import 'package:gci/core/ui/pages/base_page.dart';
import 'package:get_it/get_it.dart';
import 'package:jxwidgets/jxwidgets.dart';

class ThemeSettingsPage extends StatefulWidget {
  const ThemeSettingsPage({super.key});

  @override
  State<ThemeSettingsPage> createState() => _ThemeSettingsPageState();
}

class _ThemeSettingsPageState extends State<ThemeSettingsPage> {
  final _controller = GetIt.I.get<ThemeController>();

  @override
  Widget build(BuildContext context) {
    return BasePage(
      title: 'Aparência e Temas',
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // --- Modo (Dark/Light) ---
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  "Modo de Exibição",
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                elevation: 0,
                color: Theme.of(context).colorScheme.surfaceContainer,
                child: RadioGroup<ThemeMode>(
                  groupValue: _controller.themeMode,
                  onChanged: (v) => _controller.setThemeMode(v!),
                  child: Column(
                    children: const [
                      RadioListTile<ThemeMode>(
                        title: Text('Sistema'),
                        subtitle: Text('Segue as configurações do sistema'),
                        value: ThemeMode.system,
                      ),
                      RadioListTile<ThemeMode>(
                        title: Text('Claro'),
                        value: ThemeMode.light,
                      ),
                      RadioListTile<ThemeMode>(
                        title: Text('Escuro'),
                        value: ThemeMode.dark,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),
              // --- Cores ---
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  "Esquema de Cores",
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: JxThemeScheme.values.map((scheme) {
                  final isSelected = _controller.scheme == scheme;
                  return _ColorOption(
                    scheme: scheme,
                    isSelected: isSelected,
                    onTap: () => _controller.setScheme(scheme),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ColorOption extends StatelessWidget {
  final JxThemeScheme scheme;
  final bool isSelected;
  final VoidCallback onTap;

  const _ColorOption({
    required this.scheme,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Hack rápido para pegar a cor primária do scheme sem instanciar tudo
    // Assumindo que JxColorScheme tem helper ou usando uma instância temp
    // Vamos usar createThemeDataLight para pegar a seed color se possível, ou aproximar.
    // Para simplificar e performar, vou criar um ThemeData temporário leve.

    final themeData = JxColorScheme.createThemeDataLight(
      scheme: scheme,
      style: JxStyles.defaults,
    );
    final color = themeData.primaryColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 80,
        height: 100,
        decoration: BoxDecoration(
          color: themeData.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? themeData.primaryColor
                : themeData.colorScheme.outlineVariant,
            width: isSelected ? 3 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: themeData.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Column(
          children: [
            Expanded(
              flex: 2,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(9),
                  ),
                ),
                child: Center(
                  child: isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 20)
                      : null,
                ),
              ),
            ),
            Expanded(
              flex: 1,
              child: Center(
                child: Text(
                  _formatName(scheme.name),
                  style: Theme.of(context).textTheme.titleSmall!.copyWith(
                    color: isSelected
                        ? themeData.primaryColor
                        : themeData.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatName(String name) {
    // ex: deepBlue -> Deep Blue
    return name[0].toUpperCase() + name.substring(1);
  }
}
