import 'dart:math';

/// Generates 6-digit member PIN codes using a secure RNG.
abstract final class PinGenerator {
  static final _rng = Random.secure();

  static String generate() {
    while (true) {
      final pin = List.generate(6, (_) => _rng.nextInt(10)).join();
      if (!_isWeak(pin)) return pin;
    }
  }

  /// Rejects trivially guessable PINs (same digit / straight sequences).
  static bool _isWeak(String pin) {
    if (pin.split('').toSet().length == 1) return true;
    const asc = '0123456789';
    const desc = '9876543210';
    return asc.contains(pin) || desc.contains(pin);
  }
}
