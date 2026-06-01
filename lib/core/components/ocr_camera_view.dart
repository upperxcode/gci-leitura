import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:get_it/get_it.dart';
import 'package:gci/core/services/ocr_service.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:jxlog/jx_log.dart';

// Seus componentes internos (mantenha os imports se existirem no projeto)
import 'package:gci/core/components/dashed_painter.dart';

// --- CLASSE DE DADOS PARA O ISOLATE ---
// Usada para passar dados para a thread de background sem travar a UI
class _CropParams {
  final Uint8List imageBytes;
  final double previewWidth;
  final double previewHeight;
  final double focusBoxWidth;
  final double focusBoxHeight;
  final double focusBoxYOffset;
  final String savePathOriginal;
  final String savePathCropped;

  _CropParams({
    required this.imageBytes,
    required this.previewWidth,
    required this.previewHeight,
    required this.focusBoxWidth,
    required this.focusBoxHeight,
    required this.focusBoxYOffset,
    required this.savePathOriginal,
    required this.savePathCropped,
  });
}

class OcrCameraView extends StatefulWidget {
  const OcrCameraView({super.key});

  @override
  State<OcrCameraView> createState() => _OcrCameraViewState();
}

class _OcrCameraViewState extends State<OcrCameraView>
    with WidgetsBindingObserver {
  // Controle de Câmera
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isFlashOn = false;

  // OCR e Processamento
  bool _isProcessing = false;
  int _expectedDigits = 4;

  // Estado do Resultado
  File? _croppedImageFile;
  String? _rawOcrText; // Texto cru lido
  final TextEditingController _textEditingController = TextEditingController();
  bool _isManuallyEdited = false;

  // Constantes de Layout
  static const double _focusBoxWidth = 300.0;
  static const double _focusBoxHeight = 100.0;
  static const double _focusBoxYOffset = 15.0;

  // Mapa de correções (OCR Cleaning)
  static const Map<String, String> _charCorrections = {
    'o': '0',
    'O': '0',
    'D': '0',
    'S': '5',
    'I': '1',
    'l': '1',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _textEditingController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Reinicia a câmera se o app voltar do background
    final CameraController? cameraController = _cameraController;
    if (cameraController == null || !cameraController.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      cameraController.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  // --- LÓGICA DE CÂMERA ---

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _showError('Nenhuma câmera encontrada.');
        return;
      }

      // Tenta pegar a câmera traseira
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.jpeg
            : ImageFormatGroup.bgra8888,
      );

      await _cameraController!.initialize();

      if (mounted) {
        setState(() => _isCameraInitialized = true);
        // Define flash como desligado inicialmente
        await _cameraController!.setFlashMode(FlashMode.off);
      }
    } catch (e) {
      _showError('Erro ao iniciar câmera: $e');
    }
  }

  Future<void> _toggleFlash() async {
    if (!_isCameraInitialized) return;
    try {
      final newMode = _isFlashOn ? FlashMode.off : FlashMode.torch;
      await _cameraController!.setFlashMode(newMode);
      setState(() => _isFlashOn = !_isFlashOn);
    } catch (e) {
      JxLog.error("Erro no flash: $e");
    }
  }

  // --- LÓGICA DE CAPTURA E PROCESSAMENTO ---

  Future<void> _captureAndProcess(BoxConstraints constraints) async {
    if (_isProcessing || !_isCameraInitialized) return;

    setState(() {
      _isProcessing = true;
      _isManuallyEdited = false;
    });

    try {
      // 1. Captura a imagem
      final XFile photo = await _cameraController!.takePicture();
      final Uint8List imageBytes = await photo.readAsBytes();

      // 2. Prepara caminhos para salvar
      final dir = await getTemporaryDirectory();
      final timestamp = DateTime.now().microsecondsSinceEpoch;

      // 3. Processamento Pesado em Isolate (Background) 🚀
      // Passamos o tamanho do preview atual para calcular a proporção do corte
      final params = _CropParams(
        imageBytes: imageBytes,
        previewWidth: constraints.maxWidth,
        previewHeight: constraints.maxHeight,
        focusBoxWidth: _focusBoxWidth,
        focusBoxHeight: _focusBoxHeight,
        focusBoxYOffset: _focusBoxYOffset,
        savePathOriginal: '${dir.path}/orig_$timestamp.jpg',
        savePathCropped: '${dir.path}/crop_$timestamp.jpg',
      );

      // Executa _cropImageTask em outra thread
      final File croppedFile = await compute(_cropImageTask, params);

      // 4. Executa OCR na imagem cortada via OcrService
      final ocrService = GetIt.I<OcrService>();
      final result = await ocrService.performOcr(croppedFile.path);

      if (result.isSuccess) {
        final textData = result.data ?? '';
        final cleanText = _filterOcrText(textData);

        setState(() {
          _croppedImageFile = croppedFile;
          _rawOcrText = textData;
          _textEditingController.text = cleanText;
        });
      } else {
        _showError(result.message ?? 'Falha ao processar OCR.');
      }
    } catch (e) {
      JxLog.error('Erro no processamento: $e');
      _showError('Falha ao processar imagem.');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  // Função pura para limpar o texto (Testável)
  String _filterOcrText(String raw) {
    String text = raw.replaceAll('\n', ' ').trim();

    // Aplica correções (Ex: O -> 0)
    _charCorrections.forEach((k, v) => text = text.replaceAll(k, v));

    // Mantém apenas números
    String digits = text.replaceAll(RegExp(r'[^0-9]'), '');

    // Trunca se exceder o esperado
    if (digits.length > _expectedDigits) {
      digits = digits.substring(0, _expectedDigits);
    }

    return digits;
  }

  // --- TAREFA DE BACKGROUND (ISOLATE) ---
  static Future<File> _cropImageTask(_CropParams params) async {
    // 1. Decodifica
    img.Image? original = img.decodeImage(params.imageBytes);
    if (original == null) throw Exception("Falha ao decodificar imagem");

    // Corrigir orientação se necessário (ex: fotos em portrait às vezes vêm viradas)
    // O decodeImage geralmente já trata o EXIF, mas se precisar, use img.bakeOrientation(original);

    // 2. Calcula proporção (Preview na tela vs Tamanho Real da Imagem)
    // A câmera geralmente tem resolução maior que a tela.
    // Assumimos que o preview preenche a tela (cover) ou fitWidth/Height.
    // O cálculo abaixo assume que o aspecto da câmera foi preservado no preview.

    // Nota: O CameraPreview do Flutter tenta manter o aspect ratio.
    // Se a imagem original for 4000x3000 e o preview 400x300, a escala é 10.

    // Vamos calcular scale baseado na largura para garantir
    final double scaleX = original.width / params.previewWidth;
    final double scaleY = original.height / params.previewHeight;

    // Usamos o maior scale para garantir que cobrimos a área (caso seja cover)
    // Ou usamos scaleX se o preview estiver ajustado à largura.
    // Para simplificar, assumimos que a imagem não está distorcida.

    // Calculando posição do retângulo no sistema de coordenadas da Imagem Original
    final double focusX = (params.previewWidth - params.focusBoxWidth) / 2;
    final double focusY =
        ((params.previewHeight - params.focusBoxHeight) / 2) +
        params.focusBoxYOffset;

    final int cropX = (focusX * scaleX).round().clamp(0, original.width);
    final int cropY = (focusY * scaleY).round().clamp(0, original.height);
    final int cropW = (params.focusBoxWidth * scaleX).round().clamp(
      1,
      original.width - cropX,
    );
    final int cropH = (params.focusBoxHeight * scaleY).round().clamp(
      1,
      original.height - cropY,
    );

    // 3. Realiza o corte
    final img.Image cropped = img.copyCrop(
      original,
      x: cropX,
      y: cropY,
      width: cropW,
      height: cropH,
    );

    // 4. Salva arquivo cortado
    final File outFile = File(params.savePathCropped);
    await outFile.writeAsBytes(
      img.encodeJpg(cropped, quality: 90),
    ); // Jpeg otimizado

    return outFile;
  }

  // --- UI WIDGETS ---

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    // Se já temos a imagem cortada, mostra a tela de resultado
    if (_croppedImageFile != null) {
      return _buildResultScreen();
    }

    // Se a câmera não iniciou, loading
    if (!_isCameraInitialized || _cameraController == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          // O LayoutBuilder nos dá o tamanho exato da área disponível
          // Passamos isso para o _captureAndProcess para calcular o crop corretamente

          // Escala da Câmera para cobrir a tela
          final scale =
              1 /
              (_cameraController!.value.aspectRatio *
                  MediaQuery.of(context).size.aspectRatio);

          return GestureDetector(
            onDoubleTap: () => _captureAndProcess(constraints),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 1. Preview da Câmera
                Transform.scale(
                  scale: scale < 1 ? 1 / scale : scale, // Garante cover
                  child: Center(child: CameraPreview(_cameraController!)),
                ),

                // 2. Overlay Escurecido (Máscara)
                _buildOverlayMask(constraints),

                // 3. Retângulo de Foco (Tracejado)
                Center(
                  child: Transform.translate(
                    offset: const Offset(0, _focusBoxYOffset),
                    child: SizedBox(
                      width: _focusBoxWidth,
                      height: _focusBoxHeight,
                      child: CustomPaint(painter: DashedRectPainter()),
                    ),
                  ),
                ),

                // 4. Instruções e Controles
                _buildControlsOverlay(constraints),

                // 5. Loading Indicator
                if (_isProcessing)
                  Container(
                    color: Colors.black54,
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOverlayMask(BoxConstraints constraints) {
    final double left = (constraints.maxWidth - _focusBoxWidth) / 2;
    final double top =
        ((constraints.maxHeight - _focusBoxHeight) / 2) + _focusBoxYOffset;
    final rect = Rect.fromLTWH(left, top, _focusBoxWidth, _focusBoxHeight);

    return CustomPaint(
      size: Size(constraints.maxWidth, constraints.maxHeight),
      painter: _OverlayPainter(holeRect: rect),
    );
  }

  Widget _buildControlsOverlay(BoxConstraints constraints) {
    return SafeArea(
      child: Column(
        children: [
          // Topo: Controles flutuantes
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              width: double.infinity, // Garante que ocupa a largura
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Esquerda: Flash
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      _isFlashOn ? Icons.flash_on : Icons.flash_off,
                      color: _isFlashOn ? Colors.yellow : Colors.white,
                      size: 24,
                    ),
                    onPressed: _toggleFlash,
                  ),

                  // Centro: Contador de Dígitos
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _circleBtn(Icons.remove, () {
                        if (_expectedDigits > 1) {
                          setState(() => _expectedDigits--);
                        }
                      }),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          "$_expectedDigits",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      _circleBtn(
                        Icons.add,
                        () => setState(() => _expectedDigits++),
                      ),
                    ],
                  ),

                  // Direita: Câmera (Preview/Captura)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 28,
                    ),
                    onPressed: () => _captureAndProcess(constraints),
                  ),
                ],
              ),
            ),
          ),

          const Spacer(),

          // Texto Instrução
          const Padding(
            padding: EdgeInsets.only(bottom: 30.0),
            child: Text(
              "Alinhe os números dentro da caixa",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
                shadows: [Shadow(blurRadius: 4, color: Colors.black)],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultScreen() {
    return Scaffold(
      appBar: AppBar(title: const Text("Conferir Leitura")),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Imagem Recortada
            Container(
              height: 150,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                color: Colors.black12,
              ),
              child: _croppedImageFile != null
                  ? Image.file(_croppedImageFile!, fit: BoxFit.contain)
                  : const Icon(Icons.broken_image),
            ),

            const SizedBox(height: 20),

            // Campo de Edição
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: TextFormField(
                controller: _textEditingController,
                keyboardType: TextInputType.number,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  labelText: "Valor da Leitura",
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _textEditingController.clear();
                      setState(() => _isManuallyEdited = true);
                    },
                  ),
                ),
                onChanged: (val) {
                  // Se o usuário mexer, marcamos como editado manualmente
                  if (val != _filterOcrText(_rawOcrText ?? "")) {
                    setState(() => _isManuallyEdited = true);
                  }
                },
              ),
            ),

            if (_isManuallyEdited)
              const Padding(
                padding: EdgeInsets.only(bottom: 20),
                child: Text(
                  "⚠️ Editado manualmente",
                  style: TextStyle(color: Colors.orange),
                ),
              ),

            // Botões de Ação
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text("Tentar Novamente"),
                  onPressed: () {
                    setState(() {
                      _croppedImageFile = null;
                      _textEditingController.clear();
                      _rawOcrText = null;
                    });
                  },
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.check),
                  label: const Text("CONFIRMAR"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 15,
                    ),
                  ),
                  onPressed: () {
                    if (_textEditingController.text.isEmpty) return;

                    Navigator.of(context).pop({
                      'text': _textEditingController.text,
                      'imagePath': _croppedImageFile?.path,
                      'manual': _isManuallyEdited,
                    });
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  final Rect holeRect;
  final Color overlayColor;

  // ignore: unused_element_parameter
  _OverlayPainter({required this.holeRect, this.overlayColor = Colors.black54});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRect(holeRect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, Paint()..color = overlayColor);
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter oldDelegate) {
    return oldDelegate.holeRect != holeRect ||
        oldDelegate.overlayColor != overlayColor;
  }
}
