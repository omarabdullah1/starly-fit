/// Body composition helpers.
abstract final class BodyMath {
  static double? bmi({double? weightKg, double? heightCm}) {
    if (weightKg == null || heightCm == null || heightCm <= 0) return null;
    final m = heightCm / 100;
    return double.parse((weightKg / (m * m)).toStringAsFixed(1));
  }

  static String bmiCategory(double? bmi) {
    if (bmi == null) return '-';
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  static String fmt(num? v, {int digits = 1, String unit = ''}) {
    if (v == null) return '-';
    final s = v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(digits);
    return unit.isEmpty ? s : '$s $unit';
  }
}
