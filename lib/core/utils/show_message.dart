import 'package:gci/core/start/init_app_leitura.dart';
import 'package:flutter/material.dart';
import 'package:jxlog/jx_log.dart';

/// Exibe uma SnackBar de aviso informando que o acesso a uma funcionalidade não é permitido.
///
/// [message]: A mensagem a ser exibida. O padrão é "Você não tem acesso a essa funcionalidade".
/// [afterExecute]: Uma função opcional a ser executada após a SnackBar desaparecer.
void showAccessDeniedMessage({
  String message = "Você não tem acesso a essa funcionalidade",
  VoidCallback? afterExecute,
}) {
  JxLog.info("showAccessDeniedMessage ...");
  final context = scaffoldMessengerKey.currentContext;
  if (context != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(
          context,
        ).colorScheme.tertiary, // Orange replacement
        duration: const Duration(seconds: 4),
      ),
    );
    afterExecute?.call();
  }
}
