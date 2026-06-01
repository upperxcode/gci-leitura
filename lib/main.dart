import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:gci/core/start/init_app_leitura.dart'; // [NEW] Modular Init

import 'package:jxwidgets/jxwidgets.dart'; // [NEW] for JxColorScheme, JxStyles
import 'package:gci/core/controllers/theme_controller.dart'; // [NEW]
import 'package:get_it/get_it.dart'; // [NEW]

import 'package:jxlog/jx_log.dart';
import 'package:gci/core/ui/app_routes_leitura.dart'; // [NEW] Optimized routes
import 'package:gci/modules/auth/ui/auth_check_leitura.dart'; // [NEW] Isolated AuthCheck

// main_leitura.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: "assets/.env");
  final maxLogSize = double.tryParse(dotenv.get('LOG_MAX_SIZE_MB')) ?? 5.0;
  final logFileName = dotenv.get('LOG_FILE_NAME');

  // Chama a função unificada de inicialização do logger.
  await initializeLogger(maxLogSize: maxLogSize, logFileName: logFileName);

  JxLog.setLevel(LogLevel.debug);
  JxLog.setOutputs({LogOutput.console});
  JxLog.debug("Iniciando App Leitura (Flavor)");

  JxLog.setKeywordColors({
    'usuário': LogColor.brightMagenta,
    'sucesso': LogColor.brightGreen,
    'falha': LogColor.red,
    'conexão': LogColor.cyan,
    '...': LogColor.orange,
  });

  await initAppLeitura();

  {
    JxLog.info("Carregando o tema do Leitura App");
  }

  runApp(const AppLeitura());
}

class AppLeitura extends StatelessWidget {
  const AppLeitura({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = GetIt.I<ThemeController>();

    return AnimatedBuilder(
      animation: themeController,
      builder: (context, child) {
        return MaterialApp(
          title: 'GCI Leitura',
          theme: JxColorScheme.createThemeDataLight(
            scheme: themeController.scheme,
            style: JxStyles.defaults,
          ),
          darkTheme: JxColorScheme.createThemeDataDark(
            scheme: themeController.scheme,
            style: JxStyles.defaults,
          ),
          themeMode: themeController.themeMode,
          // Define as rotas OTIMIZADAS para o flavor Leitura
          routes: appRoutesLeitura,
          // Usa AuthCheckLeitura como raiz.
          home: const AuthCheckLeitura(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
