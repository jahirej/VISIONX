import 'dart:math';

class ColorDetectorService {
  static String getColorName(int r, int g, int b) {
    if (r > 240 && g > 240 && b > 240) return "blanco puro";
    if (r < 20 && g < 20 && b < 20) return "negro";
    if (b > 90 && r < 60 && g < 90 && (b - r > 50)) return "azul rey";

    final Map<String, List<int>> colorMap = {
      "rojo": [220, 20, 60],
      "rojo oscuro": [139, 0, 0],
      "verde": [0, 128, 0],
      "verde claro": [144, 238, 144],
      "azul": [30, 144, 255],
      "azul oscuro": [0, 0, 139],
      "azul rey": [0, 35, 102],
      "amarillo": [255, 255, 0],
      "naranja": [255, 140, 0],
      "rosado": [255, 105, 180],
      "morado": [138, 43, 226],
      "violeta": [148, 0, 211],
      "blanco": [250, 250, 250],
      "blanco puro": [255, 255, 255],
      "gris": [128, 128, 128],
      "gris claro": [200, 200, 200],
      "negro": [0, 0, 0],
      "café": [139, 69, 19],
      "beige": [245, 245, 220],
      "turquesa": [64, 224, 208],
      "celeste": [135, 206, 235],
      "dorado": [255, 215, 0],
      "plateado": [192, 192, 192],
    };

    final lab = _rgbToLab(r, g, b);

    String closest = "color indefinido";
    double minDeltaE = double.infinity;

    for (var entry in colorMap.entries) {
      final rgb = entry.value;
      final labEntry = _rgbToLab(rgb[0], rgb[1], rgb[2]);
      final deltaE = _deltaE(lab, labEntry);
      if (deltaE < minDeltaE) {
        minDeltaE = deltaE;
        closest = entry.key;
      }
    }

    return closest;
  }

  static bool isBrightColor(int r, int g, int b) {
    final brightness = (0.299 * r + 0.587 * g + 0.114 * b);
    return brightness > 150;
  }

  static List<double> _rgbToLab(int r, int g, int b) {
    double rn = r / 255.0;
    double gn = g / 255.0;
    double bn = b / 255.0;

    rn = rn > 0.04045 ? pow((rn + 0.055) / 1.055, 2.4).toDouble() : rn / 12.92;
    gn = gn > 0.04045 ? pow((gn + 0.055) / 1.055, 2.4).toDouble() : gn / 12.92;
    bn = bn > 0.04045 ? pow((bn + 0.055) / 1.055, 2.4).toDouble() : bn / 12.92;

    double x = rn * 0.4124 + gn * 0.3576 + bn * 0.1805;
    double y = rn * 0.2126 + gn * 0.7152 + bn * 0.0722;
    double z = rn * 0.0193 + gn * 0.1192 + bn * 0.9505;

    x /= 0.95047;
    y /= 1.00000;
    z /= 1.08883;

    x = x > 0.008856 ? pow(x, 1 / 3).toDouble() : (7.787 * x) + 16 / 116;
    y = y > 0.008856 ? pow(y, 1 / 3).toDouble() : (7.787 * y) + 16 / 116;
    z = z > 0.008856 ? pow(z, 1 / 3).toDouble() : (7.787 * z) + 16 / 116;

    final l = (116 * y) - 16;
    final a = 500 * (x - y);
    final bVal = 200 * (y - z);

    return [l, a, bVal];
  }

  static double _deltaE(List<double> lab1, List<double> lab2) {
    return sqrt(
      pow(lab1[0] - lab2[0], 2) +
          pow(lab1[1] - lab2[1], 2) +
          pow(lab1[2] - lab2[2], 2),
    );
  }
}
