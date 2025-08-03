import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:camera/camera.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:google_fonts/google_fonts.dart';

class ObjectDetectionScreen extends StatefulWidget {
  const ObjectDetectionScreen({super.key});

  @override
  State<ObjectDetectionScreen> createState() => _ObjectDetectionScreenState();
}

class _ObjectDetectionScreenState extends State<ObjectDetectionScreen> {
  late CameraController _cameraController;
  bool _isProcessing = false;
  bool _isCameraInitialized = false;
  String _lastSpokenResult = '';
  DateTime _lastSpokenTime = DateTime.now().subtract(
    const Duration(seconds: 5),
  );
  final FlutterTts _tts = FlutterTts();

  final List<String> allowedLabels = [
    'person',
    'dog',
    'cat',
    'car',
    'bicycle',
    'motorcycle',
    'bus',
    'train',
    'truck',
    'boat',
    'laptop',
    'keyboard',
    'cell phone',
    'remote',
    'book',
    'cup',
    'tv',
    'chair',
    'bench',
    'bottle',
    'backpack',
    'handbag',
  ];

  @override
  void initState() {
    super.initState();
    _initCamera();
    _configureTTS();
  }

  Future<void> _configureTTS() async {
    await _tts.setLanguage('es-MX');
    await _tts.setSpeechRate(0.5);
    await _tts.setPitch(1.0);
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController.initialize();
      await _cameraController.setFlashMode(FlashMode.off);
      if (!mounted) return;
      setState(() => _isCameraInitialized = true);
    } catch (e) {
      debugPrint('Error al inicializar la cámara: $e');
      await _speak('No se pudo iniciar la cámara.');
    }
  }

  Future<void> _captureAndDetect() async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      final tempDir = await getTemporaryDirectory();
      final imagePath = '${tempDir.path}/captured.jpg';
      final picture = await _cameraController.takePicture();
      await picture.saveTo(imagePath);

      final objects = await _detectObjects(File(imagePath));

      if (objects.isNotEmpty) {
        final phrase = _translateAndFormat(objects);

        final now = DateTime.now();
        final timeDiff = now.difference(_lastSpokenTime).inSeconds;

        if (_lastSpokenResult != phrase || timeDiff >= 5) {
          _lastSpokenResult = phrase;
          _lastSpokenTime = now;
          await _speak(phrase);
        }
        setState(() => _lastSpokenResult = phrase);
      } else {
        final msg = 'No se detectaron objetos conocidos.';
        await _speak(msg);
        setState(() => _lastSpokenResult = msg);
      }
    } catch (e) {
      debugPrint('Error de detección: $e');
      await _speak('Ocurrió un error al detectar objetos.');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  Future<List<String>> _detectObjects(File image) async {
    try {
      final bytes = await image.readAsBytes();
      final base64Image = base64Encode(bytes);

      const apiUrl =
          'https://api-inference.huggingface.co/models/facebook/detr-resnet-101';
      const token = '';

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({"inputs": "data:image/jpeg;base64,$base64Image"}),
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final objects = <String>[];

        if (json is List) {
          for (var item in json) {
            final label = item['label']?.toString();
            final score = item['score'] ?? 0.0;

            if (label != null && allowedLabels.contains(label) && score > 0.6) {
              objects.add(label);
            }
          }
        }

        return objects;
      } else if (response.statusCode == 429) {
        await _speak('Demasiadas solicitudes. Intenta más tarde.');
        return [];
      } else {
        debugPrint('Error API: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      debugPrint('Excepción al detectar objetos: $e');
      return [];
    }
  }

  String _translateAndFormat(List<String> objects) {
    final translations = {
      'person': ['persona', 'una'],
      'dog': ['perro', 'un'],
      'cat': ['gato', 'un'],
      'car': ['auto', 'un'],
      'bicycle': ['bicicleta', 'una'],
      'motorcycle': ['motocicleta', 'una'],
      'bus': ['autobús', 'un'],
      'train': ['tren', 'un'],
      'truck': ['camión', 'un'],
      'boat': ['bote', 'un'],
      'laptop': ['computadora', 'una'],
      'keyboard': ['teclado', 'un'],
      'cell phone': ['teléfono', 'un'],
      'remote': ['control remoto', 'un'],
      'book': ['libro', 'un'],
      'cup': ['taza', 'una'],
      'tv': ['televisor', 'un'],
      'chair': ['silla', 'una'],
      'bench': ['banca', 'una'],
      'bottle': ['botella', 'una'],
      'backpack': ['mochila', 'una'],
      'handbag': ['bolsa', 'una'],
    };

    final countMap = <String, int>{};
    final articleMap = <String, String>{};

    for (var obj in objects) {
      final translated = translations[obj]?[0] ?? obj;
      final article = translations[obj]?[1] ?? 'un';
      countMap[translated] = (countMap[translated] ?? 0) + 1;
      articleMap[translated] = article;
    }

    final List<String> phrases = [];
    countMap.forEach((object, count) {
      if (count == 1) {
        phrases.add('${articleMap[object]} $object');
      } else {
        phrases.add('$count ${object}s');
      }
    });

    return 'He detectado ${phrases.join(', ')}.';
  }

  Future<void> _speak(String text) async {
    await _tts.stop();
    await _tts.speak(text);
  }

  @override
  void dispose() {
    _cameraController.dispose();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "VisionX - Detectar objetos",
          style: GoogleFonts.orbitron(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          if (_isCameraInitialized)
            Positioned.fill(child: CameraPreview(_cameraController))
          else
            const Center(
              child: CircularProgressIndicator(color: Colors.tealAccent),
            ),

          if (_lastSpokenResult.isNotEmpty)
            Positioned(
              top: 20,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _lastSpokenResult,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Colors.tealAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: ElevatedButton.icon(
                icon: const Icon(Icons.search),
                label: const Text("Detectar objetos"),
                onPressed: _isProcessing ? null : _captureAndDetect,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
