import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:animated_background/animated_background.dart';
import 'package:google_fonts/google_fonts.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  final FlutterTts flutterTts = FlutterTts();
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  bool _isAnimationReady = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _speakWelcome();
  }

  void _setupAnimations() {
    _glowController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    setState(() {
      _isAnimationReady = true;
    });
  }

  Future<void> _speakWelcome() async {
    await Future.delayed(const Duration(milliseconds: 400));
    await flutterTts.setLanguage("es-MX");
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.awaitSpeakCompletion(true);
    await flutterTts.speak(
      "Bienvenido a VisionX. Tu visión aumentada comienza ahora.",
    );
  }

  void _navigateToHome() {
    HapticFeedback.lightImpact();
    flutterTts.stop();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBackground(
        vsync: this,
        behaviour: RandomParticleBehaviour(
          options: ParticleOptions(
            baseColor: Colors.tealAccent,
            spawnOpacity: 0.2,
            opacityChangeRate: 0.2,
            minOpacity: 0.1,
            maxOpacity: 0.4,
            spawnMinSpeed: 5.0,
            spawnMaxSpeed: 10.0,
            spawnMinRadius: 2.0,
            spawnMaxRadius: 6.0,
            particleCount: 40,
          ),
        ),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 32),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF01010A), Color(0xFF1A1A3D)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _isAnimationReady
                  ? AnimatedBuilder(
                    animation: _glowAnimation,
                    builder:
                        (context, child) => Text(
                          "VISIONX",
                          style: GoogleFonts.orbitron(
                            fontSize: 50,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 4,
                            color: Colors.tealAccent.withOpacity(
                              _glowAnimation.value,
                            ),
                            shadows: [
                              Shadow(
                                blurRadius: 20 * _glowAnimation.value,
                                color: Colors.tealAccent.withOpacity(
                                  _glowAnimation.value,
                                ),
                              ),
                            ],
                          ),
                        ),
                  )
                  : const SizedBox.shrink(),
              const SizedBox(height: 20),
              Text(
                "Tecnología accesible para ver el mundo.",
                textAlign: TextAlign.center,
                style: GoogleFonts.rubik(
                  color: Colors.white70,
                  fontSize: 18,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 80),
              ElevatedButton.icon(
                onPressed: _navigateToHome,
                icon: const Icon(Icons.visibility),
                label: const Text(
                  "Explorar el mundo",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.tealAccent,
                  foregroundColor: Colors.black,
                  elevation: 12,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
