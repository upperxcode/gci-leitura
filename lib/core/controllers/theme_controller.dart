import 'package:flutter/material.dart';
import 'package:jxwidgets/jxwidgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jxlog/jx_log.dart';

class ThemeController extends ChangeNotifier {
  // Configurações padrão
  JxThemeScheme _scheme =
      JxThemeScheme.genoa; // Mudado para Emerald (Crystal Tech)
  ThemeMode _themeMode = ThemeMode.system;
  final bool _useCrystalStyle = true; // Força o novo estilo

  // Getters
  JxThemeScheme get scheme => _scheme;
  ThemeMode get themeMode => _themeMode;
  bool get useCrystalStyle => _useCrystalStyle;

  bool get isDarkMode {
    if (_themeMode == ThemeMode.system) {
      // Tenta ser esperto ou defaultar pra light na falta de contexto
      // O ideal seria usar WidgetsBinding.instance.platformDispatcher.platformBrightness
      // mas isso pode mudar depois.
      return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark;
    }
    return _themeMode == ThemeMode.dark;
  }

  // --- Inicialização ---

  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Carregar ThemeMode
      final modeIndex = prefs.getInt('theme_mode');
      if (modeIndex != null &&
          modeIndex >= 0 &&
          modeIndex < ThemeMode.values.length) {
        _themeMode = ThemeMode.values[modeIndex];
      }

      // Carregar ColorScheme por nome do enum
      final schemeName = prefs.getString('theme_scheme');
      if (schemeName != null) {
        // Tenta encontrar o enum pelo nome
        try {
          _scheme = JxThemeScheme.values.firstWhere(
            (e) => e.name == schemeName,
            orElse: () => JxThemeScheme.genoa,
          );
        } catch (_) {}
      }

      notifyListeners();
      JxLog.info("Tema carregado: $_scheme / $_themeMode");
    } catch (e) {
      JxLog.error("Erro ao carregar preferências de tema: $e");
    }
  }

  // --- Ações ---

  Future<void> setScheme(JxThemeScheme newScheme) async {
    if (_scheme == newScheme) return;
    _scheme = newScheme;
    notifyListeners();
    _savePreferences();
  }

  Future<void> setThemeMode(ThemeMode newMode) async {
    if (_themeMode == newMode) return;
    _themeMode = newMode;
    notifyListeners();
    _savePreferences();
  }

  Future<void> toggleThemeMode() async {
    if (_themeMode == ThemeMode.dark) {
      await setThemeMode(ThemeMode.light);
    } else {
      await setThemeMode(ThemeMode.dark);
    }
  }

  Future<void> _savePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('theme_mode', _themeMode.index);
      await prefs.setString('theme_scheme', _scheme.name);
    } catch (e) {
      JxLog.error("Erro ao salvar tema: $e");
    }
  }
}
