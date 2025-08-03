import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:http/http.dart' as http;
import '../services/tts_service.dart';
import '../services/text_reader_service.dart';
import '../services/color_detector_service.dart';
import 'package:google_fonts/google_fonts.dart';

class AutomaticModeScreen extends StatefulWidget {
  const AutomaticModeScreen({super.key});

  @override
  State<AutomaticModeScreen> createState() => _AutomaticModeScreenState();
}

class _AutomaticModeScreenState extends State<AutomaticModeScreen> {
  CameraController? _controller;
  bool _isInitialized = false;
  Timer? _analysisTimer;

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;
  bool _isAnalyzing = false;

  String? _lastText;
  String? _lastColor;
  String? _lastObjects;
  int _failedAttempts = 0;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _initializeSpeech();
    _speak(
      "Modo automático activado. Analizaré el entorno cada pocos segundos. Toca la pantalla para repetir la última detección.",
    );
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    _controller = CameraController(cameras[0], ResolutionPreset.high);
    await _controller!.initialize();
    setState(() => _isInitialized = true);

    _analysisTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!_isSpeaking && !_isListening && !_isAnalyzing) {
        _analyzeFrame();
      }
    });
  }

  Future<void> _initializeSpeech() async {
    _speechAvailable = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
      onError: (_) => setState(() => _isListening = false),
    );
  }

  Future<void> _speak(String message) async {
    _isSpeaking = true;
    await TtsService.speak(message);
    _isSpeaking = false;
  }

  Future<void> _analyzeFrame() async {
    if (!_controller!.value.isInitialized ||
        _isSpeaking ||
        _isListening ||
        _isAnalyzing)
      return;

    _isAnalyzing = true;

    try {
      final image = await _controller!.takePicture();
      final file = File(image.path);

      final text = await TextReaderService.recognizeTextFromFile(file);
      final objects = await _detectObjects(file);

      final uiImage = await _loadUiImage(file);
      final byteData = await uiImage.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (byteData == null) {
        _isAnalyzing = false;
        return;
      }

      final data = byteData.buffer.asUint8List();
      final width = uiImage.width;
      final height = uiImage.height;
      const regionSize = 50;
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
      final colorName = ColorDetectorService.getColorName(r, g, b);

      if (objects != null && objects != _lastObjects && objects.isNotEmpty) {
        _lastObjects = objects;
        _lastText = null;
        _lastColor = null;
        HapticFeedback.vibrate();
        await _askUserConfirmation(
          "He detectado objetos. ¿Quieres saber cuáles son?",
          onConfirmed: () async => await _speak(objects),
        );
      } else if (text.trim().isNotEmpty && text != _lastText) {
        _lastText = text;
        _lastObjects = null;
        _lastColor = null;
        HapticFeedback.heavyImpact();
        await _askUserConfirmation(
          "He detectado texto. ¿Quieres que te lo lea?",
          onConfirmed: () async {
            await _speak("Muy bien, escuchando el texto.");
            await _speak(text);
          },
        );
      } else if (colorName != _lastColor) {
        _lastColor = colorName;
        _lastText = null;
        _lastObjects = null;
        HapticFeedback.mediumImpact();
        await _askUserConfirmation(
          "He detectado un color dominante. ¿Quieres saber cuál es?",
          onConfirmed: () async => await _speak("Color detectado: $colorName"),
        );
      } else {
        _failedAttempts++;
        if (_failedAttempts >= 3) {
          await _speak(
            "No puedo detectar texto, objeto ni color nuevo. Asegúrate de que el objeto esté centrado y bien iluminado.",
          );
          _failedAttempts = 0;
        }
      }
    } catch (_) {
      await _speak("Ocurrió un error durante el análisis automático.");
    }

    _isAnalyzing = false;
  }

  Future<String?> _detectObjects(File image) async {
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
        final labels = <String>[];
        final translations = {
          'person': 'persona',
          'dog': 'perro',
          'cat': 'gato',
          'car': 'auto',
          'bicycle': 'bicicleta',
          'motorcycle': 'motocicleta',
          'bus': 'autobús',
          'train': 'tren',
          'truck': 'camión',
          'boat': 'bote',
          'laptop': 'computadora',
          'keyboard': 'teclado',
          'cell phone': 'teléfono',
          'remote': 'control remoto',
          'book': 'libro',
          'cup': 'taza',
          'tv': 'televisor',
          'chair': 'silla',
          'bench': 'banca',
          'bottle': 'botella',
          'backpack': 'mochila',
          'handbag': 'bolsa',
        };

        if (json is List) {
          for (var item in json) {
            final label = item['label'];
            final score = item['score'] ?? 0.0;
            if (label != null &&
                translations.containsKey(label) &&
                score > 0.6) {
              labels.add(translations[label]!);
            }
          }
        }

        final countMap = <String, int>{};
        for (var l in labels) {
          countMap[l] = (countMap[l] ?? 0) + 1;
        }

        if (countMap.isEmpty) return null;

        final phrase = countMap.entries
            .map((e) => e.value == 1 ? "una ${e.key}" : "${e.value} ${e.key}s")
            .join(', ');

        return "He detectado: $phrase.";
      }

      return null;
    } catch (e) {
      debugPrint('Error detectando objetos: $e');
      return null;
    }
  }

  Future<void> _askUserConfirmation(
    String question, {
    required Future<void> Function() onConfirmed,
  }) async {
    await _speak(question);
    if (!_speechAvailable) return;

    setState(() => _isListening = true);
    final completer = Completer<void>();

    _speech.listen(
      onResult: (result) async {
        final resp = result.recognizedWords.toLowerCase();
        if (resp.contains("sí") || resp.contains("si")) {
          await _speech.stop();
          setState(() => _isListening = false);
          if (!completer.isCompleted) {
            await onConfirmed();
            completer.complete();
          }
        } else if (resp.contains("no")) {
          await _speech.stop();
          setState(() => _isListening = false);
          if (!completer.isCompleted) {
            await _speak("De acuerdo, continuaré escaneando.");
            completer.complete();
          }
        }
      },
      listenFor: const Duration(seconds: 5),
      localeId: 'es_MX',
      cancelOnError: true,
      partialResults: false,
    );

    await Future.any([
      completer.future,
      Future.delayed(const Duration(seconds: 7)),
    ]);

    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
    }
  }

  Future<ui.Image> _loadUiImage(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  @override
  void dispose() {
    _analysisTimer?.cancel();
    _controller?.dispose();
    _speech.stop();
    TtsService.stop();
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
          'Modo Automático',
          style: GoogleFonts.orbitron(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body:
          _isInitialized
              ? GestureDetector(
                onTap: () async {
                  if (_lastText != null) {
                    await _speak("Último texto detectado: $_lastText");
                  } else if (_lastObjects != null) {
                    await _speak("Últimos objetos detectados: $_lastObjects");
                  } else if (_lastColor != null) {
                    await _speak("Color detectado: $_lastColor");
                  } else {
                    await _speak("No se ha detectado información aún.");
                  }
                },
                child: Stack(
                  children: [
                    CameraPreview(_controller!),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Center(
                          child: Container(
                            width: 160,
                            height: 160,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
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
                  ],
                ),
              )
              : const Center(child: CircularProgressIndicator()),
    );
  }
}
