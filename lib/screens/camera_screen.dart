import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import '../services/tts_service.dart';
import '../services/text_reader_service.dart';
import '../services/color_detector_service.dart';
import '../widgets/camera_action_button.dart';
import '../widgets/flash_toggle_button.dart';
import 'package:google_fonts/google_fonts.dart';

class CameraScreen extends StatefulWidget {
  final bool detectColorMode;

  const CameraScreen({super.key, required this.detectColorMode});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  bool _isInitialized = false;
  bool _isFlashOn = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    TtsService.speak(
      widget.detectColorMode
          ? "Cámara activa. Coloca el objeto dentro del recuadro para detectar su color."
          : "Cámara activa. Puedes tomar una foto para leer texto.",
    );
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    _controller = CameraController(cameras[0], ResolutionPreset.high);
    await _controller!.initialize();
    await _controller!.setFlashMode(FlashMode.off);
    setState(() => _isInitialized = true);
  }

  @override
  void dispose() {
    _controller?.dispose();
    TtsService.stop();
    super.dispose();
  }

  Future<ui.Image> _loadUiImage(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    _isFlashOn = !_isFlashOn;
    await _controller!.setFlashMode(
      _isFlashOn ? FlashMode.torch : FlashMode.off,
    );
    HapticFeedback.selectionClick();
    TtsService.speak(_isFlashOn ? "Flash activado" : "Flash desactivado");
    setState(() {});
  }

  Future<void> _captureAndReadText() async {
    try {
      final image = await _controller!.takePicture();
      if (_isFlashOn) {
        await _controller!.setFlashMode(FlashMode.off);
        setState(() => _isFlashOn = false);
      }
      final text = await TextReaderService.recognizeTextFromFile(
        File(image.path),
      );
      if (text.trim().isEmpty) {
        TtsService.speak("No se detectó texto en la imagen.");
      } else {
        _showBottomModal(title: "Texto detectado", content: text);
        TtsService.speak(text);
      }
    } catch (_) {
      TtsService.speak("Ocurrió un error al capturar o leer la imagen.");
    }
  }

  Future<void> _captureAndDetectColor() async {
    try {
      final image = await _controller!.takePicture();
      if (_isFlashOn) {
        await _controller!.setFlashMode(FlashMode.off);
        setState(() => _isFlashOn = false);
      }
      final uiImage = await _loadUiImage(File(image.path));
      final byteData = await uiImage.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (byteData == null) return;
      final data = byteData.buffer.asUint8List();
      final width = uiImage.width, height = uiImage.height;
      const regionSize = 30;
      int sumR = 0, sumG = 0, sumB = 0, count = 0;
      final centerX = width ~/ 2, centerY = height ~/ 2;
      for (int dx = -regionSize; dx <= regionSize; dx++) {
        for (int dy = -regionSize; dy <= regionSize; dy++) {
          final x = centerX + dx, y = centerY + dy;
          if (x >= 0 && y >= 0 && x < width && y < height) {
            final offset = (y * width + x) * 4;
            sumR += data[offset];
            sumG += data[offset + 1];
            sumB += data[offset + 2];
            count++;
          }
        }
      }
      final r = (sumR / count).round();
      final g = (sumG / count).round();
      final b = (sumB / count).round();
      final color = Color.fromARGB(255, r, g, b);
      final name = ColorDetectorService.getColorName(r, g, b);
      final isBright = ColorDetectorService.isBrightColor(r, g, b);
      HapticFeedback.lightImpact();
      TtsService.speak(
        "Color detectado: $name. Es un color ${isBright ? 'claro' : 'oscuro'}",
      );
      _showColorModal(name, isBright, color);
    } catch (_) {
      TtsService.speak("Ocurrió un error al detectar el color.");
    }
  }

  void _showBottomModal({required String title, required String content}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.75,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              builder: (_, scrollController) {
                return Column(
                  children: [
                    _modalHandle(),
                    const SizedBox(height: 12),
                    Text(title, style: _modalTitleStyle),
                    const Divider(),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: scrollController,
                        child: Text(content, style: _modalTextStyle),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            TtsService.stop();
                            TtsService.speak(content);
                          },
                          icon: const Icon(Icons.volume_up),
                          label: const Text("Leer de nuevo"),
                          style: _elevatedStyle,
                        ),
                        TextButton.icon(
                          onPressed: () {
                            TtsService.stop();
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.close, color: Colors.teal),
                          label: const Text(
                            "Cerrar",
                            style: TextStyle(
                              color: Colors.teal,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _showColorModal(String name, bool isBright, Color color) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _modalHandle(),
                const SizedBox(height: 16),
                const Text('Color detectado', style: _modalTitleStyle),
                const SizedBox(height: 12),
                Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  name.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  isBright ? "Color claro" : "Color oscuro",
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.check),
                  label: const Text("Aceptar"),
                  style: _elevatedStyle,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _modalHandle() => Container(
    width: 60,
    height: 5,
    decoration: BoxDecoration(
      color: Colors.grey[300],
      borderRadius: BorderRadius.circular(10),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Vista de Cámara',
          style: GoogleFonts.orbitron(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body:
          _isInitialized
              ? Stack(
                children: [
                  CameraPreview(_controller!),
                  if (widget.detectColorMode)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Center(
                          child: Container(
                            width: 160,
                            height: 160,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.tealAccent,
                                width: 3,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).viewPadding.bottom + 30,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FlashToggleButton(
                            isFlashOn: _isFlashOn,
                            onTap: _toggleFlash,
                          ),
                          const SizedBox(width: 32),
                          CameraActionButton(
                            isColorMode: widget.detectColorMode,
                            onPressed:
                                widget.detectColorMode
                                    ? _captureAndDetectColor
                                    : _captureAndReadText,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
              : const Center(child: CircularProgressIndicator()),
    );
  }
}

const _modalTitleStyle = TextStyle(
  fontSize: 22,
  fontWeight: FontWeight.bold,
  color: Colors.black87,
);
const _modalTextStyle = TextStyle(
  fontSize: 17,
  height: 1.6,
  color: Colors.black87,
);
final _elevatedStyle = ElevatedButton.styleFrom(
  backgroundColor: Colors.teal,
  foregroundColor: Colors.white,
  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
);
