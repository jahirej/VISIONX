import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class TextReaderService {
  static Future<String> recognizeTextFromFile(File imageFile) async {
    late final TextRecognizer textRecognizer;

    try {
      final inputImage = InputImage.fromFile(imageFile);
      textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final RecognizedText recognizedText = await textRecognizer.processImage(
        inputImage,
      );
      return recognizedText.text.trim();
    } catch (e) {
      return 'Error al leer el texto: $e';
    } finally {
      await textRecognizer.close();
    }
  }
}
