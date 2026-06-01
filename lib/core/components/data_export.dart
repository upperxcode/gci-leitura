// --------------------------------------------------------------------------
// -- ARQUIVO: DatabaseExporter.dart ----------------------------------------
// --------------------------------------------------------------------------
import 'dart:io';

import 'package:jxwidgets/screens/snackbar_message.dart';
import 'package:path/path.dart' as pth;
import 'package:sqflite/sqflite.dart';
import 'package:file_saver/file_saver.dart';
import 'package:permission_handler/permission_handler.dart';

/// Classe auxiliar para exportar o banco de dados local.
class DatabaseExporter {
  /// Exporta o banco de dados do aplicativo para o diretório de Downloads.
  /// Retorna o caminho do arquivo exportado ou null em caso de falha.
  static Future<String?> exportDbToDownloads() async {
    try {
      // 1. Solicita a permissão de armazenamento.
      PermissionStatus status;
      if (Platform.isAndroid) {
        status = await Permission.photos.request();
      } else {
        status = await Permission.storage.request();
      }

      // Se a permissão for negada, encerramos o processo.
      if (status.isDenied || status.isPermanentlyDenied) {
        mesgError(
          'Permissão de armazenamento negada. Não é possível exportar o banco de dados.',
        );
        return null;
      }

      // 2. Obtém o caminho do banco de dados.
      final dbPath = await getDatabasesPath();
      final sourcePath = pth.join(dbPath, 'leituras.db');

      // 3. Verifica se o arquivo do banco de dados existe.
      final file = File(sourcePath);
      if (!await file.exists()) {
        mesgError('O arquivo do banco de dados não foi encontrado.');
        return null;
      }

      // 4. Define o nome do arquivo de destino.
      final fileName =
          'leituras_${DateTime.now().toIso8601String().substring(0, 19).replaceAll(':', '-')}.db';

      // 5. Salva o arquivo no diretório de Downloads usando o FileSaver
      final filePath = await FileSaver.instance.saveFile(
        name: '$fileName.db',
        file: file,
        mimeType: MimeType.other,
      );

      mesgInformation('Banco de dados exportado com sucesso para: $filePath');
      return filePath;
    } catch (e) {
      mesgError('Erro ao exportar o banco de dados: $e');
      return null;
    }
  }
}

void mesgError(String msg) {
  SnackMessage.error(msg, seconds: 2);
}

void mesgInformation(String msg) {
  SnackMessage.success(msg, seconds: 8);
}
