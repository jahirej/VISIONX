// widgets/flash_toggle_button.dart
import 'package:flutter/material.dart';

class FlashToggleButton extends StatelessWidget {
  final bool isFlashOn;
  final VoidCallback onTap;

  const FlashToggleButton({
    super.key,
    required this.isFlashOn,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 65,
      height: 65,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: isFlashOn ? Colors.amber : Colors.grey[600],
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 6,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            isFlashOn ? Icons.flash_on : Icons.flash_off,
            color: Colors.white,
            size: 30,
          ),
        ),
      ),
    );
  }
}
