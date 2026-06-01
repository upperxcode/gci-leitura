import 'package:flutter/material.dart';

import 'package:gci/modules/auth/ui/pages/login_page.dart';
import 'package:gci/modules/auth/ui/pages/logout_page.dart';
import 'package:gci/modules/cadastros/ui/pages/select_condominio_page.dart';
import 'package:gci/modules/auth/ui/pages/sync_page.dart';
import 'package:gci/modules/cadastros/ui/pages/consulta/con_leitura.dart';
import 'package:gci/modules/admin/ui/pages/config/theme_settings_page.dart';
import 'package:gci/core/utils/app_constants.dart';
import 'package:gci/modules/cadastros/ui/pages/rotas/route_management_page.dart';
import 'package:gci/modules/cadastros/ui/pages/rotas/route_recorder_page.dart';

// Rotas otimizadas para o App de Leitura
// [MODIFICADO] BasePage removido para evitar dependência do menu admin e redirecionamentos indesejados.
// [MODIFICADO] AuthCheckLeitura usado na raiz para isolar dependências.
Map<String, WidgetBuilder> get appRoutesLeitura => {
  // Login & Auth
  loginRoute: (context) => const LoginPage(),
  logoutRoute: (context) => const LogoutPage(),

  // Utilidades
  selectCondominioRoute: (context) => SelectCondominioPage(),
  syncronize: (context) => SyncPage(),
  configThemeRoute: (context) => const ThemeSettingsPage(),
  databaseView: (context) => const SizedBox(),

  // Leitura Route (ConLeitura é a listagem, mas main_leitura usa LeituraPage direto como home)
  leituraRoute: (context) => ConLeitura(),

  // Rotas de Gravação (GPS)
  rotasManagementRoute: (context) => const RouteManagementPage(),
  rotasRecorderRoute: (context) => const RouteRecorderPage(),
};
