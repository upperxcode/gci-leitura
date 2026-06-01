import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:jxcore/jxcore.dart';
import 'package:jxlog/jx_log.dart';

/// Serviço responsável pelo reconhecimento óptico de caracteres (OCR)
/// focado na leitura de consumo de medidores de água, gás e energia.
class OcrService {
  final TextRecognizer _textRecognizer;

  OcrService({TextRecognizer? textRecognizer})
      : _textRecognizer = textRecognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  /// Executa o OCR a partir do caminho de um arquivo de imagem local.
  ///
  /// Retorna um [JxResultModel<String>] contendo o texto bruto detectado.
  Future<JxResultModel<String>> performOcr(String imagePath) async {
    try {
      if (imagePath.isEmpty) {
        return JxResultModel.error(
          message: 'O caminho do arquivo de imagem está vazio.',
        );
      }

      final imageFile = File(imagePath);
      if (!await imageFile.exists()) {
        return JxResultModel.error(
          message: 'Arquivo de imagem não encontrado: $imagePath',
        );
      }

      final inputImage = InputImage.fromFilePath(imagePath);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      final text = recognizedText.text;
      JxLog.info('OCR processado com sucesso. Caracteres identificados: ${text.length}');
      
      return JxResultModel.success(text);
    } catch (e) {
      JxLog.error(
        'Erro ao executar o OCR no arquivo $imagePath: $e',
      );
      return JxResultModel.error(
        message: 'Erro durante o reconhecimento de texto do medidor: $e',
        error: e,
      );
    }
  }

  /// Libera os recursos alocados pelo recognizer.
  Future<void> dispose() async {
    await _textRecognizer.close();
  }
}
