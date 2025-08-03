import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animated_background/animated_background.dart';
import '../services/tts_service.dart';
import 'camera_screen.dart';
import 'gallery_reader_screen.dart';
import 'object_detection_screen.dart';
import 'automatic_mode_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  void _goToCamera({required bool detectColor}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CameraScreen(detectColorMode: detectColor),
      ),
    );
  }

  void _goToGalleryReader() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GalleryReaderScreen()),
    );
  }

  void _activateAutomaticMode() {
    TtsService.speak("Modo automático activado. Analizando el entorno.");
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Modo automático activado')));
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AutomaticModeScreen()),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ElevatedButton.icon(
        icon: Icon(icon, size: 28),
        label: Text(
          label,
          style: GoogleFonts.rubik(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        onPressed: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: highlight ? Colors.tealAccent : Colors.white10,
          foregroundColor: highlight ? Colors.black : Colors.tealAccent,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: highlight ? 10 : 4,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBackground(
        vsync: this,
        behaviour: RandomParticleBehaviour(
          options: ParticleOptions(
            baseColor: Colors.tealAccent,
            particleCount: 40,
            spawnOpacity: 0.2,
            minOpacity: 0.1,
            maxOpacity: 0.4,
            spawnMinSpeed: 5,
            spawnMaxSpeed: 15,
            spawnMinRadius: 2,
            spawnMaxRadius: 6,
          ),
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0B0B1C), Color(0xFF1B1B3B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                "VISIONX",
                style: GoogleFonts.orbitron(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.tealAccent,
                  letterSpacing: 3,
                  shadows: [
                    Shadow(
                      blurRadius: 10,
                      color: Colors.tealAccent,
                      offset: Offset(0, 0),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Tu asistente visual inteligente",
                style: GoogleFonts.rubik(
                  color: Colors.white70,
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 40),
              _buildActionButton(
                icon: Icons.text_snippet,
                label: 'Leer texto con cámara',
                onTap: () => _goToCamera(detectColor: false),
              ),
              _buildActionButton(
                icon: Icons.palette,
                label: 'Detectar color',
                onTap: () => _goToCamera(detectColor: true),
              ),
              _buildActionButton(
                icon: Icons.photo_library,
                label: 'Leer desde galería',
                onTap: _goToGalleryReader,
              ),
              _buildActionButton(
                icon: Icons.search,
                label: 'Detectar objetos',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ObjectDetectionScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              const Divider(color: Colors.white24),
              const SizedBox(height: 16),
              _buildActionButton(
                icon: Icons.visibility_off,
                label: 'Modo automático (para ciegos)',
                onTap: _activateAutomaticMode,
                highlight: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
