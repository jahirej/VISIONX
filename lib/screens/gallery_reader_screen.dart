import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/tts_service.dart';
import '../services/text_reader_service.dart';

class GalleryReaderScreen extends StatelessWidget {
  const GalleryReaderScreen({super.key});

  Future<void> _pickAndReadText(BuildContext context) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      final file = File(pickedFile.path);
      final text = await TextReaderService.recognizeTextFromFile(file);

      if (text.trim().isEmpty) {
        TtsService.speak("No se detectó texto en la imagen.");
        _showBottomModal(
          context,
          "Sin texto",
          "No se detectó texto en la imagen.",
        );
      } else {
        TtsService.speak(text);
        _showBottomModal(context, "Texto detectado", text);
      }
    } else {
      TtsService.speak("No se seleccionó ninguna imagen.");
    }
  }

  void _showBottomModal(BuildContext context, String title, String content) {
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
          "Leer desde galería",
          style: GoogleFonts.orbitron(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              icon: const Icon(Icons.photo_library),
              label: const Text("Seleccionar imagen de galería"),
              onPressed: () => _pickAndReadText(context),
              style: _elevatedStyle,
            ),
          ],
        ),
      ),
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
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
);
