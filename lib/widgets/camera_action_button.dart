import 'package:flutter/material.dart';

class CameraActionButton extends StatefulWidget {
  final bool isColorMode;
  final VoidCallback onPressed;

  const CameraActionButton({
    super.key,
    required this.isColorMode,
    required this.onPressed,
  });

  @override
  State<CameraActionButton> createState() => _CameraActionButtonState();
}

class _CameraActionButtonState extends State<CameraActionButton> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    final Color buttonColor =
        widget.isColorMode ? Colors.orange : Colors.teal[600]!;
    final IconData icon =
        widget.isColorMode ? Icons.palette : Icons.text_snippet;

    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.9),
      onTapUp: (_) {
        setState(() => _scale = 1.0);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _scale = 1.0),
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutBack,
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: buttonColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 32),
        ),
      ),
    );
  }
}
