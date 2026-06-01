// Arquivo: lib/core/start/init_app_leitura.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:camera/camera.dart';
import 'package:get_it/get_it.dart';
import 'package:jxlog/jx_log.dart';
import 'package:jxrdata/core/jx_model_controller.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:gci_common/gci_common.dart';
import 'package:gci/core/components/database_manager.dart';
import 'package:gci/modules/admin/controllers/sys/usuario_controller.dart';
import 'package:gci/core/controllers/theme_controller.dart';
import 'package:gci/core/start/registrar.dart';
import 'package:gci/core/utils/app_constants.dart';
import 'package:gci/core/services/auto_sync_service.dart';
import 'package:gci/core/services/ocr_service.dart';

// Models essenciais agora vêm do gci_common via import principal

// Instância global do GetIt
final locator = GetIt.instance;
final supabase = Supabase.instance.client;
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
Database? db;

/// Inicializa APENAS os serviços essenciais para o App de Leitura
Future<void> initAppLeitura() async {
  JxLog.info("Inicializando App Leitura (Minimal)...");

  // 1. Inicialização do Supabase
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
    debug: kDebugMode,
  );

  // 2. Inicialização do Banco Local
  await _initDatabase();

  // 3. Registro de dependências (Apenas o necessário)
  await _registerControllersLeitura();

  // 4. Inicialização de Serviços Críticos
  await locator<AuthService>().init(
    googleClientId: kIsWeb ? clientId : null,
    googleServerClientId: serverClientId,
  );

  // 5. Câmera (Mobile apenas) - Necessário para OCR
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    await _initCamera();
  }
  // 6. Iniciando AutoSync (Background Service)
  AutoSyncService().start();
}

Future<void> _initDatabase() async {
  JxLog.info('Iniciando database');
  if (kIsWeb) {
    JxLog.info('Rodando no web - acesso direto ao banco online');
  }
}

Future<void> _registerControllersLeitura() async {
  JxLog.info('Iniciando registradores Leitura...');

  // CORE SERVICES
  db ??= !kIsWeb ? await DatabaseManager().database : null;

  locator.registerLazySingleton(() => ProfileService());
  locator.registerLazySingleton(
    () => AuthService(
      profileService: locator<ProfileService>(),
      dbManager: DatabaseManager(),
    ),
  );
  locator.registerLazySingleton<ThemeController>(() => ThemeController());
  await locator<ThemeController>().loadPreferences();
  locator.registerLazySingleton<OcrService>(() => OcrService());

  // Usuario (Necessário para info do logado)
  locator.registerLazySingleton<UsuarioController>(() => UsuarioController());
  locator.registerLazySingleton<JxModelController>(
    () => locator<UsuarioController>(),
    instanceName: 'usuario',
  );

  // Seleção de Condomínio (Essencial)
  registrar<CondominioModel>(() => CondominioModel());
  registrar<CondominioOptionsModel>(() => CondominioOptionsModel());

  // Lotes (Essencial para leitura)
  registrar<LoteModel>(() => LoteModel());

  // Leitura (Model Principal)
  registrar<LeituraModel>(() => LeituraModel());

  JxLog.info("Registradores Leitura concluídos.");
}

Future<void> _initCamera() async {
  try {
    final cameras = await availableCameras();
    if (cameras.isNotEmpty) {
      JxLog.info("Câmeras disponíveis: ${cameras.length}");
    }
  } on CameraException catch (e) {
    JxLog.error('Erro ao carregar câmeras: $e');
  }
}
